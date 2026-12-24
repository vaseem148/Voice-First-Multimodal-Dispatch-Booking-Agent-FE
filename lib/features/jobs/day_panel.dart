import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/jobs/answer_gauge.dart';
import 'package:nida_app/features/jobs/day_line.dart';
import 'package:nida_app/features/jobs/day_map.dart';
import 'package:nida_app/features/jobs/job_words.dart';
import 'package:nida_app/features/jobs/next_step.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/ways.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/known_places.dart';
import 'package:nida_app/state/my_day.dart';
import 'package:nida_app/state/places.dart';

/// The day that the technician looks at. Null is today.
final NotifierProvider<ChosenDay, DateTime?> chosenDayProvider = NotifierProvider.autoDispose(ChosenDay.new);

class ChosenDay extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  // It says more than a setter.
  // ignore: use_setters_to_change_properties
  void choose(DateTime? day) => state = day;
}

/// How far the list of the day is scrolled. Beside an open job the day stands a second time, as a list of its own: each of the two goes on where the other one was left.
final NotifierProvider<DayScroll, double> dayScrollProvider = NotifierProvider.autoDispose(DayScroll.new);

class DayScroll extends Notifier<double> {
  @override
  double build() => 0;

  // It says more than a setter.
  // ignore: use_setters_to_change_properties
  void moved(double offset) => state = offset;
}

/// The whole day of a technician, from the date down to what is done. On phones it is the page, in a wide window the panel at the start.
class DayPanel extends ConsumerStatefulWidget {
  const new({this.selected, this.isPanel = false, super.key});

  /// The job that is open beside it.
  final String? selected;
  final bool isPanel;

  @override
  ConsumerState<DayPanel> createState() => _DayPanelState();
}

class _DayPanelState extends ConsumerState<DayPanel> {
  late final _scroll = ScrollController(initialScrollOffset: ref.read(dayScrollProvider))..addListener(_moved);

  void _moved() {
    if (ref.read(dayScrollProvider) != _scroll.offset) ref.read(dayScrollProvider.notifier).moved(_scroll.offset);
  }

  /// The other list was moved while this one lay under the page of a job. If the app was opened with that job, this one was never laid out yet and cannot jump.
  void _follow(double offset) {
    if (!_scroll.hasClients || _scroll.offset == offset) return;
    final position = _scroll.position;
    if (position.hasContentDimensions) {
      position.jumpTo(offset);
    } else {
      position.correctPixels(offset);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DayPanel(:selected, :isPanel) = widget;
    final chosen = ref.watch(chosenDayProvider);
    final day = ref.watch(jobsOfDayProvider(chosen));
    ref.listen(dayScrollProvider, (_, offset) => _follow(offset));
    return SingleChildScrollView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(Space.phone, 0, Space.phone, Space.x8 + MediaQuery.viewPaddingOf(context).bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Head(chosen, isPanel: isPanel),
              switch (day) {
                AsyncValue(:final value?) => Ticking(
                  every: const Duration(seconds: 20),
                  builder: (context) => _Groups(value, isToday: chosen == null, selected: selected, isPanel: isPanel),
                ),
                AsyncValue(:final Failure error?) => FailureView(
                  error,
                  onTryAgain: () => ref.read(myDayProvider(chosen).notifier).again(),
                ),
                _ => const NLate(child: _Bones()),
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// "Today", the date, and the way to the days before and after.
class _Head extends ConsumerWidget {
  const new(this.chosen, {required this.isPanel});

  final DateTime? chosen;
  final bool isPanel;

  static const _back = 7;
  static const _ahead = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    final now = Format.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final day = chosen ?? today;
    final away = day.difference(today).inDays;
    VoidCallback? go(int step) {
      final next = away + step;
      if (next < -_back || next > _ahead) return null;
      return () => ref
          .read(chosenDayProvider.notifier)
          .choose(next == 0 ? null : DateTime.utc(today.year, today.month, today.day + next));
    }

    // Noon, so that it is this day in every time zone on the way.
    final full = format.dayFull(DateTime.utc(day.year, day.month, day.day, 8));
    final look = isPanel ? RoundLook.flat : RoundLook.sheet;
    final isNear = away == 0 || away == 1;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  away == 0
                      ? words.today
                      : away == 1
                      ? words.tomorrow
                      : full,
                  style: context.type.title,
                ),
                if (isNear) Text(full, style: context.type.body.copyWith(color: context.colors.inkSoft)),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.x2),
        NRound(NIcons.back, label: words.dayBefore, look: look, onPressed: go(-1)),
        const SizedBox(width: 6),
        NRound(NIcons.forward, label: words.dayAfter, look: look, onPressed: go(1)),
      ],
    );
  }
}

