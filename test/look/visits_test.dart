import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart' show Navigator;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/cancel_sheet.dart';
import 'package:nida_app/features/bookings/note_sheet.dart';
import 'package:nida_app/l10n/words.dart';

import '../support/pump.dart';
import '../support/shoot.dart';
import '../support/stories.dart';

const _id = '01975b20-0000-7000-8000-000000000801';

void main() {
  Future<void> picture(WidgetTester tester, String name) async {
    // Pictures are decoded outside of the time of a test.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.settle();
    await tester.shoot(name);
  }

  const looks = <(String, Glance)>[
    ('phone', (arabic: false, dark: false, size: phone, text: 1)),
    ('phone-ar', (arabic: true, dark: true, size: phone, text: 1)),
    ('wide', (arabic: false, dark: false, size: wide, text: 1)),
    ('wide-ar', (arabic: true, dark: true, size: wide, text: 1)),
  ];
  for (final (name, glance) in <(String, Glance)>[
    ('phone', (arabic: false, dark: false, size: phone, text: 1)),
    ('small-ar', (arabic: true, dark: true, size: smallPhone, text: 1.6)),
    ('wide', (arabic: false, dark: true, size: wide, text: 1)),
  ]) {
    final path = '${glance.arabic ? '/ar' : ''}/bookings/$_id';
    testWidgets('what opens over a visit, $name', skip: lookFolder == null, (tester) async {
      await withClock(Clock.fixed(storyTime), () async {
        final driving = visitStories()['driving']!;
        await tester.open(path, role: Role.customer, glance: glance, server: visitServer(driving));
        final page = tester.element(find.byType(NTicket));
        unawaited(askToCancel(page, _id));
        await tester.settle();
        await tester.shoot('sheet-cancel-$name');
        Navigator.of(page, rootNavigator: true).pop();
        await tester.settle();
        unawaited(askForNote(page, _id));
        await tester.settle();
        await tester.shoot('sheet-note-$name');
        Navigator.of(page, rootNavigator: true).pop();
        await tester.settle();
        await tester.ensureVisible(find.text(page.words.priceDetails));
        await tester.settle();
        await tester.tap(find.text(page.words.priceDetails));
        await tester.settle();
        await tester.shoot('visit-price-$name');
      });
    });
  }
  for (final (name, glance) in looks) {
    final prefix = glance.arabic ? '/ar' : '';
    testWidgets('visits, $name', skip: lookFolder == null, (tester) async {
      await withClock(Clock.fixed(storyTime), () async {
        await tester.open('$prefix/bookings', role: Role.customer, glance: glance, server: visitsServer());
        await picture(tester, 'visits-$name');
      });
    });
    for (final story in visitStories().entries) {
      testWidgets('visit ${story.key}, $name', skip: lookFolder == null, (tester) async {
        await withClock(Clock.fixed(storyTime), () async {
          await tester.open(
            '$prefix/bookings/$_id',
            role: Role.customer,
            glance: glance,
            server: visitServer(story.value),
          );
          await picture(tester, 'visit-${story.key}-$name');
        });
      });
    }
  }
}
