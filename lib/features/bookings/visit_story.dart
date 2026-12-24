import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';

enum StoryPoint { past, now, ahead }

/// One point of the history of a visit, or of what is still to come.
@immutable
final class StoryStep {
  const new(this.text, {this.at, this.detail, this.point = StoryPoint.past});

  final String text;
  final String? detail;
  final DateTime? at;
  final StoryPoint point;

  StoryStep get current => StoryStep(text, at: at, detail: detail, point: StoryPoint.now);
}

/// What has happened with a visit, and what will: the list that a customer reads. That a job was offered to somebody, or given back, is not their business.
List<StoryStep> storyOf(BuildContext context, Visit visit) {
  final booking = visit.booking;
  final words = context.words;
  final format = context.format;
  String who(BookingEvent event) =>
      context.firstName(event.actorName ?? booking.unit?.name ?? const LocalText(en: '', ar: ''));
  final past = [
    for (final event in visit.events)
      ...switch (event.kind) {
        BookingEventKind.confirmed => [StoryStep(words.historyBooked, at: event.at)],
        BookingEventKind.accepted => [StoryStep(words.historyAccepted(who(event)), at: event.at)],
        BookingEventKind.enRoute => [StoryStep(words.historyOnTheWay, at: event.at)],
        BookingEventKind.arrived => [StoryStep(words.historyArrived, at: event.at)],
        BookingEventKind.working => [StoryStep(words.historyWorking, at: event.at)],
        BookingEventKind.done => [StoryStep(words.historyDone, at: event.at)],
        BookingEventKind.notDone => [
          StoryStep(
            words.historyNotDone,
            at: event.at,
            detail: context.reasonOf(EndReason.read(event.details['reason'])),
          ),
        ],
        BookingEventKind.cancelled => [
          StoryStep(words.historyCancelled, at: event.at, detail: _cancelled(context, event.details)),
        ],
        BookingEventKind.rescheduled => [_moved(context, event)],
        BookingEventKind.changed => [StoryStep(words.historyChanged, at: event.at)],
        BookingEventKind.spedUp => [StoryStep(words.historySpedUp, at: event.at)],
        BookingEventKind.assigned || BookingEventKind.released || BookingEventKind.other => const <StoryStep>[],
      },
  ];
  if (booking.state.isOver || past.isEmpty) return past;
  final starts = StoryStep(
    words.historyStarts(context.local(booking.service.name), format.duration(Duration(minutes: booking.durationMin))),
    point: StoryPoint.ahead,
  );
  final track = visit.track;
  final (from, to) = switch (track) {
    Track(:final etaFrom?, :final etaTo?) => (etaFrom, etaTo),
    _ => (booking.windowStart, booking.windowEnd),
  };
  final window = format.between(from, to);
  return [
    ...past.take(past.length - 1),
    past.last.current,
    if (booking.state.isAhead || booking.state == BookingState.enRoute)
      StoryStep(
        words.historyArrives(window),
        at: booking.state == BookingState.enRoute ? visit.etaAt : null,
        point: StoryPoint.ahead,
      ),
    if (booking.state != BookingState.working) starts,
  ];
}

String? _cancelled(BuildContext context, Json details) => switch (details['fee_fils']) {
  final int fee when fee > 0 => context.words.feeOf(context.format.money(fee)),
  _ => null,
};

StoryStep _moved(BuildContext context, BookingEvent event) {
  final format = context.format;
  final to = switch (event.details['to']) {
    final String text => DateTime.parse(text),
    _ => event.at,
  };
  // A window is always two hours long.
  final window = format.window(to, to.add(const Duration(hours: 2)));
  return StoryStep(context.words.historyMoved(format.dayShort(to), window), at: event.at);
}

/// The history as a line of points: what is done is ink, the sun is now, what is still to come is open.
class VisitStory extends StatelessWidget {
  const new(this.steps, {this.staff = false, super.key});

  final List<StoryStep> steps;

  /// The staff reads 24 hours.
  final bool staff;