class _Groups extends StatelessWidget {
  const new(this.day, {required this.isToday, required this.selected, required this.isPanel});

  final JobsOfDay day;
  final bool isToday;
  final String? selected;
  final bool isPanel;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final time = clock.now().toUtc();
    final now = isToday ? day.nowAt(time) : null;
    final later = isToday ? day.laterAt(time) : day.open;
    final urgent = isToday ? day.urgentOffersAt(time) : day.offers;
    List<Widget> tickets(Iterable<Job> offers, {bool isCalm = false}) => [
      for (final job in offers) ...[
        OfferTicket(job, unit: day.unit, isCalm: isCalm, key: ValueKey(job.id)),
        const SizedBox(height: Space.x2),
      ],
    ];
    final isOff = isToday && day.unit.duty == UnitDuty.off;
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: Space.x5, bottom: Space.x1),
      child: Semantics(header: true, child: Text(text, style: context.type.heading)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayLine(day, ground: isPanel ? context.colors.sheet : context.colors.land),
        const SizedBox(height: Space.x2),
        if (isOff && day.unit.offUntil != null) _OffDuty(day.unit),
        ...tickets(urgent),
        if (now != null) ...[
          title(words.now),
          if (selected == now.id)
            _JobRow(now, isSelected: true)
          else
            _NowCard(now, isPanel: isPanel, isCalm: urgent.isNotEmpty),
        ],
        if (urgent.length < day.offers.length) ...[
          const SizedBox(height: Space.x5),
          ...tickets(day.offers.where((job) => !urgent.contains(job)), isCalm: true),
        ],
        if (later.isNotEmpty) ...[
          if (isToday) title(words.laterToday) else const SizedBox(height: Space.x2),
          for (final (i, job) in later.indexed) ...[
            if (i > 0) const NLine(indent: 65),
            _JobRow(job, isSelected: selected == job.id),
          ],
        ],
        if (day.over.isNotEmpty) ...[
          title(words.doneCount(context.format.number(day.over.length))),
          for (final (i, job) in day.over.indexed) ...[
            if (i > 0) const NLine(),
            _PastRow(job, isSelected: selected == job.id),
          ],
        ],
        if (day.isEmpty) _Empty(day.unit, isToday: isToday, isPanel: isPanel, isOff: isOff),
      ],
    );
  }
}

/// A job that waits for a yes or a no.
class OfferTicket extends StatelessWidget {
  const new(this.job, {required this.unit, this.isCalm = false, super.key});

  final Job job;
  final Unit unit;

  /// It can wait, and something else on the page has the colour.
  final bool isCalm;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final type = context.type;
    final soft = type.body.copyWith(color: context.colors.inkSoft);
    final booking = job.booking;
    final place = context.placeName(booking.place);
    final metres = roadMetres(LatLng(unit.lat, unit.lng), LatLng(booking.place.lat, booking.place.lng));
    final service = context.local(booking.service.name);
    return NTicket(
      stub: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Row(
              children: [
                NBadge(words.newJob),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: booking.answerBy == null
                      ? const SizedBox()
                      : Align(alignment: AlignmentDirectional.centerEnd, child: AnswerGauge(booking.answerBy!)),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.x2),
          Pressable(
            onPressed: () => context.open('${Paths.jobs}/${booking.id}'),
            label: context.two(service, place),
            link: true,
            radius: Radii.pic,
            builder: (context, state) => Row(
              children: [
                NPic(booking.service.icon, size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(service, style: type.title),
                      // "0 m" is what a computer would say.
                      Text(metres < 100 ? place : context.two(place, context.format.distance(metres)), style: soft),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const NIcon(NIcons.clock, size: 24),
              const SizedBox(width: 9),
              Expanded(child: Text(context.promiseOf(booking), style: type.heading.tabular)),
            ],
          ),
        ],
      ),
      pay: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Space.x2,
            children: [
              Text(context.format.money(booking.totalFils), style: type.title.tabular),
              Text(words.toCollectVat, style: soft),
            ],
          ),
          const SizedBox(height: 14),
          AnswerButtons(job, isCalm: isCalm),
        ],
      ),
    );
  }
}

/// The job that is under way, with its next step where the thumb is.
class _NowCard extends StatelessWidget {
  const new(this.job, {required this.isPanel, required this.isCalm});

  final Job job;
  final bool isPanel;

