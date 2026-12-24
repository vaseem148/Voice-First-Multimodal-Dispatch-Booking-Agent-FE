import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../support/earlier_talks.dart';
import '../support/fake_api.dart';
import '../support/pump.dart';
import '../support/shoot.dart';
import '../support/talk_stories.dart';

void main() {
  for (final (name, glance) in <(String, Glance)>[
    ('phone', (arabic: false, dark: false, size: phone, text: 1)),
    ('phone-ar', (arabic: true, dark: true, size: phone, text: 1)),
    ('wide', (arabic: false, dark: false, size: wide, text: 1)),
    ('wide-ar', (arabic: true, dark: true, size: wide, text: 1)),
  ]) {
    final prefix = glance.arabic ? '/ar' : '';
    testWidgets('earlier talks, $name', skip: lookFolder == null, (tester) async {
      await tester.open(
        '$prefix/conversations',
        role: Role.customer,
        glance: glance,
        server: FakeApi()..answer('listConversations', pageOf(earlierTalks(), total: 30)),
      );
      await tester.shoot('talks-$name');
      final story = TalkStory(arabic: glance.arabic)..closed();
      await tester.open(
        '$prefix/conversations/${story.talk.id}',
        role: Role.customer,
        glance: glance,
        server: FakeApi()..answer('getConversation', story.talk.detail),
      );
      await tester.shoot('talk-$name');
    });
  }
}
