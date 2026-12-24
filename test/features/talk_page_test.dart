import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/calls.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/media/photo_source.dart';
import 'package:nida_app/features/media/server_photo.dart';
import 'package:nida_app/features/talk/trip_strip.dart';
import 'package:nida_app/features/talk/understood.dart';
import 'package:nida_app/state/opening.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/fake_media.dart';
import '../support/fake_talk.dart';
import '../support/pump.dart';
import '../support/stories.dart';
import '../support/talk_stories.dart';

const Glance _wide = (arabic: false, dark: false, size: wide, text: 1.0);
final _arabicLetter = RegExp(r'[\u0600-\u06FF]');
final _latinWord = RegExp('[A-Za-z]{2,}');
final _code = RegExp(r'\b[A-Z]{2,4}-\d{2,6}\b');

/// Everything around the page: what the server knows, what it tells, and what was sent to it.
class _World {
  new({bool arabic = false}) : story = TalkStory(arabic: arabic) {
    server = talkServer(story.talk);
  }

  final TalkStory story;
  final live = FakeLive();
  late final FakeApi server;

  FakeTalk get talk => story.talk;

  /// The next time that a conversation is started it is another one.
  void nextOne(String greeting, {String language = 'en'}) => server.on('startConversation', (_) {
    final next = FakeTalk(id: '01975b20-0000-7000-8000-000000000009', language: language, greeting: greeting);
    return (next..behind(server)).detail;
  });

  List<Json> get sent => [for (final call in server.sent('sendMessage')) call.body!];
}

