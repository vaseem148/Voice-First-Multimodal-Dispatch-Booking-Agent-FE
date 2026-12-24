import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/speech/ear.dart';

import 'fake_live.dart';
import 'fake_speech.dart';
import 'fake_talk.dart';
import 'pump.dart';
import 'talk_stories.dart';

/// The page of the conversation while somebody is heard, or cannot be.
class VoiceStory {
  new(this.tester, this.glance, {this.still = true}) : story = TalkStory(arabic: glance.arabic);

  final WidgetTester tester;
  final Glance glance;
  final bool still;
  final TalkStory story;
  final live = FakeLive();
  final mouth = FakeMouth();
  FakeEar ear = FakeEar();

  FakeTalk get talk => story.talk;
  String of(String english, String arabic) => glance.arabic ? arabic : english;

  Future<void> open() => tester.open(
    glance.arabic ? '/ar/talk' : '/talk',
    role: Role.customer,
    glance: glance,
    server: talkServer(talk),
    live: live,
    ear: ear,
    mouth: mouth,
    still: still,
  );

  Future<void> tap() async {
    await tester.tap(find.byType(VoiceButton));
    await _arrive();
  }

  Future<void> hear(String words) async {
    ear.hear(words);
    await _arrive();
  }

  Future<void> _arrive() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> listening() async {
    await open();
    await tap();
    await hear(of('My AC is not cooling, can someone come tomorrow after', 'المكيف ما يبرّد، ممكن حد يجي بكرة بعد'));
  }

  Future<void> answering() async {
    story.asked();
    await open();
    await tap();
    await hear(of('In JVC, near the', 'في قرية جميرا، قريب من'));
  }

  Future<void> speaking() async {
    story.asked();
    await open();
    await tap();
    await hear(of('I’m in JVC', 'أنا في قرية جميرا الدائرية'));
    await tester.pump(const Duration(milliseconds: 2300));
    talk.nida(
      of(
        'Thursday 24 December, between 6 and 8 in the evening. The price stays 228 dirhams. Shall I book it?',
        'الخميس ٢٤ ديسمبر بين ٦ و٨ مساءً. السعر نفسه ٢٢٨ درهم. أحجز الموعد؟',
      ),
      card: FakeTalk.card('quote', offer()),
      changes: {'open_quote_id': 'offer-1'},
      live: live,
    );
    await _arrive();
    mouth.tell(of('Thursday 24 December, between 6 and 8', 'الخميس ٢٤ ديسمبر بين ٦').length);
    await _arrive();
  }

  Future<void> nothing() async {
    await open();
    await tap();
    ear.end();
    await _arrive();
  }

  Future<void> recording() async {
    ear = FakeEar(records: true);
    await open();
    await tap();
    ear.measure(.5);
    await _arrive();
  }

  Future<void> reading() async {
    await recording();
    await tap();
  }

  Future<void> noted() async {
    await reading();
    ear
      ..hear(
        of('My AC is not cooling, can someone come tomorrow after six?', 'المكيف ما يبرّد، ممكن حد يجي بكرة بعد ستة؟'),
      )
      ..end();
    await _arrive();
  }

  Future<void> refused() async {
    ear = FakeEar(asks: true);
    await open();
    await tap();
    ear.end(Deaf.refused);
    await _arrive();
  }

  Future<void> mute() async {
    ear = FakeEar(isDeaf: Deaf.browser);
    await open();
  }
}

/// Everything that the voice can look like.
Map<String, Future<void> Function(VoiceStory story)> voiceStories = {
  'listening': (story) => story.listening(),
  'answering': (story) => story.answering(),
  'speaking': (story) => story.speaking(),
  'nothing': (story) => story.nothing(),
  'refused': (story) => story.refused(),
  'mute': (story) => story.mute(),
  'recording': (story) => story.recording(),
  'reading': (story) => story.reading(),
  'noted': (story) => story.noted(),
};
