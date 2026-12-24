import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

double _radians(double degrees) => degrees * math.pi / 180;

/// The distance as the crow flies, in metres.
double metresBetween(LatLng a, LatLng b) {
  final halfLat = math.sin(_radians(b.latitude - a.latitude) / 2);
  final halfLng = math.sin(_radians(b.longitude - a.longitude) / 2);
  final x = halfLat * halfLat + math.cos(_radians(a.latitude)) * math.cos(_radians(b.latitude)) * halfLng * halfLng;
  return 2 * 6371008.8 * math.asin(math.min(1, math.sqrt(x)));
}

/// The way on the roads, estimated as the server estimates it: a third longer than the straight line.
double roadMetres(LatLng a, LatLng b) => metresBetween(a, b) * 1.35;

/// The place after a [share] of the straight line from [a] to [b].
LatLng placeBetween(LatLng a, LatLng b, double share) =>
    LatLng(a.latitude + (b.latitude - a.latitude) * share, a.longitude + (b.longitude - a.longitude) * share);

/// Turns from one bearing to another on the shorter side: from 350 to 10 degrees through the north.
double bearingBetween(double a, double b, double share) {
  final turn = (b - a + 540) % 360 - 180;
  return (a + turn * share + 360) % 360;
}
