import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/pump.dart';

void main() {
  group('NField', () {
    testWidgets('the cursor stands before the example and not on it, in both directions', (tester) async {
      for (final (arabic, leftToRight) in [(false, false), (true, false), (true, true)]) {
        await tester.show(
          NField(label: 'Phone', example: '50 123 4567', leftToRight: leftToRight),
          glance: (arabic: arabic, dark: false, size: phone, text: 1),
        );
        final field = tester.getRect(find.byType(EditableText));
        final example = tester.getRect(find.text('50 123 4567'));
        final isMirrored = arabic && !leftToRight;
        expect(isMirrored ? field.right - example.right : example.left - field.left, greaterThanOrEqualTo(3));
      }
    });

    testWidgets('a mistake takes the place of the help and is read aloud', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.show(const NField(label: 'E-mail', help: 'For your bookings'));
      expect(find.text('For your bookings'), findsOneWidget);

      await tester.show(
        const NField(label: 'E-mail', help: 'For your bookings', error: 'Write it like name@example.com'),
      );
      await tester.settle();
      expect(find.text('For your bookings'), findsNothing);
      expect(
        tester.getSemantics(find.text('Write it like name@example.com')),
        isSemantics(isLiveRegion: true, label: 'Write it like name@example.com'),
      );
      handle.dispose();
    });

    testWidgets('its label belongs to it for screen readers and focuses it with a tap', (tester) async {
      final handle = tester.ensureSemantics();
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.show(NField(label: 'Name', focusNode: focus));
      expect(tester.getSemantics(find.byType(TextField)), isSemantics(isTextField: true, label: 'Name'));
      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      handle.dispose();
    });

    testWidgets('a password can be looked at', (tester) async {
      await tester.show(const NField(label: 'Password', secret: true));
      EditableText text() => tester.widget<EditableText>(find.byType(EditableText));
      expect(text().obscureText, isTrue);
      await tester.tap(find.text('Show'));
      await tester.pump();
      expect(text().obscureText, isFalse);
      expect(find.text('Hide'), findsOneWidget);
    });

    testWidgets('a phone number is typed from left to right on an Arabic page', (tester) async {
      await tester.show(
        const NField(label: 'الهاتف', prefix: '+971', leftToRight: true),
        glance: (arabic: true, dark: false, size: phone, text: 1),
      );
      expect(tester.widget<EditableText>(find.byType(EditableText)).textDirection, TextDirection.ltr);
      expect(tester.getCenter(find.text('+971')).dx, lessThan(tester.getCenter(find.byType(EditableText)).dx));
    });
  });

  group('NTabs', () {
    Widget tabs({required int value, required ValueChanged<int> onChanged}) => Center(
      child: NTabs(
        value: value,
        onChanged: onChanged,
        tabs: const [
          NTab(0, 'All', count: '23'),
          NTab(1, 'At risk'),
          NTab(2, 'Late'),
        ],
      ),
    );

    Future<List<int>> press(WidgetTester tester, List<LogicalKeyboardKey> keys, {required bool arabic}) async {
      var value = 0;
      final seen = <int>[];
      await tester.show(
        StatefulBuilder(
          builder: (context, setState) => tabs(
            value: value,
            onChanged: (chosen) => setState(() {
              value = chosen;
              seen.add(chosen);
            }),
          ),
        ),
        glance: (arabic: arabic, dark: false, size: wide, text: 1),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      for (final key in keys) {
        await tester.sendKeyEvent(key);
        await tester.pump();
      }
      return seen;
    }

    testWidgets('the arrow keys move, and begin again at the other end', (tester) async {
      expect(
        await press(tester, const [
          LogicalKeyboardKey.arrowRight,
          LogicalKeyboardKey.arrowRight,
          LogicalKeyboardKey.arrowRight,
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.home,
          LogicalKeyboardKey.end,
        ], arabic: false),
        [1, 2, 0, 2, 0, 2],
      );
    });

    testWidgets('in Arabic the arrow to the left is the one that goes on', (tester) async {
      expect(await press(tester, const [LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight], arabic: true), [
        1,
        0,
      ]);
    });

    testWidgets('a screen reader hears which one is chosen', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.show(tabs(value: 1, onChanged: (_) {}));
      expect(tester.getSemantics(find.text('At risk')), isSemantics(isSelected: true));
      expect(tester.getSemantics(find.text('Late')), isSemantics(isSelected: false));
      handle.dispose();
    });
  });

  group('NTable', () {
    testWidgets('sorts by its head and opens a row', (tester) async {
      final log = <String>[];
      await tester.show(
        NTable<int>(
          label: 'Jobs',
          rows: const [1, 2],
          onOpen: (row) => log.add('open $row'),
          isOpen: (row) => row == 2,
          columns: [
            NColumn('Number', cell: (context, row) => Text('ND-$row')),
            NColumn(
              'Price',
              cell: (context, row) => Text('AED ${row * 100}'),
              figures: true,
              ascending: true,
              onSort: () => log.add('sort'),
            ),
          ],
        ),
        glance: (arabic: false, dark: false, size: wide, text: 1),
      );
      await tester.tap(find.text('Price'));
      await tester.tap(find.text('ND-2'));
      expect(log, ['sort', 'open 2']);
      // Figures stand at the end of their column, below each other.
      expect(tester.getTopRight(find.text('AED 100')).dx, tester.getTopRight(find.text('AED 200')).dx);
    });
  });

  group('NAvatar', () {
    test('takes the first letters of the first two names', () {
      expect(NAvatar.initialsOf('Bilal Hassan'), 'BH');
      expect(NAvatar.initialsOf('  Mary   Ann Cruz '), 'MA');
      expect(NAvatar.initialsOf('بلال حسن'), 'بح');
      expect(NAvatar.initialsOf('Nida'), 'N');
      expect(NAvatar.initialsOf(''), '');
    });
  });
}
