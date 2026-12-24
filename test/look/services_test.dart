import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../support/fake_api.dart';
import '../support/pump.dart';
import '../support/shoot.dart';
import '../support/stories.dart';

void main() {
  for (final (name, glance) in <(String, Glance)>[
    ('phone', (arabic: false, dark: false, size: const Size(390, 1500), text: 1)),
    ('phone-ar', (arabic: true, dark: true, size: const Size(390, 1500), text: 1)),
    ('wide', (arabic: false, dark: false, size: wide, text: 1)),
    ('wide-ar', (arabic: true, dark: true, size: wide, text: 1)),
  ]) {
    testWidgets('services, $name', skip: lookFolder == null, (tester) async {
      await tester.open(
        glance.arabic ? '/ar/services' : '/services',
        role: Role.customer,
        server: FakeApi()..answer('listServices', catalog()),
        glance: glance,
      );
      await tester.shoot('services-$name');
    });
  }
}
