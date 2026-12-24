import 'package:flutter/widgets.dart' show AnimatedFractionallySizedBox, EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/pump.dart';

void main() {
  Finder field(String label) =>
      find.descendant(of: find.widgetWithText(NField, label), matching: find.byType(EditableText));

  EditableText editable(WidgetTester tester, String label) => tester.widget(field(label));

  FakeApi door() => FakeApi()..on('register', (_) => Examples.of('SignedIn', {'user': personOf(Role.customer)}));

  Future<void> write(WidgetTester tester, Map<String, String> words) async {
    for (final MapEntry(:key, :value) in words.entries) {
      await tester.enterText(field(key), value);
    }
    await tester.settle();
  }

  const layla = {
    'Name': ' Layla Haddad ',
    'Phone': '050 123 4567',
    'E-mail': 'layla@example.com ',
    'Password': 'ten letter',
  };

  Future<void> create(WidgetTester tester) async {
    final button = find.widgetWithText(NButton, 'Create the account');
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.settle();
  }

  for (final glance in glances) {
    testWidgets('a new account on ${nameOf(glance)}', (tester) async {
      await tester.open('${glance.arabic ? '/ar' : ''}/register', glance: glance);
      expect(tester.takeException(), isNull);
      expect(find.byType(NField), findsNWidgets(4));
      await tester.ensureVisible(find.byType(NLine).last);
      await tester.settle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('everything right: one account, and inside', (tester) async {
    final server = door();
    final app = await tester.open('/register?next=%2Fservices', server: server);
    await write(tester, layla);
    final held = server.hold('register');
    await create(tester);
    await create(tester);
    final sent = server.sent('register').single.body!;
    expect(
      [
        for (final key in ['name', 'phone', 'email', 'password', 'language']) sent[key],
      ],
      ['Layla Haddad', '+971501234567', 'layla@example.com', 'ten letter', 'en'],
    );
    held.complete(Examples.of('SignedIn', {'user': personOf(Role.customer)}));
    await tester.settle();
    expect(app.address, '/services');
  });

  testWidgets('an account made in Arabic speaks Arabic', (tester) async {
    final server = door();
    await tester.open('/ar/register', server: server);
    for (final (index, text) in layla.values.indexed) {
      await tester.enterText(find.byType(EditableText).at(index), text);
    }
    await tester.settle();
    final button = find.byWidgetPredicate((it) => it is NButton && it.look == ButtonLook.sun);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.settle();
    expect(server.sent('register').single.body!['language'], 'ar');
  });

  testWidgets('says at each field what is missing, and goes to the first one', (tester) async {
    final server = door();
    await tester.open('/register', server: server);
    await create(tester);
    expect(find.text('Fill this in'), findsNWidgets(3));
    expect(editable(tester, 'Name').focusNode.hasFocus, isTrue);

    await write(tester, {'Name': 'Layla', 'Phone': '12', 'E-mail': 'layla'});
    expect(tester.readable.where((it) => it.contains('Write it like')), hasLength(2));
    await create(tester);
    expect(editable(tester, 'Phone').focusNode.hasFocus, isTrue);
    expect(server.sent('register'), isEmpty);
  });

  testWidgets('a password has to be long, and nothing else', (tester) async {
    final server = door();
    await tester.open('/register', server: server);
    double bar() => tester.widget<AnimatedFractionallySizedBox>(find.byType(AnimatedFractionallySizedBox)).widthFactor!;
    expect(bar(), 0);
    await write(tester, {...layla, 'Password': 'nine char'});
    expect(bar(), .9);
    await create(tester);
    expect(find.text('At least 10 characters'), findsOneWidget);
    expect(editable(tester, 'Password').focusNode.hasFocus, isTrue);

    // Nine letters for people, although a computer needs ten for them.
    await write(tester, {'Password': 'seven c🌴🌴'});
    expect(bar(), .9);
    await create(tester);
    // One more than the server takes: cut off, it would be another password than the one that was meant.
    await write(tester, {'Password': 'x' * 129});
    await create(tester);
    expect(find.text('At most 128 characters'), findsOneWidget);
    expect(server.sent('register'), isEmpty);

    await write(tester, {'Password': 'x' * 128});
    await create(tester);
    expect(server.sent('register'), hasLength(1));
  });

  testWidgets('an address that has an account: said at the field, with the way to the sign-in', (tester) async {
    final server = FakeApi()..refuse('register', ProblemCode.emailTaken);
    final app = await tester.open('/register?next=%2Fservices', server: server);
    await write(tester, layla);
    await create(tester);
    expect(find.text('There is already an account with this e-mail.'), findsOneWidget);
    expect(editable(tester, 'E-mail').focusNode.hasFocus, isTrue);
    // The same address again is not asked for a second time, and other words do not make it right.
    await write(tester, {'Name': 'Layla'});
    await create(tester);
    expect(server.sent('register'), hasLength(1));
    expect(find.text('There is already an account with this e-mail.'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign in instead'));
    await tester.tap(find.text('Sign in instead'));
    await tester.settle();
    expect(app.address, '/sign-in?next=%2Fservices');
    expect(editable(tester, 'E-mail').controller.text.trim(), 'layla@example.com');
  });

  testWidgets('another address is asked for again', (tester) async {
    final server = FakeApi()..refuse('register', ProblemCode.emailTaken);
    final app = await tester.open('/register', server: server);
    await write(tester, layla);
    await create(tester);
    server.on('register', (_) => Examples.of('SignedIn', {'user': personOf(Role.customer)}));
    await write(tester, {'E-mail': 'layla.haddad@example.com'});
    expect(find.text('There is already an account with this e-mail.'), findsNothing);
    await create(tester);
    expect(app.address, '/talk');
  });

  testWidgets('what the server does not like stands at its field', (tester) async {
    final server = FakeApi()
      ..refuse(
        'register',
        ProblemCode.invalid,
        status: 422,
        fields: [
          {'path': '/phone', 'code': 'wrong_format', 'message': 'does not match'},
        ],
      );
    await tester.open('/register', server: server);
    await write(tester, layla);
    await create(tester);
    expect(tester.readable.where((it) => it.contains('Write it like')), hasLength(1));
    expect(editable(tester, 'Phone').focusNode.hasFocus, isTrue);
  });

  testWidgets('too many new accounts: minutes', (tester) async {
    final server = FakeApi()
      ..refuse('register', ProblemCode.tooManyRequests, status: 429, details: {'retry_after': 1500});
    await tester.open('/register', server: server);
    await write(tester, layla);
    await create(tester);
    expect(find.text('Too many attempts. Try again in 25 minutes.'), findsOneWidget);
  });
}
