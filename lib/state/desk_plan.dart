import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/l10n/format.dart';

enum PlanWork { calculating, applying }

/// The plan of one day: nothing until somebody asks for it, then what the server has worked out.
@immutable
final class DayPlan {
  const new({this.plan, this.failure, this.doing});

  final Plan? plan;
  final Failure? failure;
  final PlanWork? doing;
}

/// Stays while the desk is open, so that a look at one of the jobs does not throw a plan away. It is asked for again before it is used, because the server
/// applies a plan only when everything it was made from is still the same.
final NotifierProviderFamily<PlanOfDay, DayPlan, DateTime> planProvider = NotifierProvider.family(PlanOfDay.new);

class PlanOfDay extends Notifier<DayPlan> {
  new(this.day);

  /// A plain date in Dubai.
  final DateTime day;

  /// As far as customers can book.
  static const daysAhead = 14;

  static DateTime dayAfter(int days) {
    final now = Format.now();
    return DateTime.utc(now.year, now.month, now.day + days);
  }

  @override
  DayPlan build() {
    ref.watch(sessionProvider.select((me) => me?.id));
    return const DayPlan();
  }

  Future<void> calculate() => _work(PlanWork.calculating, (api) => api.previewPlan(body: PlanRequest(day: day)));

  Future<void> use() async {
    final plan = state.plan;
    if (plan == null || plan.applied) return;
    await _work(
      PlanWork.applying,
      (api) => api.applyPlan(
        body: ApplyPlanRequest(day: day, fingerprint: plan.fingerprint),
      ),
    );
  }

  Future<void> _work(PlanWork what, Future<Plan> Function(Api api) ask) async {
    if (state.doing != null) return;
    final before = state.plan;
    state = DayPlan(plan: before, doing: what);
    try {
      final plan = await ask(ref.read(apiProvider));
      if (ref.mounted) state = DayPlan(plan: plan);
    } on Failure catch (failure) {
      if (ref.mounted) state = DayPlan(plan: before, failure: failure);
    }
  }
}
