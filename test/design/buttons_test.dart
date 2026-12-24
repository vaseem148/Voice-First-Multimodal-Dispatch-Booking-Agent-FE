import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/pump.dart';

void main() {
  testWidgets('a button works with a finger, the keyboard and a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    var pressed = 0;
    await tester.show(Center(child: NButton('Yes, book it', autofocus: true, onPressed: () => pressed++)));

    await tester.tap(find.text('Yes, book it'));
    expect(pressed, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(pressed, 3);

    final button = find.bySemanticsLabel('Yes, book it');
    expect(tester.getSemantics(button), isSemantics(isButton: true, isEnabled: true, hasTapAction: true));
    tester.activate('Yes, book it');
    expect(pressed, 4);
    handle.dispose();
  });

  testWidgets('a button that works keeps its width and cannot be pressed twice', (tester) async {
    var pressed = 0;
    Widget button({required bool busy}) => Center(
      child: NButton.sun('Yes, book it', busy: busy, onPressed: () => pressed++),
    );

    await tester.show(button(busy: false));
    final before = tester.getSize(find.byType(NButton));
    await tester.show(button(busy: true));
    expect(tester.getSize(find.byType(NButton)), before);
    expect(find.byType(RollingDot), findsOneWidget);
    await tester.tap(find.byType(NButton));
    expect(pressed, 0);
  });

  testWidgets('a screen reader hears where the keyboard is, on a button that is only a picture too', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.show(
      Row(
        children: [
          NRound(NIcons.close, label: 'Close', onPressed: () {}),
          NButton('Save', onPressed: () {}),
        ],
      ),
    );
    for (final button in ['Close', 'Save']) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      for (final it in ['Close', 'Save']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(it)),
          isSemantics(isButton: true, isFocusable: true, isFocused: it == button),
          reason: '$it, while the keyboard is on $button',
        );
      }
    }
    handle.dispose();
  });

  testWidgets('a button without a purpose is switched off, also for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.show(const Center(child: NButton('Not yet', onPressed: null)));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Not yet')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    handle.dispose();
  });

  testWidgets('every button is at least 44 px large to the touch, whatever it looks like', (tester) async {
    await tester.show(
      Center(
        child: Wrap(
          children: [
            NButton('Go', size: ButtonSize.small, onPressed: () {}),
            NButton.bare('Go', size: ButtonSize.small, onPressed: () {}),
            NRound(NIcons.close, label: 'Close', onPressed: () {}),
            NChip('Go', onPressed: () {}),
          ],
        ),
      ),
    );
    for (final element in find.byType(Pressable).evaluate()) {
      final size = element.size!;
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
    }
  });

  testWidgets('a round button says in words what it does', (tester) async {
    final handle = tester.ensureSemantics();
    var pressed = 0;
    await tester.show(
      Center(
        child: NRound(NIcons.camera, label: 'Photo', onPressed: () => pressed++),
      ),
    );
    tester.activate('Photo');
    expect(pressed, 1);
    handle.dispose();
  });

  testWidgets('the focus can be seen when somebody uses the keyboard', (tester) async {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
    await tester.show(Center(child: NButton('Follow', onPressed: () {})));
    bool ringed() =>
        tester.widgetList<CustomPaint>(find.byType(CustomPaint)).any((paint) => paint.foregroundPainter is FocusRing);
    expect(ringed(), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ringed(), isTrue);
  });
}
