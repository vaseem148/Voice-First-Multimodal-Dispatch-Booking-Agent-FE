import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EditableText, Scrollable, ScrollableState;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/jobs/day_line.dart';
import 'package:nida_app/features/jobs/day_panel.dart';
import 'package:nida_app/features/jobs/way_there.dart';
import 'package:nida_app/features/media/photo_source.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/outbox.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/fake_media.dart';
import '../support/jobs.dart';
import '../support/pump.dart';
import '../support/stories.dart';

const _job = '/jobs/$offerId';
final String _topic = 'user:${personOf(Role.technician)['id']}';

void main() {
  bool says(WidgetTester tester, String text) => tester.readable.any((it) => it.contains(text));
  Json offer(Json changes) => jobWith(changes);
  final times = jobWith({})['times']! as Json;
  final onTheWay = {
    'state': 'en_route',
    'answer_by': null,
    'eta_at': '2026-12-22T14:14:00Z',
    'times': {...times, 'departed_at': '2026-12-22T14:01:00Z'},
    'can': stepsAllowed(['arrive', 'release']),
  };
  final working = {
    'state': 'working',
    'answer_by': null,
    'eta_at': null,
    'times': {
      ...times,
      'departed_at': '2026-12-22T13:21:00Z',
      'arrived_at': '2026-12-22T13:40:00Z',
      'started_at': '2026-12-22T13:44:00Z',
    },
    'can': stepsAllowed(['finish', 'fail']),
  };

  /// A clock that the test moves on: every tap is later than the one before.
  void story(String name, Future<void> Function(WidgetTester tester, void Function(Duration time) pass) body) =>
      testWidgets(name, (tester) async {
        var now = storyTime;
        await withClock(Clock(() => now), () => body(tester, (time) => now = now.add(time)));
      });

  Future<void> tap(WidgetTester tester, String text, void Function(Duration time) pass) async {
    pass(const Duration(seconds: 2));
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.settle();
  }

  /// A button by its name for screen readers.
  Future<void> press(WidgetTester tester, String label) {
    tester.activate(label);
    return tester.settle();
  }

  List<Object?> steps(FakeApi server) => [for (final call in server.sent('takeStep')) call.body!['step']];

  for (final glance in glances) {
    for (final (name, address, jobs) in [
      ('the day', '/jobs', [...jobsOfExample(), jobLater()]),
      ('an empty day', '/jobs', <Json>[]),
      ('an offer', _job, jobsOfExample()),
      ('on the way', _job, [offer(onTheWay), jobLater()]),
      ('working', _job, [offer(working)]),
      (
        'done',
        _job,
        [
          offer({...working, 'state': 'done', 'proof_note': 'Ice removed', 'can': stepsAllowed([])}),
        ],
      ),
      (
        'gone',
        _job,
        [
          offer({'state': 'confirmed', 'unit': null, 'can': stepsAllowed([])}),
        ],
      ),
    ]) {
      story('$name fits: ${nameOf(glance)}', (tester, _) async {
        await tester.open(
          glance.arabic ? '/ar$address' : address,
          role: Role.technician,
          glance: glance,
          server: JobsServer(jobs: [...jobs]),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  story('an offer that has time until tomorrow does not push the job under way off the screen', (tester, _) async {
    final now = offer({...onTheWay, 'id': 'job-now', 'code': 'ND-207716'});
    Future<(double, double)> open(String answerBy) async {
      final server = JobsServer(
        jobs: [
          now,
          offer({'answer_by': answerBy}),
        ],
      );
      await tester.open('/jobs', role: Role.technician, server: server);
      return (tester.getTopLeft(find.text('Now')).dy, tester.getTopLeft(find.text('Accept')).dy);
    }

    ButtonLook look(String label) => tester.widget<NButton>(find.widgetWithText(NButton, label)).look;

    final (now1, accept1) = await open('2026-12-23T05:30:00Z');
    expect(now1, lessThan(accept1));
    expect((look('I am here'), look('Accept')), (ButtonLook.sun, ButtonLook.ink));

    final (now2, accept2) = await open('2026-12-22T14:09:00Z');
    expect(now2, greaterThan(accept2));
    expect((look('I am here'), look('Accept')), (ButtonLook.ink, ButtonLook.sun));
  });

  story('from the offer to the finished work', (tester, pass) async {
    final server = JobsServer(jobs: [...jobsOfExample(), jobLater()]);
    final app = await tester.open('/jobs', role: Role.technician, server: server);
    expect(says(tester, 'Be there by 18:34'), isTrue);
    expect(says(tester, 'AED 251'), isTrue);
    await tap(tester, 'Accept', pass);
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Accepted'), findsOneWidget);
    expect(says(tester, 'Now'), isTrue);

    await tap(tester, 'I am leaving', pass);
    expect(says(tester, 'Open the navigation?'), isTrue);
    await tap(tester, 'Not now', pass);
    await tap(tester, 'AC not cooling', pass);
    expect(app.address, _job);
    expect(says(tester, 'Be there by 18:34, 19 minutes in hand'), isTrue);

    await tap(tester, 'I am here', pass);
    expect(says(tester, 'Here since 18:05'), isTrue);
    await tap(tester, 'Start working', pass);
    expect(says(tester, 'Working since 18:05'), isTrue);

    await tap(tester, 'Finish', pass);
    expect(says(tester, 'A photo or a note is needed'), isTrue);
    await tester.enterText(find.byType(EditableText), 'Ice removed');
    await tester.settle();
    await tap(tester, 'Done', pass);
    expect(says(tester, 'Done, 18:05'), isTrue);
    expect(says(tester, 'Ice removed'), isTrue);
    expect(steps(server), ['accept', 'depart', 'arrive', 'start', 'finish']);
    expect(server.sent('takeStep').last.body!['note'], 'Ice removed');
  });

  story('two taps on the same place take one step', (tester, pass) async {
    final server = JobsServer(jobs: [offer(onTheWay)]);
    await tester.open(_job, role: Role.technician, server: server);
    await tester.tap(find.text('I am here'));
    await tester.settle();
    // Now the same place says "Start working".
    pass(const Duration(milliseconds: 250));
    await tester.tap(find.text('Start working'));
    await tester.settle();
    expect(steps(server), ['arrive']);
  });

  story('declining asks why, and the sentence goes along', (tester, pass) async {
    final server = JobsServer();
    await tester.open('/jobs', role: Role.technician, server: server);
    await tap(tester, 'Decline', pass);
    await tap(tester, 'The right tools are missing', pass);
    expect(server.sent('takeStep').single.body, containsPair('note', 'The right tools are missing'));
    expect(says(tester, 'New job'), isFalse);
    expect(says(tester, 'This job went to a colleague'), isFalse, reason: 'they know that');
  });

  story('something else has to be written down', (tester, pass) async {
    final server = JobsServer();
    await tester.open('/jobs', role: Role.technician, server: server);
    await tap(tester, 'Decline', pass);
    await tap(tester, 'Something else', pass);
    await tap(tester, 'Decline', pass);
    expect(steps(server), isEmpty);
    await tester.enterText(find.byType(EditableText), 'My shift is over');
    await tester.settle();
    await tap(tester, 'Decline', pass);
    expect(server.sent('takeStep').single.body!['note'], 'My shift is over');
  });

  story('the proof is a photo of the camera', (tester, pass) async {
    final server = JobsServer(jobs: [offer(working)]);
    await tester.open(
      _job,
      role: Role.technician,
      server: server,
      overrides: [photoSourceProvider.overrideWithValue(FakePhotos())],
    );
    await tap(tester, 'Finish', pass);
    await tap(tester, 'Take a photo', pass);
    await tap(tester, 'Done', pass);
    expect(server.sent('uploadPhoto').single.query, {'purpose': 'proof', 'booking_id': offerId});
    expect(server.sent('takeStep').single.body!['photo_ids'], hasLength(1));
    expect(says(tester, 'Done, 18:05'), isTrue);
  });

  story('what was written stays when the sheet is closed by mistake', (tester, pass) async {
    await tester.open(
      _job,
      role: Role.technician,
      server: JobsServer(jobs: [offer(working)]),
    );
    await tap(tester, 'Finish', pass);
    await tester.enterText(find.byType(EditableText), 'Half a sentence');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settle();
    expect(find.byType(EditableText), findsNothing);
    await tap(tester, 'Finish', pass);
    expect(find.text('Half a sentence'), findsOneWidget);
  });

  story('a visit that could not be finished has a reason; the reason is note enough', (tester, pass) async {
    final server = JobsServer(jobs: [offer(working)]);
    await tester.open(_job, role: Role.technician, server: server);
    await press(tester, 'Menu');
    await tap(tester, 'I could not finish', pass);
    await tap(tester, 'I could not finish', pass);
    expect(steps(server), isEmpty, reason: 'no reason yet');
    await tap(tester, 'Nobody was there', pass);
    await tap(tester, 'I could not finish', pass);
    expect(server.sent('takeStep').single.body, {
      'step': 'fail',
      'occurred_at': isA<String>(),
      'end_reason': 'customer_absent',
      'note': 'Nobody was there',
    });
    expect(says(tester, 'Nobody was there'), isTrue);
  });

  story('a breakdown gives the job back, and the page says that it is gone', (tester, pass) async {
    final server = JobsServer(jobs: [offer(onTheWay)]);
    await tester.open(_job, role: Role.technician, server: server);
    await press(tester, 'Menu');
    await tap(tester, 'I cannot go on', pass);
    await tester.enterText(find.byType(EditableText), 'Flat tyre');
    await tester.settle();
    await tap(tester, 'I cannot go on', pass);
    expect(server.sent('takeStep').single.body!['note'], 'Flat tyre');
    expect(says(tester, 'This job went to a colleague'), isTrue);
  });

  story('without a network the work goes on, a line says what waits, and it is sent when the network is back', (
    tester,
    pass,
  ) async {
    final server = JobsServer(jobs: [offer(onTheWay)])..silence('takeStep');
    final app = await tester.open(_job, role: Role.technician, server: server);
    await tap(tester, 'I am here', pass);
    await tap(tester, 'Start working', pass);
    expect(says(tester, 'Working since 18:05'), isTrue);
    expect(says(tester, 'Offline: 2 steps wait'), isTrue);
    expect(find.semantics.byLabel('Offline: 2 steps wait'), findsOne, reason: 'a screen reader says it as well');
    server
      ..calls.clear()
      ..on('takeStep', (call) => server.step(offerId, call.body!));
    app.read(reachProvider)
      ..failed()
      ..answered();
    await tester.settle();
    expect(steps(server), ['arrive', 'start']);
    expect(says(tester, 'Offline'), isFalse);
    expect(says(tester, 'Working since 18:05'), isTrue);
  });

  story('a step that comes too late says what the visit is now', (tester, pass) async {
    final server = JobsServer(jobs: [offer(onTheWay)]);
    await tester.open(_job, role: Role.technician, server: server);
    server.change(offerId, {'state': 'cancelled', 'unit': null, 'can': stepsAllowed([])});
    await tap(tester, 'I am here', pass);
    expect(says(tester, 'This is not possible any more. The visit is now: Cancelled.'), isTrue);
    expect(says(tester, 'This visit is cancelled.'), isTrue);
    await tap(tester, 'My day', pass);
    expect(says(tester, 'Today'), isTrue);
  });

  story('who signs out with steps that wait is asked first', (tester, pass) async {
    final server = JobsServer(jobs: [offer(onTheWay)])..silence('takeStep');
    final app = await tester.open('/jobs', role: Role.technician, server: server);
    await tap(tester, 'I am here', pass);
    await press(tester, 'Rashid Karim');
    await tap(tester, 'Sign out', pass);
    expect(says(tester, 'Some steps are not sent yet'), isTrue);
    await tap(tester, 'Stay signed in', pass);
    expect(app.read(outboxProvider).steps, hasLength(1));
    await press(tester, 'Rashid Karim');
    await tap(tester, 'Sign out', pass);
    await tap(tester, 'Sign out', pass);
    expect(server.sent('logout'), hasLength(1));
    expect(app.read(storeProvider).read(Kept.steps), isNull);
  });

  group('while the app is open', () {
    late List<MethodCall> felt;
    setUp(() {
      felt = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          felt.add(call);
          return null;
        },
      );
    });

    story('a new job is felt, heard and said, wherever somebody is', (tester, pass) async {
      final live = FakeLive();
      final server = JobsServer(jobs: [jobsOfExample().first]);
      final app = await tester.open('/settings', role: Role.technician, server: server, live: live);
      bool rings() => felt.any((call) => call.method == 'HapticFeedback.vibrate');
      expect(rings(), isFalse);
      server.jobs.add(offer({}));
      live.tell(_topic, 'job', offer({}));
      await tester.settle();
      expect(rings(), isTrue);
      expect(felt.map((call) => call.method), contains('SystemSound.play'));
      expect(says(tester, 'New job in Barsha Heights'), isTrue);
      await tap(tester, 'Show', pass);
      expect(app.address, _job);
    });

    story('what is there already when the app opens does not ring', (tester, pass) async {
      await tester.open('/jobs', role: Role.technician, server: JobsServer());
      expect(felt.where((call) => call.method == 'HapticFeedback.vibrate'), isEmpty);
    });

    story('a job that somebody else has now, or nobody, goes with a sentence', (tester, pass) async {
      for (final (state, text) in [
        ('confirmed', 'This job went to a colleague'),
        ('cancelled', 'This visit is cancelled.'),
      ]) {
        final live = FakeLive();
        final server = JobsServer();
        await tester.open('/jobs', role: Role.technician, server: server, live: live);
        final lost = server.change(offerId, {'state': state, 'unit': null, 'can': stepsAllowed([])});
        server
          ..jobs.removeWhere((it) => it['id'] == offerId)
          ..answer('getBooking', {'booking': lost, 'events': <Json>[]});
        live.tell(_topic, 'job_gone', {'id': offerId});
        await tester.settle();
        expect(says(tester, text), isTrue, reason: state);
        expect(find.text('Accept'), findsNothing);
      }
    });
  });

  story('nothing lies over the button of the next offer', (tester, pass) async {
    final second = offer({'id': 'job-second', 'code': 'ND-884301'});
    await tester.open(
      '/jobs',
      role: Role.technician,
      server: JobsServer(jobs: [offer({}), second]),
    );
    await tester.settle();
    expect(find.text('Accept'), findsNWidgets(2));
    final said = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
      SystemChannels.accessibility,
      (message) async => said.add(message),
    );
    await tap(tester, 'Accept', pass);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Accepted'), findsNothing);
    expect('$said', contains('Accepted'));
    await tap(tester, 'Accept', pass);
    expect(find.text('Accepted'), findsOneWidget);
  });

  story('nobody leaves too early for a planned visit, and nobody drives to two places', (tester, pass) async {
    // It begins at 20:00: from 18:30 on.
    await tester.open(
      '/jobs/job-later',
      role: Role.technician,
      server: JobsServer(jobs: [jobLater()]),
    );
    expect(says(tester, 'From 18:30'), isTrue);
    await tap(tester, 'I am leaving', pass);
    expect(says(tester, 'Open the navigation?'), isFalse);
    pass(const Duration(minutes: 25));
    await tester.pump(const Duration(seconds: 15));
    expect(says(tester, 'From 18:30'), isFalse);

    await tester.open(
      '/jobs/job-later',
      role: Role.technician,
      server: JobsServer(jobs: [offer(onTheWay), jobLater()]),
    );
    pass(const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 15));
    expect(says(tester, 'Now, Barsha Heights'), isTrue);
  });

  story('the time to answer runs in minutes and at the end in seconds; at zero the offer stays', (tester, pass) async {
    await tester.open('/jobs', role: Role.technician, server: JobsServer());
    expect(find.text('10'), findsOneWidget);
    pass(const Duration(minutes: 8));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('89'), findsOneWidget);
    pass(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
  });

  story('other days: a week back and two weeks ahead, and no further', (tester, pass) async {
    final server = JobsServer();
    await tester.open('/jobs', role: Role.technician, server: server);
    for (var i = 0; i < 14; i++) {
      await press(tester, 'The next day');
    }
    expect(server.sent('getMyDay').last.query, {'day': '2027-01-05'});
    expect(() => tester.activate('The next day'), throwsStateError, reason: 'nobody plans further');
    for (var i = 0; i < 21; i++) {
      await press(tester, 'The day before');
    }
    expect(server.sent('getMyDay').last.query, {'day': '2026-12-15'});
    expect(() => tester.activate('The day before'), throwsStateError);
  });

  story('beside an open job the day stays where it was scrolled to, and so on the way back', (tester, _) async {
    final jobs = [for (var i = 0; i < 24; i++) jobLater(id: 'job-$i')];
    const glance = (arabic: false, dark: false, size: wide, text: 1.0);
    // Only the list that can be seen: the day lies under the page of the job.
    double offset() {
      final list = find.descendant(of: find.byType(DayPanel), matching: find.byType(Scrollable)).first;
      return tester.state<ScrollableState>(list).position.pixels;
    }

    Future<double> scroll(double by) async {
      await tester.drag(find.byType(DayPanel), Offset(0, by));
      await tester.settle();
      return offset();
    }

    var app = await tester.open(
      '/jobs',
      role: Role.technician,
      glance: glance,
      server: JobsServer(jobs: jobs),
    );
    final first = await scroll(-400);
    expect(first, greaterThan(300));
    app.router.go('/jobs/job-9');
    await tester.settle();
    expect(offset(), first);
    final second = await scroll(150);
    expect(second, lessThan(first));
    app.router.go('/jobs');
    await tester.settle();
    expect(offset(), second);

    // Opened with the address of a job: the day under it was never seen before.
    app = await tester.open(
      '/jobs/job-9',
      role: Role.technician,
      glance: glance,
      server: JobsServer(jobs: jobs),
    );
    expect(offset(), 0);
    final third = await scroll(-400);
    app.router.go('/jobs');
    await tester.settle();
    expect(offset(), third);
    expect(tester.takeException(), isNull);
  });

  story('the maps are chosen once', (tester, pass) async {
    final store = MemoryStore();
    final app = await tester.open(
      _job,
      role: Role.technician,
      server: JobsServer(jobs: [offer(onTheWay)]),
      store: store,
    );
    await tap(tester, 'Navigate', pass);
    await tap(tester, 'Waze', pass);
    expect(app.read(mapsAppProvider), MapsApp.waze);
    expect(store.read(Kept.maps), 'waze');
    await tap(tester, 'Navigate', pass);
    expect(says(tester, 'Which maps do you use?'), isFalse);
  });

  test('the addresses that lead to a place', () {
    final place = Booking.fromJson(jobWith({})).place;
    expect(
      '${MapsApp.google.wayTo(place)}',
      'https://www.google.com/maps/dir/?api=1&destination=25.0969%2C55.1772&travelmode=driving',
    );
    expect('${MapsApp.apple.wayTo(place)}', 'https://maps.apple.com/?daddr=25.0969%2C55.1772&dirflg=d');
    expect('${MapsApp.waze.wayTo(place)}', 'https://waze.com/ul?ll=25.0969%2C55.1772&navigate=yes');
  });

  test('the line of a day covers the shift and what was done outside of it', () {
    JobsOfDay day(Json unit, List<Json> jobs) => JobsOfDay.of(
      unit: Unit.fromJson(unitWith(unit)),
      date: DateTime.utc(2026, 12, 22),
      jobs: [for (final job in jobs) Job(Booking.fromJson(job))],
    );
    List<int> hours(JobsOfDay day) => [for (final mark in DayLine.marksOf(DayLine.hoursOf(day)!)) mark.hour];
    // 12:00 to 22:00 in Dubai.
    expect(hours(day({}, [])), [12, 15, 18, 22]);
    expect(hours(day({}, [jobLater(from: '2026-12-22T18:30:00Z')])), [12, 15, 18, 21, 0]);
    // The shift of another day says nothing about this one.
    const other = {'shift_start': '2026-12-23T08:00:00Z', 'shift_end': '2026-12-23T18:00:00Z'};
    expect(DayLine.hoursOf(day(other, [])), isNull);
    expect(hours(day(other, [jobLater()])), [20, 21]);
  });
}
