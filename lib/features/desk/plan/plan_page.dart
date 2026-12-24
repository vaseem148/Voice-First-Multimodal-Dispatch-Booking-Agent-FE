import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/desk_frame.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/board_map.dart';
import 'package:nida_app/features/desk/board/promises.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/plan/plan_map.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/features/parts/in_order.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_plan.dart';
import 'package:nida_app/state/places.dart';

/// Spreads a whole day better than one by one: what the driving is now, what it would be, and every job that would go to somebody else.
class PlanPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends ConsumerState<PlanPage> {
  static const _width = 456.0;
  static const _edge = 14.0;

  /// The job under the pointer.
  String? _pointed;

  /// The day in the address; tomorrow without one, because today has mostly been handed out already.
  static DateTime _dayOf(Uri address) {
    final asked = DateTime.tryParse('${address.queryParameters['day'] ?? ''}T00:00:00Z');
    if (asked == null) return PlanOfDay.dayAfter(1);
    if (asked.isBefore(PlanOfDay.dayAfter(0)) || asked.isAfter(PlanOfDay.dayAfter(PlanOfDay.daysAhead))) {
      return PlanOfDay.dayAfter(1);
    }
    return asked;
  }

  static String _write(DateTime day) => day.toIso8601String().substring(0, 10);

  void _go(DateTime from, int days) {
    final day = from.add(Duration(days: days));
    context.ask({'day': _write(day), 'job': null});
    // Whoever has asked for one day wants to compare the next one as well.
    final asked = ref.read(planProvider(from)).plan != null;
    if (asked && ref.read(planProvider(day)).plan == null) unawaited(ref.read(planProvider(day).notifier).calculate());
  }

  Map<String, Start> _starts(DateTime day) {
    final units = ref.watch(boardProvider.select((now) => now.board?.units)) ?? const <String, Unit>{};
    final hubs = {
      for (final hub in ref.watch(placesProvider).value?.hubs ?? const <Area>[]) hub.id: LatLng(hub.lat, hub.lng),
    };
    final today = day == PlanOfDay.dayAfter(0);
    return {
      for (final unit in units.values)
        if (today)
          unit.id: (at: LatLng(unit.lat, unit.lng), sign: unit.sign)
        else if (hubs[unit.hubId] case final at?)
          unit.id: (at: at, sign: unit.sign),
    };
  }

  @override
  Widget build(BuildContext context) {
    final address = context.deskAddress;
    final day = _dayOf(address);
    final now = ref.watch(planProvider(day));
    final work = ref.read(planProvider(day).notifier);
    final wide = context.isWide;
    final open = spotOf(address);

    Widget map(EdgeInsets free) => PlanMap(
      plan: now.plan,
      starts: _starts(day),
      labels: ref.watch(mapLabelsProvider),
      marked: _pointed ?? open?.id,
      free: free,
    );

    final head = _Head(
      day: day,
      onBefore: day.isAfter(PlanOfDay.dayAfter(0)) ? () => _go(day, -1) : null,
      onAfter: day.isBefore(PlanOfDay.dayAfter(PlanOfDay.daysAhead)) ? () => _go(day, 1) : null,
    );
    final result = _Result(
      now: now,
      map: wide
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(Radii.card),
              child: SizedBox(height: 280, child: map(EdgeInsets.zero)),
            ),
      onPoint: (id) => setState(() => _pointed = id),
      onOpen: (id) => context.openSpot((kind: SpotKind.job, id: id)),
      openId: open?.id,
    );
    final foot = _Foot(now: now, onCalculate: work.calculate, onUse: work.use);

