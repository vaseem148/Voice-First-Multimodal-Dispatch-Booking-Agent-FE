import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../../tool/api/generate.dart' as generator;
import '../support/examples.dart';
import '../support/round_trip.g.dart';

void main() {
  test('the types on disk are those of the contract', () {
    final written = generator.generate(File(generator.contractFile).readAsStringSync());
    for (final MapEntry(key: path, value: text) in written.entries) {
      expect(File(path).readAsStringSync() == text, isTrue, reason: '$path is old: dart run tool/api/generate.dart');
    }
  });

  group('every example of the contract can be read and is the same when it is written:', () {
    for (final MapEntry(key: schema, value: there) in roundTrip.entries) {
      test(schema, () => expect(_comparable(there(Examples.of(schema))), _comparable(Examples.of(schema))));
    }
  });

  test('a word that the app does not know does not break it', () {
    final booking = Booking.fromJson(Examples.of('Booking', {'state': 'on_the_moon', 'colour': 'blue'}));
    expect(booking.state, BookingState.other);
  });

  test('a day is a day, wherever the device is', () {
    final config = Config.fromJson({...Examples.answer('getConfig')! as Json, 'today': '2027-03-01'});
    expect(config.today, DateTime.utc(2027, 3));
  });

  test('what is optional is left out, and what may be null is sent as null', () {
    expect(const UpdateMeRequest(name: 'Layla').toJson(), {'name': 'Layla'});
    expect(const SetDutyRequest(offUntil: null).toJson(), {'off_until': null});
  });

  test('two copies with the same content are equal', () {
    expect(Booking.fromJson(Examples.of('Booking')), Booking.fromJson(Examples.of('Booking')));
    expect(
      Booking.fromJson(Examples.of('Booking')),
      isNot(
        Booking.fromJson(
          Examples.of('Booking', {
            'can': {'cancel_fee_fils': 1},
          }),
        ),
      ),
    );
  });
}

/// Instants are written with three or six digits behind the second: that is the same moment.
Object? _comparable(Object? json) => switch (json) {
  final Map<String, Object?> map => {for (final MapEntry(:key, :value) in map.entries) key: _comparable(value)},
  final List<Object?> list => [for (final value in list) _comparable(value)],
  final String text when RegExp(r'^\d{4}-\d\d-\d\dT.*Z$').hasMatch(text) => DateTime.parse(text),
  final num number => number.toDouble(),
  _ => json,
};