  /// Something else on the page is more urgent and has the colour.
  final bool isCalm;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _JobRow(job),
        const SizedBox(height: Space.x2),
        NextStep(job, look: isCalm ? ButtonLook.ink : ButtonLook.sun),
      ],
    );
    const padding = EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x4, Space.x4);
    return isPanel ? NCard.sunken(padding: padding, child: content) : NCard(padding: padding, child: content);
  }
}

class _JobRow extends StatelessWidget {
  const new(this.job, {this.isSelected = false});

  final Job job;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final row = NRow(
      title: context.local(job.booking.service.name),
      subtitle: context.whereAndWho(job.booking),
      leading: NPic(job.booking.service.icon),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.timeOfJob(job), style: context.type.strong.tabular),
          const SizedBox(width: Space.x1),
          const NIcon(NIcons.forward, size: 18, tone: IconTone.bold),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 9),
      onPressed: isSelected ? null : () => context.open('${Paths.jobs}/${job.id}'),
    );
    if (!isSelected) return row;
    return Semantics(
      selected: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.colors.sunken, borderRadius: BorderRadius.circular(Radii.bubble)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x2),
          child: row,
        ),
      ),
    );
  }
}

/// What is over stands paler, with a tick, or with the reason why it was not done.
class _PastRow extends StatelessWidget {
  const new(this.job, {required this.isSelected});

  final Job job;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final isDone = job.state == BookingState.done;
    return Pressable(
      onPressed: isSelected ? null : () => context.open('${Paths.jobs}/${job.id}'),
      selected: isSelected ? true : null,
      radius: Radii.field,
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            const SizedBox(width: 6),
            DecoratedBox(
              decoration: BoxDecoration(
                color: isDone ? colors.goodMist : colors.sunken,
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: NIcon(
                    isDone ? NIcons.check : NIcons.close,
                    size: 20,
                    tone: IconTone.bold,
                    color: isDone ? colors.good : colors.inkSoft,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 19),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.local(job.booking.service.name), style: type.strong.copyWith(color: colors.inkSoft)),
                  Text(
                    isDone ? context.whereAndWho(job.booking) : context.lineOfJob(job),
                    style: type.small.copyWith(color: colors.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.x3),
            Text(context.timeOfJob(job), style: type.strong.copyWith(color: colors.inkSoft).tabular),
          ],
        ),
      ),
    );
  }
}

/// Somebody in the office has taken the unit off duty: until when, and why.
class _OffDuty extends StatelessWidget {
  const new(this.unit);

  final Unit unit;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final until = unit.offUntil!;
    final time = context.isToday(until)
        ? context.format.time24(until)
        : context.two(context.format.dayShort(until), context.format.time24(until));
    final reason = (unit.offReason ?? '').trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: NCard.sunken(
        padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 13),
        child: Row(
          children: [
            const NIcon(NIcons.prohibit, size: 24),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(words.offDutyUntil(time), style: context.type.strong.tabular),
                  Text(
                    reason.isEmpty ? words.offDutyText : reason,
                    style: context.type.small.copyWith(color: context.colors.inkSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nothing to do: where to wait for the next one.
class _Empty extends ConsumerWidget {
  const new(this.unit, {required this.isToday, required this.isPanel, required this.isOff});

  final Unit unit;
  final bool isToday;
  final bool isPanel;
  final bool isOff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final area = ref.watch(placesProvider).value?.areaAt(LatLng(unit.lat, unit.lng));
    final text = !isToday
        ? null
        : isOff
        ? words.offDutyText
        : area == null
        ? null
        : words.jobsEmptyText(context.local(area.name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.x2),
        // In a wide window the map lies beside the panel.
        if (isToday && !isPanel)
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.card),
            child: SizedBox(height: 250, child: DayMap(unit: unit)),
          ),
        const SizedBox(height: Space.x6),
        Text(isToday ? words.jobsEmpty : words.jobsEmptyDay, textAlign: TextAlign.center, style: context.type.heading),
        if (text != null) ...[
          const SizedBox(height: Space.x1),
          Text(
            text,
            textAlign: TextAlign.center,
            style: context.type.body.copyWith(color: context.colors.inkSoft),
          ),
        ],
      ],
    );
  }
}

class _Bones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => NBones(
    label: context.words.loading,
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: Space.x4),
        NBone(height: 14, radius: 9),
        SizedBox(height: Space.x8),
        NBone(height: 210, radius: Radii.card),
        SizedBox(height: Space.x6),
        NBone(height: 56, radius: Radii.pic),
        SizedBox(height: Space.x3),
        NBone(height: 56, radius: Radii.pic),
      ],
    ),
  );
}
