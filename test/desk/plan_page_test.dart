import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/plan/plan_map.dart';
import 'package:nida_app/state/desk_plan.dart';

import '../support/desk_board.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';
import '../support/shoot.dart';

const Glance _wide = (arabic: false, dark: false, size: wide, text: 1);

void main() {
  late FakeApi server;

  Json unit(int number, String code) {
    final all = DeskBoardExample.unit(number);
    return {
      for (final key in ['id', 'name', 'kind', 'plate', 'vehicle']) key: all[key],
      'code': code,
    };
  }

  Json change(int job, {int before = 45, int after = 31}) => {
    'booking': DeskBoardExample.job(job),
    'from_unit': unit(104, 'PL-02'),
    'to_unit': unit(108, 'PL-05'),
    'travel_before_min': before,
    'travel_after_min': after,
  };

  Json plan([Json changes = const {}]) => {
    'day': '2026-12-23',
    'fingerprint': '5b1f0c9a7d3e4f60',
    'applied': false,
    'jobs': 27,
    'travel_now_min': 612,
    'travel_nearest_min': 655,
    'travel_plan_min': 498,
    'changes': [change(1), change(2, before: 70, after: 50)],
    'without_unit': <Object?>[],
    ...changes,
  };

  setUp(() => server = DeskBoardExample.server(danger: false)..answer('previewPlan', plan()));

  Future<ProviderContainer> open(WidgetTester tester, String address, {Glance glance = _wide}) =>
      tester.open(address, role: Role.dispatcher, glance: glance, server: server, live: FakeLive());

  String day(int days) => PlanOfDay.dayAfter(days).toIso8601String().substring(0, 10);

  testWidgets('nothing is asked before somebody asks; then the numbers, and one tap to use the plan', (tester) async {
    await open(tester, '/desk/plan');
    expect(server.sent('previewPlan'), isEmpty);
    expect(find.text('Plan the whole day at once'), findsOne);

    await tester.tap(find.text('Calculate a better plan'));
    await tester.settle();
    expect(server.sent('previewPlan').single.body, {'day': day(1)});
    expect(find.text('This plan saves 1 h 54 min of driving'), findsOne);
    expect(find.text('27 jobs can still be moved'), findsOne);
    for (final minutes in ['612', '655', '498']) {
      expect(find.text(minutes), findsOne);
    }
    expect(find.textContaining('from \u2066PL-02\u2069 to \u2066PL-05\u2069, 31 instead of 45 minutes'), findsOne);
    expect(find.textContaining('50 minutes instead of 1 h 10 min'), findsOne);

    final answer = server.hold('applyPlan');
    await tester.tap(find.text('Use this plan, 2 changes'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(NButton).first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(server.sent('applyPlan').single.body, {'day': day(1), 'fingerprint': '5b1f0c9a7d3e4f60'});
    answer.complete(plan({'applied': true}));
    await tester.settle();
    expect(find.text('This plan is in use'), findsOne);
    expect(find.textContaining('Use this plan'), findsNothing);
  });

  testWidgets('a plan that is too old is not applied: it is calculated again', (tester) async {
    server.refuse('applyPlan', ProblemCode.planOutdated);
    await open(tester, '/desk/plan');
    await tester.tap(find.text('Calculate a better plan'));
    await tester.settle();
    await tester.tap(find.text('Use this plan, 2 changes'));
    await tester.settle();
    expect(find.textContaining('changed meanwhile'), findsOne);
    expect(find.textContaining('Use this plan'), findsNothing);

    server.answer('previewPlan', plan({'fingerprint': 'aaaaaaaaaaaaaaaa'}));
    await tester.tap(find.text('Calculate again'));
    await tester.settle();
    expect(find.text('Use this plan, 2 changes'), findsOne);
    expect(find.textContaining('changed meanwhile'), findsNothing);
  });

  testWidgets('no answer keeps what was there and can be asked for again', (tester) async {
    server.silence('previewPlan');
    await open(tester, '/desk/plan');
    await tester.tap(find.text('Calculate a better plan'));
    await tester.settle();
    expect(find.textContaining('Nida does not answer'), findsOne);
    server.answer('previewPlan', plan());
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(find.text('This plan saves 1 h 54 min of driving'), findsOne);
  });

  testWidgets('the days: in the address, as far as somebody can book, and the next one is compared at once', (
    tester,
  ) async {
    final app = await open(tester, '/desk/plan?day=${day(0)}');
    expect(tester.widget<NRound>(find.byType(NRound).first).onPressed, isNull, reason: 'yesterday cannot be planned');
    await tester.tap(find.text('Calculate a better plan'));
    await tester.settle();
    await tester.tap(find.bySemanticsLabel('The next day'));
    await tester.settle();
    expect(app.address, '/desk/plan?day=${day(1)}');
    expect(server.sent('previewPlan').map((call) => call.body!['day']), [day(0), day(1)]);

    await tester.tap(find.bySemanticsLabel('The day before'));
    await tester.settle();
    expect(server.sent('previewPlan'), hasLength(2), reason: 'the plan of that day is still there');
    expect(find.text('This plan saves 1 h 54 min of driving'), findsOne);
  });

  testWidgets('jobs that nobody can do stand above everything, and without a time of now nothing is compared', (
    tester,
  ) async {
    server.answer(
      'previewPlan',
      plan({
        'travel_now_min': null,
        'without_unit': [DeskBoardExample.job(3)],
      }),
    );
    await open(tester, '/desk/plan');
    await tester.tap(find.text('Calculate a better plan'));
    await tester.settle();
    expect(find.text('One job finds no unit'), findsOne);
    expect(find.textContaining('no time to compare'), findsOne);
    expect(find.textContaining('saves'), findsNothing);
  });

  testWidgets('a day that cannot be planned better says so', (tester) async {
    server.answer('previewPlan', plan({'changes': <Object?>[], 'travel_plan_min': 612}));
    await open(tester, '/desk/plan');
    await tester.tap(find.text('Calculate a better plan'));
    await tester.settle();
    expect(find.text('The day cannot be planned better'), findsOne);
    expect(find.textContaining('Use this plan'), findsNothing);
  });

  testWidgets('a job opens beside the plan and is marked on the map; the plan is still there afterwards', (
    tester,
  ) async {
    final app = await open(tester, '/desk/plan', glance: (arabic: false, dark: false, size: phone, text: 1));
    await tester.tap(find.text('Calculate a better plan'));
    await tester.settle();
    await tester.ensureVisible(find.textContaining('31 instead of 45'));
    await tester.settle();
    await tester.tap(find.textContaining('31 instead of 45'));
    await tester.settle();
    expect(app.address, contains('job=${DeskBoardExample.job(1)['id']}'));
    expect(find.byType(PlanMap), findsNothing, reason: 'on a phone the panel is the page');
    app.router.go('/desk/plan');
    await tester.settle();
    expect(find.text('This plan saves 1 h 54 min of driving'), findsOne);
  });

  group('the plan fits', () {
    for (final glance in [
      ...glances,
      (arabic: false, dark: false, size: const Size(1024, 768), text: 1.0),
      (arabic: true, dark: false, size: const Size(920, 640), text: 1.6),
    ]) {
      testWidgets(nameOf(glance), (tester) async {
        server.answer(
          'previewPlan',
          plan({
            'without_unit': [DeskBoardExample.job(3), DeskBoardExample.job(4)],
          }),
        );
        final app = await open(tester, glance.arabic ? '/ar/desk/plan' : '/desk/plan', glance: glance);
        expect(tester.takeException(), isNull);
        await app.read(planProvider(PlanOfDay.dayAfter(1)).notifier).calculate();
        await tester.settle();
        expect(tester.takeException(), isNull);
        await tester.keep('/desk/plan', glance);
        server.refuse('applyPlan', ProblemCode.planOutdated);
        await app.read(planProvider(PlanOfDay.dayAfter(1)).notifier).use();
        await tester.settle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('somebody in danger pushes the page down: nothing lies below the bar', (tester) async {
    server = DeskBoardExample.server();
    final app = await open(tester, '/desk/plan');
    expect(find.textContaining('Smoke or fire'), findsOne);
    await tester.tap(find.bySemanticsLabel('The next day'));
    await tester.settle();
    expect(app.address, '/desk/plan?day=${day(2)}');
  });
}
