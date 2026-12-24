import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/pump.dart';

void main() {
  Json config(Json changes) => Examples.answerWith('getConfig', changes);
  VoicePhase phase(WidgetTester tester) => tester.widget<VoiceButton>(find.byType(VoiceButton)).phase;

  Future<void> run(WidgetTester tester, int milliseconds) async {
    for (var i = 0; i < milliseconds ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('one tap leads into an experience, a second tap does nothing', (tester) async {
    final server = FakeApi();
    final answer = server.hold('demoSignIn');
    final app = await tester.open('/', server: server);
    await tester.tap(find.text('Customer'));
    await tester.pump();
    await tester.tap(find.text('Technician'), warnIfMissed: false);
    await tester.tap(find.text('Customer'), warnIfMissed: false);
    await tester.pump();
    expect(find.byType(RollingDot), findsWidgets);
    expect(server.sent('demoSignIn'), hasLength(1));
    answer.complete(Examples.answerWith('demoSignIn', {'user': personOf(Role.customer)}));
    await tester.settle();
    expect(app.read(sessionProvider)?.role, Role.customer);
    expect(app.address, '/talk');
  });

  testWidgets('an account that cannot be opened: said, and everything can be tapped again', (tester) async {
    final server = FakeApi()..silence('demoSignIn');
    final app = await tester.open('/', server: server);
    await tester.tap(find.text('Dispatcher'));
    await tester.settle();
    expect(find.text('Nida does not answer. Check your connection.'), findsOneWidget);
    expect(app.address, '/');
    server.usual('demoSignIn');
    await tester.tap(find.text('Dispatcher'));
    await tester.settle();
    expect(server.sent('demoSignIn'), hasLength(2));
    expect(app.read(sessionProvider), isNotNull);
  });

  testWidgets('the film plays once by itself and again when somebody taps', (tester) async {
    await tester.open('/', still: false);
    await run(tester, 1000);
    expect(phase(tester), VoicePhase.listening);
    await run(tester, 2200);
    expect(phase(tester), VoicePhase.thinking);
    expect(find.text('Business Bay'), findsNothing);
    await run(tester, 4600);
    expect(phase(tester), VoicePhase.idle);
    expect(find.text('Try it yourself'), findsOneWidget);
    await run(tester, 9000);
    expect(phase(tester), VoicePhase.idle, reason: 'only once by itself');
    await tester.tap(find.byType(VoiceButton));
    await run(tester, 900);
    expect(phase(tester), VoicePhase.listening);
    await run(tester, 9000);
  });

  testWidgets('without movement the last picture stands there', (tester) async {
    final server = FakeApi();
    await tester.open('/', server: server);
    expect(phase(tester), VoicePhase.idle);
    await tester.tap(find.text('Try it yourself'));
    await tester.settle();
    expect(server.sent('demoSignIn').single.body, isA<Object>());
  });

  testWidgets('a company without a demo: only the way in with an account', (tester) async {
    await tester.open('/', server: FakeApi()..answer('getConfig', config({'demo': false})));
    expect(find.text('Try it as'), findsNothing);
    expect(find.text('Customer'), findsNothing);
    expect(tester.widget<NButton>(find.widgetWithText(NButton, 'Sign in')).look, ButtonLook.sun);
    expect(find.text('Police 999'), findsOneWidget);
  });

  testWidgets('while the demo is being built it is asked again until it is ready', (tester) async {
    final server = FakeApi()..answer('getConfig', config({'demo_ready': false}));
    await tester.open('/', server: server);
    expect(find.text('The demo city is being built, about 20 seconds'), findsOneWidget);
    await tester.tap(find.text('Customer'), warnIfMissed: false);
    await tester.pump();
    expect(server.sent('demoSignIn'), isEmpty);
    server.answer('getConfig', config({'demo_ready': true}));
    await run(tester, 3200);
    expect(find.text('The demo city is being built, about 20 seconds'), findsNothing);
    await tester.tap(find.text('Customer'));
    await tester.settle();
    expect(server.sent('demoSignIn'), hasLength(1));
  });

  testWidgets('a server that does not answer: the numbers for emergencies stay, trying again helps', (tester) async {
    final server = FakeApi()..silence('getConfig');
    await tester.open('/', server: server);
    expect(find.text('Nida does not answer. Check your connection.'), findsOneWidget);
    expect(find.text('Ambulance 998'), findsOneWidget);
    server.usual('getConfig');
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(find.text('Try it as'), findsOneWidget);
  });
}
