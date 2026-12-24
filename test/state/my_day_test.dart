import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/my_day.dart';
import 'package:nida_app/state/outbox.dart';

import '../support/examples.dart';
import '../support/fake_live.dart';
import '../support/jobs.dart';
import '../support/states.dart';
import '../support/stories.dart';

final String _topic = 'user:${Examples.of('Me')['id']}';

void main() {
  late JobsServer server;
  late FakeLive live;
  late ProviderContainer app;

  setUp(() {
    server = JobsServer(jobs: [...jobsOfExample(), jobLater()]);
    live = FakeLive();
    app = states(server: server, live: live, role: Role.technician);
  });

  JobsOfDay day() => app.read(jobsOfDayProvider(null)).requireValue;
  List<String> codes(Iterable<Job> jobs) => [for (final job in jobs) job.booking.code];
  Future<void> open() {
    app.listen(jobsOfDayProvider(null), (_, _) {});
    return arrive();
  }

  void atStory(String name, Future<void> Function() body) => test(name, () => withClock(Clock.fixed(storyTime), body));

  atStory('a day in its groups: what wants an answer, what comes, what is done', () async {
    await open();
    expect(codes(day().offers), ['ND-418820']);
    expect(codes(day().open), ['ND-207715']);
    expect(codes(day().over), ['ND-164093']);
    // It begins at 20:00: nobody leaves before 18:30, and it is five past six.
    expect(day().nowAt(storyTime), isNull);
    expect(day().nowAt(DateTime.utc(2026, 12, 22, 14, 30))?.booking.code, 'ND-207715');
    expect(day().laterAt(DateTime.utc(2026, 12, 22, 14, 30)), isEmpty);
  });

  test('while a job is under way only an offer whose time runs out comes before it', () {
    final now = DateTime.utc(2026, 12, 22, 14, 5);
    List<String> urgent(String state, DateTime? answerBy) {
      final jobs = [
        jobWith({'id': 'job-now', 'code': 'ND-207716', 'state': state, 'answer_by': null}),
        jobWith({'answer_by': answerBy?.toIso8601String()}),
      ];
      final day = MyDay.fromJson({...Examples.answer('getMyDay')! as Json, 'jobs': jobs});
      final all = [for (final job in day.jobs) Job(job)];
      return codes(JobsOfDay.of(unit: day.unit, date: now, jobs: all).urgentOffersAt(now));
    }

    final hour = now.add(const Duration(hours: 1));
    expect(urgent('en_route', hour), ['ND-418820']);
    expect(urgent('en_route', hour.add(const Duration(seconds: 1))), isEmpty);
    expect(urgent('en_route', null), isEmpty);
    // Nobody is on the way yet: what waits for an answer comes first, however long it may wait.
    expect(urgent('accepted', null), ['ND-418820']);
  });

  atStory('a step moves a job into its next group before the server knows it', () async {
    await open();
    final held = server.hold('takeStep');
    app.read(outboxProvider.notifier).take(Booking.fromJson(server.job(offerId)), JobStep.accept);
    expect(day().offers, isEmpty);
    expect(day().nowAt(storyTime)?.booking.code, 'ND-418820', reason: 'urgent: one can leave at once');
    expect(codes(day().laterAt(storyTime)), ['ND-207715']);
    held.complete(server.step(offerId, {'step': 'accept', 'occurred_at': '2026-12-22T14:05:11Z'}));
    await arrive();
    expect(codes(day().open), ['ND-418820', 'ND-207715']);
  });

  atStory('a job that is given back is gone at once and stays away', () async {
    await open();
    app
        .read(outboxProvider.notifier)
        .take(Booking.fromJson(server.job(offerId)), JobStep.decline, note: 'Too far away');
    expect(day().offers, isEmpty);
    await arrive();
    expect(day().offers, isEmpty);
  });

  atStory('a new offer comes by itself, and one that has gone goes', () async {
    server.jobs.removeWhere((it) => it['id'] == offerId);
    await open();
    expect(day().offers, isEmpty);
    server.jobs.add(jobWith({}));
    live.tell(_topic, 'job', jobWith({}));
    expect(codes(day().offers), ['ND-418820']);
    await arrive();
    server.jobs.removeWhere((it) => it['id'] == offerId);
    live.tell(_topic, 'job_gone', {'id': offerId});
    expect(day().offers, isEmpty);
    await arrive();
    expect(day().offers, isEmpty);
  });

  atStory('what comes while the answer is on its way is not lost, and what goes does not come back', () async {
    final held = server.hold('getMyDay');
    app.listen(jobsOfDayProvider(null), (_, _) {});
    await arrive();
    live
      ..tell(_topic, 'job_gone', {'id': offerId})
      ..tell(_topic, 'job', jobLater(id: 'job-new'));
    held.complete({...Examples.answer('getMyDay')! as Json, 'jobs': jobsOfExample()});
    await arrive();
    expect(day().offers, isEmpty);
    expect([for (final job in day().open) job.id], ['job-new']);
  });

  atStory('a job of tomorrow does not get into the list of today', () async {
    await open();
    live.tell(_topic, 'job', jobLater(id: 'job-tomorrow', from: '2026-12-23T06:00:00Z', to: '2026-12-23T08:00:00Z'));
    expect(day().all.map((it) => it.id), isNot(contains('job-tomorrow')));
    // One minute to midnight in Dubai is still today, midnight is not.
    live.tell(_topic, 'job', jobLater(id: 'job-late', from: '2026-12-22T19:59:00Z', to: '2026-12-22T21:59:00Z'));
    expect(day().all.map((it) => it.id), contains('job-late'));
    live.tell(
      _topic,
      'job',
      jobLater(id: 'job-late', from: '2026-12-22T20:00:00Z', to: '2026-12-22T22:00:00Z')..['version'] = 4,
    );
    expect(day().all.map((it) => it.id), isNot(contains('job-late')));
  });

  atStory(
    'without an answer the day stays as it was; without anything it is an error that can be tried again',
    () async {
      await open();
      server.silence('getMyDay');
      await app.read(myDayProvider(null).notifier).look();
      expect(codes(day().offers), ['ND-418820']);
      app.listen(jobsOfDayProvider(DateTime.utc(2026, 12, 23)), (_, _) {});
      await arrive();
      expect(app.read(jobsOfDayProvider(DateTime.utc(2026, 12, 23))).error, isA<NoAnswer>());
      server.answer('getMyDay', Examples.answer('getMyDay'));
      app.read(myDayProvider(DateTime.utc(2026, 12, 23)).notifier).again();
      await arrive();
      expect(server.sent('getMyDay').last.query, {'day': '2026-12-23'});
      expect(app.read(jobsOfDayProvider(DateTime.utc(2026, 12, 23))).hasValue, isTrue);
    },
  );

  group('one job', () {
    Visit visit(String id) => app.read(jobProvider(id)).requireValue;

    atStory('is there at once when the day knows it, even without a network', () async {
      await open();
      server.silence('getBooking');
      app.listen(jobProvider(offerId), (_, _) {});
      expect(visit(offerId).booking.code, 'ND-418820');
      await arrive();
      expect(visit(offerId).booking.code, 'ND-418820');
    });

    atStory('says what became of it when it has gone', () async {
      app.listen(jobProvider(offerId), (_, _) {});
      await arrive();
      server.change(offerId, {'state': 'cancelled', 'unit': null, 'can': stepsAllowed([])});
      live.tell(_topic, 'job_gone', {'id': offerId});
      await arrive();
      expect(visit(offerId).state, BookingState.cancelled);
    });

    atStory('knows where the own van is while it drives, and keeps that when nobody answers', () async {
      server.change(offerId, {
        'state': 'en_route',
        'eta_at': '2026-12-22T14:14:00Z',
        'can': stepsAllowed(['arrive']),
      });
      app.listen(jobProvider(offerId), (_, _) {});
      await arrive();
      expect(visit(offerId).van, isNotNull);
      server.silence('trackBooking');
      await app.read(jobProvider(offerId).notifier).look();
      expect(visit(offerId).van, isNotNull);
    });
  });
}
