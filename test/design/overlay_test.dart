import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/pump.dart';

/// A button that runs [action] with a context inside of the page.
Widget _trigger(void Function(BuildContext context) action) => Center(
  child: Builder(builder: (context) => NButton('Go', onPressed: () => action(context))),
);

void main() {
  group('showNDialog', () {
    Future<List<bool?>> ask(WidgetTester tester, {Size size = phone}) async {
      final given = <bool?>[];
      await tester.show(
        _trigger((context) async {
          given.add(
            await showNDialog<bool>(
              context,
              title: 'Cancel this visit?',
              text: 'Bilal has already left. Cancelling costs AED 50.',
              answers: const [
                NAnswer('Cancel the visit', true, look: ButtonLook.ink, danger: true),
                NAnswer('Keep it', false),
              ],
            ),
          );
        }),
        glance: (arabic: false, dark: false, size: size, text: 1),
      );
      await tester.tap(find.text('Go'));
      await tester.settle();
      expect(find.text('Cancel this visit?'), findsOneWidget);
      return given;
    }

    testWidgets('gives the answer', (tester) async {
      final given = await ask(tester);
      await tester.tap(find.text('Cancel the visit'));
      await tester.settle();
      expect(given, [true]);
      expect(find.text('Cancel this visit?'), findsNothing);
    });

    testWidgets('Escape and a tap outside mean nothing happens', (tester) async {
      final given = await ask(tester, size: wide);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settle();
      expect(given, [null]);
      await tester.tap(find.text('Go'));
      await tester.settle();
      await tester.tapAt(const Offset(20, 20));
      await tester.settle();
      expect(given, [null, null]);
    });

    testWidgets('stands at the lower edge of a phone and in the middle of a wide window', (tester) async {
      await ask(tester);
      expect(tester.getBottomLeft(find.text('Keep it')).dy, greaterThan(phone.height - 80));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.settle();
      await ask(tester, size: wide);
      expect(tester.getCenter(find.text('Keep it')).dx, closeTo(wide.width / 2, 1));
      expect(tester.getCenter(find.text('Keep it')).dy, lessThan(wide.height * .7));
    });
  });

  testWidgets('a sheet stays above the keyboard', (tester) async {
    await tester.show(
      _trigger(
        (context) => showNSheet<void>(
          context,
          title: 'What did you do?',
          builder: (context) => const NField(label: 'Note', autofocus: true),
        ).ignore(),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.settle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);
    await tester.settle();
    expect(tester.getBottomLeft(find.byType(NField)).dy, lessThan(phone.height - 320));
    await tester.tap(named('Close'));
    await tester.settle();
    expect(find.text('What did you do?'), findsNothing);
  });

  group('showNToast', () {
    testWidgets('goes by itself after five seconds', (tester) async {
      await tester.show(_trigger((context) => showNToast(context, 'The visit is cancelled')));
      await tester.tap(find.text('Go'));
      await tester.pump(const Duration(milliseconds: 4900));
      expect(find.text('The visit is cancelled'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.settle();
      expect(find.text('The visit is cancelled'), findsNothing);
    });

    testWidgets('waits longer with a button, and the button works once', (tester) async {
      var opened = 0;
      await tester.show(
        _trigger((context) => showNToast(context, 'New job in Al Barsha', action: 'Open', onAction: () => opened++)),
      );
      await tester.tap(find.text('Go'));
      await tester.pump(const Duration(milliseconds: 7500));
      await tester.tap(find.text('Open'));
      await tester.settle();
      expect(opened, 1);
      expect(find.text('New job in Al Barsha'), findsNothing);
    });

    testWidgets('a new one takes the place of the old one', (tester) async {
      var count = 0;
      await tester.show(_trigger((context) => showNToast(context, 'Number ${++count}')));
      await tester.tap(find.text('Go'));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Go'));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Number 1'), findsNothing);
      expect(find.text('Number 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.settle();
      expect(find.text('Number 2'), findsNothing);
    });

    testWidgets('stays above a bar at the lower edge', (tester) async {
      await tester.show(
        NToastLift(height: 74, child: _trigger((context) => showNToast(context, 'The visit is cancelled'))),
      );
      await tester.tap(find.text('Go'));
      await tester.settle();
      expect(tester.getBottomLeft(find.text('The visit is cancelled')).dy, lessThan(phone.height - 74 - 20));
      await tester.pump(const Duration(seconds: 6));
    });
  });

  group('NMenu', () {
    Widget menu(List<String> log) => Align(
      alignment: Alignment.topCenter,
      child: NMenu(
        title: 'This job',
        items: [
          NMenuItem('Navigate', icon: NIcons.navigate, onPressed: () => log.add('navigate')),
          NMenuItem('I cannot go on', danger: true, line: true, onPressed: () => log.add('stop')),
        ],
        builder: (context, open) => NButton('Menu', onPressed: open),
      ),
    );

    for (final (name, size) in [('a sheet on a phone', phone), ('a popover in a wide window', wide)]) {
      testWidgets('$name does what was chosen', (tester) async {
        final log = <String>[];
        await tester.show(menu(log), glance: (arabic: false, dark: false, size: size, text: 1));
        await tester.tap(find.text('Menu'));
        await tester.settle();
        expect(find.text('This job'), size == phone ? findsOneWidget : findsNothing);
        await tester.tap(find.text('I cannot go on'));
        await tester.settle();
        expect(log, ['stop']);
        expect(find.text('Navigate'), findsNothing);
      });
    }
  });
}
