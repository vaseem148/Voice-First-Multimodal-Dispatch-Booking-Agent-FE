import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/figures/plots.dart';

import '../support/desk_board.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';
import '../support/shoot.dart';

const Glance _wide = (arabic: false, dark: false, size: wide, text: 1);

void main() {
  late FakeApi server;

  Json figure(double? value, double? previous, int cases, List<double?> days) => {
    'value': value,
    'previous': previous,
    'cases': cases,
    'series': [
      for (final (i, it) in days.indexed)
        {'day': DateTime.utc(2026, 11, 24 + i).toIso8601String().substring(0, 10), 'value': it},
    ],
  };

  List<double?> month(double Function(int i) of) => [for (var i = 0; i < 30; i++) of(i)];

  Json kpis([Json changes = const {}]) => {
    'period': {'from': '2026-11-24', 'to': '2026-12-23'},
    'previous': {'from': '2026-10-25', 'to': '2026-11-23'},
    'bookings': figure(2742, 2422, 2742, month((i) => 80.0 + i % 7)),
    'agent_alone_percent': figure(88.5, 86.4, 3127, month((i) => 85.0 + i % 9)),
    'takeovers': figure(150, 190, 3127, month((i) => (i % 5).toDouble())),
    'assign_seconds': figure(36, 45, 904, month((i) => 30.0 + i % 11)),
    'deadline_met_percent': figure(94.2, 91.1, 2604, [null, ...month((i) => 90.0 + i % 8).skip(1)]),
    'eta_within_5_percent': figure(94, 90, 2604, month((_) => 94)),
    'eta_error_median': figure(.2, .1, 2604, month((_) => .2)),
    'eta_errors': [
      for (var i = 0; i < 13; i++)
        {
          'from_min': i == 0 ? null : -13 + 2 * i,
          'to_min': i == 12 ? null : -11 + 2 * i,
          'trips': [20, 30, 60, 120, 300, 500, 540, 480, 280, 140, 70, 40, 24][i],
        },
    ],
    'categories': [
      {'category': 'plumbing', 'bookings': 541, 'done': 492, 'deadline_met_percent': 93.6},
      {'category': 'ac', 'bookings': 876, 'done': 770, 'deadline_met_percent': 92.0},
      {'category': 'handyman', 'bookings': 8, 'done': 0, 'deadline_met_percent': null},
    ],
    ...changes,
  };

  setUp(() => server = DeskBoardExample.server(danger: false)..answer('getKpis', kpis()));

  Future<ProviderContainer> open(WidgetTester tester, String address, {Glance glance = _wide}) =>
      tester.open(address, role: Role.dispatcher, glance: glance, server: server, live: FakeLive());

  // What the plate over a day says.
  final plate = find.textContaining(RegExp(r'(November|December), \d+ visits'));

  test('an axis has round steps and never goes over the end that it is given', () {
    expect(axisOf(91.3, 97.2).ticks, [90, 92, 94, 96, 98]);
    expect(axisOf(0, 1).ticks, [0, 1]);
    expect(axisOf(0, 48).ticks, [0, 20, 40, 60]);
    expect(axisOf(5, 5).ticks.length, greaterThan(1));
  });

  testWidgets('five questions, each with its answer in a sentence', (tester) async {
    await open(tester, '/desk/figures');
    expect(find.text('24 November to 23 December'), findsOne);
    expect(server.sent('getKpis').single.query, {'days': '30'});
    expect(find.text('94%'), findsOne);
    expect(find.text('3 points better than the time before'), findsOne);
    expect(find.text('2,604 cases'), findsAtLeast(1));
    // 540 in the middle, 500 and 480 beside it: more than half of 2,604.
    expect(find.text('Half of the vans arrive within 3 minutes of the estimate, 94% within 5.'), findsOne);
    await tester.scrollUntilVisible(
      find.textContaining('of 3,127 conversations'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('9 seconds faster than the time before'), findsOne);
    expect(find.text('2,742 visits, most often for AC'), findsOne);
  });

  testWidgets('the point below the pointer says what it is, and the arrow keys go along the days', (tester) async {
    await open(tester, '/desk/figures');
    final plot = find.byType(LinePlot).first;
    final box = tester.getRect(plot);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: box.center);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(box.centerLeft + const Offset(9, 0));
    await tester.settle();
    expect(plate, findsNothing, reason: 'nothing was counted on the first day');
    await mouse.moveTo(box.center);
    await tester.settle();
    expect(plate, findsOne);
    await mouse.moveTo(Offset.zero);
    await tester.settle();
    expect(plate, findsNothing);
  });

  testWidgets('every picture can be read as a table', (tester) async {
    await open(tester, '/desk/figures');
    await tester.tap(find.text('Show as table').first);
    await tester.settle();
    expect(find.byType(NTable<List<String>>), findsOne);
    expect(find.text('Tuesday 24 November'), findsOne);
    expect(
      find.descendant(of: find.byType(NTable<List<String>>), matching: find.text('–')),
      findsOne,
      reason: 'a day without a case has no number',
    );
    await tester.tap(find.text('Show as chart'));
    await tester.settle();
    expect(find.byType(NTable<List<String>>), findsNothing);
  });

  testWidgets('90 days have no time before, and few cases say so', (tester) async {
    server.answer(
      'getKpis',
      kpis({
        'deadline_met_percent': figure(71, null, 7, month((i) => i == 3 ? 71 : 70)),
        'assign_seconds': figure(null, null, 0, [for (var i = 0; i < 30; i++) null]),
        'agent_alone_percent': figure(null, null, 0, [for (var i = 0; i < 30; i++) null]),
      }),
    );
    final app = await open(tester, '/desk/figures');
    await tester.tap(find.text('90 days'));
    await tester.settle();
    expect(app.address, '/desk/figures?days=90');
    expect(server.sent('getKpis').last.query, {'days': '90'});
    expect(find.textContaining('time before'), findsNothing);
    expect(find.text('only 7 cases'), findsOne);
    expect(find.text('Nothing happened in this time'), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('figures that do not come are asked for again', (tester) async {
    server.silence('getKpis');
    await open(tester, '/desk/figures');
    server.answer('getKpis', kpis());
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(find.text('94%'), findsOne);
  });

  group('the figures fit', () {
    for (final glance in [
      ...glances,
      (arabic: false, dark: false, size: const Size(1024, 768), text: 1.0),
      (arabic: true, dark: false, size: const Size(920, 640), text: 1.6),
    ]) {
      testWidgets(nameOf(glance), (tester) async {
        await open(tester, glance.arabic ? '/ar/desk/figures' : '/desk/figures', glance: glance);
        expect(tester.takeException(), isNull);
        await tester.keep('/desk/figures', glance);
        final turn = find.byWidgetPredicate(
          (widget) =>
              (widget is NButton && widget.icon == NIcons.table) || (widget is NRound && widget.icon == NIcons.table),
        );
        while (turn.evaluate().isNotEmpty) {
          await tester.ensureVisible(turn.first);
          await tester.settle();
          await tester.tap(turn.first);
          await tester.settle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  });

  testWidgets('without a pointer the arrow keys go from day to day', (tester) async {
    await open(tester, '/desk/figures');
    final picture = find.descendant(of: find.byType(LinePlot).first, matching: find.byType(CustomPaint)).first;
    Focus.of(tester.element(picture)).requestFocus();
    await tester.settle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.settle();
    expect(find.textContaining('Wednesday 23 December, '), findsOne);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.settle();
    expect(find.textContaining('Tuesday 22 December, '), findsOne);
  });
}
