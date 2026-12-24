import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/outbox.dart';
import 'package:nida_app/state/picture_shelf.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/jobs.dart';
import '../support/stories.dart';

/// A shelf that keeps its pictures when the app is closed, like the files of a phone.
final class _Files implements PictureShelf {
  final Map<String, Uint8List> _files = {};

  @override
  bool get remembers => true;

  @override
  void put(String name, Uint8List bytes) => _files[name] = bytes;

  @override
  Future<Uint8List?> read(String name) async => _files[name];

  @override
  void drop(String name) => _files.remove(name);
}

void main() {
  late JobsServer server;
  late Store store;
  late PictureShelf shelf;

  setUp(() {
    server = JobsServer(jobs: [...jobsOfExample(), jobLater()]);
    store = MemoryStore();
    shelf = _Files();
  });

  ProviderContainer open({String user = 'rashid', PictureShelf? pictures}) {
    final app = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        storeProvider.overrideWithValue(store),
        apiProvider.overrideWithValue(Api(server)),
        apiClientProvider.overrideWithValue(null),
        sessionProvider.overrideWithValue(Me.fromJson(Examples.of('Me', {'id': user, 'role': 'technician'}))),
        liveProvider.overrideWithValue(FakeLive()),
        pictureShelfProvider.overrideWithValue(pictures ?? shelf),
      ],
    );
    addTearDown(app.dispose);
    app.listen(outboxProvider, (_, _) {});
    return app;
  }

  /// Every test runs at the time of the story, and time passes when the test says so.
  void at(String name, void Function(FakeAsync async) body) =>
      test(name, () => fakeAsync(body, initialTime: storyTime));

  Booking offer([Json changes = const {}]) => Booking.fromJson(jobWith(changes));
  Job job(ProviderContainer app, [Booking? booking]) => app.read(outboxProvider).job(booking ?? offer());
  OutboxState box(ProviderContainer app) => app.read(outboxProvider.notifier);
  List<Object?> sent() => [for (final call in server.sent('takeStep')) call.body!['step']];
  final photo = PhotoFile(Uint8List.fromList([0xFF, 0xD8, 0xFF, 1]), 'image/jpeg');

  at('a step stands on the page at once and goes with its time; then the job is as the server says', (async) {
    final app = open();
    final answer = server.hold('takeStep');
    expect(box(app).take(offer(), JobStep.accept), isTrue);
    expect(job(app).state, BookingState.accepted);
    expect(job(app).steps, [JobStep.depart, JobStep.release]);
    async.flushMicrotasks();
    final body = server.sent('takeStep').single.body!;
    expect((body['step'], DateTime.parse(body['occurred_at']! as String)), ('accept', storyTime));
    answer.complete(server.step(offerId, body));
    async.flushMicrotasks();
    expect(app.read(outboxProvider).steps, isEmpty);
    expect(job(app).booking.state, BookingState.accepted);
    expect(store.read(Kept.steps), isNull);
  });

  at('a second tap of the same finger does not take the next step, a later one does', (async) {
    final app = open();
    expect(box(app).take(offer(), JobStep.accept), isTrue);
    async.elapse(const Duration(milliseconds: 300));
    expect(box(app).take(offer(), JobStep.depart), isFalse);
    expect(box(app).take(Booking.fromJson(jobLater()), JobStep.depart), isTrue, reason: 'another job');
    async.elapse(const Duration(milliseconds: 500));
    expect(box(app).take(offer(), JobStep.depart), isTrue);
    async.flushMicrotasks();
    expect(sent(), ['accept', 'depart', 'depart']);
  });

  at('a step that does not fit the job is not taken', (async) {
    final app = open();
    expect(box(app).take(offer(), JobStep.finish), isFalse);
    expect(box(app).take(offer({'can': stepsAllowed([])}), JobStep.accept), isFalse);
    async.flushMicrotasks();
    expect(server.calls, isEmpty);
  });

  at('without a network the steps wait and go in order with their own times when it is back', (async) {
    final app = open();
    server.silence('takeStep');
    box(app).take(offer(), JobStep.accept);
    async.elapse(const Duration(minutes: 2));
    box(app).take(offer(), JobStep.depart);
    async.elapse(const Duration(minutes: 9));
    box(app).take(offer(), JobStep.arrive);
    async.flushMicrotasks();
    expect(job(app).state, BookingState.arrived);
    expect(job(app).departedAt, storyTime.add(const Duration(minutes: 2)));
    expect(app.read(outboxProvider).isStuck, isTrue);
    server
      ..calls.clear()
      ..on('takeStep', (call) => server.step(offerId, call.body!));
    // Any other answer of the server says that the network is back.
    app.read(reachProvider)
      ..failed()
      ..answered();
    async.flushMicrotasks();
    expect(sent(), ['accept', 'depart', 'arrive']);
    expect(
      [for (final call in server.sent('takeStep')) DateTime.parse(call.body!['occurred_at']! as String)],
      [
        for (final minutes in [0, 2, 11]) storyTime.add(Duration(minutes: minutes)),
      ],
    );
    expect(app.read(outboxProvider).steps, isEmpty);
    expect(app.read(outboxProvider).isStuck, isFalse);
    expect(job(app).state, BookingState.arrived);
  });

  at('it tries again by itself after 5, 15 and 60 seconds', (async) {
    final app = open();
    server.silence('takeStep');
    box(app).take(offer(), JobStep.accept);
    async.flushMicrotasks();
    expect(sent(), hasLength(1));
    for (final (seconds, times) in [(4, 1), (1, 2), (14, 2), (1, 3), (59, 3), (1, 4), (59, 4), (1, 5)]) {
      async.elapse(Duration(seconds: seconds));
      expect(sent(), hasLength(times));
    }
  });

  at('an app that was closed goes on where it stopped', (async) {
    final first = open();
    server.silence('takeStep');
    box(first).take(offer(), JobStep.accept);
    box(first).take(Booking.fromJson(jobLater()), JobStep.depart);
    async.flushMicrotasks();
    first.dispose();
    async.elapse(const Duration(hours: 1));
    server
      ..calls.clear()
      ..on('takeStep', (call) => server.step(call.path.split('/')[3], call.body!));
    final second = open();
    expect(job(second).state, BookingState.accepted);
    async.flushMicrotasks();
    expect(sent(), ['accept', 'depart']);
    expect(DateTime.parse(server.sent('takeStep').first.body!['occurred_at']! as String), storyTime);
  });

  at('the steps of somebody else are not sent, and are still there when they come back', (async) {
    server.silence('takeStep');
    final first = open();
    box(first).take(offer(), JobStep.accept);
    async.flushMicrotasks();
    first.dispose();
    final other = open(user: 'yusuf');
    async.flushMicrotasks();
    expect(other.read(outboxProvider).steps, isEmpty);
    box(other).take(Booking.fromJson(jobLater()), JobStep.depart);
    async.flushMicrotasks();
    other.dispose();
    expect(open().read(outboxProvider).steps.single.step, JobStep.accept);
  });

  at('what does not fit any more goes with everything that was built on it; the page learns why', (async) {
    final app = open();
    server.silence('takeStep');
    box(app).take(Booking.fromJson(jobLater()), JobStep.depart);
    async.elapse(const Duration(seconds: 1));
    server.change('job-later', {'state': 'cancelled', 'unit': null, 'can': stepsAllowed([])});
    box(app).take(Booking.fromJson(jobLater()), JobStep.arrive);
    box(app).take(offer(), JobStep.accept);
    server.on('takeStep', (call) => server.step(call.path.split('/')[3], call.body!));
    async.elapse(const Duration(seconds: 5));
    final now = app.read(outboxProvider);
    expect(now.refused?.step.step, JobStep.depart);
    expect(now.refused?.refusal.detail<String>('state'), 'cancelled');
    expect(now.job(Booking.fromJson(jobLater())).state, BookingState.cancelled);
    expect(sent().last, 'accept', reason: 'the other job is not touched');
    expect(now.steps, isEmpty);
  });

  at('pictures go first; one that has arrived is not sent again when the network breaks at the next', (async) {
    final working = jobWith({
      'state': 'working',
      'can': stepsAllowed(['finish', 'fail']),
    });
    server = JobsServer(jobs: [working]);
    final app = open();
    var uploads = 0;
    server.on('uploadPhoto', (call) {
      uploads++;
      if (uploads == 2) throw const NoAnswer();
      return Examples.of('Photo', {'id': 'photo-$uploads'});
    });
    box(app).take(Booking.fromJson(working), JobStep.finish, photos: [photo, photo]);
    async.flushMicrotasks();
    expect(sent(), isEmpty);
    expect(app.read(outboxProvider).isStuck, isTrue);
    async.elapse(const Duration(seconds: 5));
    expect(uploads, 3);
    expect(server.sent('uploadPhoto').first.query, {'purpose': 'proof', 'booking_id': offerId});
    expect(server.sent('takeStep').single.body!['photo_ids'], ['photo-1', 'photo-3']);
  });

  at('a browser that was closed has forgotten the pictures: a note alone is enough, nothing is not', (async) {
    for (final (note, steps) in [('Ice removed', 1), (null, 0)]) {
      store = MemoryStore();
      final working = jobWith({
        'state': 'working',
        'can': stepsAllowed(['finish', 'fail']),
      });
      server = JobsServer(jobs: [working])..silence('uploadPhoto');
      final first = open(pictures: MemoryShelf());
      box(first).take(Booking.fromJson(working), JobStep.finish, note: note, photos: [photo]);
      async.flushMicrotasks();
      first.dispose();
      final second = open(pictures: MemoryShelf());
      expect(job(second, Booking.fromJson(working)).state, steps == 1 ? BookingState.done : BookingState.working);
      async.flushMicrotasks();
      expect(sent(), hasLength(steps));
      async.elapse(const Duration(seconds: 1));
    }
  });

  at('a phone whose clock is wrong asks the server what time it is', (async) {
    final app = open();
    final right = storyTime.subtract(const Duration(minutes: 7));
    server
      ..on('trackBooking', (call) => {...server.track(offerId), 'at': right.toIso8601String()})
      ..on('takeStep', (call) {
        final at = DateTime.parse(call.body!['occurred_at']! as String);
        if (at.difference(right) > const Duration(minutes: 1)) {
          throw FakeApi.refusal(
            ProblemCode.invalid,
            status: 422,
            fields: [
              {'path': '/occurred_at', 'code': 'out_of_range', 'message': 'lies ahead'},
            ],
          );
        }
        return server.step(offerId, call.body!);
      });
    box(app).take(offer(), JobStep.accept);
    async.flushMicrotasks();
    expect(DateTime.parse(server.sent('takeStep').last.body!['occurred_at']! as String), right);
    expect(app.read(outboxProvider).refused, isNull);
    expect(job(app).booking.state, BookingState.accepted);
  });

  at('a step older than the server believes goes with the oldest time that it takes', (async) {
    server.silence('takeStep');
    final app = open();
    box(app).take(offer(), JobStep.accept);
    async
      ..flushMicrotasks()
      ..elapse(const Duration(hours: 13));
    final at = DateTime.parse(server.sent('takeStep').last.body!['occurred_at']! as String);
    expect(clock.now().difference(at), lessThan(const Duration(hours: 12)));
  });

  at('a server that is busy is asked again when it says so, and nothing is lost', (async) {
    final app = open();
    server.refuse('takeStep', ProblemCode.tooManyRequests, status: 429, details: {'retry_after': 20});
    box(app).take(offer(), JobStep.accept);
    async.elapse(const Duration(seconds: 19));
    expect(sent(), hasLength(1));
    expect(app.read(outboxProvider).refused, isNull);
    async.elapse(const Duration(seconds: 1));
    expect(sent(), hasLength(2));
    expect(job(app).state, BookingState.accepted);
  });

  at('who signs out and wants it so leaves nothing behind', (async) {
    final app = open();
    server.silence('takeStep');
    box(app).take(offer(), JobStep.accept);
    async.flushMicrotasks();
    box(app).forget();
    async.elapse(const Duration(minutes: 5));
    expect(sent(), hasLength(1));
    expect(store.read(Kept.steps), isNull);
    expect(job(app).state, BookingState.assigned);
  });

  at('what nobody can read does not keep the app from starting', (async) {
    for (final text in [
      'nonsense',
      jsonEncode({'a': 1}),
      jsonEncode([
        {'user': 'rashid'},
      ]),
    ]) {
      store.write(Kept.steps, text);
      expect(open().read(outboxProvider).steps, isEmpty);
    }
  });
}
