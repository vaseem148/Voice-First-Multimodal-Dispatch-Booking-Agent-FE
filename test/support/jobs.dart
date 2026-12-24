import 'package:clock/clock.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/api/call.dart';

import 'examples.dart';
import 'fake_api.dart';
import 'stories.dart';

/// The unit of the examples.
const String unitId = '01975b20-0000-7000-8000-000000000107';

/// The offer of the examples: an urgent visit in Barsha Heights that wants an answer.
const String offerId = '01975b20-0000-7000-8000-000000000808';

/// A server that knows the jobs of one unit and moves them on by the same rules as the real one.
final class JobsServer extends FakeApi {
  new({List<Json>? jobs, this._unit = const {}}) : jobs = jobs ?? jobsOfExample() {
    on(
      'getMyDay',
      (call) => {
        ...Examples.answer('getMyDay')! as Json,
        'unit': unitWith(_unit),
        'jobs': [...this.jobs],
      },
    );
    on('getBooking', (call) => {'booking': job(_id(call)), 'events': <Json>[]});
    on('trackBooking', (call) => track(_id(call)));
    on('takeStep', (call) => step(_id(call), call.body!));
  }

  final List<Json> jobs;
  final Json _unit;

  static String _id(Call<Object?> call) => call.path.split('/')[3];

  Json job(String id) => jobs.firstWhere((it) => it['id'] == id);

  /// The job changes on the server, with a new version.
  Json change(String id, Json changes) {
    final at = jobs.indexWhere((it) => it['id'] == id);
    return jobs[at] = {...jobs[at], ...changes, 'version': (jobs[at]['version']! as int) + 1};
  }

  Json track(String id) => Examples.of('Track', {
    'booking_id': id,
    'state': job(id)['state'],
    'at': clock.now().toUtc().toIso8601String(),
    'version': job(id)['version'],
    'eta_at': job(id)['eta_at'],
    if (job(id)['state'] != 'en_route') 'position': null,
  });

  Json step(String id, Json body) {
    final state = job(id)['state'];
    final step = body['step'];
    final allowed = (job(id)['can']! as Json)['steps']! as List;
    if (!allowed.contains(step)) throw FakeApi.refusal(ProblemCode.wrongState, details: {'state': state});
    final at = body['occurred_at'];
    final times = job(id)['times']! as Json;
    final arrives = clock.now().toUtc().add(const Duration(minutes: 9)).toIso8601String();
    return switch (step) {
      'accept' => change(id, {
        'state': 'accepted',
        'answer_by': null,
        'times': {...times, 'accepted_at': at},
        'can': stepsAllowed(['depart', 'release']),
      }),
      'depart' => change(id, {
        'state': 'en_route',
        'eta_at': arrives,
        'times': {...times, 'departed_at': at},
        'can': stepsAllowed(['arrive', 'release']),
      }),
      'arrive' => change(id, {
        'state': 'arrived',
        'eta_at': null,
        'times': {...times, 'arrived_at': at},
        'can': stepsAllowed(['start', 'fail']),
      }),
      'start' => change(id, {
        'state': 'working',
        'times': {...times, 'started_at': at},
        'can': stepsAllowed(['finish', 'fail']),
      }),
      'finish' => change(id, {
        'state': 'done',
        'proof_note': body['note'],
        'times': {...times, 'finished_at': at},
        'can': stepsAllowed([]),
      }),
      'fail' => change(id, {
        'state': 'not_done',
        'end_reason': body['end_reason'],
        'end_note': body['note'],
        'times': {...times, 'finished_at': at},
        'can': stepsAllowed([]),
      }),
      _ => _givenBack(id),
    };
  }

  /// Another unit has it now.
  Json _givenBack(String id) {
    final job = change(id, {'state': 'confirmed', 'unit': null, 'answer_by': null, 'can': stepsAllowed([])});
    jobs.removeWhere((it) => it['id'] == id);
    return job;
  }
}

Json stepsAllowed(List<String> steps) => allowed(steps: steps);

Json unitWith(Json changes) => {...(Examples.answer('getMyDay')! as Json)['unit']! as Json, ...changes};

/// What the example of a day holds: one that is done, and the offer.
List<Json> jobsOfExample() => [
  for (final it in ((Examples.answer('getMyDay')! as Json)['jobs']! as List).take(2)) it as Json,
];

/// The offer of the examples, changed.
Json jobWith(Json changes) => {...jobsOfExample().firstWhere((it) => it['id'] == offerId), ...changes};

/// One that was planned for this evening, accepted.
Json jobLater({String id = 'job-later', String from = '2026-12-22T16:00:00Z', String to = '2026-12-22T18:00:00Z'}) =>
    jobWith({
      'id': id,
      'code': 'ND-207715',
      'state': 'accepted',
      'kind': 'scheduled',
      'service': {
        'code': 'ac_service',
        'category': 'ac',
        'name': {'en': 'AC service', 'ar': 'صيانة المكيف'},
      },
      'place': {
        'area_id': 'dubai-hills',
        'area': {'en': 'Dubai Hills', 'ar': 'دبي هيلز'},
        'lat': 25.1120,
        'lng': 55.2570,
        'exact': true,
        'label': null,
      },
      'customer': {
        'id': 'person-karim',
        'name': {'en': 'Karim Fouad', 'ar': 'كريم فؤاد'},
        'phone': '+971500001206',
      },
      'window_start': from,
      'window_end': to,
      'due_at': to,
      'duration_min': 60,
      'eta_at': from,
      'answer_by': null,
      'can': stepsAllowed(['depart', 'release']),
      'version': 3,
    });
