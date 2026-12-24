import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/writer.dart';
import 'package:nida_app/features/talk/compose.dart';

import '../support/pump.dart';
import '../support/stories.dart';
import '../support/voice_stories.dart';

/// The buttons beside a field stand in the middle of its last line: with one line and with three, with letters of any size.
void main() {
  Future<void> check(WidgetTester tester, Finder place) async {
    final field = find.descendant(of: place, matching: find.byType(EditableText));
    final buttons = find.descendant(of: place, matching: find.byType(NRound));
    final line = tester.getSize(field).height;
    for (final lines in [1, 3]) {
      await tester.enterText(field, List.filled(lines, 'My AC is not cooling').join('\n'));
      await tester.pump();
      expect(tester.getSize(field).height, closeTo(line * lines, 1));
      final middle = tester.getRect(field).bottom - line / 2;
      expect(buttons, findsWidgets);
      for (final button in tester.widgetList(buttons)) {
        expect(tester.getCenter(find.byWidget(button)).dy, closeTo(middle, 1), reason: '$lines lines');
      }
    }
  }

  for (final text in [1.0, 1.6]) {
    for (final size in [phone, wide]) {
      testWidgets('in the conversation, ${size.width.round()} px wide, text $text', (tester) async {
        await withClock(Clock.fixed(storyTime), () async {
          await VoiceStory(tester, (arabic: false, dark: false, size: size, text: text)).mute();
          await check(tester, find.byType(TalkField));
        });
      });
    }

    testWidgets('at the desk, text $text', (tester) async {
      tester.look((arabic: false, dark: false, size: const Size(600, 400), text: text));
      final (words, focus) = (TextEditingController(), FocusNode());
      addTearDown(words.dispose);
      addTearDown(focus.dispose);
      await tester.show(
        Writer(
          label: 'Write here',
          hint: 'Write here',
          text: words,
          focus: focus,
          onSend: () {},
          more: NRound(NIcons.pin, label: 'Place', onPressed: () {}),
        ),
      );
      await check(tester, find.byType(Writer));
    });
  }
}
