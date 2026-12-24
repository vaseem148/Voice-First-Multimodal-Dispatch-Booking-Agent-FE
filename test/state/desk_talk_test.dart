import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_talk.dart';

import '../support/desk_board.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';

void main() {
  const id = '01975b20-0000-7000-8000-000000000001';
  const topic = 'conversation:$id';
  late FakeApi server;
  late FakeLive live;
  late ProviderContainer app;

  setUp(() async {
    server = DeskBoardExample.server();
    live = FakeLive();
    app =
        ProviderContainer(
            retry: (_, _) => null,
            overrides: [apiProvider.overrideWithValue(Api(server)), liveProvider.overrideWithValue(live)],
          )
          ..listen(boardProvider, (_, _) {})
          ..listen(deskTalkProvider(id), (_, _) {});
    addTearDown(app.dispose);
    await pumpEventQueue();
  });

  DeskTalk talk() => app.read(deskTalkProvider(id));
  DeskTalkState state() => app.read(deskTalkProvider(id).notifier);
  List<int> seqs() => [for (final message in talk().messages) message.seq];

  test('the whole conversation is read after joining, with the calls of the tools', () {
    expect(seqs(), [1, 2, 3]);
    expect(talk().tools.map((tool) => tool.name), ['find_service', 'locate', 'report_emergency']);
  });

  test('messages come in order, twice is once, and a gap makes it read again', () async {
    live
      ..tell(topic, 'message', DeskBoardExample.message(4, 'customer', 'Hello?'))
      ..tell(topic, 'message', DeskBoardExample.message(4, 'customer', 'Hello?'));
    expect(seqs(), [1, 2, 3, 4]);
    final before = server.sent('getConversation').length;
    live.tell(topic, 'message', DeskBoardExample.message(7, 'customer', 'Is anybody there?'));
    await Future<void>.delayed(Duration.zero);
    expect(server.sent('getConversation').length, before + 1);
  });

  test('what Nida is writing is shown until her message is there', () {
    live.tell(topic, 'writing', {'seq': 4, 'language': 'en', 'text': 'I am'});
    expect(talk().writing!.text, 'I am');
    live.tell(topic, 'message', DeskBoardExample.message(4, 'agent', 'I am here.'));
    expect(talk().writing, isNull);
    live.tell(topic, 'writing', {'seq': 4, 'language': 'en', 'text': 'I am'});
    expect(talk().writing, isNull, reason: 'a late piece of a message that is there already');
  });

  test('taking over changes the conversation and the board at once', () async {
    server.answer('takeOver', DeskBoardExample.detail(taken: true)['conversation']);
    await state().takeOver();
    expect(talk().conversation!.handler, ConversationHandler.dispatcher);
    expect(app.read(boardProvider).board!.unanswered, isEmpty);
    expect(server.sent('takeOver').single.body, {'force': false});
  });

  test('a colleague was faster: refused, and the conversation is read again', () async {
    server.refuse('takeOver', ProblemCode.takenByOther);
    await expectLater(state().takeOver(), throwsA(isA<Refused>()));
    expect(server.sent('getConversation').length, 2);
  });

  test('words that are not sent stay, and go again with the same number', () async {
    server.silence('sendMessage');
    await state().send('Stay outside.', Language.en);
    expect(talk().unsent.single.failure, isA<NoAnswer>());
    final first = server.sent('sendMessage').last.body!;
    server.on(
      'sendMessage',
      (call) => DeskBoardExample.message(4, 'dispatcher', 'Stay outside.', {'client_id': call.body!['client_id']}),
    );
    await state().sendAgain(talk().unsent.single);
    final second = server.sent('sendMessage').last.body!;
    expect(second['client_id'], first['client_id']);
    expect(talk().unsent, isEmpty);
    expect(seqs().last, 4);
  });
}
