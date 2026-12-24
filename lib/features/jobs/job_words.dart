import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/job.dart';

/// What the pages of a technician say about a job. The people who work with it read 24 hours.
extension JobWords on BuildContext {
  /// What the button of a step says.
  String stepOf(JobStep step) => switch (step) {
    JobStep.accept => words.accept,
    JobStep.decline => words.decline,
    JobStep.depart => words.stepLeave,
    JobStep.arrive => words.stepArrive,
    JobStep.start => words.stepStart,
    JobStep.finish => words.stepFinish,
    JobStep.fail => words.couldNotFinish,
    JobStep.release => words.cannotGoOn,
    JobStep.other => '',
  };

  /// "Be there by 18:48", and for a visit that was planned its window, with the day when that is not today.
  String promiseOf(Booking booking) {
    if (booking.kind != BookingKind.scheduled) return words.beThereBy(format.time24(booking.dueAt));
    final window = format.window24(booking.windowStart, booking.windowEnd);
    return isToday(booking.windowStart) ? window : two(format.day(booking.windowStart), window);
  }

  bool isToday(DateTime instant) {
    final (day, now) = (Format.dubai(instant), Format.now());
    return (day.year, day.month, day.day) == (now.year, now.month, now.day);
  }

  /// The line below the name of the place. [eta] is when the van will be there, [now] what the server calls now.
  String lineOfJob(Job job, {DateTime? eta, DateTime? now}) {
    final booking = job.booking;
    switch (job.state) {
      case BookingState.enRoute when eta != null:
        final spare = booking.dueAt.difference(eta);
        final minutes = Duration(minutes: (spare.inSeconds.abs() / 60).floor());
        final hand = spare.isNegative && minutes > Duration.zero
            ? words.gaugeLate(format.duration(minutes))
            : words.gaugeLeft(format.duration(spare.isNegative ? Duration.zero : minutes));
        return two(words.beThereBy(format.time24(booking.dueAt)), hand);
      case BookingState.arrived when job.arrivedAt != null:
        return words.hereSince(format.time24(job.arrivedAt!));
      case BookingState.working when job.startedAt != null:
        return words.workingSince(format.time24(job.startedAt!));
      case BookingState.done when job.finishedAt != null:
        return two(stateOf(BookingState.done), format.time24(job.finishedAt!));
      case BookingState.notDone:
        final reason = reasonOf(booking.endReason ?? job.waiting.lastOrNull?.reason);
        return reason == null ? stateOf(BookingState.notDone) : two(stateOf(BookingState.notDone), reason);
      case BookingState.assigned || BookingState.accepted || BookingState.enRoute:
        return promiseOf(booking);
      case final state:
        return stateOf(state);
    }
  }

  /// "Barsha Heights, Priya Raman".
  String whereAndWho(Booking booking) => two(placeName(booking.place), local(booking.customer.name));

  /// What a row of the day shows at its end: when it was finished, when the van will be there, else when it begins.
  String timeOfJob(Job job) => format.time24(
    job.finishedAt ??
        (job.state == BookingState.enRoute ? job.booking.etaAt : job.arrivedAt) ??
        (job.booking.kind == BookingKind.scheduled ? job.booking.windowStart : job.booking.dueAt),
  );
}
