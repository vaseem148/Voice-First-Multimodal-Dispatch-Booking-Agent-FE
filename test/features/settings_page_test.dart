import 'package:flutter/widgets.dart' show EditableText, Rect, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Switch;
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart' show Pace;
import 'package:nida_app/app/store.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/phone_number.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_speech.dart';
import '../support/pump.dart';

void main() {
  /// Somebody with an account of their own, whose words the server takes over.
  FakeApi ownAccount() {
    var me = {
      ...personOf(Role.customer),
      'guest': false,
      'phone': '+971501234567',
      'email': 'layla@example.com',
      'version': 1,
    };
    return FakeApi()
      ..on('refresh', (_) => Examples.of('SignedIn', {'user': me}))
      ..on('updateMe', (call) {
        final body = call.body!;
        final name = body['name'];
        return me = {
          ...me,
          if (name != null) 'name': {'en': name, 'ar': name},
          if (body['phone'] != null) 'phone': body['phone'],
          if (body['language'] != null) 'language': body['language'],
          'version': (me['version']! as int) + 1,
        };
      });
  }

  Finder field(String label) =>
      find.descendant(of: find.widgetWithText(NField, label), matching: find.byType(EditableText));

  for (final glance in glances) {
    for (final role in [Role.customer, Role.technician, Role.dispatcher]) {
      testWidgets('${role.code}: ${nameOf(glance)}', (tester) async {
        await tester.open('${glance.arabic ? '/ar' : ''}/settings', role: role, glance: glance);
        expect(tester.takeException(), isNull);
        expect(find.byType(NField), findsNWidgets(2));
        // Down to the last button without anything that does not fit.
        await tester.ensureVisible(find.byWidgetPredicate((it) => it is NButton && it.icon == NIcons.signOut));
        await tester.settle();
        expect(tester.takeException(), isNull);
        // The voice belongs to those who talk with Nida.
        expect(find.byType(Switch), findsNWidgets(role == Role.customer ? 2 : 1));
      });
    }
  }

  testWidgets('a name and a phone are kept, once', (tester) async {
    final server = ownAccount();
    await tester.open('/settings', role: Role.customer, server: server);
    expect(find.text('Save'), findsNothing);
    expect(find.text('50 123 4567'), findsOneWidget);
    await tester.enterText(field('Name'), '  Layla M. ');
    await tester.enterText(field('Phone'), '055 765 4321');
    await tester.settle();
    final held = server.hold('updateMe');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.tap(find.byType(NButton).first, warnIfMissed: false);
    held.complete({
      ...personOf(Role.customer),
      'guest': false,
      'name': {'en': 'Layla M.', 'ar': 'Layla M.'},
      'phone': '+971557654321',
    });
    await tester.settle();
    expect(server.sent('updateMe').map((it) => it.body), [
      {'name': 'Layla M.', 'phone': '+971557654321'},
    ]);
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
  });

  testWidgets('what is wrong stands at its field, and nothing that was typed is lost', (tester) async {
    final server = ownAccount();
    await tester.open('/settings', role: Role.customer, server: server);
    await tester.enterText(field('Phone'), '12');
    await tester.settle();
    await tester.tap(find.text('Save'));
    await tester.settle();
    expect(server.sent('updateMe'), isEmpty);
    expect(tester.readable.any((it) => it.contains('Write it like')), isTrue);

    await tester.enterText(field('Phone'), '+44 20 7946 0000');
    server.silence('updateMe');
    await tester.settle();
    await tester.tap(find.text('Save'));
    await tester.settle();
    expect(find.text('+44 20 7946 0000'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('the same number in other writing is no change', (tester) async {
    await tester.open('/settings', role: Role.customer, server: ownAccount());
    await tester.enterText(field('Phone'), '+971 50 123 4567');
    await tester.settle();
    expect(find.text('Save'), findsNothing);
  });

  testWidgets('an account of the demo stays as it is, and says why', (tester) async {
    final server = FakeApi();
    await tester.open('/settings', role: Role.customer, server: server);
    expect(tester.widgetList<NField>(find.byType(NField)).every((it) => !it.enabled), isTrue);
    expect(find.text('This is a demo account'), findsOneWidget);
    expect(find.text('It is deleted with everything in it after two days.'), findsOneWidget);
    await tester.open('/settings', role: Role.dispatcher, server: server);
    expect(find.text('This is a demo account'), findsOneWidget);
    expect(find.text('It is deleted with everything in it after two days.'), findsNothing);
  });

  testWidgets('at the desk they begin where every other page there does', (tester) async {
    for (final size in [wide, phone]) {
      Future<Rect> title(String address, String text) async {
        await tester.open(address, role: Role.dispatcher, glance: (arabic: false, dark: false, size: size, text: 1));
        return tester.getRect(find.text(text).first);
      }

      final other = await title('/desk/units', 'Units');
      final settings = await title('/settings', 'Settings');
      expect((settings.left, settings.top, settings.height), (other.left, other.top, other.height));
    }
  });

  testWidgets('every choice counts at once and is still there the next time', (tester) async {
    final store = MemoryStore();
    final mouth = FakeMouth();
    await tester.open('/settings', role: Role.customer, store: store, mouth: mouth);
    await tester.tap(find.text('Evening'));
    await tester.settle();
    for (final text in ['Nida speaks', 'Hands free', 'Fast']) {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.settle();
    }
    await tester.open('/settings', role: Role.customer, store: store, mouth: mouth);
    expect(tester.element(find.byType(NTabs<Pace>)).colors.isDark, isTrue);
    expect(tester.widgetList<Switch>(find.byType(Switch)).map((it) => it.value), [false, true]);
    await tester.ensureVisible(find.text('Listen'));
    await tester.tap(find.text('Listen'));
    await tester.settle();
    expect(mouth.said, ['Hello, this is Nida. This is how I speak.']);
    expect(mouth.speeds, [1.2]);
  });

  testWidgets('the trial can be stopped, ends with the page, and says when there is no voice', (tester) async {
    final mouth = FakeMouth();
    final app = await tester.open('/settings', role: Role.customer, mouth: mouth);
    Future<void> press(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.settle();
    }

    await press('Listen');
    expect(mouth.now, isNotNull);
    await press('Stop');
    expect(mouth.now, isNull);
    await press('Listen');
    app.router.go('/services');
    await tester.settle();
    expect(mouth.now, isNull);

    mouth.hasVoice = false;
    app.router.go('/settings');
    await tester.settle();
    await press('Listen');
    expect(find.text('This device has no voice for this language.'), findsOneWidget);
  });

  testWidgets('another language is another address, and the server is told', (tester) async {
    final server = ownAccount();
    final app = await tester.open('/settings', role: Role.customer, server: server);
    await tester.tap(find.text('العربية'));
    await tester.settle();
    expect(app.address, '/ar/settings');
    expect(server.sent('updateMe').single.body, {'language': 'ar'});
    // For an account that cannot be changed only the page changes.
    final demo = FakeApi();
    final other = await tester.open('/settings', role: Role.customer, server: demo);
    await tester.tap(find.text('العربية'));
    await tester.settle();
    expect(other.address, '/ar/settings');
    expect(demo.sent('updateMe'), isEmpty);
  });

  testWidgets('who cannot be signed out stays, and hears why', (tester) async {
    final server = FakeApi()..silence('logout');
    final app = await tester.open('/settings', role: Role.technician, server: server, glance: _tall);
    await tester.tap(find.text('Sign out'));
    await tester.settle();
    expect(app.address, '/settings');
    server.answer('logout', null);
    await tester.tap(find.text('Sign out'));
    await tester.settle();
    expect(app.address, '/sign-in');
  });

  test('a phone number in every way that somebody writes it', () {
    for (final text in [
      '50 123 4567',
      '050 123 4567',
      '0501234567',
      '+971 50 123 4567',
      '00971-50-123-4567',
      '971501234567',
      '(050) 123.4567',
      '٠٥٠ ١٢٣ ٤٥٦٧',
      '\u2066+971 50 123 4567\u2069',
    ]) {
      expect(phoneOf(text), '+971501234567', reason: text);
    }
    expect(phoneOf('04 123 4567'), '+97141234567');
    expect(phoneOf('+44 20 7946 0000'), '+442079460000');
    for (final text in ['', '12', 'Dubai', '+0501234567', '+1234567', '+1234567890123456']) {
      expect(phoneOf(text), isNull, reason: text);
    }
    expect(shortPhone('+971501234567'), '50 123 4567');
    expect(shortPhone('+97141234567'), '4 123 4567');
    expect(shortPhone('+442079460000'), '+442079460000');
  });
}

const Glance _tall = (arabic: false, dark: false, size: Size(390, 1600), text: 1);
