import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../support/jobs.dart';
import '../support/pump.dart';
import '../support/shoot.dart';
import '../support/stories.dart';

const Glance _light = (arabic: false, dark: false, size: phone, text: 1);
const Glance _dark = (arabic: true, dark: true, size: phone, text: 1);
const Glance _wideLight = (arabic: false, dark: false, size: wide, text: 1);
const Glance _wideDark = (arabic: true, dark: true, size: wide, text: 1);
const Glance _small = (arabic: true, dark: false, size: smallPhone, text: 1.6);

/// The offer in every state that comes after a yes.
Map<String, Json> _stories() {
  final times = jobWith({})['times']! as Json;
  return {
    'accepted': {
      'state': 'accepted',
      'answer_by': null,
      'can': stepsAllowed(['depart', 'release']),
    },
    'way': {
      'state': 'en_route',
      'answer_by': null,
      'eta_at': '2026-12-22T14:14:00Z',
      'times': {...times, 'departed_at': '2026-12-22T14:01:00Z'},
      'can': stepsAllowed(['arrive', 'release']),
    },
    'working': {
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
    },
  };
}

void main() {
  void look(String name, String address, Glance glance, JobsServer Function() server, {String? tap}) =>
      testWidgets(name, skip: lookFolder == null, (tester) async {
        await withClock(Clock.fixed(storyTime), () async {
          await tester.open(
            glance.arabic ? '/ar$address' : address,
            role: Role.technician,
            glance: glance,
            server: server()..answer('listPlaces', dubaiPlaces()),
          );
          if (tap != null) {
            await tester.tap(find.text(tap).last);
            await tester.settle();
          }
          await tester.shoot('job-$name');
        });
      });

  JobsServer day() => JobsServer(jobs: [...jobsOfExample(), jobLater()]);
  JobsServer at(String state) => JobsServer(jobs: [jobsOfExample().first, jobWith(_stories()[state]!), jobLater()]);
  const job = '/jobs/$offerId';

  for (final (suffix, glance) in [
    ('', _light),
    ('-ar', _dark),
    ('-wide', _wideLight),
    ('-wide-ar', _wideDark),
    ('-small', _small),
  ]) {
    look('day$suffix', '/jobs', glance, day);
    look('way$suffix', job, glance, () => at('way'));
  }
  for (final (suffix, glance) in [('', _light), ('-ar', _dark)]) {
    look('empty$suffix', '/jobs', glance, () => JobsServer(jobs: []));
    look('now$suffix', '/jobs', glance, () => at('way'));
    look('offer$suffix', job, glance, day);
    look('working$suffix', job, glance, () => at('working'));
    look('finish$suffix', job, glance, () => at('working'), tap: glance.arabic ? 'أنهِ العمل' : 'Finish');
    look('decline$suffix', '/jobs', glance, day, tap: glance.arabic ? 'رفض' : 'Decline');
    look(
      'off$suffix',
      '/jobs',
      glance,
      () => JobsServer(
        jobs: [jobsOfExample().first],
        unit: {'duty': 'off', 'off_until': '2026-12-22T16:30:00Z', 'off_reason': 'The van has a flat tyre'},
      ),
    );
  }
}