    return DeskTitle(
      context.words.navPlan,
      child: wide
          ? PartsInOrder(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  InOrder(
                    2,
                    child: map(
                      EdgeInsetsDirectional.fromSTEB(
                        DeskFrame.railSpace + _width + _edge,
                        _edge,
                        open == null ? _edge : SpotPanel.width + 2 * _edge,
                        _edge,
                      ).resolve(Directionality.of(context)),
                    ),
                  ),
                  PositionedDirectional(
                    start: DeskFrame.railSpace,
                    top: _edge,
                    bottom: _edge,
                    width: _width,
                    child: InOrder(
                      1,
                      child: DeskColumn(
                        child: LayoutBuilder(
                          builder: (context, constraints) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              head,
                              Expanded(child: SingleChildScrollView(child: result)),
                              AtMost(constraints.maxHeight * .48, child: foot),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : ColoredBox(
              color: context.colors.sheet,
              child: SafeArea(
                bottom: false,
                child: LayoutBuilder(
                  builder: (context, constraints) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      head,
                      Expanded(child: SingleChildScrollView(child: result)),
                      AtMost(constraints.maxHeight * .48, child: foot),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _Head extends StatelessWidget {
  const new({required this.day, required this.onBefore, required this.onAfter});

  final DateTime day;
  final VoidCallback? onBefore;
  final VoidCallback? onAfter;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final near = format.date(day);
    final full = format.dayFull(day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, Space.x4, Space.x4, Space.x3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(words.navPlan, style: context.type.heading)),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    near == full ? full : '$near${context.isArabic ? '،' : ','} $full',
                    style: context.type.small.copyWith(color: context.colors.inkSoft),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.x2),
          NRound(NIcons.back, label: words.dayBefore, look: RoundLook.sunken, onPressed: onBefore),
          const SizedBox(width: Space.x2),
          NRound(NIcons.forward, label: words.dayAfter, look: RoundLook.sunken, onPressed: onAfter),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const new({required this.now, required this.map, required this.onPoint, required this.onOpen, required this.openId});

  final DayPlan now;

  /// On a phone it stands between the numbers and the list.
  final Widget? map;
  final ValueChanged<String?> onPoint;
  final ValueChanged<String> onOpen;
  final String? openId;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final plan = now.plan;
    if (plan == null) {
      if (now.doing != null) return NBones(label: words.loading, child: const _Bones());
      return NEmpty(title: words.planTitle, text: words.planIntro, icon: NIcons.route);
    }
    final type = context.type;
    final colors = context.colors;
    final count = plan.changes.length;
    final before = plan.travelNowMin;
    final saved = (before ?? plan.travelPlanMin) - plan.travelPlanMin;
    final (sentence, good) = switch (plan) {
      _ when plan.applied => (words.planInUse, true),
      _ when count == 0 => (words.planNothing, true),
      _ when saved > 0 => (words.planSaves(format.duration(Duration(minutes: saved))), false),
      _ => (words.planJobs(plan.jobs, format.number(plan.jobs)), false),
    };
    return AnimatedOpacity(
      opacity: now.doing == null ? 1 : .55,
      duration: Motion.quick,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, Space.x2, 18, Space.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (plan.withoutUnit.isNotEmpty) ...[
                  _WithoutUnit(plan.withoutUnit, onOpen: onOpen),
                  const SizedBox(height: Space.x4),
                ],
                Semantics(
                  liveRegion: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (good) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: NIcon(NIcons.check, color: colors.good),
                        ),
                        const SizedBox(width: Space.x2),
                      ],
                      Expanded(child: Text(sentence, style: type.title)),
                    ],
                  ),
                ),
                const SizedBox(height: Space.x1),
                Text(
                  before == null ? words.planNoUnitYet : words.planJobs(plan.jobs, format.number(plan.jobs)),
                  style: type.small.copyWith(color: colors.inkSoft),
                ),
                const SizedBox(height: Space.x5),
                _Bars(plan),
              ],
            ),
          ),
          if (map case final map?) Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, Space.x3), child: map),
          if (count > 0) ColumnHead(title: words.planChanges, count: count),
          for (final (i, change) in plan.changes.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.line, indent: 18, endIndent: 18),
            _ChangeRow(
              change,
              selected: change.booking.id == openId,
              onPoint: onPoint,
              onOpen: () => onOpen(change.booking.id),
            ),
          ],
          const SizedBox(height: Space.x4),
        ],
      ),
    );
  }
}

/// Three times of driving below each other: as it is, as somebody would do it who always sends the nearest, and as this plan does it.
class _Bars extends StatelessWidget {
  const new(this.plan);

