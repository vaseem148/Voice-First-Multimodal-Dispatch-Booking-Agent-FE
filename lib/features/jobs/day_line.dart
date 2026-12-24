import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/job.dart';

/// How a job lies on the line of the day.
enum _Piece { done, asked, planned }

/// The day as a line from the start to the end of the shift: what is done is ink, what waits for an answer is dashed, what comes later has an outline, the sun is
/// now. The lists below say the same in words, so screen readers skip it.
class DayLine extends StatelessWidget {
  const new(this.day, {required this.ground, super.key});

  final JobsOfDay day;

  /// The colour that lies behind it.
  final Color ground;

  /// The hours that the line covers, by the clock on the wall in Dubai: the shift, and whatever was done outside of it. Null on a day without both.
  static ({DateTime from, DateTime to})? hoursOf(JobsOfDay day) {
    final date = DateTime.utc(day.date.year, day.date.month, day.date.day);
    final shift = switch (day.unit) {
      Unit(:final shiftStart?, :final shiftEnd?) => (from: Format.dubai(shiftStart), to: Format.dubai(shiftEnd)),
      _ => null,
    };
    final isThatDay = shift != null && DateTime.utc(shift.from.year, shift.from.month, shift.from.day) == date;
    // What is left over from days before has no place on this line.
    final spans = [
      for (final job in day.all)
        if (!Format.dubai(job.span.to).isBefore(date)) job.span,
    ];
    final starts = [if (isThatDay) shift.from, for (final it in spans) _latest(Format.dubai(it.from), date)];
    final ends = [if (isThatDay) shift.to, for (final it in spans) Format.dubai(it.to)];
    if (starts.isEmpty) return null;
    final from = starts.reduce((a, b) => a.isBefore(b) ? a : b);
    final to = ends.reduce(_latest);
    final first = DateTime.utc(from.year, from.month, from.day, from.hour);
    final last = DateTime.utc(to.year, to.month, to.day, to.hour + (to.minute > 0 ? 1 : 0));
    return (from: first, to: last.isAfter(first) ? last : first.add(const Duration(hours: 1)));
  }

  static DateTime _latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  /// The hours that get a number: at most five, and the last one is always the end.
  static List<DateTime> marksOf(({DateTime from, DateTime to}) hours, {int atMost = 5}) {
    final all = hours.to.difference(hours.from).inHours;
    final step = const [1, 2, 3, 4, 6, 8, 12].firstWhere((it) => all / it <= atMost - 1, orElse: () => 24);
    return [
      for (var hour = 0; hour < all; hour += step)
        if (hour == 0 || all - hour >= step * .75) hours.from.add(Duration(hours: hour)),
      hours.to,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final hours = hoursOf(day);
    if (hours == null) return const SizedBox(height: Space.x3);
    final rtl = context.isArabic;
    final style = context.type.tiny.copyWith(fontWeight: FontWeight.w600, color: context.colors.inkSoft).tabular;
    double share(DateTime wall) =>
        wall.difference(hours.from).inSeconds / math.max(1, hours.to.difference(hours.from).inSeconds);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth;
          final marks = marksOf(hours, atMost: wide < 330 || MediaQuery.textScalerOf(context).scale(10) > 13 ? 3 : 5);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: Space.x2),
              Ticking(
                every: const Duration(seconds: 20),
                builder: (context) => CustomPaint(
                  size: Size(wide, 20),
                  painter: _LinePainter(
                    colors: context.colors,
                    ground: ground,
                    rtl: rtl,
                    now: share(Format.dubai(clock.now())),
                    pieces: [
                      for (final job in day.all)
                        (
                          from: share(Format.dubai(job.span.from)),
                          to: share(Format.dubai(job.span.to)),
                          look: job.state.isOver
                              ? _Piece.done
                              : job.state == BookingState.assigned
                              ? _Piece.asked
                              : _Piece.planned,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(style.fontSize!) * 1.5,
                width: wide,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (i, mark) in marks.indexed)
                      PositionedDirectional(
                        start: i == marks.length - 1 ? null : wide * share(mark),
                        end: i == marks.length - 1 ? 0 : null,
                        child: FractionalTranslation(
                          translation: i == 0 || i == marks.length - 1 ? Offset.zero : Offset(rtl ? .5 : -.5, 0),
                          child: Text(
                            context.format.time24(mark.subtract(Format.dubaiOffset)),
                            maxLines: 1,
                            style: style,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const new({required this.colors, required this.ground, required this.rtl, required this.now, required this.pieces});

  final NidaColors colors;
  final Color ground;
  final bool rtl;
  final double now;
  final List<({double from, double to, _Piece look})> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    double x(double share) => size.width * (rtl ? 1 - share : share);
    canvas.drawRRect(
      RRect.fromLTRBR(0, middle - 5, size.width, middle + 5, const Radius.circular(9)),
      Paint()..color = colors.sunken,
    );
    final outline = Paint()
      ..color = colors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final piece in pieces) {
      final (a, b) = (x(piece.from.clamp(0, 1)), x(piece.to.clamp(0, 1)));
      // A short job is still something that can be seen.
      final left = math.min(math.min(a, b), size.width - 14);
      final box = RRect.fromLTRBR(
        left,
        middle - 9,
        math.max(math.max(a, b), left + 14),
        middle + 9,
        const Radius.circular(7),
      );
      switch (piece.look) {
        case _Piece.done:
          canvas.drawRRect(box, Paint()..color = colors.ink);
        case _Piece.asked:
          canvas
            ..drawRRect(box, Paint()..color = ground)
            ..drawPath(dashed(Path()..addRRect(box.deflate(1)), dash: 6), outline);
        case _Piece.planned:
          canvas
            ..drawRRect(box, Paint()..color = colors.sheet)
            ..drawRRect(box.deflate(1), outline);
      }
    }
    if (now < 0 || now > 1) return;
    final sun = Offset(x(now), middle);
    canvas
      ..drawCircle(sun, 14, Paint()..color = ground)
      ..drawCircle(sun, 10, Paint()..color = colors.sun);
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
