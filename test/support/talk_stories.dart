import 'package:nida_app/api/api.dart';

import 'examples.dart';
import 'fake_api.dart';
import 'fake_talk.dart';
import 'stories.dart';

const Json _ac = {
  'code': 'ac_not_cooling',
  'category': 'ac',
  'name': {'en': 'AC not cooling', 'ar': 'المكيف لا يبرّد'},
};
const Json _jvc = {
  'area_id': 'jvc',
  'area': {'en': 'Jumeirah Village Circle', 'ar': 'قرية جميرا الدائرية'},
  'lat': 25.0566,
  'lng': 55.208,
  'exact': false,
  'label': null,
};

/// What Nida has understood: nothing by default.
Json understood({Json? service, Json? place, Json? when, List<String> missing = const []}) => {
  'service': service,
  'place': place,
  'destination': null,
  'when': when,
  'missing': missing,
};

Json tomorrowAfterSix() => {
  'kind': 'scheduled',
  'day': '2026-12-23',
  'from_min': 1080,
  'to_min': null,
  'window_start': null,
  'window_end': null,
};

/// A price for [day] December between 6 and 8 in the evening.
Json offer({String id = 'offer-1', int day = 24, Json changes = const {}}) => Examples.of('Quote', {
  'id': id,
  'window_start': '2026-12-${day}T14:00:00.000000Z',
  'window_end': '2026-12-${day}T16:00:00.000000Z',
  ...changes,
});

List<Json> offerButtons(String id, {required bool arabic}) => [
  FakeTalk.suggestion(arabic ? 'نعم، احجز' : 'Yes, book it', kind: 'confirm', quoteId: id),
  FakeTalk.suggestion(arabic ? 'وقت آخر' : 'Another time'),
  FakeTalk.suggestion(arabic ? 'لا، شكراً' : 'No, thanks', kind: 'decline', quoteId: id),
];

/// A conversation in one language, told step by step. Each story goes as far as its name says.
class TalkStory {
  new({this.arabic = false})
    : talk = FakeTalk(
        language: arabic ? 'ar' : 'en',
        greeting: arabic
            ? 'مرحباً ليلى، معك نداء. كيف نقدر نساعدك؟'
            : 'Hello Layla, this is Nida. What can we do for you?',
      );

  final bool arabic;
  final FakeTalk talk;

  String _of(String en, String ar) => arabic ? ar : en;

  /// The trouble is said, the place is missing.
  void asked() => talk
    ..customer(
      _of(
        'My AC is not cooling, can someone come tomorrow after six?',
        'المكيف ما يبرّد، ممكن حد يجي بكرة بعد الساعة ٦؟',
      ),
      input: 'voice',
    )
    ..nida(
      _of('Sure. Where is it?', 'أكيد. وين المكان؟'),
      suggestions: [
        FakeTalk.suggestion(_of('Send my place', 'أرسل موقعي'), kind: 'pin'),
        FakeTalk.suggestion(_of('Dubai Marina', 'دبي مارينا')),
      ],
      changes: {
        'understood': understood(service: _ac, when: tomorrowAfterSix(), missing: ['place']),
      },
    );

  void quoted() {
    asked();
    talk
      ..customer(_of('I’m in JVC', 'أنا في قرية جميرا الدائرية'), input: 'voice')
      ..nida(
        _of(
          'I can send an AC technician to Jumeirah Village Circle tomorrow, Wednesday 23 December, between 6 and 8 in the evening. That is 228 dirhams with VAT. Shall I book it?',
          'أقدر أرسل فني تكييف إلى قرية جميرا الدائرية بكرة الأربعاء ٢٣ ديسمبر بين ٦ و٨ مساءً. السعر ٢٢٨ درهم شامل الضريبة. أحجز الموعد؟',
        ),
        card: FakeTalk.card('quote', offer(day: 23)),
        suggestions: offerButtons('offer-1', arabic: arabic),
        changes: {
          'understood': understood(service: _ac, place: _jvc, when: tomorrowAfterSix(), missing: ['confirmation']),
          'open_quote_id': 'offer-1',
        },
      )
      ..customer(_of('No, make it Thursday', 'لا، خليها الخميس'))
      ..nida(
        _of(
          'Thursday 24 December, between 6 and 8 in the evening. The price stays 228 dirhams. Shall I book it?',
          'الخميس ٢٤ ديسمبر بين ٦ و٨ مساءً. السعر نفسه ٢٢٨ درهم. أحجز الموعد؟',
        ),
        card: FakeTalk.card('quote', offer(id: 'offer-2')),
        suggestions: offerButtons('offer-2', arabic: arabic),
        changes: {'open_quote_id': 'offer-2'},
      );
  }

