import 'package:nida_app/api/api.dart';

import 'examples.dart';
import 'fake_api.dart';
import 'fake_live.dart';

/// A conversation as the server keeps it. It answers the calls of the app, and the test says what Nida says:
///
/// ```dart
/// final talk = FakeTalk()..behind(server);
/// …the customer writes something…
/// talk.nida('Where is it?', live: live);
/// ```
class FakeTalk {
  new({this.language = 'en', String greeting = 'Hello, this is Nida. What can I fix for you?', this.id = _id}) {
    conversation = Examples.of('Conversation', {
      'id': id,
      'language': language,
      'open_quote_id': null,
      'last_seq': 0,
      'voiceprint': <Json>[],
    })..['understood'] = {'service': null, 'place': null, 'destination': null, 'when': null, 'missing': <String>[]};
    nida(
      greeting,
      suggestions: [
        for (final words in switch (language) {
          'ar' => ['المكيف لا يبرّد', 'عندي تسريب ماء', 'إطار سيارتي مثقوب', 'أحتاج سطحة'],
          _ => ['My AC is not cooling', 'Water is leaking', 'I have a flat tyre', 'I need a tow truck'],
        })
          {'label': words, 'kind': 'text', 'text': words, 'quote_id': null},
      ],
    );
  }

  static const _id = '01975b20-0000-7000-8000-000000000001';

  final String id;
  final String language;
  late Json conversation;
  final List<Json> messages = [];

  String get topic => 'conversation:$id';
  int get last => messages.length;

  /// What the server answers when the page opens.
  Json get detail => {
    'conversation': conversation,
    'messages': [...messages],
    'has_more': false,
    'tool_calls': <Json>[],
  };

  Json listAfter(int seq) => {
    'conversation': conversation,
    'messages': [
      for (final message in messages)
        if ((message['seq']! as int) > seq) message,
    ],
    'has_more': false,
  };

  /// Lets [server] answer with this conversation, and keep what the customer says.
  void behind(FakeApi server) => server
    ..on('startConversation', (_) => detail)
    ..on('sendMessage', (call) => heard(call.body!))
    ..on('listMessages', (call) => listAfter(int.parse(call.query['after_seq'] ?? '0')))
    ..on('closeConversation', (_) => change({'status': 'closed', 'closed_at': '2026-12-22T14:30:00.000000Z'}));

  /// Stores what the customer has sent. The same number is stored once.
  Json heard(Json request) {
    for (final message in messages) {
      if (message['client_id'] == request['client_id']) return message;
    }
    final words = {
      'confirm': 'Yes, book it',
      'decline': 'No, thanks',
      'safe': 'Everyone is safe',
      'location': 'A place on the map',
      'photo': 'A photo',
    };
    return _store({
      'author': 'customer',
      'client_id': request['client_id'],
      'kind': request['kind'],
      'input': request['input'],
      'text': request['text'] ?? words[request['kind']],
      'location': request['location'],
      'photos': [
        for (final id in request['photo_ids'] as List? ?? const []) Examples.of('Photo', {'id': id}),
      ],
    });
  }

  /// The customer has said something before the page was opened.
  Json customer(String text, {String input = 'typed'}) => _store({'author': 'customer', 'text': text, 'input': input});

  Json nida(
    String text, {
    String? alt,
    Json? card,
    List<Json> suggestions = const [],
    FakeLive? live,
    Json changes = const {},
  }) => _said({'author': 'agent', 'alt_text': alt, 'card': card, 'suggestions': suggestions}, text, live, changes);

  /// A person of the company writes.
  Json person(String text, {FakeLive? live, Json changes = const {}}) => _said(
    {
      'author': 'dispatcher',
      'author_name': {'en': 'Mariam Saeed', 'ar': 'مريم سعيد'},
    },
    text,
    live,
    changes,
  );

  /// A quiet line: who joins and who leaves.
  Json handover(String state, {FakeLive? live, Json changes = const {}}) => _said(
    {
      'author': 'system',
      'card': card('handover', {
        'state': state,
        'name': state == 'joined' ? {'en': 'Mariam Saeed', 'ar': 'مريم سعيد'} : null,
      }),
    },
    state,
    live,
    changes,
  );

  /// Something in the conversation is different now.
  Json change(Json changes, {FakeLive? live}) {
    conversation = {...conversation, ...changes, 'last_seq': last, 'version': (conversation['version']! as int) + 1};
    live?.tell(topic, 'conversation', conversation);
    return conversation;
  }

  Json _said(Json fields, String text, FakeLive? live, Json changes) {
    final message = _store({...fields, 'text': text});
    live?.tell(topic, 'message', message);
    change(changes, live: live);
    return message;
  }

  Json _store(Json fields) {
    final seq = last + 1;
    final message = {
      ...Examples.of('Message'),
      'id': '01975b20-0000-7000-8000-${seq.toString().padLeft(12, '0')}',
      'conversation_id': id,
      'client_id': null,
      'input': null,
      'language': language,
      ...fields,
      'seq': seq,
    };
    messages.add(message);
    return message;
  }

  /// The card of a message, with what belongs to its kind.
  static Json card(String type, Json content) => {
    for (final kind in ['quote', 'booking', 'emergency', 'finding', 'handover']) kind: null,
    'type': type,
    type: content,
  };

  static Json suggestion(String label, {String kind = 'text', String? quoteId}) => {
    'label': label,
    'kind': kind,
    'text': kind == 'text' ? label : null,
    'quote_id': quoteId,
  };
}
