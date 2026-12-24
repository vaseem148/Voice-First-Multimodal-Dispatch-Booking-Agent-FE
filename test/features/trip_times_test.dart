import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/features/bookings/trip_times.dart';

void main() {
  final departed = DateTime.utc(2026, 12, 22, 14);
  final eta = departed.add(const Duration(minutes: 20));
  TripTimes at(Duration gone) => TripTimes(now: departed.add(gone), eta: eta, departed: departed);

  test('minutes are rounded up and never less than one while somebody drives', () {
    expect(at(const Duration(minutes: 14)).minutes, 6);
    expect(at(const Duration(minutes: 13, seconds: 59)).minutes, 7);
    expect(at(const Duration(minutes: 19, seconds: 1)).minutes, 1);
    expect(at(const Duration(minutes: 20)).minutes, 1);
    expect(at(const Duration(minutes: 45)).minutes, 1);
  });

  test('the way is done when somebody says so, not when the time is over', () {
    expect(at(const Duration(minutes: 10)).share, .5);
    expect(at(const Duration(minutes: 20)).share, .97);
    expect(at(const Duration(hours: 2)).share, .97);
    expect(at(const Duration(minutes: -1)).share, 0, reason: 'a clock that is a little behind');
  });

  test('before the departure nothing of the way is done; an arrival in the past breaks nothing', () {
    expect(TripTimes(now: departed, eta: eta).share, 0);
    expect(TripTimes(now: eta, eta: departed, departed: departed).share, .97);
  });
}
