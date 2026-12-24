import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/talk/home_panel.dart';
import 'package:nida_app/features/talk/stage.dart';
import 'package:nida_app/features/talk/understood.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/state/opening.dart';

import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/fake_speech.dart';
import '../support/fake_talk.dart';
import '../support/pump.dart';
import '../support/stories.dart';
import '../support/talk_stories.dart';
import '../support/voice_stories.dart';

const Glance _phone = (arabic: false, dark: false, size: phone, text: 1.0);
const Glance _wide = (arabic: false, dark: false, size: wide, text: 1.0);

/// Somebody who speaks to the page.
class _World {
  new(this.tester, {bool arabic = false, FakeEar? ear, FakeMouth? mouth})
    : story = TalkStory(arabic: arabic),
      ear = ear ?? FakeEar(),
      mouth = mouth ?? FakeMouth() {
    server = talkServer(story.talk);
  }

  final WidgetTester tester;
  final TalkStory story;
  final FakeEar ear;
  final FakeMouth mouth;
  final live = FakeLive();
  late final FakeApi server;

  FakeTalk get talk => story.talk;
  Iterable<(Object?, Object?)> get sent => [
    for (final call in server.sent('sendMessage')) (call.body!['text'], call.body!['input']),
  ];

  VoiceButton get button => tester.widget(find.byType(VoiceButton));
  bool says(String text) => tester.readable.any((it) => it.contains(text));

  /// The large sentence that has a caret, or that is being spoken.
  Iterable<NSay> get sentences => tester.widgetList<NSay>(find.byType(NSay));

  Future<ProviderContainer> open({Glance glance = _phone}) => tester.open(
    glance.arabic ? '/ar/talk' : '/talk',
    role: Role.customer,
    glance: glance,
    server: server,
    live: live,
    ear: ear,
    mouth: mouth,
  );

  Future<void> tap() async {
    await tester.tap(find.byType(VoiceButton));
    await tester.pump();
    await tester.pump();
  }

  Future<void> hear(String words) async {
    ear.hear(words);
    await tester.pump();
    await tester.pump();
  }

  Future<void> wait(Duration time) async {
    await tester.pump(time);
    await tester.pump();
  }

  Future<void> nida(String text) async {
    talk.nida(text, live: live);
    await tester.pump();
    await tester.pump();
  }
}

