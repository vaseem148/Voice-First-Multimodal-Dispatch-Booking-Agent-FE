import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Everything that this device remembers: a few choices, and the steps of a technician until the server has them. Nothing else about people or bookings, and
/// never a token.
///
/// The preferences of the device refuse a name that they were not told at the start, so nothing can be asked for that does not stand here.
enum Kept {
  /// `web/start.js` reads it as well.
  look('nida.look'),
  sound('nida.sound'),
  handsFree('nida.handsFree'),
  pace('nida.pace'),
  signedIn('nida.signedIn'),
  steps('nida.steps'),
  maps('nida.maps');

  new(this.key);

  final String key;
}

abstract interface class Store {
  /// Whether the choices are still there when the app is opened the next time.
  bool get remembers;

  String? read(Kept what);
  void write(Kept what, String? value);
}

/// Keeps the choices in the preferences of the device, in a browser in its local storage.
final class DeviceStore implements Store {
  new _(this._preferences);

  static Future<DeviceStore> open() async => DeviceStore._(
    await SharedPreferencesWithCache.create(
      cacheOptions: SharedPreferencesWithCacheOptions(allowList: {for (final it in Kept.values) it.key}),
    ),
  );

  final SharedPreferencesWithCache _preferences;

  @override
  bool get remembers => true;

  @override
  String? read(Kept what) => _preferences.getString(what.key);

  @override
  void write(Kept what, String? value) {
    (value == null ? _preferences.remove(what.key) : _preferences.setString(what.key, value)).ignore();
  }
}

/// Forgets everything at the end: for tests, and when a browser refuses its storage.
final class MemoryStore implements Store {
  final Map<Kept, String> _values = {};

  @override
  bool get remembers => false;

  @override
  String? read(Kept what) => _values[what];

  @override
  void write(Kept what, String? value) => value == null ? _values.remove(what) : _values[what] = value;
}

/// The store of the app; `main` puts the one of the device here.
final storeProvider = Provider<Store>((ref) => MemoryStore());
