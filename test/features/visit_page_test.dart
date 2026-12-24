import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/state/opening.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';
import '../support/stories.dart';

const _id = '01975b20-0000-7000-8000-000000000801';
const _path = '/bookings/$_id';
const Glance wideLook = (arabic: false, dark: false, size: wide, text: 1.0);

void main() {
  late FakeLive live;
  setUp(() => live = FakeLive());

  /// Every test plays at the moment of the example.
  void visit(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) => withClock(Clock.fixed(storyTime), () => body(tester)));

  bool says(WidgetTester tester, String text) => tester.readable.any((it) => it.contains(text));

  for (final MapEntry(key: state, value: detail) in visitStories().entries) {
    for (final glance in glances) {
      visit('$state fits: ${nameOf(glance)}', (tester) async {
        await tester.open(
          glance.arabic ? '/ar$_path' : _path,
          role: Role.customer,
          glance: glance,
          server: visitServer(detail),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(NTicket), findsOneWidget);
      });
    }
  }

  visit('who waits reads minutes, the window and who comes', (tester) async {
    await tester.open(_path, role: Role.customer, server: visitServer(visitStories()['driving']!), live: live);
    expect(says(tester, 'Bilal is on the way'), isTrue);
    expect(says(tester, 'Arrival between 6:10 and 6:13 pm'), isTrue);
    expect(find.text('6'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Bilal is .* away and arrives in 6 minutes')), findsOneWidget);

    live.tell(
      'booking:$_id',
      'track',
      Examples.of('Track', {'at': '2026-12-22T14:05:13Z', 'eta_at': '2026-12-22T14:14:00Z'}),
    );
    await tester.settle();
    expect(find.text('9'), findsOneWidget, reason: 'a later arrival is told at once');
  });

  visit('when the technician arrives the page turns over by itself', (tester) async {
    await tester.open(_path, role: Role.customer, server: visitServer(visitStories()['driving']!), live: live);
    live.tell('booking:$_id', 'booking', visitStories()['here']!['booking']! as Json);
    await tester.settle();
    expect(says(tester, 'Bilal is here.'), isTrue);
    expect(find.text('Cancel'), findsNothing);
  });

  visit('cancelling: the fee is read first, a new fee is asked for once more, two taps send one request', (
    tester,
  ) async {
    final server = visitServer(visitStories()['driving']!);
    await tester.open(_path, role: Role.customer, server: server, live: live, glance: wideLook);
    await tester.tap(find.text('Cancel'));
    await tester.settle();
    expect(says(tester, 'Bilal has already left. Cancelling costs 50 dirhams.'), isTrue);

    server.refuse('cancelBooking', ProblemCode.feeChanged, details: {'fee_fils': 7500});
    await tester.tap(find.text('I found somebody else'));
    await tester.pump();
    await tester.tap(find.text('Cancel the visit'));
    await tester.settle();
    expect(says(tester, 'Cancelling costs 75 dirhams.'), isTrue);
    expect(server.sent('cancelBooking').single.body, {'reason': 'customer_found_other', 'fee_fils': 5000});

    final answer = server.hold('cancelBooking');
    await tester.tap(find.text('Cancel the visit'));
    await tester.pump();
    await tester.tap(find.text('Cancel the visit'), warnIfMissed: false);
    await tester.settle();
    expect(server.sent('cancelBooking'), hasLength(2));
    expect(server.sent('cancelBooking').last.body, {'reason': 'customer_found_other', 'fee_fils': 7500});
    answer.complete(visitStories()['cancelled']!['booking']);
    await tester.settle();
    expect(find.text('Cancel this visit?'), findsNothing);
    expect(says(tester, 'This visit is cancelled.'), isTrue);
  });

  visit('an answer that never arrives leaves the question open, with the reason still chosen', (tester) async {
    final server = visitServer(visitStories()['driving']!)..silence('cancelBooking');
    await tester.open(_path, role: Role.customer, server: server, glance: wideLook);
    await tester.tap(find.text('Cancel'));
    await tester.settle();
    await tester.tap(find.text('Booked twice'));
    await tester.tap(find.text('Cancel the visit'));
    await tester.settle();
    expect(says(tester, 'Nida does not answer.'), isTrue);
    server.answer('cancelBooking', visitStories()['cancelled']!['booking']);
    await tester.tap(find.text('Cancel the visit'));
    await tester.settle();
    expect(server.sent('cancelBooking').last.body, containsPair('reason', 'duplicate'));
    expect(find.text('Cancel this visit?'), findsNothing);
  });

  visit('a note is saved; when that fails the words stay', (tester) async {
    final server = visitServer(visitStories()['driving']!)..silence('updateBooking');
    await tester.open(_path, role: Role.customer, server: server, glance: wideLook);
    await tester.tap(find.text('Add a note'));
    await tester.settle();
    await tester.enterText(find.byType(NField), '  Gate code 4411  ');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.settle();
    expect(find.text('  Gate code 4411  '), findsOneWidget);
    server.usual('updateBooking');
    await tester.tap(find.text('Save'));
    await tester.settle();
    expect(server.sent('updateBooking').last.body, {'address_note': 'Gate code 4411'});
    expect(says(tester, 'Note saved'), isTrue);
  });

  visit('the made-up number is not dialled', (tester) async {
    await tester.open(_path, role: Role.customer, server: visitServer(visitStories()['driving']!), glance: wideLook);
    await tester.tap(named('Call Bilal'));
    await tester.settle();
    expect(says(tester, 'The number of Bilal is made up.'), isTrue);
  });

  visit('book again and change the time go to Nida with the right words', (tester) async {
    for (final (state, button, words) in [
      ('done', 'Book again', 'Please book ND-482137 again'),
      ('planned', 'Change the time', 'Please move my booking ND-482137'),
    ]) {
      final app = await tester.open(
        _path,
        role: Role.customer,
        server: visitServer(visitStories()[state]!),
        glance: wideLook,
      );
      Opening? left;
      app.listen(openingProvider, (_, opening) => left ??= opening);
      await tester.tap(find.text(button));
      await tester.settle();
      expect(app.address, '/talk');
      expect(left, isA<Says>().having((it) => it.words, 'words', words));
    }
  });

  visit('the voice button of this page knows the visit', (tester) async {
    final app = await tester.open(_path, role: Role.customer, server: visitServer(visitStories()['driving']!));
    Opening? left;
    app.listen(openingProvider, (_, opening) => left ??= opening);
    expect(find.byType(VoiceButton), findsOneWidget);
    await tester.tap(find.byType(VoiceButton));
    await tester.settle();
    expect(left, isA<Listens>().having((it) => it.words, 'words', contains('ND-482137')));
  });

  visit('faster: one tap, and what the server refuses is said', (tester) async {
    final server = visitServer(visitStories()['driving']!)..refuse('speedUpDemo', ProblemCode.alreadySpedUp);
    await tester.open(_path, role: Role.customer, server: server, glance: wideLook);
    await tester.tap(find.text('Demo: drive faster'));
    await tester.settle();
    expect(server.sent('speedUpDemo'), hasLength(1));
    expect(says(tester, 'This trip was sped up already.'), isTrue);
  });

  visit('a visit that does not exist says so, one that cannot be loaded can be tried again', (tester) async {
    final server = FakeApi()..refuse('getBooking', ProblemCode.notFound, status: 404);
    await tester.open(_path, role: Role.customer, server: server);
    expect(says(tester, 'This does not exist any more.'), isTrue);
    expect(find.text('Try again'), findsNothing);

    final silent = visitServer(visitStories()['driving']!)..silence('getBooking');
    await tester.open(_path, role: Role.customer, server: silent);
    expect(says(tester, 'Nida does not answer.'), isTrue);
    silent.answer('getBooking', visitStories()['driving']);
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(says(tester, 'Bilal is on the way'), isTrue);
  });

  testWidgets('a van in front of the house is no 0 metres away, and nobody waits for a sign of it', (tester) async {
    var now = storyTime;
    await withClock(Clock(() => now), () async {
      final story = visitStories()['driving']!;
      final place = (story['booking']! as Json)['place']! as Json;
      final server = visitServer(story);
      final track = Examples.answer('trackBooking')! as Json;
      server.answer('trackBooking', {
        ...track,
        'position': {'lat': place['lat'], 'lng': place['lng'], 'heading': 0},
      });
      await tester.open(_path, role: Role.customer, server: server, live: live);
      expect(find.bySemanticsLabel(RegExp('^Bilal arrives in [0-9]+ minutes')), findsOneWidget);
      now = storyTime.add(const Duration(minutes: 2));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(says(tester, 'Last seen'), isFalse);
    });
  });

  testWidgets('a van that is quiet stands still and says since when', (tester) async {
    var now = storyTime;
    await withClock(Clock(() => now), () async {
      await tester.open(_path, role: Role.customer, server: visitServer(visitStories()['driving']!), live: live);
      expect(says(tester, 'Last seen'), isFalse);
      now = storyTime.add(const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(says(tester, 'Last seen 3 minutes ago'), isTrue);
      expect(find.text('6'), findsOneWidget, reason: 'nobody knows whether it has come nearer');
    });
  });
}
