import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/tokens.dart';

/// The zoom at which the asset counts its pixels.
const double _assetZoom = 16;

/// Where a place lies in the pixels of the whole world at [zoom], as every web map counts them.
Offset worldPixels(LatLng place, double zoom) {
  final world = 256 * math.pow(2, zoom).toDouble();
  final sine = math.sin(place.latitude * math.pi / 180);
  return Offset(
    (place.longitude + 180) / 360 * world,
    (.5 - math.log((1 + sine) / (1 - sine)) / (4 * math.pi)) * world,
  );
}

/// The place at a pixel of the whole world.
LatLng placeAt(Offset pixels, double zoom) {
  final world = 256 * math.pow(2, zoom).toDouble();
  final y = math.pi * (1 - 2 * pixels.dy / world);
  return LatLng(math.atan((math.exp(y) - math.exp(-y)) / 2) * 180 / math.pi, pixels.dx / world * 360 - 180);
}

/// The layers of the drawing, from the bottom to the top.
enum _Layer { land, green, small, mid, air, rail, big }

/// Dubai as Nida draws it: land, green, roads, runways and rail, in two levels of detail. It ships with the app, so it is there at once and needs
/// no network. Made from OpenStreetMap (ODbL) by `tool/assets/map.py`.
final class BaseMap {
  new _(this._frame, this._far, this._near);

  /// Reads the format of `tool/assets/map.py`: a header, then for both levels every layer as paths of zigzag differences.
  factory parse(ByteData data) {
    final bytes = _Bytes(data);
    if (data.getUint32(0) != 0x4E4D4150 || data.getUint8(4) != 1) throw const FormatException('Not a base map');
    double header(int i) => data.getFloat64(5 + i * 8, Endian.little);
    final frame = Rect.fromLTWH(header(0), header(1), header(2), header(3));
    bytes.at = 5 + 4 * 8;
    List<Path> level() {
      final unit = bytes.number();
      return [
        for (final layer in _Layer.values) _path(bytes, unit, closed: layer == _Layer.land || layer == _Layer.green),
      ];
    }

    return BaseMap._(frame, level(), level());
  }

  static const asset = 'assets/map/dubai.bin';
  static BaseMap? _loaded;
  static Future<BaseMap>? _loading;

  /// The map when it has been read already.
  static BaseMap? get ready => _loaded;

  static Future<BaseMap> load([AssetBundle? bundle]) => _loading ??= (bundle ?? rootBundle).load(asset).then((data) {
    return _loaded = BaseMap.parse(data);
  });

  /// More roads from here on.
  static const nearFrom = 12.6;

  /// Before the drawing ends, its roads fade into the land: over about five kilometres, in pixels of the asset.
  static const double _fade = 2400;

  /// The part of the world that is drawn.
  final Rect _frame;
  final List<Path> _far;
  final List<Path> _near;

  static Path _path(_Bytes bytes, int unit, {required bool closed}) {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (var left = bytes.number(); left > 0; left--) {
      var x = 0;
      var y = 0;
      for (var points = bytes.number(), i = 0; i < points; i++) {
        x += bytes.signed();
        y += bytes.signed();
        final (px, py) = ((x * unit).toDouble(), (y * unit).toDouble());
        i == 0 ? path.moveTo(px, py) : path.lineTo(px, py);
      }
      if (closed) path.close();
    }
    return path;
  }

  /// Draws the part that [camera] sees. Roads grow with the zoom.
  void paint(Canvas canvas, NidaColors colors, MapView camera) {
    final zoom = camera.zoom;
    final scale = math.pow(2, zoom - _assetZoom).toDouble();
    final layers = zoom >= nearFrom ? _near : _far;
    double over(double from) => math.max(0, zoom - from);
    canvas
      ..save()
      ..clipRect(Offset.zero & camera.size)
      ..drawRect(Offset.zero & camera.size, Paint()..color = colors.sea)
      // One translation in double precision: the pixels of the world are too large for the matrices of the engine.
      ..translate(_frame.left * scale - camera.origin.dx, _frame.top * scale - camera.origin.dy)
      ..scale(scale);
    final seen = ((camera.origin / scale) & (camera.size / scale)).shift(-_frame.topLeft);
    final drawn = Offset.zero & _frame.size;
    final ends = drawn.deflate(_fade).expandToInclude(seen) != drawn.deflate(_fade);
    final pen = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final layer in _Layer.values) {
      final (color, width) = switch (layer) {
        _Layer.land => (colors.mapLand, 0.0),
        _Layer.green => (colors.mapGreen, 0.0),
        _Layer.small => (colors.mapSmall, .8 + over(12) * 1.1),
        _Layer.mid => (colors.mapMid, 1.1 + over(11) * 1.25),
        _Layer.air => (colors.mapAir, 2 + over(11)),
        _Layer.rail => (colors.mapRail, 1 + over(12) * .3),
        _Layer.big => (colors.mapBig, 1.8 + over(10.5) * 1.7),
      };
      // Only the land goes on beyond the drawing.
      if (ends && layer == _Layer.green) canvas.saveLayer(null, Paint());
      canvas.drawPath(
        layers[layer.index],
        pen
          ..color = color
          ..style = width == 0 ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = width / scale,
      );
    }
    if (ends) {
      _mask(canvas, seen.inflate(2 / scale), drawn, Alignment.centerRight, _fade / drawn.width);
      _mask(canvas, seen.inflate(2 / scale), drawn, Alignment.bottomCenter, _fade / drawn.height);
      canvas.restore();
    }
    canvas.restore();
  }
}

/// Takes away what the layer holds near two opposite sides of [drawn], and all of it beyond them.
void _mask(Canvas canvas, Rect seen, Rect drawn, Alignment side, double fade) {
  const gone = Color(0x00000000);
  const kept = Color(0xFF000000);
  canvas.drawRect(
    seen,
    Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = LinearGradient(
        begin: -side,
        end: side,
        colors: const [gone, kept, kept, gone],
        stops: [0, fade, 1 - fade, 1],
      ).createShader(drawn),
  );
}

final class _Bytes {
  new(this.data);

  final ByteData data;
  int at = 0;

  int number() {
    var result = 0;
    for (var shift = 0; ; shift += 7) {
      final byte = data.getUint8(at++);
      result |= (byte & 0x7F) << shift;
      if (byte < 0x80) return result;
    }
  }

  int signed() {
    final n = number();
    return n.isEven ? n ~/ 2 : -((n + 1) ~/ 2);
  }
}

/// What a map shows at this moment: how large it is, how near, and which pixel of the world lies in its corner.
@immutable
final class MapView {
  const new({required this.size, required this.zoom, required this.origin});

  /// A view that has [place] at [focus], a share of width and height.
  factory at(LatLng place, {required double zoom, required Size size, Offset focus = const Offset(.5, .5)}) => MapView(
    size: size,
    zoom: zoom,
    origin: worldPixels(place, zoom) - Offset(size.width * focus.dx, size.height * focus.dy),
  );

  final Size size;
  final double zoom;
  final Offset origin;

  /// Where a place lies on the screen.
  Offset call(LatLng place) => worldPixels(place, zoom) - origin;

  @override
  bool operator ==(Object other) =>
      other is MapView && size == other.size && zoom == other.zoom && origin == other.origin;

  @override
  int get hashCode => Object.hash(size, zoom, origin);
}
