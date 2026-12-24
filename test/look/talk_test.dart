import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../support/pump.dart';
import '../support/shoot.dart';
import '../support/stories.dart';
import '../support/talk_stories.dart';
import '../support/voice_stories.dart';

void main() {
  const looks = <(String, Glance)>[
    ('phone', (arabic: false, dark: false, size: phone, text: 1)),
    ('phone-ar', (arabic: true, dark: true, size: phone, text: 1)),
    ('wide', (arabic: false, dark: false, size: wide, text: 1)),
    ('wide-ar', (arabic: true, dark: true, size: wide, text: 1)),
    ('small', (arabic: false, dark: false, size: smallPhone, text: 1)),
    ('tablet', (arabic: false, dark: true, size: Size(1024, 768), text: 1)),
  ];
  for (final (name, glance) in looks) {
    for (final MapEntry(key: story, value: tell) in voiceStories.entries) {
      testWidgets('the voice, $story, $name', skip: lookFolder == null, (tester) async {
        await withClock(Clock.fixed(storyTime), () async {
          await tell(VoiceStory(tester, glance));
          await tester.shoot('$name-voice-$story');
        });
      });
    }
    for (final MapEntry(key: story, value: tell) in talkStories.entries) {
      testWidgets('$story, $name', skip: lookFolder == null, (tester) async {
        await withClock(Clock.fixed(storyTime), () async {
          final told = TalkStory(arabic: glance.arabic);
          tell(told);
          await tester.open(
            glance.arabic ? '/ar/talk' : '/talk',
            role: Role.customer,
            glance: glance,
            server: talkServer(told.talk),
          );
          await tester.shoot('$name-$story');
          if (story == 'quote' && glance.size.width < 900) {
            await tester.tap(find.text(glance.arabic ? 'اكتب بدلاً من ذلك' : 'Type instead'));
            await tester.settle();
            await tester.shoot('$name-writing');
          }
        });
      });
    }
  }
}
