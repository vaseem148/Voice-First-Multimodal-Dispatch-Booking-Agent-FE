import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';

/// What happened to a booking, the newest first: when, what, and who did it or why.
class History extends StatelessWidget {
  const new(this.events, {super.key});

  final List<BookingEvent> events;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final all = events.reversed.toList();
    return Column(
      children: [
        for (final (index, event) in all.indexed)
          MergeSemantics(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 48 * MediaQuery.textScalerOf(context).scale(1),
                    child: Text(
                      context.format.time24(event.at),
                      style: type.small.copyWith(color: colors.inkSoft).tabular,
                    ),
                  ),
                  SizedBox(
                    width: 22,
                    child: CustomPaint(
                      size: const Size(22, double.infinity),
                      painter: _Rope(
                        line: colors.lineStrong,
                        dot: index == 0 ? colors.ink : colors.lineStrong,
                        last: index == all.length - 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _title(context, event),
                            style: type.small.copyWith(fontWeight: FontWeight.w600, color: colors.ink),
                          ),
                          if (_detail(context, event) case final detail?)
                            Text(detail, style: type.small.copyWith(color: colors.inkSoft)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static String _title(BuildContext context, BookingEvent event) {
    final words = context.words;
    final details = event.details;
    final unit = '\u2066${details['unit'] ?? ''}\u2069';
    final who = event.actorName == null ? words.roleTechnician : context.local(event.actorName!);
    return switch (event.kind) {
      BookingEventKind.confirmed => words.historyBooked,
      BookingEventKind.assigned => words.historyOffered(unit),
      BookingEventKind.released => words.historyReleased(unit),
      BookingEventKind.accepted => words.historyAccepted(who),
      BookingEventKind.enRoute => words.onTheWay,
      BookingEventKind.arrived => words.historyArrived,
      BookingEventKind.working => words.historyWorking,
      BookingEventKind.done => words.historyDone,
      BookingEventKind.notDone => words.historyNotDone,
      BookingEventKind.cancelled => words.historyCancelled,
      BookingEventKind.rescheduled => switch (DateTime.tryParse('${details['to']}')) {
        final to? => words.historyMoved(context.format.dayShort(to), context.format.time24(to)),
        null => words.outcomeRescheduled,
      },
      BookingEventKind.changed => words.historyChanged,
      BookingEventKind.spedUp => words.historySpedUp,
      BookingEventKind.other => words.somethingElse,
    };
  }

  static String? _detail(BuildContext context, BookingEvent event) {
    final words = context.words;
    final format = context.format;
    final details = event.details;
    final parts = <String?>[
      switch (event.kind) {
        BookingEventKind.assigned => switch (details['method']) {
          'nearest' => words.foundNearest,
          'plan' => words.foundPlan,
          'manual' => words.foundManual,
          _ => null,
        },
        BookingEventKind.released => switch (details['reason']) {
          'declined' => words.releasedDeclined,
          'no_answer' => words.releasedNoAnswer,
          'unit_off' => words.releasedUnitOff,
          'better_plan' => words.releasedBetterPlan,
          'dispatcher' => words.releasedByPerson,
          'breakdown' => words.releasedBreakdown,
          _ => null,
        },
        BookingEventKind.notDone || BookingEventKind.cancelled => context.reasonOf(EndReason.read(details['reason'])),
        _ => null,
      },
      switch (details['travel_min']) {
        final int minutes => words.timeAway(format.duration(Duration(minutes: minutes))),
        _ => null,
      },
      switch (details['fee_fils']) {
        final int fee when fee > 0 => words.feeOf(format.money(fee)),
        _ => null,
      },
      // Who did it, where that is not said already.
      switch (event.kind) {
        BookingEventKind.accepted => null,
        _ => switch (event.actorName) {
          final name? => context.local(name),
          null => event.actor == BookingEventActor.agent ? words.appName : null,
        },
      },
      switch (details['note']) {
        final String note when note.isNotEmpty => note,
        _ => null,
      },
    ].nonNulls;
    return parts.isEmpty ? null : parts.join(context.comma);
  }
}

class _Rope extends CustomPainter {
  const new({required this.line, required this.dot, required this.last});

  final Color line;
  final Color dot;
  final bool last;

  @override
  void paint(Canvas canvas, Size size) {
    const at = Offset(11, 10);
    if (!last) {
      canvas.drawLine(
        at + const Offset(0, 8),
        Offset(11, size.height + 2),
        Paint()
          ..color = line
          ..strokeWidth = 1.5,
      );
    }
    canvas.drawCircle(at, 4, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_Rope old) => old.line != line || old.dot != dot || old.last != last;
}
