import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/map/base_map.dart';

/// Where a map looks: its middle and its zoom.
typedef Sight = ({LatLng center, double zoom});

/// The nearest look at which all [places] lie in what [room] leaves free of a window of [size]. Panels and sentences cover the rest.
Sight sightOf(List<LatLng> places, {required Size size, EdgeInsets room = EdgeInsets.zero, double nearest = 15}) {
  // Behind a sheet that covers nearly everything the places still need some room to be apart.
  final free = Size(math.max(size.width - room.horizontal, 90), math.max(size.height - room.vertical, 90));
  final points = [for (final place in places) worldPixels(place, 0)];
  final box = Rect.fromLTRB(
    points.map((point) => point.dx).reduce(math.min),
    points.map((point) => point.dy).reduce(math.min),
    points.map((point) => point.dx).reduce(math.max),
    points.map((point) => point.dy).reduce(math.max),
  );
  final scale = math.min(free.width / box.width, free.height / box.height);
  final zoom = scale.isFinite ? (math.log(scale) / math.ln2).clamp(10.0, nearest) : nearest;
  // The middle of what is free is not the middle of the window.
  final middle = Offset(room.left + free.width / 2, room.top + free.height / 2) - size.center(Offset.zero);
  return (center: placeAt(box.center * math.pow(2, zoom).toDouble() - middle, zoom), zoom: zoom);
}

/// Where a place lies in the window when the map looks at [sight].
Offset pointAt(LatLng place, Sight sight, Size size) =>
    worldPixels(place, sight.zoom) - worldPixels(sight.center, sight.zoom) + size.center(Offset.zero);
