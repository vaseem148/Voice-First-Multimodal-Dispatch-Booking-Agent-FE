import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/merge.dart';
import 'package:nida_app/state/picture_shelf.dart';
import 'package:uuid/uuid.dart';

/// A step that the server did not take, and why.
@immutable
final class StepRefused {
  const new(this.step, this.refusal);

  final StepTaken step;
  final Refused refusal;
}

/// What the technician has done on this device and what became of it.
@immutable
final class Outbox {
  const new({this.steps = const [], this.isStuck = false, this.known = const {}, this.refused});

  /// On their way to the server, in the order in which they were taken.
  final List<StepTaken> steps;

  /// The last attempt had no answer: they wait.
  final bool isStuck;

  /// The jobs as the server has answered to the steps. A page that has loaded them earlier has older ones.
  final Map<String, Booking> known;

  /// The last step that the server did not take.
  final StepRefused? refused;

  Job job(Booking booking) => Job(newer(known[booking.id], booking), [
    for (final step in steps)
      if (step.bookingId == booking.id) step,
  ]);
}

final outboxProvider = NotifierProvider<OutboxState, Outbox>(OutboxState.new);

/// Takes the steps of a technician. With one touch a step is done: it stands on the page at once, is written down on this device, and goes to the server as soon
/// as there is a network, with the time at which it was taken. One after the other, in order; a closed app goes on when it is opened again.
class OutboxState extends Notifier<Outbox> {
  static const List<Duration> _pauses = [Duration(seconds: 5), Duration(seconds: 15), Duration(minutes: 1)];

  /// Two touches of the same job that come faster are one: below the finger the button has another word by then.
  static const _breath = Duration(milliseconds: 700);

  /// The server believes nothing that is older. Late is better than lost.
  static const _oldest = Duration(hours: 11, minutes: 58);

  String? _me;

  /// Steps of other people who have used this device and will come back.
  List<Json> _others = const [];

  /// Whoever is sending right now. Another one takes over when somebody else signs in.
  Object? _worker;
  Timer? _retry;
  int _failures = 0;

  /// By how much the clock of this device is ahead, once the server has complained.
  Duration _ahead = Duration.zero;
  ({String job, DateTime at})? _last;

  Api get _api => ref.read(apiProvider);
  Store get _store => ref.read(storeProvider);
  PictureShelf get _shelf => ref.read(pictureShelfProvider);

  @override
  Outbox build() {
    _me = ref.watch(sessionProvider.select((me) => me?.role == Role.technician ? me?.id : null));
    _worker = null;
    _failures = 0;
    if (_me == null) return const Outbox();
    final signs = Listenable.merge([ref.watch(reachProvider), ref.watch(liveProvider).status])..addListener(_isBack);
    ref.onDispose(() {
      signs.removeListener(_isBack);
      _retry?.cancel();
      _worker = null;
    });
    final steps = _read();
    if (steps.isNotEmpty) Future.microtask(_work).ignore();
    return Outbox(steps: steps);
  }

  /// Something has been heard of the server: no reason to wait any longer.
  void _isBack() {
    final isHere = !ref.read(reachProvider).isLost || ref.read(liveProvider).status.value == LiveStatus.open;
    if (state.isStuck && isHere) _work().ignore();
  }

  /// Takes a step. False when it was the second tap of the same finger, or when the step does not fit the job any more.
  bool take(Booking booking, JobStep step, {EndReason? reason, String? note, List<PhotoFile> photos = const []}) {
    final now = clock.now().toUtc();
    final last = _last;
    if (last != null && last.job == booking.id && now.difference(last.at) < _breath) return false;
    if (!state.job(booking).steps.contains(step)) return false;
    _last = (job: booking.id, at: now);
    final pictures = <ProofPicture>[];
    for (final photo in photos) {
      final name = const Uuid().v4();
      _shelf.put(name, photo.bytes);
      pictures.add((name: name, type: photo.type, id: null));
    }
    final taken = StepTaken(
      bookingId: booking.id,
      step: step,
      at: now,
      reason: reason,
      note: (note ?? '').trim().isEmpty ? null : note!.trim(),
      pictures: pictures,
    );
    _keep([...state.steps, taken]);
    // Somebody is at work here: worth trying again soon.
    _failures = 0;
    _work().ignore();
    return true;
  }

  /// Throws away what the server does not know: somebody signs out and wants it so.
  void forget() {
    _worker = null;
    _retry?.cancel();
    _dropPictures(state.steps);
    _keep(const []);
  }

  Future<void> _work() async {
    if (_worker != null || state.steps.isEmpty) return;
    final worker = _worker = Object();
    bool isStill() => identical(_worker, worker);
    _retry?.cancel();
    while (isStill() && state.steps.isNotEmpty) {
      final step = state.steps.first;
      try {
        final booking = await _send(step, isStill);
        if (!isStill()) return;
        _failures = 0;
        _dropPictures([step]);
        _keep(state.steps.sublist(1), known: booking);
      } on NoAnswer {
        if (isStill()) _wait();
        return;
      } on Refused catch (refusal) {
        if (!isStill()) return;
        if (_passes(refusal)) {
          _wait(refusal.retryAfter);
          return;
        }
        await _giveUp(step, refusal, isStill);
      }
    }
    if (isStill()) _worker = null;
  }

