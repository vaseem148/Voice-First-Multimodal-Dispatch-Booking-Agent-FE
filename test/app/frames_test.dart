import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/welcome/welcome_page.dart';
import 'package:nida_app/l10n/words.dart';

import '../support/pump.dart';

const Glance _wide = (arabic: false, dark: false, size: wide, text: 1.0);

void main() {
  for (final arabic in [false, true]) {
    for (final size in [phone, wide]) {
      testWidgets('one tap on the welcome page leads into every experience: ${arabic ? 'Arabic' : 'English'}, '
          '${size.width.round()} px wide', (tester) async {
        for (final (role, address) in [
          (Role.customer, '/talk'),
          (Role.technician, '/jobs'),
          (Role.dispatcher, '/desk'),
          (Role.admin, '/desk'),
        ]) {
          final app = await tester.open(
            arabic ? '/ar' : '/',
            glance: (arabic: arabic, dark: false, size: size, text: 1),
          );
          final words = tester.element(find.byType(WelcomePage)).words;
          final door = find.text(switch (role) {
            Role.customer => words.roleCustomer,
            Role.technician => words.roleTechnician,
            Role.dispatcher => words.roleDispatcher,
            Role.admin || Role.other => words.roleAdmin,
          });
          await tester.ensureVisible(door);
          await tester.pump();
          await tester.tap(door);
          await tester.settle();
          expect(app.read(sessionProvider)?.role, role);
          expect(app.address, arabic ? '/ar$address' : address);
        }
      });
    }
  }

  testWidgets('the film of the welcome page leads into the conversation', (tester) async {
    final app = await tester.open('/');
    await tester.tap(find.text('Try it yourself'));
    await tester.settle();
    expect(app.read(sessionProvider)?.role, Role.customer);
    expect(app.address, '/talk');
  });

  for (final glance in glances) {
    testWidgets('the words of the welcome page leave the voice free: ${nameOf(glance)}', (tester) async {
      await tester.open(glance.arabic ? '/ar' : '/', glance: glance);
      final words = tester.element(find.byType(WelcomePage)).words;
      final voice = tester.getRect(find.byType(VoiceButton)).inflate(Space.x5);
      expect(tester.getRect(find.text(words.welcomeText)).overlaps(voice), isFalse);
      expect(tester.getRect(find.text(words.welcomeTitle, findRichText: true)).overlaps(voice), isFalse);
      final way = tester.getRect(find.widgetWithText(NButton, words.filmTry));
      expect(way.overlaps(tester.getRect(find.byType(VoiceButton))), isFalse);
    });
  }

  testWidgets('a link that needs a sign-in is not forgotten', (tester) async {
    final app = await tester.open('/bookings/42');
    expect(app.address, '/sign-in?next=%2Fbookings%2F42');
    await app.read(accessProvider.notifier).enter(Role.customer, language: Language.en);
    await tester.settle();
    expect(app.address, '/bookings/42');
  });

  testWidgets('a page of somebody else says so and leads home', (tester) async {
    final app = await tester.open('/desk', role: Role.customer);
    expect(app.address, '/desk');
    await tester.tap(find.text('To my start page'));
    await tester.settle();
    expect(app.address, '/talk');
  });

  testWidgets('an address that does not exist leads back', (tester) async {
    final app = await tester.open('/nothing');
    expect(find.text('Nobody answers here'), findsOneWidget);
    await tester.tap(find.byType(NButton));
    await tester.settle();
    expect(app.address, '/');
  });

  testWidgets('the voice is one tap away on every page of a customer', (tester) async {
    final app = await tester.open('/services', role: Role.customer);
    await tester.tap(find.byType(VoiceButton));
    await tester.settle();
    expect(app.address, '/talk');
  });

  for (final (role, link, above) in [
    (Role.customer, '/bookings/42', '/bookings'),
    (Role.customer, '/services', '/talk'),
    (Role.technician, '/jobs/7', '/jobs'),
  ]) {
    testWidgets('back leads from $link to $above, even when somebody came with a link', (tester) async {
      final app = await tester.open(link, role: role);
      await tester.tap(named('Back'));
      await tester.settle();
      expect(app.address, above);
    });
  }

  testWidgets('an administrator has three pages more than a dispatcher', (tester) async {
    await tester.open('/desk', role: Role.dispatcher, glance: _wide);
    expect(find.text('People'), findsNothing);
    await tester.open('/desk', role: Role.admin, glance: _wide);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Prices'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
  });

  testWidgets('the look that somebody has chosen stays', (tester) async {
    final store = MemoryStore();
    await tester.open('/', store: store);
    expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.light);
    await tester.tap(named('Change to the evening colours'));
    await tester.settle();
    expect(store.read(Kept.look), 'evening');
    await tester.open('/', store: store);
    expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, Brightness.dark);
  });

  testWidgets('signing out leads to the first page', (tester) async {
    final app = await tester.open('/talk', role: Role.customer);
    await tester.tap(named('Menu'));
    await tester.settle();
    await tester.tap(find.text('Sign out'));
    await tester.settle();
    expect(app.read(sessionProvider), isNull);
    expect(app.address, isNot('/talk'));
  });
}
