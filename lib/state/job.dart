import 'package:flutter/foundation.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/booking.dart';

/// A picture of finished work. It has a name on this device, and an id as soon as the server has it.
typedef ProofPicture = ({String name, String type, String? id});

/// Something that a technician has done, until the server knows it.
@immutable
final class StepTaken {
  const new({
    required this.bookingId,
    required this.step,
    required this.at,
    this.reason,
    this.note,
    this.pictures = const [],
  });

  factory fromJson(Json json) => StepTaken(
    bookingId: json['booking_id']! as String,
    step: JobStep.read(json['step']),
    at: DateTime.parse(json['occurred_at']! as String),
    reason: json['end_reason'] == null ? null : EndReason.read(json['end_reason']),
    note: json['note'] as String?,
    pictures: [
      for (final it in json['pictures']! as List)
        if (it case {'name': final String name, 'type': final String type, 'id': final String? id})
          (name: name, type: type, id: id),
    ],
  );

  final String bookingId;
  final JobStep step;

  /// When it was done, by the clock of this device.
  final DateTime at;
  final EndReason? reason;
  final String? note;
  final List<ProofPicture> pictures;

  StepTaken withPictures(List<ProofPicture> pictures) =>
      StepTaken(bookingId: bookingId, step: step, at: at, reason: reason, note: note, pictures: pictures);

  Json toJson() => {
    'booking_id': bookingId,
    'step': step.code,
    'occurred_at': at.toIso8601String(),
    'end_reason': reason?.code,
    'note': note,
    'pictures': [
      for (final it in pictures) {'name': it.name, 'type': it.type, 'id': it.id},
    ],
  };
}

/// A job as its technician sees it: what the server says, and after that the steps that were taken here and are still on their way to it.
@immutable
final class Job {
  const new(this.booking, [this.waiting = const []]);

  final Booking booking;

  /// In the order in which they were taken.
  final List<StepTaken> waiting;

  String get id => booking.id;

  BookingState get state => waiting.isEmpty
      ? booking.state
      : switch (waiting.last.step) {
          JobStep.accept => BookingState.accepted,
          JobStep.depart => BookingState.enRoute,
          JobStep.arrive => BookingState.arrived,
          JobStep.start => BookingState.working,
          JobStep.finish => BookingState.done,
          JobStep.fail => BookingState.notDone,
          // Somebody else will be looked for.
          JobStep.decline || JobStep.release => BookingState.confirmed,
          JobStep.other => booking.state,
        };

  /// What can be done now. The server says it; for a state that it does not know yet the phone knows what comes next.
  List<JobStep> get steps => waiting.isEmpty
      ? booking.can.steps
      : switch (state) {
          BookingState.accepted => const [JobStep.depart, JobStep.release],
          BookingState.enRoute => const [JobStep.arrive, JobStep.release],
          BookingState.arrived => const [JobStep.start, JobStep.fail],
          BookingState.working => const [JobStep.finish, JobStep.fail],
          _ => const [],
        };

  /// The one step that leads on: the big button.
  JobStep? get next => switch (steps) {
    final steps when steps.contains(JobStep.accept) => JobStep.accept,
    final steps when steps.contains(JobStep.depart) => JobStep.depart,
    final steps when steps.contains(JobStep.arrive) => JobStep.arrive,
    final steps when steps.contains(JobStep.start) => JobStep.start,
    final steps when steps.contains(JobStep.finish) => JobStep.finish,
    _ => null,
  };

  DateTime? get departedAt => _taken(JobStep.depart) ?? booking.times.departedAt;
  DateTime? get arrivedAt => _taken(JobStep.arrive) ?? booking.times.arrivedAt;
  DateTime? get startedAt => _taken(JobStep.start) ?? booking.times.startedAt;
  DateTime? get finishedAt => _taken(JobStep.finish) ?? _taken(JobStep.fail) ?? booking.times.finishedAt;

  DateTime? _taken(JobStep step) {
    for (final it in waiting) {
      if (it.step == step) return it.at;
    }
    return null;
  }

  /// Nobody sets off earlier than this for a visit that was planned. Null when one can leave at once.
  DateTime? get leaveFrom =>
      booking.kind == BookingKind.scheduled ? booking.windowStart.subtract(const Duration(minutes: 90)) : null;

  bool canLeaveAt(DateTime time) => !(leaveFrom?.isAfter(time) ?? false);

  /// When the work at the place begins and ends, or did: as far as it is known, else as it is planned.
  ({DateTime from, DateTime to}) get span {
    final planned = booking.kind == BookingKind.scheduled ? booking.windowStart : booking.dueAt;
    final from = arrivedAt ?? booking.etaAt ?? planned;
    final to = finishedAt ?? from.add(Duration(minutes: booking.durationMin));
    return (from: from, to: to.isBefore(from) ? from : to);
  }

  /// Whether the unit still has it. It is gone as soon as somebody gives it back here.
  bool isWith(String unitId) =>
      booking.unit?.id == unitId &&
      booking.state != BookingState.cancelled &&
      !waiting.any((it) => it.step == JobStep.decline || it.step == JobStep.release);
}

/// The jobs of one day in the groups in which the page shows them.
@immutable
final class JobsOfDay {
  factory of({required Unit unit, required DateTime date, required Iterable<Job> jobs}) {
    final own = [
      for (final job in jobs)
        if (job.isWith(unit.id)) job,
    ];
    List<Job> where(bool Function(BookingState state) fits, int Function(Job a, Job b) order) => [
      for (final job in own)
        if (fits(job.state)) job,
    ]..sort(order);
    return JobsOfDay._(
      unit: unit,
      date: date,
      offers: where(
        (state) => state == BookingState.assigned,
        (a, b) => (a.booking.answerBy ?? a.booking.dueAt).compareTo(b.booking.answerBy ?? b.booking.dueAt),
      ),
      open: where(
        (state) => state != BookingState.assigned && !state.isOver,
        (a, b) => a.state.isUnderWay != b.state.isUnderWay
            ? (a.state.isUnderWay ? -1 : 1)
            : a.span.from.compareTo(b.span.from),
      ),
      over: where((state) => state.isOver, (a, b) => b.span.to.compareTo(a.span.to)),
    );
  }

  const new _({required this.unit, required this.date, required this.offers, required this.open, required this.over});

  final Unit unit;
  final DateTime date;

  /// Waiting for an answer; the one that has to be answered first stands first.
  final List<Job> offers;

  /// Accepted, in the order of the work.
  final List<Job> open;

  /// The last one first.
  final List<Job> over;

  bool get isEmpty => offers.isEmpty && open.isEmpty && over.isEmpty;
  List<Job> get all => [...offers, ...open, ...over];

  /// The job that is under way, else the first one for which it is time to leave.
  Job? nowAt(DateTime time) => switch (open.firstOrNull) {
    final first? when first.state.isUnderWay || (first.next == JobStep.depart && first.canLeaveAt(time)) => first,
    _ => null,
  };

  List<Job> laterAt(DateTime time) => nowAt(time) == null ? open : open.sublist(1);

  /// An offer that has more time for its answer than this does not come before the job that is being done.
  static const patience = Duration(hours: 1);

  /// The offers that come before everything else: all of them, but while a job is under way only those whose time runs out.
  List<Job> urgentOffersAt(DateTime time) {
    if (!(open.firstOrNull?.state.isUnderWay ?? false)) return offers;
    bool isShort(DateTime? until) => until != null && until.difference(time) <= patience;
    return [
      for (final job in offers)
        if (isShort(job.booking.answerBy)) job,
    ];
  }
}
