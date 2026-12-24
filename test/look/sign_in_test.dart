import 'package:flutter/widgets.dart' show EditableText, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/fake_api.dart';
import '../support/pump.dart';
import '../support/shoot.dart';

void main() {
  Finder fields() => find.descendant(of: find.byType(NField), matching: find.byType(EditableText));

  const long = Size(390, 844);
  for (final (name, address, glance) in <(String, String, Glance)>[
    ('phone', '/sign-in', (arabic: false, dark: false, size: long, text: 1)),
    ('phone-ar', '/ar/sign-in', (arabic: true, dark: true, size: long, text: 1)),
    ('wide', '/sign-in', (arabic: false, dark: false, size: wide, text: 1)),
    ('wide-ar', '/ar/sign-in', (arabic: true, dark: true, size: wide, text: 1)),
  ]) {
    testWidgets('sign-in, $name', skip: lookFolder == null, (tester) async {
      await tester.open(address, glance: glance);
      await tester.shoot('sign-in-$name');
    });

    testWidgets('sign-in that does not work, $name', skip: lookFolder == null, (tester) async {
      final server = FakeApi();
      if (glance.dark) {
        server.refuse('login', ProblemCode.tooManyRequests, status: 429, details: {'retry_after': 40});
      } else {
        server.refuse('login', ProblemCode.wrongCredentials, status: 401);
      }
      await tester.open(address, glance: glance, server: server);
      await tester.enterText(fields().first, 'layla@example.com');
      await tester.enterText(fields().last, 'not the right one');
      await tester.tap(find.byWidgetPredicate((it) => it is NButton && it.look == ButtonLook.sun));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.shoot('sign-in-no-$name');
    });

    testWidgets('new account, $name', skip: lookFolder == null, (tester) async {
      await tester.open(address.replaceFirst('sign-in', 'register'), glance: glance);
      await tester.shoot('register-$name');
    });

    testWidgets('new account that does not work, $name', skip: lookFolder == null, (tester) async {
      await tester.open(
        address.replaceFirst('sign-in', 'register'),
        glance: glance,
        server: FakeApi()..refuse('register', ProblemCode.emailTaken),
      );
      for (final (index, text) in ['Layla Haddad', '50 123 4567', 'layla@example.com', '1234567'].indexed) {
        await tester.enterText(fields().at(index), text);
      }
      if (!glance.dark) await tester.enterText(fields().last, 'long enough');
      final button = find.byWidgetPredicate((it) => it is NButton && it.look == ButtonLook.sun);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.settle();
      await tester.shoot('register-no-$name');
    });
  }
}
