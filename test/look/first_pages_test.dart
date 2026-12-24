import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/pump.dart';
import '../support/shoot.dart';

void main() {
  const phoneEn = (arabic: false, dark: false, size: phone, text: 1.0);
  const phoneAr = (arabic: true, dark: true, size: phone, text: 1.0);
  const wideEn = (arabic: false, dark: false, size: wide, text: 1.0);
  const wideAr = (arabic: true, dark: true, size: wide, text: 1.0);
  Json config(Json changes) => Examples.answerWith('getConfig', changes);
  final busy = {
    'live': {'units_on_duty': 31, 'conversations_open': 6},
  };

  for (final (name, glance) in [('phone', phoneEn), ('phone-ar', phoneAr), ('wide', wideEn), ('wide-ar', wideAr)]) {
    testWidgets('welcome, $name', skip: lookFolder == null, (tester) async {
      await tester.open(
        glance.arabic ? '/ar' : '/',
        glance: glance,
        server: FakeApi()..answer('getConfig', config(busy)),
      );
      await tester.shoot('welcome-$name');
    });
  }

  for (final (name, glance) in [('phone', phoneEn), ('phone-ar', phoneAr), ('wide', wideEn)]) {
    testWidgets('film, $name', skip: lookFolder == null, (tester) async {
      await tester.open(
        glance.arabic ? '/ar' : '/',
        glance: glance,
        still: false,
        server: FakeApi()..answer('getConfig', config(busy)),
      );
      // The page is open for 1.2 seconds now: the film begins.
      for (final (moment, wait) in [('1', 1500), ('2', 2300), ('3', 2500)]) {
        for (var i = 0; i < wait ~/ 100; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.shoot('film-$name-$moment');
      }
      await tester.pump(const Duration(seconds: 20));
    });
  }

  for (final (name, server) in [
    ('building', () => FakeApi()..answer('getConfig', config({'demo_ready': false}))),
    ('no-demo', () => FakeApi()..answer('getConfig', config({'demo': false}))),
    ('silent', () => FakeApi()..silence('getConfig')),
  ]) {
    testWidgets('state, $name', skip: lookFolder == null, (tester) async {
      await tester.open('/', server: server());
      await tester.shoot('state-$name');
      await tester.pump(const Duration(seconds: 20));
    });
  }
}
