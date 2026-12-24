import 'dart:async';

import 'package:flutter/widgets.dart' show ListView, Offset, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/talk/messages.dart';

import '../support/earlier_talks.dart';
import '../support/fake_api.dart';
import '../support/pump.dart';
import '../support/talk_stories.dart';

void main() {
  bool says(WidgetTester tester, String text) => tester.readable.any((it) => it.contains(text));

  for (final glance in glances) {
    final prefix = glance.arabic ? '/ar' : '';
    testWidgets('all of them: ${nameOf(glance)}', (tester) async {
      await tester.open(
        '$prefix/conversations',
        role: Role.customer,
        glance: glance,
        server: FakeApi()..answer('listConversations', pageOf(earlierTalks())),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(VoicePrint), findsWidgets);
    });

    testWidgets('one of them: ${nameOf(glance)}', (tester) async {
      final story = TalkStory(arabic: glance.arabic)..closed();
      await tester.open(
        '$prefix/conversations/${story.talk.id}',
        role: Role.customer,
        glance: glance,
        server: FakeApi()..answer('getConversation', story.talk.detail),
      );
      expect(tester.takeException(), isNull);
      // However large the text is, more than a third of the window is for what was said.
      expect(tester.getSize(find.byType(TalkList)).height, greaterThan(glance.size.height * .36));
    });
  }

  testWidgets('a row tells when, what about and what came of it, and leads there', (tester) async {
    final app = await tester.open(
      '/conversations',
      role: Role.customer,
      server: FakeApi()..answer('listConversations', pageOf(earlierTalks())),
    );
    expect(says(tester, 'Still open'), isTrue);
    expect(says(tester, 'Emergency'), isTrue);
    tester.activate('Fri 18 Dec, 8:10 pm, AC cleaning in Dubai Marina, Booked');
    await tester.settle();
    expect(app.address, '/conversations/talk-1');
  });

  testWidgets('somebody new sees where their conversations will be', (tester) async {
    final app = await tester.open(
      '/conversations',
      role: Role.customer,
      server: FakeApi()..answer('listConversations', pageOf([])),
    );
    expect(find.text('What you talk about with Nida will be here'), findsOneWidget);
    await tester.tap(find.text('Talk to Nida'));
    await tester.settle();
    expect(app.address, '/talk');
  });

  testWidgets('more of them come once, however often somebody taps, and a lost connection is said', (tester) async {
    final all = [for (var i = 0; i < 45; i++) earlierTalk(id: 'talk-$i', summary: ('Question number $i', 'سؤال $i'))];
    final slow = Completer<void>();
    final server = FakeApi()
      ..on('listConversations', (call) async {
        final page = int.parse('${call.query['page']}');
        if (page == 2) await slow.future;
        return pageOf(all.skip((page - 1) * 20).take(20).toList(), page: page, total: 45);
      });
    await tester.open('/conversations', role: Role.customer, server: server);
    Future<void> toTheEnd() async {
      await tester.dragUntilVisible(find.text('Show more'), find.byType(ListView).last, const Offset(0, -500));
      await tester.settle();
    }

    await toTheEnd();
    await tester.tap(find.text('Show more'));
    await tester.pump();
    await tester.tap(find.byType(NButton).last, warnIfMissed: false);
    slow.complete();
    await tester.settle();
    expect(server.sent('listConversations').map((it) => it.query['page']), ['1', '2']);

    server.silence('listConversations');
    await toTheEnd();
    await tester.tap(find.text('Show more'));
    await tester.settle();
    // What was there stays, and the button as well.
    expect(find.text('Show more'), findsOneWidget);
    expect(says(tester, 'does not answer'), isTrue);
  });

  testWidgets('nothing can be answered in it, not even when it is still open', (tester) async {
    final story = TalkStory()..quoted();
    final app = await tester.open(
      '/conversations/${story.talk.id}',
      role: Role.customer,
      glance: _long,
      server: FakeApi()..answer('getConversation', story.talk.detail),
    );
    expect(says(tester, 'Shall I book it?'), isTrue);
    for (final button in ['Yes, book it', 'Another time', 'No, thanks']) {
      expect(find.text(button), findsNothing, reason: button);
    }
    await tester.tap(find.text('Talk to Nida'));
    await tester.settle();
    expect(app.address, '/talk');
  });

  testWidgets('what Nida asked last has no buttons any more', (tester) async {
    final story = TalkStory()..finding();
    await tester.open(
      '/conversations/${story.talk.id}',
      role: Role.customer,
      glance: _long,
      server: FakeApi()..answer('getConversation', story.talk.detail),
    );
    expect(find.byType(NBubble), findsWidgets);
    expect(tester.widgetList<NButton>(find.byType(NButton)).map((it) => it.label), ['Talk to Nida']);
  });

  testWidgets('a long one is there from its first word', (tester) async {
    final story = TalkStory()..booked();
    final detail = story.talk.detail;
    final messages = (detail['messages']! as List).cast<Json>();
    final server = FakeApi()
      ..answer('getConversation', {...detail, 'messages': messages.skip(4).toList(), 'has_more': true})
      ..on('listMessages', (call) {
        final before = int.parse('${call.query['before_seq']}');
        final older = messages.where((it) => (it['seq']! as int) < before).toList();
        final some = older.skip(older.length > 3 ? older.length - 3 : 0).toList();
        return {'conversation': detail['conversation'], 'messages': some, 'has_more': some.length < older.length};
      });
    await tester.open('/conversations/${story.talk.id}', role: Role.customer, glance: _long, server: server);
    expect(says(tester, 'Hello Layla, this is Nida.'), isTrue);
    expect(server.sent('listMessages').length, 2);
  });

  testWidgets('one that does not exist, and one that cannot be asked for', (tester) async {
    final server = FakeApi()..refuse('getConversation', ProblemCode.notFound, status: 404);
    await tester.open('/conversations/nowhere', role: Role.customer, server: server);
    expect(tester.takeException(), isNull);
    expect(find.byType(NBubble), findsNothing);
    expect(tester.readable, isNotEmpty);

    final story = TalkStory()..closed();
    server.silence('getConversation');
    await tester.open('/conversations/${story.talk.id}', role: Role.customer, server: server);
    server.answer('getConversation', story.talk.detail);
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(find.byType(NBubble), findsWidgets);
  });
}

const Glance _long = (arabic: false, dark: false, size: Size(390, 2400), text: 1);
