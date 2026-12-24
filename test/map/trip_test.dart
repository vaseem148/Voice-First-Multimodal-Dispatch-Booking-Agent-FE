import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/map/moving_van.dart';
import 'package:nida_app/map/sight.dart';
import 'package:nida_app/map/ways.dart';

import '../support/pump.dart';

const _mall = LatLng(25.118, 55.2004);
const _van = LatLng(25.1062, 55.1883);

VanSpot _spot(LatLng place, {double heading = 0, int second = 0}) =>
    VanSpot(place, heading: heading, at: DateTime.utc(2026, 12, 22, 14, 5, second));

void main() {
  group('where a map looks', () {
    const size = Size(390, 844);
    const room = EdgeInsets.fromLTRB(20, 90, 20, 420);

    test('both ends of a trip lie in what the panels leave free', () {
      final sight = sightOf(const [_van, _mall], size: size, room: room);
      final free = room.deflateRect(Offset.zero & size).inflate(.5);
      for (final place in const [_van, _mall]) {
        expect(free.contains(pointAt(place, sight, size)), isTrue, reason: '$place at ${pointAt(place, sight, size)}');
      }
    });

    test('one place alone, and a van at the door, do not zoom in without end', () {
      expect(sightOf(const [_mall], size: size, room: room).zoom, 15);
      expect(sightOf(const [_mall, LatLng(25.1181, 55.2004)], size: size, room: room).zoom, 15);
      expect(
        pointAt(_mall, sightOf(const [_mall], size: size, room: room), size).dy,
        closeTo((90 + 844 - 420) / 2, .5),
      );
    });

    test('a sheet over nearly everything does not turn the map around', () {
      final sight = sightOf(const [_van, _mall], size: size, room: const EdgeInsets.only(bottom: 830));
      expect(sight.zoom, inInclusiveRange(10, 15));
      expect(sight.center.latitude.isFinite, isTrue);
    });
  });

  test('the shorter way round is turned, over the north too', () {
    expect(bearingBetween(350, 10, .5) % 360, closeTo(0, .001));
    expect(bearingBetween(10, 350, .5) % 360, closeTo(0, .001));
    expect(bearingBetween(90, 180, .5), closeTo(135, .001));
  });

  group('a van between two positions', () {
    late LatLng seen;
    Future<void> show(WidgetTester tester, VanSpot spot, {bool still = false}) => tester.show(
      MovingVan(
        spot: spot,
        builder: (_, place, _) {
          seen = place;
          return const SizedBox();
        },
      ),
      still: still,
    );

    testWidgets('it moves evenly and arrives with the next position', (tester) async {
      await show(tester, _spot(_van));
      await show(tester, _spot(const LatLng(25.1082, 55.1883), second: 2));
      expect(seen.latitude, closeTo(25.1062, .00001));
      await tester.pump(const Duration(seconds: 1));
      expect(seen.latitude, closeTo(25.1072, .0001));
      await tester.pump(const Duration(milliseconds: 1100));
      expect(seen.latitude, closeTo(25.1082, .00001));
    });

    testWidgets('a position that comes early does not make it jump', (tester) async {
      await show(tester, _spot(_van));
      await show(tester, _spot(const LatLng(25.1082, 55.1883), second: 2));
      await tester.pump(const Duration(seconds: 1));
      final before = seen.latitude;
      await show(tester, _spot(const LatLng(25.1102, 55.1883), second: 4));
      expect(seen.latitude, closeTo(before, .0001));
      await tester.pump(const Duration(milliseconds: 2100));
      expect(seen.latitude, closeTo(25.1102, .00001));
    });

    testWidgets('it does not race over the map when it is suddenly far away', (tester) async {
      await show(tester, _spot(_van));
      await show(tester, _spot(const LatLng(25.20, 55.27), second: 2));
      expect(seen.latitude, 25.20);
    });

    testWidgets('nothing moves for somebody who asked for that', (tester) async {
      await show(tester, _spot(_van), still: true);
      await show(tester, _spot(const LatLng(25.1082, 55.1883), second: 2), still: true);
      expect(seen.latitude, 25.1082);
    });
  });
}
