import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:nida_app/api/models.g.dart';

/// The keys of a session.
///
/// The access token lives in memory only. The one that renews it is a cookie that the program never sees when the app runs in a browser; on a phone it
/// lies in the secure storage of the device.
final class Tokens {
  new({RefreshKeeper? keeper}) : _keeper = keeper ?? (kIsWeb ? const CookieKeeper() : const SecureKeeper());

  final RefreshKeeper _keeper;

  String? _access;

  /// What goes into `Authorization`, or null while nobody is signed in.
  String? get access => _access;

  ClientKind get client => _keeper.client;

  Future<String?> refreshToken() => _keeper.read();

  Future<void> keep(SignedIn session) async {
    _access = session.accessToken;
    await _keeper.write(session.refreshToken);
  }

  Future<void> forget() async {
    _access = null;
    await _keeper.write(null);
  }
}

/// Where the refresh token lies.
abstract interface class RefreshKeeper {
  ClientKind get client;
  Future<String?> read();
  Future<void> write(String? token);
}

/// The browser keeps the cookie `nida_refresh` and sends it by itself.
final class CookieKeeper implements RefreshKeeper {
  const new();

  @override
  ClientKind get client => ClientKind.web;

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String? token) async {}
}

final class SecureKeeper implements RefreshKeeper {
  const new();

  static const _storage = FlutterSecureStorage();
  static const _key = 'nida.refresh';

  @override
  ClientKind get client => ClientKind.native;

  /// A storage that cannot be read (a phone restored from a copy) means signing in once more, never an app that does not start.
  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> write(String? token) async {
    try {
      await (token == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: token));
    } on Exception {
      // The session then lasts until the app is closed.
    }
  }
}
