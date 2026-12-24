import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/booking.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/states.dart';

const _id = '01975b20-0000-7000-8000-000000000801';

Json _detail(Json changes, {int events = 4}) {
  final detail = Examples.answer('getBooking')! as Json;
  return {
    'booking': {...detail['booking']! as Json, ...changes},
    'events': (detail['events']! as List).take(events).toList(),
  };
}

Json _booking(Json changes) => _detail(changes)['booking']! as Json;
Json _track(Json changes) => Examples.of('Track', changes);

void main() {
  late FakeApi server;
  late FakeLive live;
  late ProviderContainer app;

  Visit visit() => app.read(bookingProvider(_id)).requireValue;

  setUp(() {
    server = FakeApi();
    live = FakeLive();
    app = states(server: server, live: live);
  });

  Future<void> open() {
    app.listen(bookingProvider(_id), (_, _) {});
    return arrive();
  }

  test('the page loads once, with the history and the place of the van', () async {
    await open();
    expect(visit().booking.code, 'ND-482137');
    expect(visit().events, hasLength(4));
    expect(visit().van?.place.latitude, 25.1062);
    expect(server.sent('getBooking'), hasLength(1));
    expect(live.topics, contains('booking:$_id'));
  });

  test('without a position the page still says everything else', () async {
    server.silence('trackBooking');
    await open();
    expect(visit().van, isNull);
    expect(visit().booking.code, 'ND-482137');
  });

  test('a booking that cannot be loaded is an error; trying again loads it', () async {
    server.silence('getBooking');
    await open();
    expect(app.read(bookingProvider(_id)).error, isA<NoAnswer>());
    server.usual('getBooking');
    app.read(bookingProvider(_id).notifier).again();
    await arrive();
    expect(visit().booking.code, 'ND-482137');
  });

  test('what is told before the first answer is there is not lost', () async {
    final answer = server.hold('getBooking');
    await open();
    live.tell('booking:$_id', 'booking', _booking({'state': 'arrived', 'version': 6}));
    await arrive();
    answer.complete(_detail({}));
    await arrive();
    expect(visit().state, BookingState.arrived);
  });

  test('a change loads the history again; an answer that was older than the change does not undo it', () async {
    await open();
    final answer = server.hold('getBooking');
    live.tell('booking:$_id', 'booking', _booking({'state': 'arrived', 'version': 6}));
    await arrive();
    expect(visit().state, BookingState.arrived);
    answer.complete(_detail({'state': 'en_route', 'version': 5}));
    await arrive();
    expect(visit().state, BookingState.arrived);
    expect(visit().van, isNull, reason: 'who stands at the door does not drive');
  });

  test('the same change twice asks only once', () async {
    await open();
    for (var i = 0; i < 2; i++) {
      live.tell('booking:$_id', 'booking', _booking({'state': 'arrived', 'version': 6}));
    }
    await arrive();
    expect(server.sent('getBooking'), hasLength(2));
  });

  test('positions only go forward', () async {
    await open();
    live.tell(
      'booking:$_id',
      'track',
      _track({
        'at': '2026-12-22T14:05:13Z',
        'position': {'lat': 25.11, 'lng': 55.19, 'heading': 40},
      }),
    );
    expect(visit().van?.place.latitude, 25.11);
    live.tell(
      'booking:$_id',
      'track',
      _track({
        'at': '2026-12-22T14:05:12Z',
        'position': {'lat': 25.10, 'lng': 55.18, 'heading': 40},
      }),
    );
    expect(visit().van?.place.latitude, 25.11, reason: 'an earlier look at the van');
    live.tell('booking:$_id', 'track', _track({'at': '2026-12-22T14:06:00Z', 'version': 4}));
    expect(visit().van?.place.latitude, 25.11, reason: 'a position of an older state');
  });

  test('minutes are counted by the clock of the server', () {
    final track = Track.fromJson(_track({}));
    final heard = DateTime.utc(2026, 12, 22, 14, 35);
    final visit = Visit(booking: Booking.fromJson(_booking({})), track: track, heardAt: heard);
    withClock(Clock.fixed(heard.add(const Duration(seconds: 4))), () {
      expect(visit.now, track.at.add(const Duration(seconds: 4)));
      expect(visit.silence, isNull);
    });
    withClock(Clock.fixed(heard.add(const Duration(seconds: 40))), () {
      expect(visit.silence, const Duration(seconds: 40));
    });
  });

  test('a van in front of the house does not move any more, so its silence is no reason to worry', () {
    final heard = DateTime.utc(2026, 12, 22, 14, 35);
    final booking = Booking.fromJson(_booking({}));
    Visit at(double metres) => Visit(
      booking: booking,
      track: Track.fromJson(
        _track({
          'position': {'lat': booking.place.lat + metres / 111320, 'lng': booking.place.lng, 'heading': 40},
        }),
      ),
      heardAt: heard,
    );
    withClock(Clock.fixed(heard.add(const Duration(minutes: 2))), () {
      expect((at(100).isNear, at(100).silence), (true, null));
      // The minutes go on as well.
      expect(at(100).seenAt, at(100).now);
      expect((at(140).isNear, at(140).silence), (false, const Duration(minutes: 2)));
    });
  });

  test('cancelling sends the fee that was read, and the booking that comes back is shown', () async {
    await open();
    server.answer('cancelBooking', _booking({'state': 'cancelled', 'version': 6}));
    await app.read(bookingProvider(_id).notifier).cancel(reason: EndReason.customerChangedMind, feeFils: 5000);
    expect(server.sent('cancelBooking').single.body, {'reason': 'customer_changed_mind', 'fee_fils': 5000});
    expect(visit().state, BookingState.cancelled);
  });

  test('a cancellation that is refused changes nothing', () async {
    await open();
    server.refuse('cancelBooking', ProblemCode.feeChanged, details: {'fee_fils': 5000});
    await expectLater(
      app.read(bookingProvider(_id).notifier).cancel(reason: EndReason.other, feeFils: 0),
      throwsA(isA<Refused>().having((it) => it.code, 'code', ProblemCode.feeChanged)),
    );
    expect(visit().state, BookingState.enRoute);
  });
}
