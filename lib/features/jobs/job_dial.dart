import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/trip_times.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/jobs/job_words.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/job.dart';

/// The dial that the customer sees, from the other side: how long it is to the place, and when the van has left and will be there. It goes on without a network,
/// because the van does.
class JobDial extends StatelessWidget {
  const new(this.job, this.visit, {this.radius = 112, super.key});

  final Job job;

  /// What is known about the way.
  final Visit visit;
  final double radius;

  /// Who has given it back or finished it has no way any more.
  static bool isFor(Job job) => switch (job.state) {
    BookingState.assigned ||
    BookingState.accepted ||
    BookingState.enRoute ||
    BookingState.arrived ||
    BookingState.working => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) => Ticking(builder: _dial);

  Widget _dial(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final booking = job.booking;
    final (left, here) = (job.departedAt, job.arrivedAt);
    DialEnd end(String label, DateTime at) => (label: label, time: format.time24(at));
    final isThere = job.state == BookingState.arrived || job.state == BookingState.working;
    final eta = visit.etaAt;
    final label = context.two(context.placeName(booking.place), context.lineOfJob(job, eta: eta));
    if (isThere) {
      return ArrivalDial(
        look: DialLook.here,
        label: label,
        radius: radius,
        left: left == null ? null : end(words.dialLeft, left),
        here: here == null ? null : end(words.dialHere, here),
      );
    }
    if (job.state != BookingState.enRoute && booking.kind == BookingKind.scheduled) {
      final (:day, :month) = format.dayParts(booking.windowStart);
      return ArrivalDial(look: DialLook.planned, label: label, radius: radius, figure: day, caption: month);
    }
    if (eta == null) return ArrivalDial(look: DialLook.driving, label: label, radius: radius);
    final times = TripTimes(now: visit.now, eta: eta, departed: left);
    return ArrivalDial(
      look: DialLook.driving,
      label: label,
      radius: radius,
      share: times.share,
      figure: format.number(times.minutes),
      caption: words.minutesCaption(times.minutes),
      left: left == null ? null : end(words.dialLeft, left),
      here: end(words.dialHere, eta),
    );
  }
}
