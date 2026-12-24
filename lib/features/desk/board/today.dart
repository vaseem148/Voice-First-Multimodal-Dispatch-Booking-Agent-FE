import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/promises.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/markers.dart';

/// The day in figures. As many as there is room for, the ones that ask for something first.
class TodayStrip extends StatelessWidget {
  const new({required this.today, required this.onShow, this.short = false, super.key});

  /// Null while it is loading.
  final TodayNumbers? today;

  /// Filters the list of the promises.
  final ValueChanged<PromiseFilter> onShow;

  /// The four that matter most, with shorter words: for a phone.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final colors = context.colors;
    final now = today;
    final stats = now == null
        ? const <Widget>[]
        : <Widget>[
            NStat(
              figure: format.number(now.openJobs),
              label: short ? words.openShort : words.openJobs,
              onPressed: () => onShow(PromiseFilter.all),
            ),
            NStat(
              figure: format.number(now.atRiskJobs),
              label: words.atRiskCount,
              icon: now.atRiskJobs == 0 ? null : NIcons.timer,
              color: now.atRiskJobs == 0 ? null : colors.warn,
              onPressed: () => onShow(PromiseFilter.risk),
            ),
            NStat(
              figure: format.number(now.lateJobs),
              label: words.lateCount,
              icon: now.lateJobs == 0 ? null : NIcons.warning,
              color: now.lateJobs == 0 ? null : colors.bad,
              onPressed: () => onShow(PromiseFilter.risk),
            ),
            if (!short)
              NStat(
                figure: format.number(now.doneJobs),
                label: words.doneToday,
                onPressed: () => context.open('${Paths.deskBookings}?state=done&day=today'),
              ),
            NStat(
              figure: format.number(now.unitsFree),
              unit: words.ofTotal(format.number(now.unitsOnDuty)),
              label: words.unitsFree,
              onPressed: () => context.open(Paths.deskUnits),
            ),
            if (!short) ...[
              NStat(
                figure: now.assignSecondsMedian == null ? '–' : format.number(now.assignSecondsMedian!),
                unit: now.assignSecondsMedian == null ? null : words.secondsShort,
                label: words.untilAccepted,
                onPressed: () => context.open(Paths.deskFigures),
              ),
              NStat(
                figure: now.agentAlonePercent == null ? '–' : format.percent(now.agentAlonePercent!, decimals: 1),
                label: words.solvedAlone,
                onPressed: () => context.open(Paths.deskFigures),
              ),
            ],
          ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.sheet,
        borderRadius: BorderRadius.circular(Radii.card),
        boxShadow: colors.high,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.x1, vertical: 6),
        child: now == null
            ? NBones(
                label: words.loading,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < (short ? 3 : 5); i++)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: Space.x4, vertical: 11),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [NBone(width: 38, height: 24), SizedBox(height: 7), NBone(width: 66, height: 12)],
                        ),
                      ),
                  ],
                ),
              )
            : _Fitting(children: stats),
      ),
    );
  }
}

/// Things in a row with hairlines between them. What does not fit any more is left out, from the end.
class _Fitting extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final each = MediaQuery.textScalerOf(context).scale(context.isWide ? 121 : 86);
      final room = constraints.maxWidth.isFinite ? (constraints.maxWidth / each).floor() : children.length;
      final shown = children.take(room < 3 ? 3 : room).toList();
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, child) in shown.indexed) ...[
                if (i > 0)
                  Container(width: 1, margin: const EdgeInsets.symmetric(vertical: 12), color: context.colors.line),
                child,
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// How many units do what. A tap hides them on the map, another one shows them again.
class UnitLegend extends StatelessWidget {
  const new({required this.units, required this.hidden, required this.onToggle, super.key});

  final Iterable<Unit> units;
  final Set<UnitActivity> hidden;
  final ValueChanged<UnitActivity> onToggle;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final counts = <UnitActivity, int>{};
    for (final unit in units) {
      counts.update(unit.activity, (count) => count + 1, ifAbsent: () => 1);
    }
    return DecoratedBox(
      decoration: ShapeDecoration(color: colors.sheet, shape: const StadiumBorder(), shadows: colors.high),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (activity, look, sign, label) in [
                (UnitActivity.free, UnitLook.free, UnitSign.tools, words.unitFree),
                (UnitActivity.offered, UnitLook.offered, UnitSign.tools, words.unitOffered),
                (UnitActivity.driving, UnitLook.driving, UnitSign.van, words.unitDriving),
                (UnitActivity.atCustomer, UnitLook.atCustomer, UnitSign.tools, words.unitAtCustomer),
                (UnitActivity.off, UnitLook.off, UnitSign.tools, words.unitOff),
              ])
                if ((counts[activity] ?? 0) > 0 || activity != UnitActivity.offered)
                  Pressable(
                    onPressed: () => onToggle(activity),
                    selected: !hidden.contains(activity),
                    touch: 32,
                    builder: (context, state) => AnimatedOpacity(
                      duration: Motion.quick,
                      opacity: hidden.contains(activity) ? .45 : 1,
                      child: Container(
                        height: 32,
                        padding: const EdgeInsetsDirectional.only(start: 7, end: 12),
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          color: colors.ink.withValues(alpha: state.hovered ? .06 : 0),
                        ),
                        child: Row(
                          children: [
                            SizedBox.square(
                              dimension: 22,
                              child: OverflowBox(
                                maxWidth: 40,
                                maxHeight: 40,
                                child: UnitMarker(look: look, kind: sign, radius: look == UnitLook.offered ? 7 : 9.5),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(text: '$label '),
                                  TextSpan(
                                    text: context.format.number(counts[activity] ?? 0),
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                              style: context.type.small.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                decoration: hidden.contains(activity) ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