  @override
  Widget build(BuildContext context) {
    final format = context.format;
    // The room for the times grows with the letters.
    final times = MediaQuery.textScalerOf(context).scale(46).clamp(46.0, 74.0);
    DateTime? before;
    final rows = <Widget>[];
    for (final (i, step) in steps.indexed) {
      final at = step.at;
      // Hours alone would mislead when the visit was booked on another day.
      final day = at != null && !_sameDay(at, before ?? clock.now()) ? format.dayShort(at) : null;
      if (at != null) before = at;
      rows.add(
        _StoryRow(
          step: step,
          time: at == null ? null : (staff ? format.time24(at) : format.timeShort(at)),
          detail: [?day, ?step.detail].join(' · '),
          times: times,
          next: i + 1 < steps.length ? steps[i + 1].point : null,
        ),
      );
    }
    return Column(children: rows);
  }

  static bool _sameDay(DateTime a, DateTime b) {
    final (first, second) = (Format.dubai(a), Format.dubai(b));
    return first.year == second.year && first.month == second.month && first.day == second.day;
  }
}

class _StoryRow extends StatelessWidget {
  const new({required this.step, required this.time, required this.detail, required this.times, required this.next});

  final StoryStep step;
  final String? time;
  final String detail;
  final double times;
  final StoryPoint? next;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final ahead = step.point == StoryPoint.ahead;
    final line = type.body.copyWith(
      fontSize: 15.5,
      fontWeight: step.point == StoryPoint.now ? FontWeight.w700 : null,
      color: ahead ? colors.inkSoft : null,
    );
    return MergeSemantics(
      child: CustomPaint(
        painter: _LinePainter(
          colors: colors,
          point: step.point,
          open: step.point != StoryPoint.past || next == StoryPoint.ahead,
          last: next == null,
          at: times + 13,
          middle: MediaQuery.textScalerOf(context).scale(line.fontSize! * line.height!) / 2,
          rtl: context.isArabic,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: times,
              child: Text(
                time ?? '',
                maxLines: 1,
                style: type.small
                    .copyWith(
                      fontSize: 14,
                      height: line.height! * 15.5 / 14,
                      fontWeight: FontWeight.w600,
                      color: colors.inkSoft,
                    )
                    .tabular,
              ),
            ),
            const SizedBox(width: 30),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: next == null ? 0 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(step.text, style: line),
                    if (detail.isNotEmpty) Text(detail, style: type.small.copyWith(color: colors.inkSoft)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const new({
    required this.colors,
    required this.point,
    required this.open,
    required this.last,
    required this.at,
    required this.middle,
    required this.rtl,
  });

  final NidaColors colors;
  final StoryPoint point;

  /// The way to the next point has not been gone yet.
  final bool open;
  final bool last;

  /// Where the line runs, counted from the start of the row, and how far below the edge of the row the point stands.
  final double at;
  final double middle;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final x = rtl ? size.width - at : at;
    final centre = Offset(x, middle);
    if (!last) {
      final (from, to) = (middle + 11, size.height + middle - 11);
      if (open) {
        final dot = Paint()..color = colors.lineStrong;
        for (var y = from; y <= to; y += 6.5) {
          canvas.drawCircle(Offset(x, y), 1.4, dot);
        }
      } else {
        canvas.drawLine(
          Offset(x, from - 4),
          Offset(x, math.max(from, to + 4)),
          Paint()
            ..color = colors.ink
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    switch (point) {
      case StoryPoint.past:
        canvas.drawCircle(centre, 7, Paint()..color = colors.ink);
      case StoryPoint.now:
        canvas
          ..drawCircle(centre, 12, Paint()..color = colors.sun.withValues(alpha: .24))
          ..drawCircle(centre, 7, Paint()..color = colors.sun);
      case StoryPoint.ahead:
        canvas.drawCircle(
          centre,
          5.75,
          Paint()
            ..color = colors.lineStrong
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      colors != old.colors ||
      point != old.point ||
      open != old.open ||
      last != old.last ||
      at != old.at ||
      middle != old.middle ||
      rtl != old.rtl;
}
