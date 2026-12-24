import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/map/base_map.dart';
import 'package:nida_app/map/places.dart';

void main() {
  const marina = LatLng(25.0783, 55.1409);

  test('a place and its pixels are the same thing', () {
    for (final place in [marina, const LatLng(24.72, 54.88), const LatLng(25.36, 55.62)]) {
      final back = placeAt(worldPixels(place, 13.4), 13.4);
      expect(back.latitude, closeTo(place.latitude, 1e-9));
      expect(back.longitude, closeTo(place.longitude, 1e-9));
    }
    // The first tile of the world begins at its north-west corner.
    expect(worldPixels(const LatLng(0, 0), 0), const Offset(128, 128));
  });

  test('a view puts its place at the point that it is asked to', () {
    final view = MapView.at(marina, zoom: 12, size: const Size(800, 600), focus: const Offset(.25, .5));
    final at = view(marina);
    expect(at.dx, closeTo(200, .001));
    expect(at.dy, closeTo(300, .001));
    // North is up and east is to the right.
    expect(view(const LatLng(25.1, 55.1409)).dy, lessThan(300));
    expect(view(const LatLng(25.0783, 55.2)).dx, greaterThan(200));
  });

  test('something that is not a map is refused', () {
    expect(() => BaseMap.parse(ByteData(64)), throwsFormatException);
  });

  test('the roads fade out before the drawing ends', () async {
    final map = BaseMap.parse(await rootBundle.load(BaseMap.asset));
    const size = Size(400, 400);
    // The drawing ends at 55.54 degrees east: that is the middle of this picture.
    final recorder = PictureRecorder();
    map.paint(Canvas(recorder), NidaColors.morning, MapView.at(const LatLng(25.1, 55.54), zoom: 11, size: size));
    final image = await recorder.endRecording().toImage(400, 400);
    final bytes = await image.toByteData();
    image.dispose();

    /// The largest distance from the colour of the land in one column of pixels.
    int strongest(int x) {
      var result = 0;
      for (var y = 0; y < 400; y++) {
        final at = (y * 400 + x) * 4;
        final land = NidaColors.morning.mapLand;
        for (final (i, channel) in [land.r, land.g, land.b].indexed) {
          result = math.max(result, (bytes!.getUint8(at + i) - (channel * 255).round()).abs());
        }
      }
      return result;
    }

    expect([for (var x = 201; x < 400; x += 9) strongest(x)], everyElement(lessThan(4)));
    expect(strongest(196), lessThan(12));
    expect([for (var x = 60; x < 100; x++) strongest(x)], everyElement(greaterThan(20)));
  });

  test('the drawing has land where Dubai is and sea where the Gulf is', () async {
    final map = BaseMap.parse(await rootBundle.load(BaseMap.asset));
    const size = Size(400, 400);

    Future<Color> colorAt(LatLng place, double zoom) async {
      final recorder = PictureRecorder();
      map.paint(Canvas(recorder), NidaColors.morning, MapView.at(place, zoom: zoom, size: size));
      final image = await recorder.endRecording().toImage(400, 400);
      final bytes = await image.toByteData();
      image.dispose();
      const at = (200 * 400 + 200) * 4;
      return Color.fromARGB(255, bytes!.getUint8(at), bytes.getUint8(at + 1), bytes.getUint8(at + 2));
    }

    // Eight kilometres off the coast, and the desert in the south.
    expect(await colorAt(const LatLng(25.24, 55.13), 11), NidaColors.morning.sea);
    expect(await colorAt(const LatLng(24.93, 55.36), 13), isNot(NidaColors.morning.sea));
    for (final label in dubaiLabels.where((label) => !label.water)) {
      expect(await colorAt(label.place, 13), isNot(NidaColors.morning.sea), reason: label.en);
    }
  });
}
