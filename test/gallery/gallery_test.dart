import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/gallery/gallery_page.dart';
import 'package:nida_app/gallery/scene.dart';

import '../support/pump.dart';

void main() {
  // An overflow is an error in a test: so this looks at every component in every state, in both languages and both looks.
  for (final glance in glances) {
    testWidgets('everything fits: ${nameOf(glance)}', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.open(glance.arabic ? '/ar/gallery' : '/gallery', glance: glance);
      expect(find.byType(GalleryPage), findsOneWidget);
      await tester.settle();
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('the conversation fits in all its states: ${nameOf(glance)}', (tester) async {
      await tester.show(const SingleChildScrollView(child: SceneSection()), glance: glance);
      final tabs = glance.arabic ? ['أسمعك', 'السعر', 'تم الحجز'] : ['Listening', 'Price', 'Booked'];
      for (final tab in tabs) {
        final name = find.descendant(of: find.byType(NTabs<int>), matching: find.text(tab));
        await tester.ensureVisible(name);
        await tester.pump();
        await tester.tap(name);
        await tester.settle();
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }

  testWidgets('buttons and fields can be seen, touched and read', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.open('/gallery');
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    handle.dispose();
  });
}