void main() {
  void test(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) => withClock(Clock.fixed(storyTime), () => body(tester)));

  for (final glance in [_phone, _wide]) {
    test('somebody speaks and is answered aloud: ${nameOf(glance)}', (tester) async {
      final world = _World(tester);
      await world.open(glance: glance);
      expect(world.button.phase, VoicePhase.idle);
      await world.tap();
      expect(world.button.phase, VoicePhase.listening);
      expect(world.button.label, 'Listening. Tap to send');
      expect(world.says('My AC is not cooling'), isFalse, reason: 'the suggestions give way');

      await world.hear('my AC is');
      expect(world.sentences.where((it) => it.caret).single.text, 'my AC is');
      await world.hear('my AC is leaking');
      await world.tap();
      await world.wait(const Duration(milliseconds: 600));
      expect(world.sent, [('My AC is leaking', 'voice')]);
      expect(world.button.phase, VoicePhase.thinking);

      await world.nida('Where is it? In which room?');
      expect(world.button.phase, VoicePhase.speaking);
      expect(world.button.label, 'Tap to interrupt');
      expect(world.says('Tap to interrupt'), isTrue);
      expect(world.mouth.said, ['Where is it?']);
      world.mouth.tell(5);
      await tester.pump();
      await tester.pump();
      expect(world.sentences.where((it) => it.text.startsWith('Where')).single.spoken, 5);

      // A tap makes her quiet and opens the microphone at once.
      await world.tap();
      expect(world.mouth.now, isNull);
      expect(world.button.phase, VoicePhase.listening);
      expect(world.ear.languages, [Language.en, Language.en]);
      await world.hear('in the bedroom');
      await world.wait(const Duration(milliseconds: 2200));
      expect(world.sent.last, ('In the bedroom', 'voice'));
    });
  }

  test('a swipe down throws away what was said, and the page is as before', (tester) async {
    final world = _World(tester);
    await world.open();
    await world.tap();
    await world.hear('my neighbour is');
    await tester.fling(find.byType(PhoneStage), const Offset(0, 220), 900);
    await tester.settle();
    expect(world.sent, isEmpty);
    expect(world.ear.isOpen, isFalse);
    expect(world.button.phase, VoicePhase.idle);
    expect(world.says('My AC is not cooling'), isTrue);
  });

  test('the space bar speaks, Escape throws away, and in a field a space is a space', (tester) async {
    final world = _World(tester);
    await world.open(glance: _wide);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    expect(world.button.phase, VoicePhase.listening);
    await world.hear('my neighbour is');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settle();
    expect(world.button.phase, VoicePhase.idle);
    expect(world.sent, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    await world.hear('my AC is leaking');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await world.wait(const Duration(milliseconds: 600));
    expect(world.sent, [('My AC is leaking', 'voice')]);

    await world.nida('Where is it?');
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final opened = world.ear.languages.length;
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(world.ear.languages, hasLength(opened));
  });

  test('a sheet above the page keeps the space bar for itself', (tester) async {
    final world = _World(tester);
    await world.open(glance: _wide);
    await tester.tap(named('Place'));
    await tester.settle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(world.ear.languages, isEmpty);
  });

  test('whoever goes to the field while speaking corrects what was understood', (tester) async {
    final world = _World(tester);
    await world.open(glance: _wide);
    await world.tap();
    await world.hear('my easy is leaking');
    await tester.tap(find.byType(TextField));
    await tester.settle();
    expect(world.ear.isOpen, isFalse);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'my easy is leaking');
    expect(world.sent, isEmpty);
  });

  test('the last ten seconds of a minute are counted', (tester) async {
    final world = _World(tester);
    await world.open();
    await world.tap();
    for (var i = 0; i < 25; i++) {
      await world.hear('and then $i');
      await tester.pump(const Duration(seconds: 2));
    }
    await tester.pump();
    expect(world.says('10 seconds left'), isTrue);
    await world.hear('and that is all');
    await world.wait(const Duration(seconds: 1));
    expect(world.says('9 seconds left'), isTrue);
  });

  test('when it was quiet the page says so, and another tap listens again', (tester) async {
    for (final glance in [_phone, _wide]) {
      final world = _World(tester);
      await world.open(glance: glance);
      await world.tap();
      await world.wait(const Duration(seconds: 8));
      expect(world.says('I did not hear anything. Tap and try again.'), isTrue);
      expect(world.sent, isEmpty);
      await world.tap();
      expect(world.button.phase, VoicePhase.listening);
      expect(world.says('I did not hear anything'), isFalse);
    }
  });

  for (final glance in [_phone, _wide]) {
    test('without permission the field opens and says why, and a tap asks again: ${nameOf(glance)}', (tester) async {
      final world = _World(tester, ear: FakeEar(asks: true));
      await world.open(glance: glance);
      await world.tap();
      expect(world.button.phase, VoicePhase.idle, reason: 'nobody listens before the device allows it');
      world.ear.end(Deaf.refused);
      await tester.settle();
      expect(world.says('Nida may not use the microphone.'), isTrue);
      expect(world.button.phase, VoicePhase.off);
      expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);

      await tester.enterText(find.byType(TextField), 'My AC is leaking');
      await tester.pump();
      await tester.tap(named('Send'));
      await tester.settle();
      expect(world.sent, [('My AC is leaking', 'typed')]);
      await world.nida('Where is it?');
      expect(world.mouth.said, isEmpty, reason: 'who writes is answered in writing');
      expect(world.says('Nida may not use the microphone.'), glance == _wide, reason: 'on a phone it is said once');

      await world.tap();
      world.ear.allow();
      await tester.settle();
      expect(world.button.phase, VoicePhase.listening);
    });
  }

  test('in a browser that cannot listen a phone has the field from the beginning, and no dead button', (tester) async {
    final world = _World(tester, ear: FakeEar(isDeaf: Deaf.browser));
    await world.open();
    expect(find.byType(VoiceButton), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(world.says('This browser cannot listen.'), isTrue);
  });

  test('in a browser that cannot listen the crossed microphone leads to the field', (tester) async {
    final world = _World(tester, ear: FakeEar(isDeaf: Deaf.browser));
    await world.open(glance: _wide);
    expect(world.button.phase, VoicePhase.off);
    expect(world.button.label, 'Type instead');
    expect(world.says('This browser cannot listen.'), isTrue);
    await world.tap();
    await tester.settle();
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
  });

  for (final glance in [_phone, _wide]) {
    test('without recognition it is recorded, and the words are read before they are sent: ${nameOf(glance)}', (
      tester,
    ) async {
      final world = _World(tester, ear: FakeEar(records: true));
      await world.open(glance: glance);
      TextField field() => tester.widget(find.byType(TextField));
      await world.tap();
      expect(world.button.phase, VoicePhase.listening);
      expect(world.button.label, 'Speak, and tap when you have finished');
      expect(world.says('Speak, and tap when you have finished'), isTrue);
      expect(world.sentences.where((it) => it.caret), isEmpty, reason: 'no words come here');
      await world.wait(const Duration(seconds: 20));
      expect(world.button.phase, VoicePhase.listening);

      await world.tap();
      expect(world.button.phase, VoicePhase.thinking);
      await world.tap();
      await world.hear('my easy is leaking');
      world.ear.end();
      await tester.settle();
      expect(world.sent, isEmpty);
      expect(field().controller!.text, 'My easy is leaking');
      expect(field().focusNode!.hasFocus, isTrue);

      await tester.enterText(find.byType(TextField), 'My AC is leaking');
      await tester.pump();
      await tester.tap(named('Send'));
      await tester.settle();
      expect(world.sent, [('My AC is leaking', 'voice_note')]);
      bool isSpoken(String text) =>
          tester.widgetList<NBubble>(find.byType(NBubble)).singleWhere((it) => it.text == text).spoken;
      expect(isSpoken('My AC is leaking'), isTrue);
      await world.nida('Where is it?');
      expect(world.mouth.said, ['Where is it?'], reason: 'who speaks is answered aloud');

      // The next sentence is written and not spoken.
      await tester.enterText(find.byType(TextField), 'In the bedroom');
      await tester.pump();
      await tester.tap(named('Send'));
      await tester.settle();
      expect(world.sent.last, ('In the bedroom', 'typed'));
      expect(isSpoken('In the bedroom'), isFalse);
    });
  }

  test('a recording that nobody can read leaves the field with the reason', (tester) async {
    final world = _World(tester, ear: FakeEar(records: true));
    await world.open();
    await world.tap();
    await world.tap();
    world.ear.end(Deaf.writing);
    await tester.settle();
    expect(world.says('Your voice message could not be read. Type it, or speak again.'), isTrue);
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    await world.tap();
    expect(world.button.phase, VoicePhase.listening);
  });

  test('in a wide window the visits stay where they are while something is recorded', (tester) async {
    final world = _World(tester, ear: FakeEar(records: true));
    await world.open(glance: _wide);
    expect(find.byType(HomePanel), findsOneWidget);
    await world.tap();
    expect(world.button.phase, VoicePhase.listening);
    expect(find.byType(HomePanel), findsOneWidget);
  });

  test('Escape throws a recording away, also while it is written down', (tester) async {
    final world = _World(tester, ear: FakeEar(records: true));
    await world.open(glance: _wide);
    for (final taps in [1, 2]) {
      for (var i = 0; i < taps; i++) {
        await world.tap();
      }
      expect(world.ear.isOpen, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settle();
      expect(world.ear.isOpen, isFalse);
      expect(world.button.phase, VoicePhase.idle);
    }
  });

  test('a recorded sentence stays in the field when a pill begins another one behind it', (tester) async {
    final world = _World(tester, ear: FakeEar(records: true));
    world.story.asked();
    await world.open(glance: _wide);
    await world.tap();
    await world.tap();
    await world.hear('in JVC');
    world.ear.end();
    await tester.settle();
    final pill = find.descendant(of: find.byType(UnderstoodPills), matching: find.byType(NChip));
    await tester.tap(pill.first);
    await tester.settle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, startsWith('In JVC '));
  });

  test('a button on another page opens the microphone, and says in front what it is about', (tester) async {
    final world = _World(tester);
    final app = await world.open();
    app.router.go('/bookings');
    await tester.settle();
    app.read(openingProvider.notifier).leave(const Listens('I have a question about ND-730452'));
    app.router.go('/talk');
    await tester.settle();
    expect(world.button.phase, VoicePhase.listening);
    expect(find.widgetWithText(NChip, 'I have a question about ND-730452'), findsOneWidget);
    await world.hear('can he call me');
    await world.wait(const Duration(milliseconds: 2200));
    expect(world.sent, [('I have a question about ND-730452: can he call me', 'voice')]);
  });

  test('where nobody can be heard that button begins the sentence in the field', (tester) async {
    for (final asks in [true, false]) {
      final world = _World(tester, ear: asks ? FakeEar(asks: true) : FakeEar(isDeaf: Deaf.browser));
      final app = await world.open();
      app.router.go('/bookings');
      await tester.settle();
      app.read(openingProvider.notifier).leave(const Listens('I have a question about ND-730452'));
      app.router.go('/talk');
      await tester.settle();
      if (asks) world.ear.end(Deaf.refused);
      await tester.settle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'I have a question about ND-730452: ');
      expect(world.sent, isEmpty);
    }
  });

  test('a tap that comes before the conversation is there counts as soon as it is', (tester) async {
    final world = _World(tester);
    final opened = world.server.hold('startConversation');
    await world.open();
    expect(world.button.phase, VoicePhase.idle);
    await world.tap();
    expect(world.button.phase, VoicePhase.thinking);
    await world.tap();
    expect(world.ear.languages, isEmpty);
    opened.complete(world.talk.detail);
    await tester.settle();
    expect(world.button.phase, VoicePhase.listening);
    expect(world.ear.languages, [Language.en]);
  });

  test('it is forgotten when there will be none, and after that it is another try', (tester) async {
    final world = _World(tester);
    final opened = world.server.hold('startConversation');
    await world.open();
    await world.tap();
    opened.completeError(const NoAnswer());
    await tester.settle();
    expect(world.button.phase, VoicePhase.idle);
    expect(world.ear.languages, isEmpty);
    world.server.answer('startConversation', world.talk.detail);
    await world.tap();
    await tester.settle();
    expect(world.button.phase, VoicePhase.listening);
  });

  test('"Photo" sends first what was just said', (tester) async {
    final world = _World(tester);
    await world.open();
    await world.tap();
    await world.hear('look at this');
    await tester.tap(named('Photo'));
    await world.wait(const Duration(milliseconds: 600));
    expect(world.sent, [('Look at this', 'voice')]);
  });

  test('everything is quiet as soon as the page is left or lies behind another window', (tester) async {
    final world = _World(tester);
    final app = await world.open();
    await world.tap();
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(world.ear.isOpen, isFalse);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.settle();

    await world.tap();
    await world.hear('my AC is leaking');
    await world.wait(const Duration(milliseconds: 2200));
    await world.nida('Where is it?');
    expect(world.mouth.now, isNotNull);
    app.router.go('/bookings');
    await tester.settle();
    expect(world.mouth.now, isNull);
  });

  test('the rings follow the voice where the device tells how loud it is', (tester) async {
    final world = _World(tester);
    await world.open();
    await world.tap();
    expect(world.button.level, isNull);
    world.ear.measure(.7);
    await tester.pump();
    await tester.pump();
    expect(world.button.level?.value, .7);
  });

  group('every state of the voice fits, in the language of the page', () {
    for (final MapEntry(key: name, value: tell) in voiceStories.entries) {
      for (final glance in [
        ...glances,
        (arabic: false, dark: true, size: const Size(1024, 768), text: 1.0),
        (arabic: true, dark: false, size: const Size(900, 700), text: 1.0),
        (arabic: false, dark: false, size: const Size(740, 360), text: 1.0),
      ]) {
        test('$name: ${nameOf(glance)}', (tester) async {
          final story = VoiceStory(tester, glance);
          await tell(story);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
