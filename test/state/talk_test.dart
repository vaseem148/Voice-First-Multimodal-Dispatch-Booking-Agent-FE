import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/talk.dart';

import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/fake_talk.dart';
import '../support/states.dart';

/// The conversation without a page, in a time that the test moves.
class _World {
  new(this.time) : talk = FakeTalk() {
    talk.behind(server);
    app = states(server: server, live: live);
    page = app.listen(talkProvider, (_, _) {});
  }

  final FakeAsync time;
  final server = FakeApi();
  final live = FakeLive();
  FakeTalk talk;
  late final ProviderContainer app;
  late ProviderSubscription<AsyncValue<Talk>> page;

  TalkState get it => app.read(talkProvider.notifier);
  Talk get now => app.read(talkProvider).requireValue;
  List<String> get said => [for (final message in now.messages) message.text];
  List<String> get waiting => [for (final it in now.unsent) it.words];

  void run([Duration duration = Duration.zero]) => time
    ..elapse(duration)
    ..flushMicrotasks();

  void open([Language language = Language.en]) {
    unawaited(it.open(language));
    run();
  }
}

void _test(String name, void Function(_World world) body) => test(
  name,
  () => fakeAsync((time) => withClock(time.getClock(DateTime.utc(2026, 12, 22, 14)), () => body(_World(time)))),
);

