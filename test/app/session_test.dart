import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/live/live.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';

/// A device that remembers, as a browser does.
class _Device implements Store {
  final Map<Kept, String> _values = {};

  @override
  bool get remembers => true;

  @override
  String? read(Kept what) => _values[what];

  @override
  void write(Kept what, String? value) => value == null ? _values.remove(what) : _values[what] = value;
}

void main() {
  testWidgets('a reload keeps the page and the person', (tester) async {
    final app = await tester.open('/settings', server: FakeApi()..signedIn = Role.dispatcher);
    expect(app.address, '/settings');
    expect(app.read(sessionProvider)?.role, Role.dispatcher);
  });

  testWidgets('a visitor who was never here is not asked for a session, and their console stays clean', (tester) async {
    final server = FakeApi();
    var asked = 0;
    server.on('refresh', (_) => ++asked);
    final app = await tester.open('/', store: _Device(), server: server);
    expect(asked, 0);
    expect(app.read(accessProvider), isA<Outside>());
  });

  testWidgets('who has signed in is asked for after the next start, and not after they have left', (tester) async {
    final device = _Device();
    final app = await tester.open('/', store: device);
    await app.read(accessProvider.notifier).enter(Role.customer, language: Language.en);
    await tester.settle();
    expect(app.address, '/talk');
    final again = await tester.open('/bookings', store: device, server: FakeApi()..signedIn = Role.customer);
    expect(again.address, '/bookings');
    await again.read(accessProvider.notifier).leave();
    final server = FakeApi()..on('refresh', (_) => fail('there is nobody to ask for'));
    await tester.open('/', store: device, server: server);
  });

  testWidgets('without an answer the page says so and asks again, and nobody is sent to the sign-in', (tester) async {
    final server = FakeApi()..silence('refresh');
    final app = await tester.open('/bookings', server: server);
    expect(app.address, '/bookings');
    expect(find.text('Nida does not answer. Check your connection.'), findsOneWidget);
    server
      ..usual('refresh')
      ..signedIn = Role.customer;
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(app.read(sessionProvider)?.role, Role.customer);
    expect(app.address, '/bookings');
  });

  testWidgets('who signs in while the first question is still open is not signed out by its answer', (tester) async {
    final server = FakeApi();
    final first = server.hold('refresh');
    final app = await tester.open('/', server: server);
    await app.read(accessProvider.notifier).enter(Role.customer, language: Language.en);
    first.completeError(FakeApi.refusal(ProblemCode.notSignedIn, status: 401));
    await tester.settle();
    expect(app.read(sessionProvider)?.role, Role.customer);
  });

  testWidgets('a session that the server ends: said once, then the sign-in with the way back', (tester) async {
    final live = FakeLive();
    final app = await tester.open('/bookings/42', role: Role.customer, live: live);
    live.tell('user:${app.read(sessionProvider)!.id}', 'session_ended', const {});
    await tester.settle();
    expect(app.address, '/sign-in?next=%2Fbookings%2F42');
    expect(find.text('You have been signed out'), findsOneWidget);
    await tester.tap(find.text('Sign in').last);
    await tester.settle();
    expect(find.text('You have been signed out'), findsNothing);
    expect(app.read(accessProvider), isA<Outside>().having((it) => it.ended, 'ended', isFalse));
  });

  testWidgets('without a network nobody is signed out, and it is said', (tester) async {
    final server = FakeApi()..silence('logout');
    final app = await tester.open('/bookings', role: Role.customer, server: server);
    await tester.tap(named('Menu'));
    await tester.settle();
    await tester.tap(find.text('Sign out'));
    await tester.settle();
    expect(app.read(sessionProvider), isNotNull);
    expect(find.text('Nida does not answer. Check your connection.'), findsOneWidget);
  });

  testWidgets('an older copy of the account does not replace a newer one', (tester) async {
    final app = await tester.open('/talk', role: Role.customer);
    final me = app.read(sessionProvider)!;
    Me copy(int version, String name) => Me.fromJson({
      ...me.toJson(),
      'version': version,
      'name': {'en': name, 'ar': name},
    });
    app.read(accessProvider.notifier)
      ..changed(copy(5, 'New'))
      ..changed(copy(4, 'Old'));
    expect(app.read(sessionProvider)!.name.en, 'New');
  });

  group('the line on top', () {
    testWidgets('says how old the page is when nobody answers, and goes when somebody does', (tester) async {
      final app = await tester.open('/bookings', role: Role.customer);
      final reach = app.read(reachProvider)
        ..answered()
        ..failed();
      await tester.settle();
      expect(find.textContaining('No connection. What you see is from'), findsOneWidget);
      reach.answered();
      await tester.settle();
      expect(find.textContaining('No connection'), findsNothing);
    });

    testWidgets('says that the live connection is lost', (tester) async {
      final live = FakeLive();
      await tester.open('/bookings', role: Role.customer, live: live);
      live.become(LiveStatus.lost);
      await tester.settle();
      expect(find.text('Live connection lost, trying again'), findsOneWidget);
    });
  });

  test('the example of a person has what the session needs', () {
    expect(Me.fromJson(personOf(Role.technician)).unit, isNotNull);
  });
}
