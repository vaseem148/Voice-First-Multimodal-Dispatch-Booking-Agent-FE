import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_jobs.dart';

/// A unit: who and what it is, how its day looks, and whether it works.
class UnitPanel extends ConsumerStatefulWidget {
  const new(this.id, {required this.onClose, required this.onJob, super.key});

  final String id;
  final VoidCallback onClose;
  final ValueChanged<String> onJob;

  @override
  ConsumerState<UnitPanel> createState() => _UnitPanelState();
}

class _UnitPanelState extends ConsumerState<UnitPanel> with Doing {
  DutyChange? _change;

  @override
  void didUpdateWidget(UnitPanel old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _change = null;
      failure = null;
    }
  }

  Future<void> _off(Unit unit) async {
    final answer = await askOffDuty(context);
    if (answer != null) await _set(unit, answer);
  }

  Future<void> _set(Unit unit, SetDutyRequest body) => act('duty', () async {
    final change = await ref.read(apiProvider).setDuty(id: unit.id, body: body);
    if (!mounted) return;
    ref.read(boardProvider.notifier).unitChanged(change.unit);
    setState(() => _change = change);
  });

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final now = ref.watch(boardProvider);
    final unit = now.board?.units[widget.id];
    if (unit == null) {
      return DeskPanel(
        title: words.columnUnit,
        onClose: widget.onClose,
        child: now.board == null
            ? NBones(label: words.loading, child: const SizedBox.shrink())
            : NEmpty(title: words.problemNotFound, icon: NIcons.van),
      );
    }
    final off = unit.duty == UnitDuty.off;
    final day = ref.watch(unitDayProvider(widget.id));
    final phone = unit.phone;
    final change = _change;
    return DeskPanel(
      title: context.local(unit.name),
      onClose: widget.onClose,
      subtitle: Row(
        children: [
          Ltr(unit.code),
          const SizedBox(width: Space.x2),
          Flexible(
            child: NBadge(
              off ? words.offDuty : context.activityOf(unit.activity),
              look: off ? BadgeLook.warn : BadgeLook.plain,
            ),
          ),
        ],
      ),
      trailing: phone == null
          ? null
          : NRound(
              NIcons.phone,
              label: words.callPerson(context.local(unit.name)),
              look: RoundLook.ink,
              onPressed: () => callNumber(context, phone),
            ),
      foot: Padding(
        padding: const EdgeInsets.fromLTRB(14, Space.x2, 14, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (failure case final failure?) ...[FailureNote(failure), const SizedBox(height: Space.x2)],
            if (off)
              NButton(
                words.backOnDuty,
                expand: true,
                busy: doing != null,
                onPressed: () => _set(unit, const SetDutyRequest(offUntil: null)),
              )
            else
              NButton.mist(words.takeOffDuty, expand: true, busy: doing != null, onPressed: () => _off(unit)),
          ],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
        children: [
          Facts([
            Fact(iconOfUnit(unit.kind), context.local(unit.vehicle)),
            Fact(NIcons.receipt, unit.plate, ltr: true),
            if (phone != null) Fact(NIcons.phone, phone, ltr: true),
            if (off && unit.offUntil != null)
              Fact(NIcons.clock, '${words.until} ${format.dayShort(unit.offUntil!)} ${format.time24(unit.offUntil!)}')
            else if (unit.shiftStart != null && unit.shiftEnd != null)
              Fact(NIcons.clock, format.window24(unit.shiftStart!, unit.shiftEnd!)),
          ]),
          if (off && (unit.offReason ?? '').isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 7), child: Fact(NIcons.note, unit.offReason!)),
          const SizedBox(height: Space.x3),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final skill in unit.skills) NBadge(context.skillOf(skill))]),
          if (change != null) _Moved(change, onJob: widget.onJob),
          const SizedBox(height: Space.x5),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(words.today, style: context.type.strong.copyWith(fontSize: 15)),
                ),
              ),
              Text(
                words.jobsCount(unit.jobsToday, format.number(unit.jobsToday)),
                style: context.type.small.copyWith(color: context.colors.inkSoft),
              ),
            ],
          ),
          const SizedBox(height: Space.x3),
          Loaded<List<BookingBrief>>(
            value: day,
            again: () => ref.invalidate(unitDayProvider(widget.id)),
            bones: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NBone(height: 34),
                SizedBox(height: 22),
                NBone(width: 220),
                SizedBox(height: 22),
                NBone(width: 180),
              ],
            ),
            builder: (context, jobs, {required fresh}) => _Day(unit, jobs: jobs, onJob: widget.onJob),
          ),
        ],
      ),
    );
  }
}

/// What became of the jobs of a unit that does not work any more.
class _Moved extends StatelessWidget {
  const new(this.change, {required this.onJob});

