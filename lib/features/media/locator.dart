import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Where the person is, and how exact that is in metres.
typedef Here = ({LatLng place, int accuracyM});

/// Asks the device where it is. Tests put their own in its place.
abstract interface class Locator {
  /// Null when the person does not want it, or when the device does not know.
  Future<Here?> here();
}

final locatorProvider = Provider<Locator>((ref) => const DeviceLocator());

class DeviceLocator implements Locator {
  const new();

  @override
  Future<Here?> here() async {
    try {
      var allowed = await Geolocator.checkPermission();
      // Only now, after a tap on "Where I am": nobody is asked before there is a reason.
      if (allowed == LocationPermission.denied) allowed = await Geolocator.requestPermission();
      if (allowed == LocationPermission.denied || allowed == LocationPermission.deniedForever) return null;
      final at = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 12)),
      );
      return (place: LatLng(at.latitude, at.longitude), accuracyM: at.accuracy.round());
    } on Object {
      // Switched off, refused by the browser, or no answer in time: for the person it is all the same.
      return null;
    }
  }
}
