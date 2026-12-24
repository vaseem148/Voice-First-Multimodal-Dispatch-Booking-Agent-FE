import 'package:flutter/animation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/map/base_map.dart';
import 'package:nida_app/map/sight.dart';

/// Lets a map glide from what it shows now to something else.
class MapGlide {
  new({required TickerProvider vsync, required this._map})
    : _run = AnimationController(vsync: vsync, duration: Motion.glide) {
    _run.addListener(_move);
  }

  final MapController _map;
  final AnimationController _run;
  Sight? _from;
  Sight? _to;

  bool get isMoving => _run.isAnimating;

  Sight get now => (center: _map.camera.center, zoom: _map.camera.zoom);

  void to(Sight wanted, {required bool still}) {
    _run.stop();
    if (still) {
      _map.move(wanted.center, wanted.zoom);
      return;
    }
    _from = now;
    _to = wanted;
    _run.forward(from: 0);
  }

  void stop() => _run.stop();

  void _move() {
    final (from, to) = (_from!, _to!);
    final t = Motion.glideCurve.transform(_run.value);
    // On the map and not in degrees: the way is straight, wherever it is.
    final center = Offset.lerp(worldPixels(from.center, 12), worldPixels(to.center, 12), t)!;
    _map.move(placeAt(center, 12), mix(from.zoom, to.zoom, t));
  }

  void dispose() => _run.dispose();
}
