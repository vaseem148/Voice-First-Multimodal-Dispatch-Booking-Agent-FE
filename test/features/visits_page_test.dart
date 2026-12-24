import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart' show Offset, Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/calendar_file.dart';
import 'package:nida_app/state/opening.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';
import '../support/stories.dart';

void main() {
  void visits(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) => withClock(Clock.fixed(storyTime), () => body(tester)));
  bool says(WidgetTester tester, String text) => tester.readable.any((it) => it.contains(text));

  testWidgets('a price never breaks between AED and its number', (tester) async {
    await tester.open('/bookings', role: Role.customer);
    final rows = tester.readable.where((it) => it.contains('AED') && it.contains(' · ')).toList();
    expect(rows, isNotEmpty);
    for (final row in rows) {
      expect(row, contains(RegExp('AED\u00a0[0-9]')));
    }
  });

  for (final glance in glances) {
    visits('all kinds of visits fit: ${nameOf(glance)}', (tester) async {
      await tester.open(
        glance.arabic ? '/ar/bookings' : '/bookings',
        role: Role.customer,
        glance: glance,
        server: visitsServer(),
      );
      expect(tester.takeException(), isNull);
    });
  }

  visits('the trip of now stands on top and opens its page', (tester) async {
    final app = await tester.open('/bookings', role: Role.customer, server: visitsServer());
    expect(says(tester, 'Bilal is on the way'), isTrue);
    await tester.tap(find.text('Follow'));
    await tester.settle();
    expect(app.address, '/bookings/01975b20-0000-7000-8000-000000000801');
    await tester.tap(named('Back'));
    await tester.settle();
    expect(app.address, '/bookings');
  });

  visits('a new customer reads what will be here and gets to Nida with one tap', (tester) async {
    final app = await tester.open(
      '/bookings',
      role: Role.customer,
      server: FakeApi()..answer('listBookings', {'items': <Json>[], 'total': 0, 'page': 1, 'limit': 20}),
    );
    expect(says(tester, 'Your visits will be here'), isTrue);
    await tester.tap(find.text('Talk to Nida'));
    await tester.settle();
    expect(app.address, '/talk');
  });

  visits('finished visits come twenty at a time; what does not come can be asked for again', (tester) async {
    final server = visitsServer(over: 23);
    await tester.open('/bookings', role: Role.customer, server: server);
    final more = find.text('Show more', skipOffstage: false);
    await tester.dragUntilVisible(more, find.byType(Scrollable).first, const Offset(0, -400));
    await tester.ensureVisible(more);
    await tester.pump();
    expect(find.text('Book again', skipOffstage: false), findsNWidgets(20));
    server.silence('listBookings');
    await tester.tap(find.text('Show more'));
    await tester.settle();
    expect(says(tester, 'Nida does not answer.'), isTrue);

    server.on('listBookings', (call) => visitsAnswer(call, over: 23));
    await tester.tap(find.text('Show more'));
    await tester.settle();
    expect(find.text('Show more'), findsNothing);
    expect(find.text('Book again', skipOffstage: false), findsNWidgets(23));
  });

  visits('book again hands the number to Nida', (tester) async {
    final app = await tester.open('/bookings', role: Role.customer, server: visitsServer(over: 1));
    Opening? left;
    app.listen(openingProvider, (_, opening) => left ??= opening);
    await tester.ensureVisible(find.text('Book again', skipOffstage: false));
    await tester.pump();
    await tester.tap(find.text('Book again'));
    await tester.settle();
    expect(app.address, '/talk');
    expect(left, isA<Says>().having((it) => it.words, 'words', 'Please book ND-410010 again'));
  });

  visits('the point on the calendar is there while somebody is on the way', (tester) async {
    final live = FakeLive();
    await tester.open('/services', role: Role.customer, server: visitsServer(over: 0), live: live);
    NRound calendar() =>
        tester.widget<NRound>(find.byWidgetPredicate((widget) => widget is NRound && widget.label == 'Bookings'));
    expect(calendar().dot, isTrue);
    live.tell(live.topics.single, 'booking', Examples.of('BookingBrief', {'state': 'done', 'version': 9}));
    await tester.settle();
    expect(calendar().dot, isFalse);
  });

  test('the file for the calendar: instants in UTC, signs escaped, no line longer than 75 bytes', () {
    final booking = Booking.fromJson(visitStories()['planned']!['booking']! as Json);
    final file = calendarFile(
      booking: booking,
      title: 'المكيف لا يبرّد، نداء',
      place: 'Villa 12; street 4, Al Barsha\nblue door, second floor, then left to the end of the corridor',
      text: booking.code,
      now: storyTime,
    );
    final lines = file.split('\r\n');
    expect(lines, containsAll(['DTSTART:20261224T140000Z', 'DTEND:20261224T160000Z', 'DTSTAMP:20261222T140511Z']));
    expect(lines.where((line) => line.codeUnits.length > 75), isEmpty);
    expect(file.replaceAll('\r\n ', ''), contains(r'LOCATION:Villa 12\; street 4\, Al Barsha\nblue door\, second'));
    expect(file.endsWith('END:VCALENDAR\r\n'), isTrue);
  });
}
