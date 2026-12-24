import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/known_places.dart';

import '../support/stories.dart';

void main() {
  final places = Places.fromJson(dubaiPlaces());
  List<String> found(String text) => [for (final place in places.search(text)) place.name.en];

  test('what begins with the word comes before what only has it', () {
    expect(found('bar'), ['Barsha Heights', 'Al Barsha']);
    expect(found('marina'), ['Dubai Marina']);
    expect(found('  MALL   emir '), ['Mall of the Emirates']);
    expect(found('zz'), isEmpty);
    expect(found(' '), isEmpty);
  });

  test('Arabic is found however it is written', () {
    expect(found('الامارات'), ['Mall of the Emirates']);
    expect(found('البرشاء'), ['Al Barsha']);
    expect(found('مُول'), ['Mall of the Emirates']);
  });

  test('a point has the nearest community up to six kilometres away, and none beyond', () {
    expect(places.areaAt(const LatLng(25.118, 55.2004))?.id, 'al-barsha');
    // 5.9 and 6.1 km south of Dubai Marina, with nothing nearer.
    expect(places.areaAt(const LatLng(25.0772 - .05306, 55.1393))?.id, 'dubai-marina');
    expect(places.areaAt(const LatLng(25.0772 - .05486, 55.1393)), isNull);
    expect(places.areaAt(const LatLng(24.45, 54.38)), isNull);
  });

  test('a landmark only when the point is right beside it', () {
    expect(places.landmarkAt(const LatLng(25.1183, 55.2006))?.name.en, 'Mall of the Emirates');
    expect(places.landmarkAt(const LatLng(25.1220, 55.2005)), isNull);
  });
}
