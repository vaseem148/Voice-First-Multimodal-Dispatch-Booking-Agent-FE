import 'package:nida_app/api/api.dart';

import 'examples.dart';

/// One conversation of the past, as a list tells it.
Json earlierTalk({
  String id = 'talk-1',
  (String, String)? summary = ('AC cleaning in Dubai Marina', 'تنظيف المكيف في دبي مارينا'),
  String? outcome = 'booked',
  String at = '2026-12-18T16:10:00.000000Z',
  String strokes = 'a2c3a2c1a4c1',
}) => Examples.of('Conversation', {
  'id': id,
  'status': outcome == null ? 'open' : 'closed',
  'outcome': outcome,
  'summary': summary == null ? null : {'en': summary.$1, 'ar': summary.$2},
  'last_message': {'author': 'agent', 'text': 'Where is it?', 'alt_text': 'أين المكان؟', 'language': 'en', 'at': at},
  'voiceprint': [
    for (var i = 0; i < strokes.length; i += 2)
      {
        'by': {'a': 'agent', 'c': 'customer', 'd': 'dispatcher'}[strokes[i]],
        'size': int.parse(strokes[i + 1]),
      },
  ],
  'started_at': at,
  'last_message_at': at,
  'closed_at': outcome == null ? null : at,
});

/// What somebody has talked about since the autumn.
List<Json> earlierTalks() => [
  earlierTalk(id: 'talk-0', summary: null, outcome: null, at: '2026-12-22T13:40:00.000000Z', strokes: 'a2c4a1'),
  earlierTalk(),
  earlierTalk(
    id: 'talk-2',
    summary: ('Moved the visit of the plumber to Sunday evening', 'نقل زيارة السباك إلى مساء الأحد'),
    outcome: 'rescheduled',
    at: '2026-12-11T06:32:00.000000Z',
    strokes: 'a2c4a3c1a2',
  ),
  earlierTalk(
    id: 'talk-3',
    summary: (
      'Smell of gas in the kitchen in Al Barsha, a colleague stayed on the line',
      'رائحة غاز في مطبخ في البرشاء، وبقي زميل على الخط',
    ),
    outcome: 'emergency',
    at: '2026-11-29T19:05:00.000000Z',
    strokes: 'a2c5a4d3c2d4c2d2c1d3a3c1a2',
  ),
  earlierTalk(
    id: 'talk-4',
    summary: ('What a deep cleaning costs', 'كم يكلّف التنظيف العميق'),
    outcome: 'answered',
    at: '2026-11-02T08:15:00.000000Z',
    strokes: 'a2c3a5',
  ),
];

Json pageOf(List<Json> items, {int page = 1, int limit = 20, int? total}) => {
  'items': items,
  'page': page,
  'limit': limit,
  'total': total ?? items.length,
};
