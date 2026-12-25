import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';

import '../support/pump.dart';

final _arabicLetter = RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFE]');
final _latinWord = RegExp('[A-Za-z]{2,}');

/// A line of a label that comes again right after itself.
final _saysTwice = RegExp(r'^([^\n]*[A-Za-z][^\n]*)\n\1$', multiLine: true);

/// Units and bookings are called the same in every language, and so are the marks of the languages themselves.
final _code = RegExp(r'\b[A-Z]{2,4}-\d{2,6}\b|^(EN|AR)$');

/// Every address that somebody can open, with a person who may see it.
const _addresses = <(String, Role?)>[
  ('/', null),
  ('/sign-in', null),
  ('/register', null),
  ('/talk', Role.customer),
  ('/bookings', Role.customer),
  ('/bookings/42', Role.customer),
  ('/services', Role.customer),
  ('/conversations', Role.customer),
  ('/conversations/42', Role.customer),
  ('/settings', Role.customer),
  ('/jobs', Role.technician),
  ('/jobs/42', Role.technician),
  ('/settings', Role.technician),
  ('/desk', Role.dispatcher),
  ('/desk/plan', Role.dispatcher),
  ('/desk/conversations', Role.dispatcher),
  ('/desk/bookings', Role.dispatcher),
  ('/desk/units', Role.dispatcher),
  ('/desk/figures', Role.dispatcher),
  ('/desk/simulator', Role.dispatcher),
  ('/settings', Role.dispatcher),
  ('/desk/services', Role.admin),
  ('/desk/people', Role.admin),
  ('/desk/activity', Role.admin),
  ('/desk/people', Role.dispatcher),
  ('/desk', Role.customer),
  ('/nothing', null),
];

/// A device on which everything is set to Arabic.
const _arabicDevice = [Locale('ar', 'AE'), Locale('ar')];

void main() {
  TextDirection direction(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(Scaffold, skipOffstage: false).first));

  group('on an Arabic device the app opens in English', () {
    for (final size in [phone, smallPhone, wide]) {
      testWidgets('at every address, ${size.width.round()} px wide', (tester) async {
        final large = size == smallPhone;
        for (final (address, role) in _addresses) {
          final app = await tester.open(
            address,
            role: role,
            device: _arabicDevice,
            glance: (arabic: false, dark: false, size: size, text: large ? 1.6 : 1),
          );
          expect(app.address, address);
          expect(direction(tester), TextDirection.ltr, reason: address);
          final arabic = tester.readable.where((text) => text != 'العربية' && _arabicLetter.hasMatch(text));
          expect(arabic, isEmpty, reason: address);
          expect(
            find.semantics.byPredicate((node) => node.flagsCollection.isHeader),
            findsAtLeast(1),
            reason: 'a heading for screen readers on $address',
          );
          expect(
            find.semantics.byPredicate((node) => _saysTwice.hasMatch(node.label)),
            findsNothing,
            reason: 'the same thing twice on $address',
          );
        }
      });
    }
  });

  group('under /ar everything is Arabic', () {
    for (final size in [phone, smallPhone, wide]) {
      testWidgets('at every address, ${size.width.round()} px wide', (tester) async {
        final large = size == smallPhone;
        for (final (address, role) in _addresses) {
          final path = address == '/' ? '/ar' : '/ar$address';
          final app = await tester.open(
            path,
            role: role,
            device: const [Locale('en', 'GB')],
            glance: (arabic: true, dark: true, size: size, text: large ? 1.6 : 1),
          );
          expect(app.address, path);
          expect(direction(tester), TextDirection.rtl, reason: path);
          final latin = tester.readable
              .map((text) => text.replaceAll(_code, ''))
              .where((text) => text != 'English' && !text.contains('OpenStreetMap'))
              // The number of a visit and an address of e-mail are the same in every language, and what a customer has written stays as it is.
              .map((text) => text.replaceAll(RegExp(r'ND-\d{6}|Parking level 2, row F|\S+@\S+'), ''))
              .where(_latinWord.hasMatch);
          expect(latin, isEmpty, reason: path);
        }
      });
    }
  });

  testWidgets('the switch leads to the same page in the other language and back', (tester) async {
    final app = await tester.open(
      '/bookings/42',
      role: Role.customer,
      glance: (arabic: false, dark: false, size: wide, text: 1),
    );
    await tester.tap(find.text('العربية'));
    await tester.settle();
    expect(app.address, '/ar/bookings/42');
    expect(direction(tester), TextDirection.rtl);
    await tester.tap(find.text('English'));
    await tester.settle();
    expect(app.address, '/bookings/42');
    expect(direction(tester), TextDirection.ltr);
  });
}