  /// The server is there and cannot do it just now, or the session has to be renewed first.
  static bool _passes(Refused refusal) =>
      refusal.problem.status == 401 || refusal.problem.status == 429 || refusal.problem.status >= 500;

  void _wait([Duration? time]) {
    _worker = null;
    _retry?.cancel();
    _retry = Timer(time ?? _pauses[min(_failures++, _pauses.length - 1)], () => _work().ignore());
    state = Outbox(steps: state.steps, isStuck: true, known: state.known, refused: state.refused);
  }

  Future<Booking> _send(StepTaken step, bool Function() isStill) async {
    final pictures = [...step.pictures];
    for (final (i, picture) in step.pictures.indexed) {
      if (picture.id != null) continue;
      final bytes = await _shelf.read(picture.name);
      if (bytes == null) continue;
      final photo = await _api.uploadPhoto(
        purpose: PhotoPurpose.proof,
        bookingId: step.bookingId,
        bytes: bytes,
        contentType: picture.type,
      );
      pictures[i] = (name: picture.name, type: picture.type, id: photo.id);
      // What has arrived is not sent again when the network breaks at the next one.
      if (isStill()) {
        _keep([
          step.withPictures([...pictures]),
          ...state.steps.sublist(1),
        ]);
      }
    }
    final ids = [for (final picture in pictures) ?picture.id];
    Future<Booking> send() => _api.takeStep(
      id: step.bookingId,
      body: TakeStepRequest(
        step: step.step,
        occurredAt: _timeOf(step),
        endReason: step.reason,
        note: step.note,
        photoIds: ids.isEmpty ? null : ids,
      ),
    );
    try {
      return await send();
    } on Refused catch (refusal) {
      if (refusal.field('occurred_at') == null) rethrow;
      // The clock of this device is wrong. A position carries the time of the server.
      final asked = clock.now().toUtc();
      final track = await _api.trackBooking(id: step.bookingId);
      _ahead = asked.difference(track.at);
      return await send();
    }
  }

  DateTime _timeOf(StepTaken step) {
    final oldest = clock.now().toUtc().subtract(_oldest);
    return (step.at.isBefore(oldest) ? oldest : step.at).subtract(_ahead);
  }

  /// The world has changed meanwhile. This step and what was built on it go, and the page gets the job as it is now.
  Future<void> _giveUp(StepTaken step, Refused refusal, bool Function() isStill) async {
    Booking? now;
    try {
      now = (await _api.getBooking(id: step.bookingId)).booking;
    } on Failure {
      // The pages ask for it again by themselves.
    }
    if (!isStill()) return;
    final (gone, rest) = (
      state.steps.where((it) => it.bookingId == step.bookingId),
      state.steps.where((it) => it.bookingId != step.bookingId),
    );
    _dropPictures(gone);
    _keep([...rest], known: now, refused: StepRefused(step, refusal));
  }

  void _dropPictures(Iterable<StepTaken> steps) {
    for (final step in steps) {
      for (final picture in step.pictures) {
        _shelf.drop(picture.name);
      }
    }
  }

  void _keep(List<StepTaken> steps, {Booking? known, StepRefused? refused}) {
    state = Outbox(
      steps: steps,
      isStuck: state.isStuck && known == null && refused == null && steps.isNotEmpty,
      known: known == null ? state.known : {...state.known, known.id: newer(state.known[known.id], known)},
      refused: refused ?? state.refused,
    );
    final all = [
      ..._others,
      for (final step in steps) {'user': _me, ...step.toJson()},
    ];
    _store.write(Kept.steps, all.isEmpty ? null : jsonEncode(all));
  }

  List<StepTaken> _read() {
    _others = const [];
    final text = _store.read(Kept.steps);
    if (text == null) return const [];
    try {
      final all = [for (final it in jsonDecode(text) as List) it as Json];
      _others = [
        for (final it in all)
          if (it['user'] != _me) it,
      ];
      final own = [
        for (final it in all)
          if (it['user'] == _me) StepTaken.fromJson(it),
      ];
      return _shelf.remembers ? own : [for (final step in own) ?_withoutLost(step)];
    } on Object {
      // Written by another version of the app, or broken. Nobody can read it, and the app has to start.
      _store.write(Kept.steps, null);
      return const [];
    }
  }

  /// A browser that was closed has forgotten the pictures. Without them the work is finished with its note, or it is not finished yet.
  static StepTaken? _withoutLost(StepTaken step) {
    final sent = [
      for (final picture in step.pictures)
        if (picture.id != null) picture,
    ];
    if (step.step == JobStep.finish && step.note == null && sent.isEmpty) return null;
    return step.withPictures(sent);
  }
}
