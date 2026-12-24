import 'package:flutter/widgets.dart' show EditableText, TextSelection;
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

  Finder button(String label) => find.widgetWithText(NButton, label);

  /// Nobody is signed in, and the server lets in whoever comes.
  FakeApi door([Role role = Role.customer]) =>
      FakeApi()..on('login', (_) => Examples.of('SignedIn', {'user': personOf(role)}));

  Future<void> write(
    WidgetTester tester, {
    String email = 'layla@example.com',
    String password = 'a long password',
  }) async {
    await tester.enterText(field('E-mail'), email);
    await tester.enterText(field('Password'), password);
    await tester.settle();
  }

  for (final glance in glances) {
    testWidgets('the sign-in on ${nameOf(glance)}', (tester) async {
      await tester.open('${glance.arabic ? '/ar' : ''}/sign-in', glance: glance);
      expect(tester.takeException(), isNull);
      expect(find.byType(NField), findsNWidgets(2));
      await tester.ensureVisible(find.byType(NButton).last);
      await tester.settle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('leads to where the day of somebody begins', (tester) async {
    final server = door(Role.technician);
    final app = await tester.open('/sign-in', server: server);
    await write(tester, email: ' faisal@example.com ');
    await tester.tap(button('Sign in'));
    await tester.settle();
    final sent = server.sent('login').single.body!;
    expect((sent['email'], sent['password']), ('faisal@example.com', 'a long password'));
    expect(app.address, '/jobs');
  });

  testWidgets('leads back to where somebody wanted to go, also with the enter key', (tester) async {
    final app = await tester.open('/bookings/42', server: door());
    expect(app.address, '/sign-in?next=%2Fbookings%2F42');
    await write(tester);
    await tester.showKeyboard(field('Password'));
    await tester.testTextInput.receiveAction(.done);
    await tester.settle();
    expect(app.address, '/bookings/42');
  });

  testWidgets('a wrong password: one line, and back in the password', (tester) async {
    final server = FakeApi()..refuse('login', ProblemCode.wrongCredentials, status: 401);
    final app = await tester.open('/sign-in', server: server);
    await write(tester, password: 'wrong');
    await tester.tap(button('Sign in'));
    await tester.settle();
    expect(find.text('E-mail or password is not right.'), findsOneWidget);
    expect(app.address, '/sign-in');
    final password = editable(tester, 'Password');
    expect(password.focusNode.hasFocus, isTrue);
    expect(password.controller.selection, const TextSelection(baseOffset: 0, extentOffset: 5));
    expect(editable(tester, 'E-mail').controller.text, 'layla@example.com');

    await tester.enterText(field('Password'), 'another');
    await tester.settle();
    expect(find.text('E-mail or password is not right.'), findsNothing);
  });

  testWidgets('says at the field what is missing, and asks the server only when nothing is', (tester) async {
    final server = door();
    await tester.open('/sign-in', server: server);
    await tester.tap(button('Sign in'));
    await tester.settle();
    expect(find.text('Fill this in'), findsNWidgets(2));
    expect(editable(tester, 'E-mail').focusNode.hasFocus, isTrue);

    await write(tester, email: 'layla@example');
    await tester.tap(button('Sign in'));
    await tester.settle();
    expect(find.text('Write it like name@example.com'), findsOneWidget);
    expect(find.text('Fill this in'), findsNothing);
    expect(server.sent('login'), isEmpty);
  });

  testWidgets('two taps are one attempt', (tester) async {
    final server = door();
    final held = server.hold('login');
    final app = await tester.open('/sign-in', server: server);
    await write(tester);
    await tester.tap(button('Sign in'));
    await tester.pump();
    await tester.tap(find.byType(NButton).first, warnIfMissed: false);
    await tester.showKeyboard(field('Password'));
    await tester.testTextInput.receiveAction(.done);
    await tester.settle();
    expect(server.sent('login'), hasLength(1));
    held.complete(Examples.of('SignedIn', {'user': personOf(Role.customer)}));
    await tester.settle();
    expect(app.address, '/talk');
  });

  testWidgets('without an answer the button is there again, and what was written too', (tester) async {
    final server = FakeApi()..silence('login');
    final app = await tester.open('/sign-in', server: server);
    await write(tester);
    await tester.tap(button('Sign in'));
    await tester.settle();
    expect(tester.readable, contains(contains('does not answer')));
    server.on('login', (_) => Examples.of('SignedIn', {'user': personOf(Role.customer)}));
    await tester.tap(button('Sign in'));
    await tester.settle();
    expect(app.address, '/talk');
  });

  testWidgets('too many attempts: the seconds run down, then it goes on', (tester) async {
    final server = FakeApi()..refuse('login', ProblemCode.tooManyRequests, status: 429, details: {'retry_after': 40});
    await tester.open('/sign-in', server: server);
    await write(tester);
    await tester.tap(button('Sign in'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Too many attempts. Try again in 40 seconds.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Too many attempts. Try again in 39 seconds.'), findsOneWidget);

    // Neither a tap nor other words shorten it.
    await tester.enterText(field('Password'), 'another one');
    await tester.tap(button('Sign in'), warnIfMissed: false);
    await tester.pump(const Duration(seconds: 38));
    expect(find.text('Too many attempts. Try again in 1 second.'), findsOneWidget);
    expect(server.sent('login'), hasLength(1));

    await tester.pump(const Duration(seconds: 1));
    expect(tester.readable.where((it) => it.contains('Too many')), isEmpty);
    await tester.tap(button('Sign in'));
    await tester.pump();
    expect(server.sent('login'), hasLength(2));
  });

  testWidgets('what was written survives the other card and the other language, a password does not', (tester) async {
    final app = await tester.open('/sign-in?next=%2Fservices');
    await write(tester);
    await tester.tap(find.text('العربية'));
    await tester.settle();
    expect(app.address, '/ar/sign-in?next=%2Fservices');
    expect(editable(tester, 'البريد الإلكتروني').controller.text, 'layla@example.com');
    expect(editable(tester, 'كلمة المرور').controller.text, isEmpty);
  });

  testWidgets('in Arabic a password can be shown at the end of its field, on the left', (tester) async {
    await tester.open('/ar/sign-in');
    await tester.enterText(field('كلمة المرور'), 'a long password');
    await tester.settle();
    final show = tester.getCenter(find.text('إظهار'));
    expect(show.dx, lessThan(tester.getTopLeft(field('كلمة المرور')).dx));
  });

  testWidgets('a company without a demo offers none', (tester) async {
    final server = door()..answer('getConfig', Examples.answerWith('getConfig', {'demo': false}));
    await tester.open('/sign-in', server: server);
    expect(find.text('Try the demo'), findsNothing);
  });
}
