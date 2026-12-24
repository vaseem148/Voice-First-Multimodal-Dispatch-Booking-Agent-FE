import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/opening.dart';

import '../support/fake_api.dart';
import '../support/pump.dart';
import '../support/stories.dart';

void main() {
  bool says(WidgetTester tester, String text) => tester.readable.any((it) => it.contains(text));

  for (final glance in glances) {
    testWidgets('fits: ${nameOf(glance)}', (tester) async {
      await tester.open(
        glance.arabic ? '/ar/services' : '/services',
        role: Role.customer,
        glance: glance,
        server: FakeApi()..answer('listServices', catalog()),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the ways of the two groups are told as the server calculates them', (tester) async {
    final server = FakeApi()..answer('listServices', catalog());
    await tester.open(
      '/services',
      role: Role.customer,
      server: server,
      glance: (arabic: false, dark: false, size: wide, text: 1),
    );
    expect(server.sent('listServices').single.query, {'active': 'true'});
    expect(says(tester, 'from AED 228'), isTrue);
    expect(says(tester, 'from AED 139'), isTrue);
    expect(says(tester, 'The call-out costs AED 79 at home and AED 49 on the road.'), isTrue);
  });

  testWidgets('book says the name of the service to Nida', (tester) async {
    final app = await tester.open(
      '/services',
      role: Role.customer,
      server: FakeApi()..answer('listServices', catalog()),
    );
    Opening? left;
    app.listen(openingProvider, (_, opening) => left ??= opening);
    await tester.tap(find.text('Book').first);
    await tester.settle();
    expect(app.address, '/talk');
    expect(left, isA<Says>().having((it) => it.words, 'words', 'AC not cooling'));
  });

  testWidgets('without an answer the page says so and can be tried again', (tester) async {
    final server = FakeApi()..silence('listServices');
    await tester.open('/services', role: Role.customer, server: server);
    expect(says(tester, 'Nida does not answer.'), isTrue);
    server.answer('listServices', catalog());
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(says(tester, 'Water leak'), isTrue);
  });
}
