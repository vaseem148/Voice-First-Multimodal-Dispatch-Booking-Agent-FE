import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../support/pump.dart';
import '../support/shoot.dart';

void main() {
  const long = Size(390, 1240);
  for (final (name, address, role, glance) in <(String, String, Role, Glance)>[
    ('phone', '/settings', Role.customer, (arabic: false, dark: false, size: long, text: 1)),
    ('phone-ar', '/ar/settings', Role.customer, (arabic: true, dark: true, size: long, text: 1)),
    ('wide', '/settings', Role.customer, (arabic: false, dark: false, size: wide, text: 1)),
    ('wide-ar', '/ar/settings', Role.dispatcher, (arabic: true, dark: true, size: wide, text: 1)),
  ]) {
    testWidgets('settings, $name', skip: lookFolder == null, (tester) async {
      await tester.open(address, role: role, glance: glance);
      await tester.shoot('settings-$name');
    });
  }
}
