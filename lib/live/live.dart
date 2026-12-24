import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/live/phoenix.dart';
import 'package:nida_app/live/signals.dart';

/// Something that a page wants to hear about while it is open.
@immutable
final class Topic {
  const new(
    this.name, {
    required this.ask,
    required this.event,
    this.joined,
    this.refused,
    this.params,
    this.pace = _calm,
  });

  /// `conversation:<id>`, `booking:<id>`, `user:<id>` or `board`.
  final String name;

  /// Loads over HTTP how everything stands. It is called when the topic is followed and there is no connection, after every join when there is no
  /// [joined], and again and again while there is no connection. It takes care of its own failures.
  final Future<void> Function() ask;

  /// What the server sends, by the names of the contract (`x-live`).
  final void Function(String event, Json payload) event;

  /// The answer to a join, when it says how everything stands. It comes again after every reconnect.
  final void Function(Json state)? joined;

  /// It does not exist, or it is not for this person.
  final void Function(ProblemCode code)? refused;

  /// What goes with a join, as it is at that moment.
  final Json Function()? params;

  /// How long to wait between two questions while there is no connection.
  final Duration Function() pace;

  static Duration _calm() => const Duration(seconds: 10);
}

/// Somebody who follows a topic, until [close].
abstract interface class Following {
  void close();

  /// Something will change soon: without a connection the next question comes after the present pace, not after the one from before.
  void hurry();
}

enum LiveStatus {
  /// Nothing is followed, or it has not been there yet. Some networks do not let a WebSocket through; the pages do not need it.
  quiet,
  open,

  /// It was there and is gone for longer than one would not notice.
  lost,
}

/// Tells pages what has changed on the server. Without a connection it asks for them, and they do not notice the difference.
abstract interface class Live {
  Following follow(Topic topic);
  ValueListenable<LiveStatus> get status;
}

final liveProvider = Provider<Live>((ref) {
  // One connection for each session: nothing of one person is heard by the next.
  ref.watch(sessionProvider.select((me) => me?.id));
  final live = LiveConnection(
    ticket: ref.watch(apiProvider).createSocketToken,
    signals: DeviceSignals(),
    onOffline: ref.watch(reachProvider).failed,
  );
  ref.onDispose(live.dispose);
  return live;
});

final class LiveConnection implements Live {
  new({required this._ticket, required DeviceSignals signals, this._onOffline, this._connect, Random? random})
    : _random = random ?? Random(),
      _signals = signals {
    _hearing = signals.stream.listen(_hear);
  }

  /// A key for one attempt. In a browser nobody can see why a WebSocket was refused, so every attempt takes a new one.
  final Future<SocketToken> Function() _ticket;
  final DeviceSignals _signals;
  final VoidCallback? _onOffline;
  final Connector? _connect;
  final Random _random;

