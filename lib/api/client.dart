import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:nida_app/api/call.dart';
import 'package:nida_app/api/model.dart';
import 'package:nida_app/api/models.g.dart';
import 'package:nida_app/api/operations.g.dart';
import 'package:nida_app/api/problem.dart';
import 'package:nida_app/api/reach.dart';
import 'package:nida_app/api/tokens.dart';

/// Brings the calls of the app to the server: with the key of the session, once more when that has run out, and again when the network was the reason.
final class ApiClient implements Carrier {
  new({required this._tokens, required this._reach, http.Client? http, Uri? base, this.onRenewed, this.onEnded})
    : _http = http ?? _browserOrDevice(),
      _base = base ?? _defaultBase;

  static http.Client _browserOrDevice() => http.Client();

  /// The page and the API have one address in a browser. An app on a phone is told where the server is when it is built.
  static Uri get _defaultBase => kIsWeb ? Uri.base : Uri.parse(const String.fromEnvironment('NIDA_API'));

  final Tokens _tokens;
  final Reach _reach;
  final http.Client _http;
  final Uri _base;

  /// The session goes on with a new key; the account may have changed meanwhile.
  void Function(SignedIn session)? onRenewed;

  /// The server does not know the session any more.
  void Function()? onEnded;

  static const _patience = Duration(seconds: 15);

  /// A free server that sleeps needs up to a minute for its first answer; pictures need long on a slow line.
  static const _longPatience = Duration(seconds: 60);

  static const _pauses = [Duration(milliseconds: 500), Duration(seconds: 2)];
  static const _longestPause = Duration(seconds: 10);

  /// Commands that the server recognises when they come a second time.
  static const _repeatable = {'sendMessage', 'takeStep', 'cancelBooking'};

  Future<SignedIn>? _renewing;

  @override
  Future<T> send<T>(Call<T> call) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await _read(call, await _withKey(call));
      } on Failure catch (failure) {
        final pause = attempt < _pauses.length ? _pause(call, failure, _pauses[attempt]) : null;
        if (pause == null) rethrow;
        await Future<void>.delayed(pause);
      }
    }
  }

  /// How long to wait before the same call is sent again, or null when it is not.
  Duration? _pause(Call<Object?> call, Failure failure, Duration usual) {
    if (call.method != 'GET' && !_repeatable.contains(call.operation)) return null;
    switch (failure) {
      case NoAnswer(:final late):
        return late ? null : usual;
      case Refused(:final problem, :final retryAfter):
        if (retryAfter != null) return retryAfter <= _longestPause ? retryAfter : null;
        return problem.status >= 502 && problem.status <= 504 ? usual : null;
    }
  }

  Future<http.Response> _withKey(Call<Object?> call) async {
    if (call.open) return await _request(call, null);
    final key = _tokens.access;
    final response = await _request(call, key);
    if (response.statusCode != 401 || key == null) return response;
    // Several requests may meet the end of the same key; the first one renews it for all, and one that comes later finds it done.
    if (_tokens.access == key) await renew();
    return _tokens.access == null ? response : await _request(call, _tokens.access);
  }

  /// Gets a new key for the session. All who ask at the same time wait for one answer. Throws when there is no session any more.
  Future<SignedIn> renew() => _renewing ??= _renew().whenComplete(() => _renewing = null);

  Future<SignedIn> _renew() async {
    final before = _tokens.access;
    final body = RefreshRequest(refreshToken: await _tokens.refreshToken());
    try {
      final session = await _refresh(body);
      // Somebody has signed in or out while this was on its way: then that counts.
      if (_tokens.access == before) {
        await _tokens.keep(session);
        onRenewed?.call(session);
      }
      return session;
    } on Refused catch (refused) {
      if (refused.problem.status == 401 && _tokens.access == before) {
        await _tokens.forget();
        onEnded?.call();
      }
      rethrow;
    }
  }

  /// A connection that was lost in the middle is tried once more at once: the server takes the old key for another 30 seconds.
  Future<SignedIn> _refresh(RefreshRequest body) async {
    try {
      return await Api(_Once(this)).refresh(body: body);
    } on NoAnswer catch (failure) {
      if (failure.late) rethrow;
      await Future<void>.delayed(_pauses.first);
      return await Api(_Once(this)).refresh(body: body);
    }
  }

  Future<http.Response> _request(Call<Object?> call, String? key) async {
    final done = Completer<void>();
    final request = http.AbortableRequest(
      call.method,
      _base.resolveUri(Uri(path: call.path, queryParameters: call.query.isEmpty ? null : call.query)),
      abortTrigger: done.future,
    )..headers['accept'] = 'application/json';
    if (key != null) request.headers['authorization'] = 'Bearer $key';
    if (call.body case final body?) {
      request
        ..headers['content-type'] = 'application/json'
        ..bodyBytes = utf8.encode(jsonEncode(body));
    }
    if (call.bytes case final bytes?) {
      request
        ..headers['content-type'] = call.contentType!
        ..bodyBytes = bytes;
    }
    final long = _reach.isFirst || call.bytes != null || call.operation == 'getPhoto';
    _reach.asked();
    try {
      final response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(long ? _longPatience : _patience);
      // A proxy in front of a server that is gone: nobody has answered yet.
      if (response.statusCode >= 502 && !_isProblem(response)) throw const NoAnswer();
      _reach.answered();
      return response;
    } on TimeoutException {
      _reach.failed();
      throw const NoAnswer(late: true);
    } on NoAnswer {
      _reach.failed();
      rethrow;
    } on Exception {
      // The packages for the browser and for phones throw different things; all of them mean that no answer has come.
      _reach.failed();
      throw const NoAnswer();
    } finally {
      done.complete();
    }
  }

  static bool _isJson(http.Response response) => response.headers['content-type']?.contains('json') ?? false;

  static bool _isProblem(http.Response response) =>
      response.headers['content-type']?.startsWith('application/problem+json') ?? false;

  Future<T> _read<T>(Call<T> call, http.Response response) async {
    final status = response.statusCode;
    try {
      final content = response.bodyBytes.isEmpty
          ? null
          : _isJson(response)
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : response.bodyBytes;
      if (status >= 200 && status < 300) return call.read(content);
      throw Refused(Problem.fromJson(content! as Json));
    } on Failure {
      rethrow;
      // An answer in another form than the contract is a mistake in one of the two programs. The page says that something went wrong.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      throw Refused.unreadable(status);
    }
  }
}

/// Sends without renewing keys and without trying again: for the renewing itself.
final class _Once implements Carrier {
  const new(this._client);

  final ApiClient _client;

  @override
  Future<T> send<T>(Call<T> call) async => await _client._read(call, await _client._request(call, null));
}