  final DutyChange change;
  final ValueChanged<String> onJob;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final type = context.type;
    final without = change.withoutUnit;
    if (change.moved == 0 && without.isEmpty) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.only(top: Space.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (change.moved > 0)
              Text(words.jobsMoved(change.moved, context.format.number(change.moved)), style: type.strong),
            if (without.isNotEmpty) ...[
              Text(
                words.jobsWithoutUnit(without.length, context.format.number(without.length)),
                style: type.strong.copyWith(color: colors.bad),
              ),
              const SizedBox(height: Space.x2),
              Wrap(
                spacing: Space.x2,
                runSpacing: Space.x2,
                children: [
                  for (final job in without)
                    NButton.mist(job.code, size: ButtonSize.small, danger: true, onPressed: () => onJob(job.id)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The day of a unit as a line from the start of the shift to its end, and its jobs below it.
class _Day extends StatelessWidget {
  const new(this.unit, {required this.jobs, required this.onJob});

  final Unit unit;
  final List<BookingBrief> jobs;
  final ValueChanged<String> onJob;

  @override
  Widget build(BuildContext context) {
    final format = context.format;
    final colors = context.colors;
    final type = context.type;
    final start = unit.shiftStart;
    final end = unit.shiftEnd;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (start != null && end != null && end.isAfter(start)) ...[
          ExcludeSemantics(
            child: SizedBox(
              height: 34,
              child: CustomPaint(
                painter: _DayLine(
                  colors: colors,
                  rtl: context.isArabic,
                  start: start,
                  end: end,
                  now: clock.now(),
                  jobs: [
                    for (final job in jobs)
                      (
                        from: job.windowStart,
                        to: job.windowEnd,
                        done: job.state == BookingState.done || job.state == BookingState.notDone,
                        late: job.promise != PromiseLook.ok,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final time in [start, end])
                Text(format.time24(time), style: type.small.copyWith(color: colors.inkSoft).tabular),
            ],
          ),
          const SizedBox(height: Space.x2),
        ],
        if (jobs.isEmpty)
          Text(context.words.unitDayEmpty, style: type.body.copyWith(color: colors.inkSoft))
        else
          for (final job in jobs)
            NRow(
              leading: NPic(iconOfService(job.service), size: 42),
              title: context.local(job.service.name),
              subtitle: '${context.placeOf(job.place)}, ${context.jobState(job.state)}',
              trailing: Text(format.time24(job.windowStart), style: type.strong.tabular),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: Space.x2),
              onPressed: () => onJob(job.id),
            ),
      ],
    );
  }
}

typedef _DayJob = ({DateTime from, DateTime to, bool done, bool late});

class _DayLine extends CustomPainter {
  const new({
    required this.colors,
    required this.rtl,
    required this.start,
    required this.end,
    required this.now,
    required this.jobs,
  });

  final NidaColors colors;
  final bool rtl;
  final DateTime start;
  final DateTime end;
  final DateTime now;
  final List<_DayJob> jobs;

  @override
  void paint(Canvas canvas, Size size) {
    final whole = end.difference(start).inSeconds;
    double x(DateTime at) {
      final share = (at.difference(start).inSeconds / whole).clamp(0.0, 1.0);
      return (rtl ? 1 - share : share) * size.width;
    }

    final middle = size.height / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(0, middle - 3, size.width, middle + 3, const Radius.circular(3)),
      Paint()..color = colors.line,
    );
    for (final job in jobs) {
      final a = x(job.from);
      final b = x(job.to);
      final left = a < b ? a : b;
      final width = (a - b).abs().clamp(10.0, size.width);
      canvas.drawRRect(
        RRect.fromLTRBR(
          left + 1,
          middle - 9,
          (left + width - 1).clamp(0, size.width),
          middle + 9,
          const Radius.circular(9),
        ),
        Paint()
          ..color = job.done
              ? colors.lineStrong
              : job.late
              ? colors.warnMark
              : colors.seaDeep,
      );
    }
    if (now.isAfter(start) && now.isBefore(end)) {
      final at = x(now);
      canvas.drawLine(
        Offset(at, 0),
        Offset(at, size.height),
        Paint()
          ..color = colors.ink
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_DayLine old) => true;
}

/// Asks why a unit stops working and for how long. Null when somebody has thought better of it.
Future<SetDutyRequest?> askOffDuty(BuildContext context) => showNSheet<SetDutyRequest>(
  context,
  title: context.words.takeOffDuty,
  width: 440,
  builder: (context) => const _OffForm(),
);

/// Why a unit stops working, and for how long.
class _OffForm extends StatefulWidget {
  const new();

  @override
  State<_OffForm> createState() => _OffFormState();
}

class _OffFormState extends State<_OffForm> {
  /// The server lets a unit rest for at most two weeks.
  static const _spans = [
    Duration(hours: 1),
    Duration(hours: 3),
    Duration(days: 1),
    Duration(days: 3),
    Duration(days: 7),
    Duration(days: 13, hours: 23),
  ];

  final _reason = TextEditingController();
  Duration _span = _spans.first;
  bool _asked = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _done() {
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _asked = true);
      return;
    }
    Navigator.of(context).pop(SetDutyRequest(offUntil: clock.now().toUtc().add(_span), reason: reason));
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final until = clock.now().add(_span);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NField(
          label: words.reason,
          controller: _reason,
          autofocus: true,
          maxLength: 200,
          error: _asked && _reason.text.trim().isEmpty ? words.fieldMissing : null,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _done(),
        ),
        const SizedBox(height: Space.x2),
        Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          children: [
            for (final reason in [words.offBreak, words.offVan, words.offSick])
              NChip(reason, flat: true, onPressed: () => setState(() => _reason.text = reason)),
          ],
        ),
        const SizedBox(height: Space.x5),
        Text(words.until, style: context.type.strong),
        const SizedBox(height: Space.x2),
        Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          children: [
            for (final span in _spans)
              NChip(
                span.inDays > 0
                    ? words.days((span.inHours / 24).round(), format.number((span.inHours / 24).round()))
                    : words.hours(span.inHours, format.number(span.inHours)),
                flat: true,
                selected: span == _span,
                onPressed: () => setState(() => _span = span),
              ),
          ],
        ),
        const SizedBox(height: Space.x2),
        Text(
          '${format.day(until)}, ${format.time24(until)}',
          style: context.type.small.copyWith(color: context.colors.inkSoft),
        ),
        const SizedBox(height: Space.x5),
        NButton(words.takeOffDuty, expand: true, onPressed: _done),
      ],
    );
  }
}