  static const _pauses = [Duration(seconds: 1), Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 10)];

  /// After so many failures in a row a WebSocket is probably not possible here: it is tried once a minute.
  static const _failuresUntilRare = 3;
  static const _rare = Duration(minutes: 1);

  /// A connection that ends sooner than this counts as one more failure: a server that lets everybody in and closes at once is not asked every second.
  static const _settled = Duration(seconds: 10);

  /// Shorter than this nobody notices; after it the app asks and says so.
  static const grace = Duration(seconds: 5);

  /// A page that nobody looks at gives its connection back.
  static const background = Duration(minutes: 5);

  final Map<String, _Followed> _topics = {};
  final ValueNotifier<LiveStatus> _status = ValueNotifier(LiveStatus.quiet);
  late final StreamSubscription<DeviceSignal> _hearing;

  PhoenixSocket? _socket;
  bool _connecting = false;
  bool _asleep = false;
  bool _wasOpen = false;
  bool _disposed = false;
  int _failures = 0;
  DateTime _openedAt = DateTime.utc(0);
  Timer? _retry;
  Timer? _patience;
  Timer? _hidden;

  /// The app asks, because it is not told.
  bool _asking = false;

  @override
  ValueListenable<LiveStatus> get status => _status;

  @override
  Following follow(Topic topic) {
    final follower = _Follower(this, topic);
    final followed = _topics.putIfAbsent(topic.name, _Followed.new)..followers.add(follower);
    if (_socket == null) {
      // Not from inside of the provider that is just being built.
      scheduleMicrotask(follower.ask);
      _waitForConnection();
      unawaited(_open());
    } else if (followed.followers.length == 1) {
      _join(topic.name, followed);
    } else if (followed.isJoined) {
      scheduleMicrotask(follower.ask);
    }
    return follower;
  }

  void _unfollow(_Follower follower) {
    final followed = _topics[follower.topic.name];
    if (followed == null || !followed.followers.remove(follower) || followed.followers.isNotEmpty) return;
    followed.rejoin?.cancel();
    _topics.remove(follower.topic.name);
    _socket?.leave(follower.topic.name);
  }

  void dispose() {
    _disposed = true;
    for (final timer in [_retry, _patience, _hidden]) {
      timer?.cancel();
    }
    for (final followed in _topics.values) {
      followed.stop();
    }
    _topics.clear();
    unawaited(_hearing.cancel());
    _signals.dispose();
    _socket?.close();
    _status.dispose();
  }

  // The connection

  Future<void> _open() async {
    if (_connecting || _socket != null || _asleep || _disposed || _topics.isEmpty) return;
    _connecting = true;
    _retry?.cancel();
    PhoenixSocket? socket;
    var pause = Duration.zero;
    try {
      final ticket = await _ticket();
      if (_disposed) return;
      socket = await PhoenixSocket.open(
        address: ticket.url,
        token: ticket.token,
        onClosed: () => _closed(socket),
        connect: _connect,
      );
    } on Refused catch (refused) {
      // Without a session there is nothing to listen to; the client has told the app already.
      if (refused.problem.status == 401) return;
      pause = refused.retryAfter ?? Duration.zero;
      // Everything that a WebSocket may throw means the same: not now.
      // ignore: avoid_catches_without_on_clauses
    } catch (_) {
      // Counted below.
    } finally {
      _connecting = false;
    }
    if (_disposed || _asleep) return socket?.close();
    if (socket == null || socket.isClosed) return _again(atLeast: pause);
    _socket = socket;
    _openedAt = clock.now();
    _stopAsking();
    _wasOpen = true;
    _status.value = LiveStatus.open;
    _topics.forEach(_join);
  }

  void _closed(PhoenixSocket? socket) {
    if (_disposed || socket == null || !identical(socket, _socket)) return;
    _socket = null;
    if (clock.now().difference(_openedAt) > _settled) _failures = 0;
    for (final followed in _topics.values) {
      followed
        ..isJoined = false
        ..rejoin?.cancel();
    }
    if (_asleep) return;
    _waitForConnection();
    _again();
  }

  void _again({Duration atLeast = Duration.zero}) {
    if (_topics.isEmpty) return;
    final usual = _failures >= _failuresUntilRare ? _rare : _pauses[min(_failures, _pauses.length - 1)];
    _failures++;
    if (_failures >= _failuresUntilRare) _startAsking();
    _retry?.cancel();
    // A server that comes back is not met by everybody in the same second.
    final pause = usual * (.8 + _random.nextDouble() * .4);
    _retry = Timer(pause > atLeast ? pause : atLeast, () => unawaited(_open()));
  }

  void _join(String name, _Followed followed) {
    final topic = followed.followers.first.topic;
    _socket!.join(name, topic.params?.call() ?? const {}, (
      joined: (state) {
        followed
          ..isJoined = true
          ..failures = 0;
        for (final follower in [...followed.followers]) {
          // The first one has said with its parameters what it knows already; the answer fits only to that.
          final joined = identical(follower.topic, topic) ? topic.joined : null;
          joined == null ? unawaited(follower.ask()) : joined(state);
        }
      },
      refused: (code) {
        for (final follower in [...followed.followers]) {
          follower.topic.refused?.call(ProblemCode.read(code));
        }
      },
      event: (event, payload) {
        for (final follower in [...followed.followers]) {
          follower.topic.event(event, payload);
        }
      },
      lost: () {
        followed.isJoined = false;
        final pause = _pauses[min(followed.failures++, _pauses.length - 1)];
        followed.rejoin = Timer(pause, () {
          if (_socket != null && _topics[name] == followed) _join(name, followed);
        });
      },
    ));
  }

  // Asking instead

  void _waitForConnection() => _patience ??= Timer(grace, () {
    if (_wasOpen) _status.value = LiveStatus.lost;
    _startAsking();
  });

  void _startAsking() {
    if (_asking || _socket != null) return;
    _asking = true;
    for (final followed in _topics.values) {
      for (final follower in [...followed.followers]) {
        unawaited(follower.ask());
      }
    }
  }

  void _stopAsking() {
    _patience?.cancel();
    _patience = null;
    _asking = false;
    for (final followed in _topics.values) {
      followed.stop();
    }
  }

  // The device

  void _hear(DeviceSignal signal) {
    switch (signal) {
      case DeviceSignal.hidden:
        _hidden ??= Timer(background, () {
          _asleep = true;
          _retry?.cancel();
          _stopAsking();
          _socket?.close();
          _socket = null;
        });
      case DeviceSignal.visible:
        _hidden?.cancel();
        _hidden = null;
        final slept = _asleep;
        _asleep = false;
        if (_socket != null || _topics.isEmpty) return;
        _failures = 0;
        if (slept) _waitForConnection();
        unawaited(_open());
      case DeviceSignal.online:
        _failures = 0;
        if (_asking) {
          _asking = false;
          _startAsking();
        }
        unawaited(_open());
      case DeviceSignal.offline:
        _onOffline?.call();
        _socket?.close();
    }
  }
}

/// A topic with everybody who follows it. A connection can join it only once.
class _Followed {
  final List<_Follower> followers = [];
  bool isJoined = false;
  int failures = 0;
  Timer? rejoin;

  void stop() {
    rejoin?.cancel();
    for (final follower in followers) {
      follower.stop();
    }
  }
}

class _Follower implements Following {
  new(this._live, this.topic);

  final LiveConnection _live;
  final Topic topic;
  Timer? _next;
  bool _open = true;
  bool _busy = false;
  bool _once = false;

  /// Asks once, and goes on as long as the app has to ask.
  Future<void> ask() async {
    if (!_open) return;
    // The answer that is on its way may be older than what has just happened.
    if (_busy) {
      _once = true;
      return;
    }
    _busy = true;
    _next?.cancel();
    try {
      do {
        _once = false;
        await topic.ask();
      } while (_once && _open);
    } finally {
      _busy = false;
    }
    _plan();
  }

  void _plan() {
    _next?.cancel();
    if (_open && _live._asking) _next = Timer(topic.pace(), ask);
  }

  void stop() => _next?.cancel();

  @override
  void hurry() {
    if (!_busy) _plan();
  }

  @override
  void close() {
    if (!_open) return;
    _open = false;
    stop();
    _live._unfollow(this);
  }
}