void main() {
  _test('opens the last conversation, or a new one, in the language of the page', (world) {
    world.open();
    expect(world.server.sent('startConversation').single.body, {'language': 'en', 'resume': true});
    expect(world.live.topics, {world.talk.topic});
    expect(world.now.hasBegun, isFalse);
    expect(world.now.isWaiting, isFalse);
    expect(world.now.suggestions, hasLength(4));
  });

  _test('what is said stands there at once and is stored once', (world) {
    world.open();
    final answer = world.server.hold('sendMessage');
    world.it.say('  My AC is not cooling ');
    world.run();
    expect(world.waiting, ['My AC is not cooling']);
    expect(world.now.isWaiting, isTrue);
    expect(world.now.suggestions, isEmpty);
    expect(world.now.hasBegun, isTrue);
    final sent = world.server.sent('sendMessage').single.body!;
    expect(sent, containsPair('text', 'My AC is not cooling'));
    expect(sent, containsPair('input', 'typed'));

    // The same message comes over the live connection, before the answer to the request.
    final stored = world.talk.heard(sent);
    world.live.tell(world.talk.topic, 'message', stored);
    expect(world.waiting, isEmpty);
    answer.complete(stored);
    world.run();
    expect(world.said, hasLength(2));
    expect(world.now.isWaiting, isTrue, reason: 'nobody has answered yet');
    world.talk.nida('Where is it?', live: world.live);
    expect(world.said.last, 'Where is it?');
    expect(world.now.isWaiting, isFalse);
  });

  _test('an empty sentence is not sent', (world) {
    world
      ..open()
      ..it.say('   ');
    expect(world.now.unsent, isEmpty);
  });

  _test('a message that is missing is fetched, whatever the order in which they come', (world) {
    world.open();
    world.talk.customer('First');
    world.talk.nida('Second');
    final third = world.talk.customer('Third');
    world.live.tell(world.talk.topic, 'message', third);
    expect(world.said, hasLength(1));
    world.run();
    expect(world.server.sent('listMessages').last.query, containsPair('after_seq', '1'));
    expect(world.said.sublist(1), ['First', 'Second', 'Third']);
  });

  _test('a sentence grows while it is written, and the message takes its place', (world) {
    world.open();
    world.it.say('In JVC');
    world.run();
    void writes(int seq, String text) =>
        world.live.tell(world.talk.topic, 'writing', {'seq': seq, 'language': 'en', 'text': text});
    writes(3, 'I can send');
    expect(world.now.writing?.text, 'I can send');
    expect(world.now.isWaiting, isFalse);
    writes(2, 'too old');
    writes(5, 'too early');
    writes(3, 'I can send someone tomorrow.');
    expect(world.now.writing?.text, 'I can send someone tomorrow.');
    world.talk.nida('I can send someone tomorrow. Shall I?', live: world.live);
    expect(world.now.writing, isNull);
    writes(3, 'I can send someone');
    expect(world.now.writing, isNull);
  });

  _test('without a network everything waits in its order, and goes out with the same number', (world) {
    world.open();
    world.server.silence('sendMessage');
    world.it
      ..say('One')
      ..say('Two');
    world.run();
    expect(world.now.unsent.map((it) => it.failure), everyElement(isA<NoAnswer>()));
    expect(world.now.isWaiting, isFalse);
    final first = world.now.unsent.first.id;
    world.talk.behind(world.server);
    world.it.trySending();
    world.run();
    expect(world.said.sublist(1), ['One', 'Two']);
    expect(world.now.unsent, isEmpty);
    expect(
      {
        for (final call in world.server.sent('sendMessage'))
          if (call.body!['text'] == 'One') call.body!['client_id'],
      },
      {first},
    );
  });

  _test('the network is back: what was said just now goes out by itself, older things do not', (world) {
    world.open();
    world.server.silence('sendMessage');
    world.it.say('Old');
    world.run(const Duration(minutes: 3));
    world.talk.behind(world.server);
    unawaited(world.live.join(world.talk.topic, world.talk.listAfter(1)));
    world.run();
    expect(world.waiting, ['Old']);
    world.it.forget(world.now.unsent.single.id);
    expect(world.waiting, isEmpty);

    world.server.silence('sendMessage');
    world.it.say('New');
    world.run(const Duration(seconds: 20));
    expect(world.waiting, ['New']);
    world.talk.behind(world.server);
    unawaited(world.live.join(world.talk.topic, world.talk.listAfter(1)));
    world.run();
    expect(world.waiting, isEmpty);
    expect(world.said.last, 'New');
  });

  _test('a refusal stands at the message, and the next one is not held up', (world) {
    world.open();
    world.server.refuse('sendMessage', ProblemCode.tooManyRequests, status: 429, details: {'retry_after': 12});
    world.it.say('One');
    world.run();
    expect(world.now.unsent.single.failure, isA<Refused>());
    world.talk.behind(world.server);
    world.it.say('Two');
    world.run();
    expect(world.said.last, 'Two');
    expect(world.waiting, ['One']);
  });

  _test('a conversation that has ended meanwhile: the words are said in a new one', (world) {
    world.open();
    final next = FakeTalk(id: '01975b20-0000-7000-8000-000000000002');
    world.server
      ..refuse('sendMessage', ProblemCode.conversationClosed)
      ..on('startConversation', (_) {
        next.behind(world.server);
        return next.detail;
      });
    world.it.say('Are you still there?');
    world.run();
    expect(world.now.id, next.id);
    expect(world.said, hasLength(2));
    expect(world.said.last, 'Are you still there?');
    expect(world.live.topics, {next.topic});
    expect(world.server.sent('startConversation').last.body, containsPair('resume', false));
  });

  _test('too many are open: the last one goes on', (world) {
    var first = true;
    world.server.on('startConversation', (call) {
      if (call.body!['resume'] == true && !first) return world.talk.detail;
      if (!first) throw FakeApi.refusal(ProblemCode.tooManyOpen);
      first = false;
      return world.talk.detail;
    });
    world.open();
    unawaited(world.it.begin());
    world.run();
    expect(world.now.id, world.talk.id);
    expect(world.server.sent('startConversation').map((call) => call.body!['resume']), [true, false, true]);
  });

  _test('the greeting comes in the language of the page, as long as nobody has said anything', (world) {
    world.open();
    FakeTalk(
      language: 'ar',
      id: '01975b20-0000-7000-8000-000000000003',
      greeting: 'أهلاً، معك نداء.',
    ).behind(world.server);
    world.open(Language.ar);
    expect(world.said, ['أهلاً، معك نداء.']);
    expect(world.server.sent('closeConversation').single.path, contains(world.talk.id));
    world.open(Language.ar);
    expect(world.server.sent('startConversation'), hasLength(2));
  });

  _test('a conversation that goes on stays when the language of the page changes', (world) {
    world.talk.customer('My AC is not cooling');
    world
      ..open()
      ..open(Language.ar);
    expect(world.server.sent('startConversation'), hasLength(1));
    world.it.say('بكرة');
    world.run();
    expect(world.server.sent('sendMessage').single.body, containsPair('language', 'ar'));
  });

  _test('nothing for forty seconds: it is read again, and then nobody waits any more', (world) {
    world.open();
    world.it.say('Hello?');
    world.run(const Duration(seconds: 39));
    expect(world.now.isWaiting, isTrue);
    world.run(const Duration(seconds: 2));
    expect(world.server.sent('listMessages'), isNotEmpty);
    expect(world.now.isWaiting, isFalse);
    world.talk.nida('Sorry for the wait.', live: world.live);
    expect(world.said.last, 'Sorry for the wait.');
    world.it.say('In JVC');
    expect(world.now.isWaiting, isTrue);
  });

  _test('a person answers: nobody waits for the computer', (world) {
    world.open();
    world.talk.handover('joined', live: world.live, changes: {'handler': 'dispatcher'});
    world.it.say('Hello Mariam');
    world.run();
    expect(world.now.hasPerson, isTrue);
    expect(world.now.isWaiting, isFalse);
    world.talk.person('Hello Layla', live: world.live);
    expect(world.now.answer?.author, Author.dispatcher);
  });

  _test('an older copy of the conversation does not replace a newer one', (world) {
    world.open();
    final old = world.talk.conversation;
    world.talk.change({'open_quote_id': '01975b20-11aa-7d10-8c11-aa0b1c2d3e4f'}, live: world.live);
    world.live.tell(world.talk.topic, 'conversation', old);
    expect(world.now.conversation.openQuoteId, isNotNull);
  });

  _test('buttons send what they mean', (world) {
    world.open();
    Suggestion suggestion(String kind) => Suggestion.fromJson(FakeTalk.suggestion('Words', kind: kind, quoteId: 'q1'));
    for (final kind in ['confirm', 'decline', 'safe', 'text']) {
      world.it.answer(suggestion(kind));
    }
    world.it.answer(suggestion('photo'));
    world.run();
    final bodies = [for (final call in world.server.sent('sendMessage')) call.body!];
    expect([for (final body in bodies) body['kind']], ['confirm', 'decline', 'safe', 'text']);
    expect(bodies.first, containsPair('quote_id', 'q1'));
    expect(bodies.first.containsKey('text'), isFalse);
    expect(bodies.last, containsPair('input', 'button'));
  });

  _test('ending it: the home page again, and late answers belong to nobody', (world) {
    world.open();
    final late = world.server.hold('sendMessage');
    world.it.say('Wait');
    world.run();
    final next = FakeTalk(id: '01975b20-0000-7000-8000-000000000002')..behind(world.server);
    unawaited(world.it.end());
    world.run();
    expect(world.now.id, next.id);
    late.complete(world.talk.customer('Wait'));
    world.run();
    expect(world.said, hasLength(1));
    expect(world.now.unsent, isEmpty);
  });

  _test('no answer to the first question: said, and tried again', (world) {
    world.server.silence('startConversation');
    world.open();
    expect(world.app.read(talkProvider).error, isA<NoAnswer>());
    world.talk.behind(world.server);
    unawaited(world.it.tryAgainToOpen());
    world.run();
    expect(world.said, hasLength(1));
  });

  _test('another page for a moment, and back: nothing is loaded again', (world) {
    world.open();
    world.page.close();
    world.run(const Duration(seconds: 20));
    world.page = world.app.listen(talkProvider, (_, _) {});
    world.open();
    expect(world.server.sent('startConversation'), hasLength(1));
    world.page.close();
    world.run(const Duration(seconds: 31));
    expect(world.live.topics, isEmpty);
  });
}