  final Plan plan;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final most = [plan.travelNowMin ?? 0, plan.travelNearestMin, plan.travelPlanMin, 1].reduce(math.max);
    return Column(
      children: [
        for (final (label, minutes, color) in [
          (words.planNow, plan.travelNowMin, colors.lineStrong),
          (words.planNearest, plan.travelNearestMin, colors.lineStrong),
          (words.planThis, plan.travelPlanMin, colors.seaDeep),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: Text(label, style: context.type.small)),
                      Text(minutes == null ? '–' : context.format.number(minutes), style: context.type.strong.tabular),
                      if (minutes != null) ...[
                        const SizedBox(width: Space.x1),
                        Text(words.minutesShort, style: context.type.small.copyWith(color: colors.inkSoft)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  _Bar(share: (minutes ?? 0) / most, color: color),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const new({required this.share, required this.color});

  final double share;
  final Color color;

  static const double _height = 12;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(_height / 2),
    child: ColoredBox(
      color: context.colors.sunken,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: share),
        duration: context.isStill ? Duration.zero : Motion.glide,
        curve: Motion.glideCurve,
        builder: (context, share, _) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: share,
            child: SizedBox(
              height: _height,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(_height / 2)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ChangeRow extends StatelessWidget {
  const new(this.change, {required this.selected, required this.onPoint, required this.onOpen});

  final PlanChange change;
  final bool selected;
  final ValueChanged<String?> onPoint;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final colors = context.colors;
    final job = change.booking;
    final (from, before, after) = (change.fromUnit, change.travelBeforeMin, change.travelAfterMin);
    String code(String it) => '\u2066$it\u2069';
    // "31 instead of 45 minutes", but "50 minutes instead of 1 h 10 min".
    final short = before != null && before < 60 && after < 60;
    final long = format.duration(Duration(minutes: after));
    return MouseRegion(
      onEnter: (_) => onPoint(job.id),
      onExit: (_) => onPoint(null),
      child: Pressable(
        onPressed: onOpen,
        link: true,
        selected: selected ? true : null,
        radius: 12,
        touch: 0,
        builder: (context, state) => AnimatedContainer(
          duration: Motion.quick,
          color: colors.ink.withValues(
            alpha: selected
                ? .07
                : state.pressed
                ? .08
                : state.hovered
                ? .04
                : 0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                from == null || before == null
                    ? words.planChangeTo(code(job.code), code(change.toUnit.code), long)
                    : words.planChange(
                        code(job.code),
                        code(from.code),
                        code(change.toUnit.code),
                        short ? format.number(after) : long,
                        format.duration(Duration(minutes: before)),
                      ),
                style: context.type.strong.copyWith(fontSize: 14.5),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  context.local(job.service.name),
                  context.placeOf(job.place),
                  format.window24(job.windowStart, job.windowEnd),
                ].join(context.comma),
                style: context.type.small.copyWith(fontSize: 13, color: colors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Jobs that nobody can do on that day. A person has to look at them, so they stand above everything else.
class _WithoutUnit extends StatelessWidget {
  const new(this.jobs, {required this.onOpen});

  final List<BookingBrief> jobs;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x2, Space.x2),
      decoration: BoxDecoration(color: colors.badMist, borderRadius: BorderRadius.circular(Radii.field)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              NIcon(NIcons.warning, size: 20, color: colors.bad),
              const SizedBox(width: Space.x2),
              Expanded(
                child: Text(
                  context.words.planWithoutUnit(jobs.length, context.format.number(jobs.length)),
                  style: type.strong.copyWith(color: colors.bad),
                ),
              ),
            ],
          ),
          for (final job in jobs)
            Pressable(
              onPressed: () => onOpen(job.id),
              link: true,
              radius: 12,
              builder: (context, state) => Row(
                children: [
                  Expanded(
                    child: Text(
                      [
                        '\u2066${job.code}\u2069',
                        context.local(job.service.name),
                        context.placeOf(job.place),
                      ].join(context.comma),
                      style: type.small.copyWith(decoration: state.hovered ? TextDecoration.underline : null),
                    ),
                  ),
                  const NIcon(NIcons.forward, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Foot extends StatelessWidget {
  const new({required this.now, required this.onCalculate, required this.onUse});

  final DayPlan now;
  final Future<void> Function() onCalculate;
  final Future<void> Function() onUse;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final plan = now.plan;
    final failure = now.failure;
    final outdated = failure is Refused && failure.code == ProblemCode.planOutdated;
    final count = plan?.changes.length ?? 0;
    final usable = plan != null && !plan.applied && count > 0 && !outdated;
    final idle = now.doing == null;
    final calculating = now.doing == PlanWork.calculating;
    final again = plan == null || outdated
        ? NButton(
            plan == null ? words.planCalculate : words.planAgain,
            icon: NIcons.route,
            expand: true,
            busy: calculating,
            onPressed: idle ? onCalculate : null,
          )
        : NButton.mist(words.planAgain, expand: true, busy: calculating, onPressed: idle ? onCalculate : null);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (failure != null) ...[
              FailureNote(failure, again: outdated || !idle ? null : (usable ? onUse : onCalculate)),
              const SizedBox(height: Space.x3),
            ],
            if (usable) ...[
              NButton(
                words.planUse(count, context.format.number(count)),
                icon: NIcons.check,
                expand: true,
                busy: now.doing == PlanWork.applying,
                onPressed: idle ? onUse : null,
              ),
              const SizedBox(height: Space.x2),
            ],
            again,
          ],
        ),
      ),
    );
  }
}

class _Bones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(18, Space.x3, 18, Space.x4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NBone(width: 280, height: 24),
        SizedBox(height: Space.x2),
        NBone(width: 170),
        SizedBox(height: Space.x6),
        NBone(height: 12),
        SizedBox(height: Space.x6),
        NBone(height: 12),
        SizedBox(height: Space.x6),
        NBone(width: 240, height: 12),
      ],
    ),
  );
}