void main() {
  /// Every test plays at the moment of the example.
  void test(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) => withClock(Clock.fixed(storyTime), () => body(tester)));

  Future<ProviderContainer> open(
    WidgetTester tester,
    _World world, {
    Glance? glance,
    List<Override> overrides = const [],
  }) {
    final look = glance ?? (arabic: world.story.arabic, dark: false, size: phone, text: 1.0);
    return tester.open(
      look.arabic ? '/ar/talk' : '/talk',
      role: Role.customer,
      glance: look,
      server: world.server,
      live: world.live,
      overrides: overrides,
    );
  }

  bool says(WidgetTester tester, String text) => tester.readable.any((it) => it.contains(text));

  group('every state fits, in the language of the page', () {
    for (final MapEntry(key: name, value: tell) in talkStories.entries) {
      for (final glance in [
        ...glances,
        (arabic: false, dark: true, size: const Size(1024, 768), text: 1.0),
        (arabic: true, dark: false, size: const Size(900, 700), text: 1.0),
        (arabic: false, dark: false, size: const Size(740, 360), text: 1.0),
      ]) {
        test('$name: ${nameOf(glance)}', (tester) async {
          final world = _World(arabic: glance.arabic);
          tell(world.story);
          await open(tester, world, glance: glance);
          expect(tester.takeException(), isNull);
          final foreign = tester.readable.where(
            (text) => glance.arabic
                ? _latinWord.hasMatch(text.replaceAll(_code, '')) &&
                      text != 'English' &&
                      !text.contains('OpenStreetMap')
                : _arabicLetter.hasMatch(text) && text != 'العربية',
          );
          expect(foreign, isEmpty);
          final isOver = name == 'closed' && glance.size.width < 900;
          expect(find.byType(VoiceButton), isOver ? findsNothing : findsOneWidget);
        });
      }
    }
  });

  test('the greeting and its suggestions; one tap says what is wrong, and the answer comes', (tester) async {
    final world = _World();
    await open(tester, world);
    expect(says(tester, 'Hello Layla, this is Nida.'), isTrue);
    expect(says(tester, 'Bilal is on the way'), isTrue);

    await tester.tap(find.text('My AC is not cooling'));
    await tester.settle();
    expect(world.sent.single, containsPair('text', 'My AC is not cooling'));
    expect(world.sent.single, containsPair('input', 'button'));
    expect(find.text('Water is leaking'), findsNothing);
    expect(tester.widget<VoiceButton>(find.byType(VoiceButton)).phase, VoicePhase.thinking);
    expect(says(tester, 'Bilal is on the way'), isFalse);

    world.live.tell(world.talk.topic, 'writing', {'seq': 3, 'text': 'Sure. Where', 'language': 'en'});
    await tester.settle();
    expect(says(tester, 'Sure. Where'), isTrue);
    expect(tester.widget<VoiceButton>(find.byType(VoiceButton)).phase, VoicePhase.idle);
    world.talk.nida('Sure. Where is it?', live: world.live);
    await tester.settle();
    expect(says(tester, 'Sure. Where is it?'), isTrue);
  });

  test('on a small phone the visit that is on its way stands there as a whole, or not at all', (tester) async {
    for (final (size, text, isThere) in [
      (phone, 1.0, true),
      (smallPhone, 1.0, true),
      (const Size(360, 560), 1.0, true),
      (smallPhone, 1.6, false),
      (phone, 1.6, false),
    ]) {
      for (final arabic in [false, true]) {
        final world = _World(arabic: arabic);
        await open(tester, world, glance: (arabic: arabic, dark: false, size: size, text: text));
        final follow = find.descendant(of: find.byType(TripStrip), matching: find.byType(NButton)).hitTestable();
        final reason = '${size.width.round()} × ${size.height.round()}, text $text, Arabic: $arabic';
        expect(follow, isThere ? findsOneWidget : findsNothing, reason: reason);
        final greeting = tester.getRect(find.byType(NSay));
        final bar = tester.getRect(named(arabic ? 'القائمة' : 'Menu'));
        if (isThere) {
          final strip = tester.getRect(find.byType(TripStrip));
          expect(strip.top, greaterThanOrEqualTo(bar.bottom), reason: reason);
          expect(strip.bottom, lessThan(greeting.top), reason: reason);
        }
        expect(greeting.top, greaterThanOrEqualTo(bar.bottom), reason: reason);
      }
    }
  });

  test('on a phone somebody writes instead, and the choice stays for this conversation', (tester) async {
    final world = _World();
    final app = await open(tester, world);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Type instead'));
    await tester.settle();
    await tester.enterText(find.byType(TextField), 'Water is leaking in the kitchen');
    await tester.pump();
    await tester.tap(named('Send'));
    await tester.settle();
    expect(world.sent.single, containsPair('text', 'Water is leaking in the kitchen'));
    expect(world.sent.single, containsPair('input', 'typed'));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

    app.router.go('/bookings');
    await tester.settle();
    app.router.go('/talk');
    await tester.settle();
    expect(find.byType(TextField), findsOneWidget);

    // While Nida thinks the voice does nothing.
    world.talk.nida('Where is it?', live: world.live);
    await tester.settle();
    await tester.tap(find.byType(VoiceButton));
    await tester.settle();
    expect(find.byType(TextField), findsNothing);
  });

  test('in a wide window Enter sends, and Shift with Enter begins a new line', (tester) async {
    final world = _World();
    await open(tester, world, glance: _wide);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'My car does not start');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.settle();
    expect(world.sent, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settle();
    expect(world.sent.single, containsPair('text', 'My car does not start'));
  });

  test('a tap on what was understood sends nothing and begins the correction', (tester) async {
    final world = _World();
    world.story.asked();
    await open(tester, world);
    expect(find.text('Where?'), findsOneWidget);
    await tester.tap(find.widgetWithText(NChip, 'Tomorrow after 6 pm'));
    await tester.settle();
    final field = tester.widget<TextField>(find.byType(TextField)).controller!;
    expect(field.text, 'Not Tomorrow after 6 pm, but ');
    // Another one instead: the beginning is replaced, what somebody has written is not.
    await tester.tap(find.widgetWithText(NChip, 'AC not cooling'));
    await tester.settle();
    expect(field.text, 'Not AC not cooling, but ');
    await tester.enterText(find.byType(TextField), 'Not AC not cooling, but noisy.');
    await tester.tap(find.widgetWithText(NChip, 'Tomorrow after 6 pm'));
    await tester.settle();
    expect(field.text, 'Not AC not cooling, but noisy. Not Tomorrow after 6 pm, but ');
    expect(world.sent, isEmpty);
  });

  test('after the booking and the address no wish is open, and nobody is asked for one', (tester) async {
    for (final glance in [null, _wide]) {
      final world = _World()..story.booked();
      world.talk
        ..customer('Tower 4, flat 1802')
        ..nida(
          'Thank you, the technician will see that.',
          changes: {
            'understood': understood(missing: ['service', 'place', 'when']),
          },
        );
      await open(tester, world, glance: glance);
      expect(find.byType(UnderstoodPills), findsNothing);
      expect(says(tester, 'What?'), isFalse);
    }
  });

  test('the cursor stands before the hint and not on it', (tester) async {
    for (final (arabic, glance) in [(false, _wide), (true, (arabic: true, dark: false, size: wide, text: 1.0))]) {
      final world = _World(arabic: arabic);
      await open(tester, world, glance: glance);
      final field = tester.getRect(find.byType(EditableText));
      final hint = tester.getRect(find.descendant(of: find.byType(NHint), matching: find.byType(Text)));
      final room = arabic ? field.right - hint.right : hint.left - field.left;
      expect(room, greaterThanOrEqualTo(3));
    }
  });

  test('with a screen reader the next sentence can follow the button that sends', (tester) async {
    final handle = tester.ensureSemantics();
    final world = _World();
    await open(tester, world, glance: _wide);
    final field = find.byType(EditableText);
    bool isReady() => tester.widget<EditableText>(field).focusNode.hasFocus && tester.testTextInput.hasAnyClients;
    await tester.enterText(field, 'My AC is leaking');
    await tester.pump();
    tester.activate('Send');
    await tester.pump();
    await tester.pump();
    expect(isReady(), isTrue);
    await tester.enterText(field, 'In the bedroom');
    expect(tester.widget<EditableText>(field).controller.text, 'In the bedroom');
    handle.dispose();
  });

  test('two quick taps on "Yes, book it" say it once; the ring closes and opens again', (tester) async {
    final world = _World();
    world.story.quoted();
    await open(tester, world);
    // Only the last offer can be accepted.
    expect(find.text('Yes, book it'), findsOneWidget);
    await tester.tap(find.text('Yes, book it'));
    await tester.tap(find.text('Yes, book it'), warnIfMissed: false);
    await tester.settle();
    expect(world.sent, hasLength(1));
    expect(world.sent.single, containsPair('kind', 'confirm'));
    expect(world.sent.single, containsPair('quote_id', 'offer-2'));

    world.talk.nida(
      'Booked. Rashid comes on Thursday between 6 and 8 in the evening.',
      card: FakeTalk.card('booking', world.story.booking()),
      live: world.live,
      changes: {'open_quote_id': null, 'outcome': 'booked'},
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<VoiceButton>(find.byType(VoiceButton)).phase, VoicePhase.done);
    expect(find.text('ND-730452'), findsOneWidget);
    expect(find.widgetWithText(NButton, 'Yes, book it'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<VoiceButton>(find.byType(VoiceButton)).phase, VoicePhase.idle);
  });

  for (final glance in [null, _wide]) {
    test(
      'an emergency stands above everything, calls at once and books nothing: ${glance == null ? 'phone' : 'wide'}',
      (tester) async {
        final world = _World();
        world.story
          ..quoted()
          ..emergency();
        final called = <String>[];
        await open(
          tester,
          world,
          glance: glance,
          overrides: [callProvider.overrideWithValue((number) async => called.add(number))],
        );
        final card = find.byType(DangerCard);
        expect(card, findsOneWidget);
        expect(
          find.descendant(of: card, matching: find.textContaining('Leave the room now', findRichText: true)),
          findsOneWidget,
        );
        expect(find.text('Yes, book it'), findsNothing);
        expect(find.text('Another time'), findsNothing);
        await tester.tap(find.textContaining('Civil Defence 997'));
        expect(called, ['997']);

        // Something else is said: the card is still there.
        world.talk.nida('Is anybody hurt?', live: world.live);
        await tester.settle();
        expect(card, findsOneWidget);
        expect(tester.getBottomLeft(card).dy, lessThan(glance == null ? 700 : 900));
      },
    );
  }

  test('"Everyone is safe" is a tap', (tester) async {
    final world = _World();
    world.story.emergency();
    await open(tester, world);
    await tester.tap(find.text('Everyone is safe'));
    await tester.settle();
    expect(world.sent.single, containsPair('kind', 'safe'));
  });

  test('with a price on the table the end asks first', (tester) async {
    final world = _World();
    world.story.quoted();
    await open(tester, world, glance: _wide);
    await tester.tap(named('End the conversation'));
    await tester.settle();
    expect(says(tester, 'The price for AC not cooling is still held. End the conversation?'), isTrue);
    await tester.tap(find.text('Keep talking'));
    await tester.settle();
    expect(world.server.sent('closeConversation'), isEmpty);

    await tester.tap(named('End the conversation'));
    await tester.settle();
    world.nextOne('Hello again, Layla.');
    await tester.tap(find.widgetWithText(NButton, 'End the conversation'));
    await tester.settle();
    expect(world.server.sent('closeConversation'), hasLength(1));
    expect(says(tester, 'Hello again, Layla.'), isTrue);
    expect(find.text('Coming up'), findsOneWidget);
  });

  test('on a phone the end is in the menu, and so is who answers', (tester) async {
    final world = _World();
    world.story.asked();
    await open(tester, world);
    await tester.tap(named('Menu'));
    await tester.settle();
    expect(find.text('Answers come from rules, without AI'), findsOneWidget);
    await tester.tap(find.text('End the conversation'));
    await tester.settle();
    expect(world.server.sent('closeConversation'), hasLength(1));
  });

  test('the menu tells what is real in the demo, and nothing where there is none', (tester) async {
    for (final demo in [true, false]) {
      final world = _World();
      world.server.answer('getConfig', Examples.answerWith('getConfig', {'demo': demo}));
      await open(tester, world);
      await tester.tap(named('Menu'));
      await tester.settle();
      expect(find.text('About this demo'), demo ? findsOneWidget : findsNothing);
      if (!demo) continue;
      await tester.tap(find.text('About this demo'));
      await tester.settle();
      expect(find.textContaining('nobody will come to your door'), findsOneWidget);
      await tester.tap(named('Close'));
      await tester.settle();
      expect(find.textContaining('nobody will come to your door'), findsNothing);
    }
  });

  test('a conversation that has ended leads to a new one', (tester) async {
    final world = _World();
    world.story.closed();
    await open(tester, world);
    expect(find.text('This conversation has ended'), findsOneWidget);
    expect(find.text('Type instead'), findsNothing);
    world.nextOne('Hello again, Layla.');
    await tester.tap(find.text('New conversation'));
    await tester.settle();
    expect(world.server.sent('startConversation').last.body, containsPair('resume', false));
    expect(says(tester, 'Hello again, Layla.'), isTrue);
  });

  test('without an answer of the server the page says so, and tries again', (tester) async {
    final world = _World();
    world.server.silence('startConversation');
    await open(tester, world);
    expect(find.text('Try again'), findsOneWidget);
    // The rest of the page works.
    expect(says(tester, 'Bilal is on the way'), isTrue);
    world.talk.behind(world.server);
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(says(tester, 'Hello Layla, this is Nida.'), isTrue);
  });

  test('what was not sent stays, goes again with the same number, or is thrown away', (tester) async {
    final world = _World();
    await open(tester, world);
    world.server.silence('sendMessage');
    await tester.tap(find.text('Water is leaking'));
    await tester.settle();
    expect(find.text('Not sent. Try again'), findsOneWidget);
    world.talk.behind(world.server);
    await tester.tap(find.text('Not sent. Try again'));
    await tester.settle();
    expect(find.text('Not sent. Try again'), findsNothing);
    expect(world.sent.map((it) => it['client_id']).toSet(), hasLength(1));
    expect(world.talk.messages, hasLength(2));

    world.server.silence('sendMessage');
    await tester.tap(find.text('Type instead'));
    await tester.settle();
    await tester.enterText(find.byType(TextField), 'In the kitchen');
    await tester.pump();
    await tester.tap(named('Send'));
    await tester.settle();
    await tester.tap(named('Remove'));
    await tester.settle();
    expect(says(tester, 'In the kitchen'), isFalse);
  });

  test('what another page has left is said at once, and once', (tester) async {
    final world = _World();
    final app = await tester.open('/bookings', role: Role.customer, server: world.server, live: world.live);
    app.read(openingProvider.notifier).leave(const Says('Please book ND-410010 again'));
    app.router.go('/talk');
    await tester.settle();
    expect(world.sent.single, containsPair('text', 'Please book ND-410010 again'));
    app.router.go('/bookings');
    await tester.settle();
    app.router.go('/talk');
    await tester.settle();
    expect(world.sent, hasLength(1));
  });

  test('what is tapped before the conversation is there happens as soon as it is', (tester) async {
    for (final (button, result) in [
      (find.text('Type instead'), find.byType(TextField)),
      (named('Photo'), find.text('Send a photo')),
      (named('Place'), find.text('Where should we come?')),
    ]) {
      final world = _World();
      world.server.answer('listPlaces', dubaiPlaces());
      final opened = world.server.hold('startConversation');
      await open(tester, world);
      await tester.tap(button);
      await tester.settle();
      expect(result, findsNothing);
      expect(tester.widget<VoiceButton>(find.byType(VoiceButton)).phase, VoicePhase.thinking);
      opened.complete(world.talk.detail);
      await tester.settle();
      expect(result, findsOneWidget);
    }
  });

  test('what was written before the conversation is there stays until somebody can read it', (tester) async {
    final world = _World();
    final opened = world.server.hold('startConversation');
    await open(tester, world, glance: _wide);
    await tester.enterText(find.byType(TextField), 'My AC is leaking');
    await tester.pump();
    NRound send() => tester.widgetList<NRound>(find.byType(NRound)).singleWhere((it) => it.label == 'Send');
    expect(send().onPressed, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settle();
    expect(find.text('My AC is leaking'), findsOneWidget);
    opened.complete(world.talk.detail);
    await tester.settle();
    expect(send().onPressed, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.settle();
    expect(world.sent.single, containsPair('text', 'My AC is leaking'));
  });

  test('photos go from the album into the conversation', (tester) async {
    final world = _World();
    await open(tester, world, overrides: [photoSourceProvider.overrideWithValue(FakePhotos())]);
    await tester.tap(named('Photo'));
    await tester.settle();
    await tester.tap(find.text('Choose a photo'));
    await tester.settle();
    await tester.tap(find.text('Send the photo'));
    await tester.settle();
    expect(world.server.sent('uploadPhoto'), hasLength(1));
    expect(world.sent.single, containsPair('kind', 'photo'));
    expect(world.sent.single['photo_ids'], hasLength(1));
    expect(find.byType(ServerPhoto), findsOneWidget);
  });

  test('a place is shown on the map, from the button, from a suggestion and from the pill', (tester) async {
    final world = _World();
    world.story.asked();
    world.server.answer('listPlaces', dubaiPlaces());
    await open(tester, world, glance: _wide);
    for (final way in [named('Place'), find.text('Send my place'), find.widgetWithText(NChip, 'Where?')]) {
      await tester.tap(way);
      await tester.settle();
      expect(find.text('Where should we come?'), findsOneWidget);
      await tester.tap(named('Back'));
      await tester.settle();
    }
    expect(world.sent, isEmpty);
    await tester.tap(find.text('Send my place'));
    await tester.settle();
    await tester.enterText(find.byType(EditableText).last, 'barsha');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.settle();
    await tester.tap(find.text('Send this place'));
    await tester.settle();
    expect(world.sent.single, containsPair('kind', 'location'));
    expect(world.sent.single['location'], containsPair('lat', isA<double>()));
    expect(says(tester, 'A place on the map'), isTrue);
  });

  test('the other language is the same conversation, and a new greeting while nobody has said anything', (
    tester,
  ) async {
    final world = _World();
    await open(tester, world);
    await tester.tap(named('Menu'));
    await tester.settle();
    world.nextOne('مرحباً ليلى، معك نداء.', language: 'ar');
    await tester.tap(find.text('العربية'));
    await tester.settle();
    expect(says(tester, 'مرحباً ليلى، معك نداء.'), isTrue);
    expect(world.server.sent('closeConversation').single.path, contains(world.talk.id));
  });

  test('the keyboard goes from what is said to the voice and then to the panel', (tester) async {
    final world = _World();
    await open(tester, world, glance: _wide);
    final order = <String>[];
    for (var i = 0; i < 16; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final at = primaryFocus!.context!;
      final voice = at.findAncestorWidgetOfExactType<VoiceButton>();
      final chip = at.findAncestorWidgetOfExactType<NChip>();
      final button = at.findAncestorWidgetOfExactType<NButton>();
      if (voice != null) order.add('voice');
      if (chip != null) order.add(chip.label);
      if (button != null) order.add(button.label);
    }
    expect(order.take(6), [
      'My AC is not cooling',
      'Water is leaking',
      'I have a flat tyre',
      'I need a tow truck',
      'voice',
      'Follow',
    ]);
  });
}
