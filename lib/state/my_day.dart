import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show AsyncNotifierProviderFamily, ProviderFamily;
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/l10n/format.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/merge.dart';
import 'package:nida_app/state/outbox.dart';

/// The jobs of a unit on one day. Null is today, whatever day that is by now.
final AsyncNotifierProviderFamily<MyDayState, MyDay, DateTime?> myDayProvider = AsyncNotifierProvider.autoDispose
    .family(MyDayState.new);

/// The same with the steps that the server does not know yet, in the groups of the page.
final ProviderFamily<AsyncValue<JobsOfDay>, DateTime?> jobsOfDayProvider = Provider.autoDispose.family((ref, day) {
  final outbox = ref.watch(outboxProvider);
  return ref
      .watch(myDayProvider(day))
      .whenData((it) => JobsOfDay.of(unit: it.unit, date: it.day, jobs: it.jobs.map(outbox.job)));
});

/// The jobs that some list has shown in this session. The page of a job begins with them.
final _seenProvider = Provider<Map<String, Booking>>((ref) {
  ref.watch(sessionProvider.select((me) => me?.id));
  return {};
});

/// Loads a day and keeps it up to date with the topic `user:<id>`: a job comes as a whole, or it is gone.
class MyDayState extends AsyncNotifier<MyDay> {
  new(this.day);

  final DateTime? day;

  Future<MyDay>? _loading;

  /// What was heard while an answer was on its way: the answer may be older.
  final List<MyDay Function(MyDay day)> _meanwhile = [];

  @override
  Future<MyDay> build() {
    final me = ref.watch(sessionProvider.select((me) => me?.id));
    _meanwhile.clear();
    final following = ref.watch(liveProvider).follow(Topic('user:$me', ask: look, event: _event));
    ref.onDispose(following.close);
    return _load();
  }

  Future<MyDay> _load() => _loading ??= _read().whenComplete(() => _loading = null);

  Future<MyDay> _read() async {
    final fresh = await ref.read(apiProvider).getMyDay(day: day);
    final known = state.value;
    final loaded = known == null ? fresh : _with(fresh, fresh.jobs.over(known.jobs));
    final now = _meanwhile.fold(loaded, (day, change) => change(day));
    _meanwhile.clear();
    _remember(now);
    return now;
  }

  void _remember(MyDay day) {
    final seen = ref.read(_seenProvider);
    for (final job in day.jobs) {
      seen[job.id] = job;
    }
  }

  /// Asks how the day looks by now. What is on the screen stays when nobody answers.
  Future<void> look() async {
    try {
      final day = await _load();
      if (ref.mounted) state = AsyncData(day);
    } on Failure catch (failure, trace) {
      if (ref.mounted && !state.hasValue) state = AsyncError(failure, trace);
    }
  }

  void again() => ref.invalidateSelf();

  void _event(String event, Json payload) {
    switch (event) {
      case 'job':
        final job = Booking.fromJson(payload);
        final isNew = state.value?.jobs.withId(job.id) == null;
        _change((day) => _with(day, _belongs(job, day.day) ? day.jobs.merged(job) : day.jobs.without(job.id)));
        // Where it stands between the others, and what the unit does now, only the server knows.
        if (isNew) look().ignore();
      case 'job_gone':
        final id = Gone.fromJson(payload).id;
        final job = state.value?.jobs.withId(id);
        _change((day) => _with(day, day.jobs.without(id)));
        look().ignore();
        if (day == null && job != null) ref.read(goneJobProvider.notifier).find(job).ignore();
    }
  }

  void _change(MyDay Function(MyDay day) change) {
    if (_loading != null) _meanwhile.add(change);
    if (state.value case final day?) _remember((state = AsyncData(change(day))).requireValue);
  }

  static MyDay _with(MyDay day, List<Booking> jobs) => MyDay(unit: day.unit, day: day.day, jobs: jobs);

  /// The jobs of a day, and everything from before that is still open.
  static bool _belongs(Booking job, DateTime day) {
    final start = Format.dubai(job.windowStart);
    final date = DateTime.utc(start.year, start.month, start.day);
    return date == DateTime.utc(day.year, day.month, day.day) || (date.isBefore(day) && !job.state.isOver);
  }
}

/// The last job that the unit has lost without giving it back, as it is now: cancelled, or with somebody else.
final goneJobProvider = NotifierProvider<GoneJob, Booking?>(GoneJob.new);

class GoneJob extends Notifier<Booking?> {
  @override
  Booking? build() {
    ref.watch(sessionProvider.select((me) => me?.id));
    return null;
  }

  Future<void> find(Booking job) async {
    final unit = job.unit?.id;
    // Somebody has given it back here: that is no news.
    if (unit == null || !ref.read(outboxProvider).job(job).isWith(unit)) return;
    try {
      final now = (await ref.read(apiProvider).getBooking(id: job.id)).booking;
      if (ref.mounted) state = now;
    } on Failure {
      if (ref.mounted) state = job;
    }
  }
}

/// One job of the technician, with the place of the own van while it drives.
final AsyncNotifierProviderFamily<JobPageState, Visit, String> jobProvider = AsyncNotifierProvider.autoDispose.family(
  JobPageState.new,
);

class JobPageState extends AsyncNotifier<Visit> {
  new(this.id);

  final String id;

  Future<Visit>? _loading;

  /// What was heard before the first answer was there.
  Booking? _early;

  Api get _api => ref.read(apiProvider);

  @override
  FutureOr<Visit> build() {
    final me = ref.watch(sessionProvider.select((me) => me?.id));
    final following = ref.watch(liveProvider).follow(Topic('user:$me', ask: _ask, event: _event));
    ref.onDispose(following.close);
    final known = ref.read(_seenProvider)[id];
    if (known == null) return _load();
    // The list knows it already: nobody waits, not even without a network.
    Future.microtask(_ask).ignore();
    return Visit(booking: known);
  }

  Future<Visit> _load() => _loading ??= _read().whenComplete(() => _loading = null);

  Future<Visit> _read() async {
    final detail = await _api.getBooking(id: id);
    var visit = Visit(booking: detail.booking, events: detail.events);
    if (visit.state == BookingState.enRoute) visit = visit.withTrack(await _track(), clock.now());
    if (_early case final early?) visit = visit.withBooking(early);
    return visit.over(state.value);
  }

  Future<Track?> _track() async {
    try {
      return await _api.trackBooking(id: id);
    } on Failure {
      // The next look will find it.
      return null;
    }
  }

  Future<void> _ask() async {
    try {
      final visit = await _load();
      if (ref.mounted) state = AsyncData(visit.over(state.value));
    } on Failure catch (failure, trace) {
      if (ref.mounted && !state.hasValue) state = AsyncError(failure, trace);
    }
  }

  void _event(String event, Json payload) {
    switch (event) {
      case 'job' when payload['id'] == id:
        final job = Booking.fromJson(payload);
        final visit = state.value;
        if (visit == null) {
          _early = newer(_early, job);
        } else {
          state = AsyncData(visit.withBooking(job));
        }
      case 'job_gone' when payload['id'] == id:
        // Cancelled, or with somebody else by now: the server says which.
        _ask().ignore();
    }
  }

  /// Where the own van is now. The page asks for it while it drives.
  Future<void> look() async {
    final track = await _track();
    if (!ref.mounted || track == null) return;
    if (state.value case final visit?) state = AsyncData(visit.withTrack(track, clock.now()));
  }

  void again() => ref.invalidateSelf();
}
