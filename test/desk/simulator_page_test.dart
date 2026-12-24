import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/desk_board.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';
import '../support/shoot.dart';
import '../support/stories.dart';

const Glance _wide = (arabic: false, dark: false, size: wide, text: 1);
const Glance _phone = (arabic: false, dark: false, size: phone, text: 1);

final Finder _send = find.byWidgetPredicate((widget) => widget is NRound && widget.icon == NIcons.send);

void main() {
  late FakeApi server;
  late List<SimulateWhatsappRequest> sent;

  Json incoming(SimulateWhatsappRequest it) => {
    'object': 'whatsapp_business_account',
    'entry': [
      {
        'id': '100000000000001',
        'changes': [
          {
            'field': 'messages',
            'value': {
              'messaging_product': 'whatsapp',
              'messages': [
                {
                  'from': it.phone.substring(1),
                  'type': it.type.code,
                  'text': {'body': it.text},
                },
              ],
            },
          },
        ],
      },
    ],
  };

  Json request(Json content) => {
    'messaging_product': 'whatsapp',
    'recipient_type': 'individual',
    'to': '971500008417',
    ...content,
  };

  Json buttons(String text, List<(String, String)> buttons) => request({
    'type': 'interactive',
    'interactive': {
      'type': 'button',
      'body': {'text': text},
      'action': {
        'buttons': [
          for (final (id, title) in buttons)
            {
              'type': 'reply',
              'reply': {'id': id, 'title': title},
            },
        ],
      },
    },
  });

  Json rows(String text, List<(String, String)> rows) => request({
    'type': 'interactive',
    'interactive': {
      'type': 'list',
      'body': {'text': text},
      'action': {
        'button': 'Choose',
        'sections': [
          {
            'rows': [
              for (final (id, title) in rows) {'id': id, 'title': title},
            ],
          },
        ],
      },
    },
  });

  final askForPlace = request({
    'type': 'interactive',
    'interactive': {
      'type': 'location_request_message',
      'body': {'text': 'Send my place'},
      'action': {'name': 'send_location'},
    },
  });

  Json exchange(SimulateWhatsappRequest it, List<Json> outgoing) => {
    'conversation_id': '01a2a74a-584e-792e-9f2e-5a8f30e479fe',
    'incoming': incoming(it),
    'outgoing': outgoing,
  };

  setUp(() {
    sent = [];
    server = DeskBoardExample.server(danger: false)
      ..answer('listPlaces', dubaiPlaces())
      ..on('simulateWhatsapp', (call) {
        final it = SimulateWhatsappRequest.fromJson(call.body!);
        sent.add(it);
        return exchange(it, switch (it.text) {
          'My AC is not cooling' => [
            buttons('Where is it? The community is enough.\n\n1. Dubai Marina\n2. Business Bay', [
              ('2:1', '1'),
              ('2:2', '2'),
            ]),
            askForPlace,
          ],
          'المكيف لا يبرد' => [
            buttons('أين يقع المكان؟', [('2:1', 'مرسى دبي')]),
          ],
          'thanks' => [
            request({
              'type': 'text',
              'text': {'body': 'You are welcome.'},
            }),
          ],
          _ => [
            rows('Which day and time suit you?', [
              ('4:0', 'As soon as possible'),
              ('4:1', 'Tomorrow morning'),
              ('4:2', 'Tomorrow afternoon'),
              ('4:3', 'Tomorrow after six'),
            ]),
          ],
        });
      });
  });

  Future<ProviderContainer> open(WidgetTester tester, {Glance glance = _wide, String show = ''}) => tester.open(
    '${glance.arabic ? '/ar' : ''}/desk/simulator$show',
    role: Role.dispatcher,
    glance: glance,
    server: server,
    live: FakeLive(),
  );

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.ensureVisible(_send);
    await tester.settle();
    await tester.tap(_send);
    await tester.settle();
  }

  group('the simulator fits', () {
    for (final glance in [
      ...glances,
      (arabic: false, dark: false, size: const Size(1024, 768), text: 1.0),
      (arabic: true, dark: false, size: const Size(920, 640), text: 1.6),
    ]) {
      testWidgets(nameOf(glance), (tester) async {
        await open(tester, glance: glance);
        expect(find.byType(NEmpty), findsWidgets);
        await write(tester, glance.arabic ? 'المكيف لا يبرد' : 'My AC is not cooling');
        expect(find.byType(NBubble), findsWidgets);
        expect(find.byType(NChip), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.keep('/desk/simulator', glance);
      });
    }
  });

  testWidgets('it says that nothing is connected, always', (tester) async {
    await open(tester);
    final [left, right] = [
      for (final it in find.byType(NEmpty).evaluate()) tester.getCenter(find.byWidget(it.widget)).dy,
    ];
    expect(left, closeTo(right, 2), reason: 'both drawings stand at one height');
    expect(find.text('A simulator. Nida is not connected to Meta or WhatsApp.'), findsOneWidget);
    await write(tester, 'My AC is not cooling');
    expect(find.text('A simulator. Nida is not connected to Meta or WhatsApp.'), findsOneWidget);
  });

  testWidgets('a word goes out, the answer comes with its buttons, and both stand there as JSON', (tester) async {
    await open(tester);
    await write(tester, 'My AC is not cooling');
    expect(sent.single.type, SimulateWhatsappRequestType.text);
    expect(sent.single.phone, startsWith('+97150000'));
    expect(find.textContaining('Where is it?'), findsWidgets);
    expect(find.text('Comes in'), findsOneWidget);
    expect(find.text('Goes out'), findsWidgets);
    expect(find.textContaining('"whatsapp_business_account"'), findsOneWidget);

    // The place was asked for last, the numbers above it can be pressed all the same.
    await tester.tap(find.widgetWithText(NChip, '2'));
    await tester.settle();
    expect(sent.last.type, SimulateWhatsappRequestType.button);
    expect(sent.last.text, '2:2');
    expect(sent.last.phone, sent.first.phone);
    expect(find.text('Which day and time suit you?'), findsOneWidget);

    // What has been answered is over.
    expect(tester.widget<NChip>(find.widgetWithText(NChip, '1')).onPressed, isNull);
    await tester.tap(find.widgetWithText(NChip, 'Tomorrow after six'));
    await tester.settle();
    expect(sent.last.text, '4:3');
  });

  testWidgets('the place is sent from the map', (tester) async {
    await open(tester);
    await write(tester, 'My AC is not cooling');
    await tester.tap(find.widgetWithText(NChip, 'Send my place'));
    await tester.settle();
    final search = find.byWidgetPredicate((widget) => widget is TextField && widget.decoration?.hintText != null);
    await tester.enterText(search, 'barsha');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.settle();
    await tester.tap(find.text('Send this place'));
    await tester.settle();
    expect(sent.last.type, SimulateWhatsappRequestType.location);
    expect(sent.last.location!.lat, closeTo(25.097, .002));
    expect(find.textContaining('My place on the map', findRichText: true), findsWidgets);
  });

  testWidgets('while an answer is awaited nothing goes out twice, and what is written meanwhile stays', (tester) async {
    final answer = Completer<Object?>();
    await open(tester);
    server.on('simulateWhatsapp', (call) {
      final it = SimulateWhatsappRequest.fromJson(call.body!);
      sent.add(it);
      return answer.future.then((_) => exchange(it, [askForPlace]));
    });
    await tester.enterText(find.byType(TextField), 'thanks');
    await tester.pump();
    await tester.tap(_send);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'and one more thing');
    await tester.pump();
    await tester.tap(_send);
    await tester.pump();
    expect(sent, hasLength(1));
    answer.complete(null);
    await tester.settle();
    expect(find.text('and one more thing'), findsOneWidget);
    expect(sent, hasLength(1));
  });

  testWidgets('without an answer the words stand in the field again', (tester) async {
    server.silence('simulateWhatsapp');
    await open(tester);
    await write(tester, 'My AC is not cooling');
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'My AC is not cooling');
    expect(find.byType(NBubble), findsNothing);
    expect(find.text('Nida does not answer. Check your connection.'), findsOneWidget);
  });

  testWidgets('another customer has another number and an empty phone', (tester) async {
    await open(tester);
    await write(tester, 'thanks');
    expect(find.text('You are welcome.'), findsOneWidget);
    await tester.tap(find.text('Another customer'));
    await tester.settle();
    expect(find.byType(NBubble), findsNothing);
    await write(tester, 'thanks');
    expect(sent, hasLength(2));
  });

  testWidgets('on a phone the JSON is behind a tab of its own', (tester) async {
    final container = await open(tester, glance: _phone);
    await write(tester, 'thanks');
    expect(find.text('Comes in'), findsNothing);
    await tester.tap(find.text('JSON'));
    await tester.settle();
    expect(container.address, '/desk/simulator?show=wire');
    expect(find.text('Comes in'), findsOneWidget);
    await tester.tap(find.text('Customer'));
    await tester.settle();
    expect(find.text('You are welcome.'), findsOneWidget);
  });
}