  void booked() {
    quoted();
    talk
      ..customer(_of('Yes, book it', 'نعم، احجز'), input: 'button')
      ..nida(
        _of(
          'Booked. Rashid comes on Thursday between 6 and 8 in the evening.',
          'تم الحجز. راشد بيوصلك الخميس بين ٦ و٨ مساءً.',
        ),
        card: FakeTalk.card('booking', booking()),
        changes: {'open_quote_id': null, 'outcome': 'booked'},
      );
  }

  Json booking() => Examples.of('BookingBrief', {
    'id': '01975b20-0000-7000-8000-000000000802',
    'code': 'ND-730452',
    'state': 'accepted',
    'kind': 'scheduled',
    'service': _ac,
    'place': _jvc,
    'window_start': '2026-12-24T14:00:00Z',
    'window_end': '2026-12-24T16:00:00Z',
    'due_at': '2026-12-24T16:00:00Z',
    'eta_at': null,
    'total_fils': 22800,
    'unit': {
      'id': '01975b20-0000-7000-8000-000000000207',
      'code': 'AC-07',
      'kind': 'technician',
      'name': {'en': 'Rashid Karim', 'ar': 'راشد كريم'},
      'vehicle': {'en': 'White Nissan Urvan', 'ar': 'نيسان أورفان بيضاء'},
      'plate': 'K 27714',
    },
  });

  void emergency() {
    final card = Examples.of('Emergency');
    final advice = (card['advice']! as Json)[arabic ? 'ar' : 'en']! as String;
    talk
      ..customer(_of('There is smoke coming out of my AC', 'في دخان يطلع من المكيف'), input: 'voice')
      ..nida(
        '$advice ${_of('A colleague of mine is joining you. Are you outside now?', 'زميل لي بينضم إليك الآن. هل أنت في الخارج؟')}',
        card: FakeTalk.card('emergency', card),
        suggestions: [FakeTalk.suggestion(_of('Everyone is safe', 'الجميع بخير'), kind: 'safe')],
        changes: {
          'needs_human': true,
          'needs_human_reason': 'emergency',
          'safety': {'state': 'emergency', 'kind': 'fire', 'since': '2026-12-22T14:05:00.000000Z'},
        },
      );
  }

  void person() {
    asked();
    talk
      ..handover('asked')
      ..handover(
        'joined',
        changes: {
          'handler': 'dispatcher',
          'dispatcher': {
            'id': '01975b1e-3c5a-7c1d-9a51-0f4f5f2b7a11',
            'name': {'en': 'Mariam Saeed', 'ar': 'مريم سعيد'},
          },
        },
      )
      ..person(
        _of('Hello Layla, this is Mariam. Which building are you in?', 'مرحباً ليلى، معك مريم. في أي مبنى أنت؟'),
      );
  }

  void finding() => talk
    ..heard({
      'client_id': '01975b20-0000-7000-8000-0000000000f1',
      'kind': 'photo',
      'input': 'button',
      'photo_ids': ['photo-1'],
    })
    ..nida(
      _of('I see: ice on the copper pipe. Is it this?', 'أشوف: ثلج على أنبوب النحاس. هل هذا هو؟'),
      card: FakeTalk.card('finding', Examples.of('Finding')),
      changes: {
        'understood': understood(service: _ac, missing: ['place']),
      },
    );

  void closed() {
    booked();
    talk.change({'status': 'closed', 'closed_at': '2026-12-22T14:30:00.000000Z'});
  }
}

/// A server with [talk] behind it and the visits of a guest.
FakeApi talkServer(FakeTalk talk) {
  final server = visitsServer();
  talk.behind(server);
  return server;
}

/// The conversation at every point where the page looks different.
Map<String, void Function(TalkStory story)> talkStories = {
  'home': (_) {},
  'asked': (story) => story.asked(),
  'quote': (story) => story.quoted(),
  'booked': (story) => story.booked(),
  'emergency': (story) => story.emergency(),
  'person': (story) => story.person(),
  'finding': (story) => story.finding(),
  'closed': (story) => story.closed(),
};
