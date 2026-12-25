import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';

import '../support/desk_board.dart';
import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';

const _omar = '01975b20-0000-7000-8000-000000000001';
const _leak = '01975b20-0000-7000-8000-000000000801';
const _bilal = '01975b20-0000-7000-8000-000000000202';
const Glance _wide = (arabic: false, dark: false, size: wide, text: 1);

void main() {
  late FakeApi server;
  late FakeLive live;

  setUp(() {
    server = DeskBoardExample.server();
    live = FakeLive();
  });

  Future<ProviderContainer> open(WidgetTester tester, String address, {Glance glance = _wide}) =>
      tester.open(address, role: Role.dispatcher, glance: glance, server: server, live: live);

  Json taken() => DeskBoardExample.detail(taken: true)['conversation']! as Json;

  /// The server gives the conversation to whoever asks for it.
  void takes() {
    server.on('takeOver', (_) {
      server.on('getConversation', (_) => DeskBoardExample.detail(taken: true));
      return taken();
    });
  }

  group('every part of the board fits', () {
    for (final glance in [
      ...glances,
      (arabic: false, dark: false, size: const Size(1024, 768), text: 1.0),
      (arabic: true, dark: false, size: const Size(920, 640), text: 1.6),
    ]) {
      testWidgets(nameOf(glance), (tester) async {
        for (final address in [
          '/desk',
          '/desk?show=promises',
          '/desk?show=talks',
          '/desk?filter=unassigned',
          '/desk?talk=$_omar',
          '/desk?job=$_leak',
          '/desk?unit=$_bilal',
        ]) {
          await open(tester, glance.arabic ? '/ar$address' : address, glance: glance);
          expect(tester.takeException(), isNull, reason: address);
        }
        server.on('getConversation', (_) => DeskBoardExample.detail(taken: true));
        await open(tester, glance.arabic ? '/ar/desk?talk=$_omar' : '/desk?talk=$_omar', glance: glance);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('taking over, answering with a sentence, and giving it back with a note', (tester) async {
    takes();
    server
      ..on(
        'sendMessage',
        (call) => DeskBoardExample.message(7, 'dispatcher', call.body!['text']! as String, {
          'client_id': call.body!['client_id'],
        }),
      )
      ..on('handBack', (_) => {...DeskBoardExample.conversation(1), 'version': 9});
    final app = await open(tester, '/desk');
    expect(find.text('Omar Farouk, waiting for a person'), findsOneWidget);
    expect(find.textContaining('smoke coming out of my AC'), findsOneWidget);

    await tester.tap(find.text('Take over'));
    await tester.settle();
    expect(app.address, '/desk?talk=$_omar');
    expect(find.textContaining('You are answering'), findsOneWidget);
    expect(find.text('Mariam Saeed joined at', findRichText: true), findsNothing);

    await tester.tap(find.text('Have you called 997?'));
    await tester.pump();
    await tester.tap(named('Send'));
    await tester.settle();
    expect(server.sent('sendMessage').single.body!['text'], 'Have you called 997?');
    expect(server.sent('sendMessage').single.body!['language'], 'en');

    await tester.tap(find.text('Hand back to Nida'));
    await tester.settle();
    await tester.enterText(find.byType(EditableText).last, 'He is outside. Civil Defence is on its way.');
    await tester.tap(find.text('Hand back to Nida').last);
    await tester.settle();
    expect(server.sent('handBack').single.body, {'note': 'He is outside. Civil Defence is on its way.'});
    expect(find.text('Nida is answering'), findsOneWidget);
  });

  testWidgets('a colleague was faster: her name, and taking it from her asks first', (tester) async {
    Json hers() => {
      ...taken(),
      'dispatcher': {
        'id': '01975b20-0000-7000-8000-000000000999',
        'name': {'en': 'Sara Noor', 'ar': 'سارة نور'},
        'phone': null,
      },
    };
    server
      ..refuse(
        'takeOver',
        ProblemCode.takenByOther,
        details: {
          'name': {'en': 'Sara Noor', 'ar': 'سارة نور'},
        },
      )
      ..on('getConversation', (_) => {...DeskBoardExample.detail(taken: true), 'conversation': hers()});
    await open(tester, '/desk');
    await tester.tap(find.text('Take over'));
    await tester.settle();
    expect(find.text('Sara Noor is answering'), findsOneWidget);

    takes();
    await tester.tap(find.text('Take it from Sara Noor'));
    await tester.settle();
    expect(server.sent('takeOver'), hasLength(1), reason: 'the question comes first');
    await tester.tap(find.text('Take it from Sara Noor').last);
    await tester.settle();
    expect(server.sent('takeOver').last.body, {'force': true});
    expect(find.textContaining('You are answering'), findsOneWidget);
  });

  testWidgets('a second tap does nothing, and an answer that never comes is said', (tester) async {
    final answer = server.hold('takeOver');
    await open(tester, '/desk?talk=$_omar');
    await tester.tap(find.text('Take over'));
    await tester.pump();
    await tester.tap(find.text('Take over'), warnIfMissed: false);
    await tester.pump();
    expect(server.sent('takeOver'), hasLength(1));
    answer.completeError(const NoAnswer());
    await tester.settle();
    expect(find.text('Nida does not answer. Check your connection.'), findsOneWidget);
    expect(find.text('Take over'), findsOneWidget);
  });

  testWidgets('everyone is safe only after a question', (tester) async {
    server
      ..on('getConversation', (_) => DeskBoardExample.detail(taken: true))
      ..on(
        'clearEmergency',
        (_) => {
          ...taken(),
          'safety': {'state': 'clear', 'kind': null, 'since': null},
          'version': 8,
        },
      );
    await open(tester, '/desk?talk=$_omar');
    await tester.tap(find.text('Everyone is safe'));
    await tester.settle();
    expect(find.text('Is everyone safe?'), findsOneWidget);
    expect(server.sent('clearEmergency'), isEmpty);
    await tester.tap(find.text('Everyone is safe').last);
    await tester.settle();
    expect(server.sent('clearEmergency'), hasLength(1));
    expect(find.textContaining('reported at'), findsNothing);
  });

  testWidgets('a tool shows what went in and what came out', (tester) async {
    await open(tester, '/desk?talk=$_omar');
    expect(find.text('outside the area'), findsOneWidget);
    await tester.tap(find.text('find_service'));
    await tester.settle();
    expect(find.text('What went in'), findsOneWidget);
    expect(find.textContaining('"code": "ac_not_cooling"'), findsOneWidget);
  });

  group('a job', () {
    Json detail(Json changes) => {
      'booking': Examples.of('Booking', {'id': _leak, ...changes}),
      'events': (Examples.answer('getBooking')! as Json)['events'],
    };

    testWidgets('goes to the best unit, or to the one that was tapped', (tester) async {
      server
        ..on(
          'getBooking',
          (_) => detail({
            'unit': null,
            'state': 'confirmed',
            'can': {'assign': true},
          }),
        )
        ..answer('assignUnit', Examples.of('Booking'));
      final list = ((Examples.answer('listCandidates')! as Json)['items']! as List).cast<Json>();
      final able = [
        for (final it in list)
          if (it['fits'] == true && it['current'] != true) (it['unit']! as Json)['code']! as String,
      ];
      expect(able, isNotEmpty, reason: 'the example has to have somebody who can go');
      await open(tester, '/desk?job=$_leak');
      expect(find.text('Who can go'), findsOneWidget);
      await tester.tap(find.textContaining('Send '));
      await tester.settle();
      expect(server.sent('assignUnit'), hasLength(1));
    });

    testWidgets('that somebody else has changed says so and is read again', (tester) async {
      server
        ..on(
          'getBooking',
          (_) => detail({
            'unit': null,
            'state': 'confirmed',
            'can': {'assign': true},
          }),
        )
        ..refuse('assignUnit', ProblemCode.unitNotFit, details: {'why': 'busy'});
      await open(tester, '/desk?job=$_leak');
      final before = server.sent('getBooking').length;
      await tester.tap(find.textContaining('Send '));
      await tester.settle();
      expect(find.textContaining('This unit cannot do this job'), findsOneWidget);
      expect(server.sent('getBooking').length, before + 1);
    });

    testWidgets('is cancelled with a reason and what it costs', (tester) async {
      server
        ..on(
          'getBooking',
          (_) => detail({
            'can': {'cancel': true, 'cancel_fee_fils': 5000},
          }),
        )
        ..answer('cancelBooking', Examples.of('Booking', {'state': 'cancelled'}));
      await open(tester, '/desk?job=$_leak');
      await tester.scrollUntilVisible(find.text('Cancel'), 80, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Cancel'));
      await tester.settle();
      await tester.tap(find.text('Booked twice'));
      await tester.tap(find.text('Nothing'));
      await tester.pump();
      await tester.tap(find.text('Cancel the visit'));
      await tester.settle();
      expect(server.sent('cancelBooking').single.body, {'reason': 'duplicate', 'fee_fils': 0});
    });

    testWidgets('is taken away from its unit, but not without a reason', (tester) async {
      server
        ..on(
          'getBooking',
          (_) => detail({
            'state': 'en_route',
            'can': {'unassign': true},
          }),
        )
        ..answer('takeStep', Examples.of('Booking', {'state': 'confirmed', 'unit': null}));
      final away = find.text('Take the job away');
      await open(tester, '/desk?job=$_leak');
      await tester.scrollUntilVisible(away, 80, scrollable: find.byType(Scrollable).last);
      await tester.tap(away);
      await tester.settle();
      await tester.tap(away.last);
      await tester.settle();
      expect(server.sent('takeStep'), isEmpty);
      await tester.tap(find.text('Problem with the van'));
      await tester.pump();
      await tester.tap(away.last);
      await tester.settle();
      expect(server.sent('takeStep').single.body, {
        'step': 'release',
        'occurred_at': isA<String>(),
        'note': 'Problem with the van',
      });
    });
  });

  testWidgets('a unit goes off duty with a reason, and what became of its jobs is said', (tester) async {
    server.on(
      'setDuty',
      (_) => {
        'unit': {...DeskBoardExample.unit(202), 'duty': 'off', 'activity': 'off', 'version': 8},
        'moved': 2,
        'without_unit': [DeskBoardExample.job(5)],
      },
    );
    final app = await open(tester, '/desk?unit=$_bilal');
    expect(find.text('Bilal Hassan'), findsWidgets);
    await tester.tap(find.text('Take off duty'));
    await tester.settle();
    await tester.tap(find.text('Take off duty').last);
    await tester.pump();
    expect(find.text('Fill this in'), findsOneWidget);
    expect(server.sent('setDuty'), isEmpty);
    await tester.tap(find.text('Break'));
    await tester.tap(find.text('Take off duty').last);
    await tester.settle();
    expect(server.sent('setDuty').single.body!['reason'], 'Break');
    expect(find.text('2 jobs went to colleagues'), findsOneWidget);
    expect(find.text('Back on duty'), findsOneWidget);
    await tester.tap(find.text('ND-482105'));
    await tester.settle();
    expect(app.address, '/desk?job=01975b20-0000-7000-8000-000000000805');
  });

  testWidgets('a filter stands in the address, and the way back closes a panel', (tester) async {
    final app = await open(tester, '/desk');
    await tester.tap(find.text('Without unit'));
    await tester.settle();
    expect(app.address, '/desk?filter=unassigned');
    expect(find.text('Flat tyre'), findsNothing);
    await tester.tap(find.text('Leaking pipe or tap'));
    await tester.settle();
    expect(app.address, '/desk?filter=unassigned&job=$_leak');
    await tester.tap(named('Close'));
    await tester.settle();
    expect(app.address, '/desk?filter=unassigned');
  });

  testWidgets('on a phone the three sides of the board are tabs, with what asks for somebody', (tester) async {
    final app = await open(tester, '/desk', glance: glances.first);
    expect(find.text('Leaking pipe or tap'), findsNothing);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Talks, 2'), findsOneWidget);
    tester.activate('Promises, 1');
    await tester.settle();
    expect(app.address, '/desk?show=promises');
    expect(find.text('Leaking pipe or tap'), findsOneWidget);
    await tester.tap(find.text('Leaking pipe or tap'));
    await tester.settle();
    expect(app.address, '/desk?show=promises&job=$_leak');
    expect(find.text('What happened'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('somebody in danger stands above every other page of the desk', (tester) async {
    final app = await open(tester, '/desk/plan');
    expect(find.text('Smoke or fire: Omar Farouk, waiting for a person'), findsOneWidget);
    await tester.tap(find.text('Open the conversation'));
    await tester.settle();
    expect(app.address, '/desk?talk=$_omar');
  });

  testWidgets('a new emergency comes to the top of the board by itself', (tester) async {
    server = DeskBoardExample.server(danger: false);
    await open(tester, '/desk');
    expect(find.text('Take over'), findsNothing);
    live.tell('board', 'conversation', DeskBoardExample.conversation(1));
    await tester.settle();
    expect(find.text('Take over'), findsOneWidget);
  });

  group('the rows are calm', () {
    /// Somebody begins to talk to Nida.
    Future<void> begins(WidgetTester tester, String name, int number) async {
      live.tell(
        'board',
        'conversation',
        DeskBoardExample.conversation(2, {
          'id': '01975b20-0000-7000-8000-0000000000$number',
          'customer': {
            'id': '01975b20-0000-7000-8000-0000000009$number',
            'name': {'en': name, 'ar': 'سامي عزيز'},
            'phone': '+971500000170',
          },
        }),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
    }

    testWidgets('who is new stands there at once, and then they rest for five seconds', (tester) async {
      await open(tester, '/desk');
      await begins(tester, 'Sami Aziz', 71);
      expect(find.text('Sami Aziz'), findsOne);
      await begins(tester, 'Huda Salem', 72);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Huda Salem'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump();
      expect(find.text('Huda Salem'), findsOne);
    });

    testWidgets('nothing moves below a hand at work, and a mouse that was left there holds nothing', (tester) async {
      await open(tester, '/desk');
      final row = tester.getCenter(find.text('Layla Mansour'));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: row);
      await begins(tester, 'Sami Aziz', 71);
      for (var i = 0; i < 6; i++) {
        await mouse.moveTo(row + Offset(i.isEven ? 4 : 0, 0));
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('Sami Aziz'), findsNothing, reason: 'the hand is still at work');
      }
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Sami Aziz'), findsOne);
      await mouse.removePointer();
    });
  });

  testWidgets('the keyboard goes through one panel after the other, and a screen reader follows it', (tester) async {
    server = DeskBoardExample.server(danger: false);
    await open(tester, '/desk');
    final way = <String>[];
    for (var i = 0; i < 40; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final there = find.semantics
          .byPredicate((node) => node.getSemanticsData().flagsCollection.isFocused == Tristate.isTrue)
          .evaluate();
      expect(there, hasLength(1), reason: 'after ${way.lastOrNull}');
      way.add(there.single.getSemanticsData().label);
    }
    int at(Pattern start) => way.indexWhere((label) => label.startsWith(start));
    // The page first, so that nobody has to go through the navigation to reach their work.
    final order = [
      RegExp(r'\d+\nopen jobs'),
      'Layla Mansour',
      'All',
      'Late, ',
      'Free',
      'Map with',
      'Board',
    ].map(at).toList();
    expect(order.first, 0);
    expect(order, orderedEquals([...order]..sort()));
    expect(order, isNot(contains(-1)));
  });

  testWidgets('with the keyboard into a panel, back with escape, and on where it was', (tester) async {
    server = DeskBoardExample.server(danger: false);
    final app = await open(tester, '/desk');
    String there() => find.semantics
        .byPredicate((node) => node.getSemanticsData().flagsCollection.isFocused == Tristate.isTrue)
        .evaluate()
        .map((node) => node.getSemanticsData().label)
        .join(' and ');
    Future<void> key(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.settle();
    }

    while (!there().startsWith('Late, ')) {
      await key(LogicalKeyboardKey.tab);
    }
    final row = there();
    await key(LogicalKeyboardKey.enter);
    expect(app.address, startsWith('/desk?job='));
    expect(there(), 'Close');
    await key(LogicalKeyboardKey.escape);
    expect(app.address, '/desk');
    expect(there(), row);

    // With the mouse nothing gets a ring, and escape closes all the same.
    await tester.tap(find.text('Leaking pipe or tap').first);
    await tester.settle();
    expect(app.address, startsWith('/desk?job='));
    await key(LogicalKeyboardKey.escape);
    expect(app.address, '/desk');
  });

  testWidgets('empty, and not to be loaded', (tester) async {
    server = DeskBoardExample.server(empty: true);
    await open(tester, '/desk');
    expect(find.text('No open jobs'), findsOneWidget);
    expect(find.text('Nobody is talking to Nida'), findsOneWidget);

    server = FakeApi()..silence('getBoard');
    await open(tester, '/desk');
    expect(find.text('Nida does not answer. Check your connection.'), findsOneWidget);
    server.on('getBoard', (_) => DeskBoardExample.board());
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(find.text('Leaking pipe or tap'), findsOneWidget);
  });

  testWidgets('ten seconds without the live connection make the units pale', (tester) async {
    await open(tester, '/desk');
    live.become(LiveStatus.lost);
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    live.become(LiveStatus.open);
    await tester.settle();
  });
}
