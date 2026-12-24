import 'package:nida_app/api/api.dart';
import 'package:nida_app/api/call.dart';

import 'examples.dart';
import 'fake_api.dart';

/// The moment at which the examples of the contract play: Bilal has been on his way for sixteen minutes and needs six more.
final DateTime storyTime = DateTime.utc(2026, 12, 22, 14, 5, 11);

/// The example of a visit, changed, with the first [events] entries of its history and [more] after them.
Json visitDetail(Json changes, {int events = 4, List<Json> more = const []}) {
  final detail = Examples.answer('getBooking')! as Json;
  return {
    'booking': {...detail['booking']! as Json, ...changes},
    'events': [...(detail['events']! as List).take(events), ...more],
  };
}

Json visitEvent(String kind, String at, {Json details = const {}}) => {
  'id': 'event-$kind',
  'kind': kind,
  'at': '2026-12-22T$at:00Z',
  'recorded_at': '2026-12-22T$at:00Z',
  'actor': 'technician',
  'actor_name': {'en': 'Bilal Hassan', 'ar': 'بلال حسن'},
  'details': details,
};

/// What is allowed in a state, as the server says it.
Json allowed({
  bool cancel = false,
  int fee = 0,
  bool move = false,
  bool edit = false,
  bool faster = false,
  List<String> steps = const [],
}) => {
  'cancel': cancel,
  'cancel_fee_fils': fee,
  'reschedule': move,
  'edit': edit,
  'assign': false,
  'unassign': false,
  'speed_up': faster,
  'steps': steps,
};

/// The same visit in every state that a customer sees.
Map<String, Json> visitStories() {
  Json times(Json changes) => {
    ...(Examples.answer('getBooking')! as Json)['booking']!.asJson['times']!.asJson,
    ...changes,
  };
  final hvac = {
    'code': 'ac_not_cooling',
    'category': 'ac',
    'name': {'en': 'AC not cooling', 'ar': 'المكيف لا يبرّد'},
  };
  return {
    'looking': visitDetail({
      'state': 'confirmed',
      'unit': null,
      'unit_phone': null,
      'eta_at': null,
      'can': allowed(cancel: true, edit: true),
    }, events: 1),
    'planned': visitDetail({
      'state': 'accepted',
      'kind': 'scheduled',
      'service': hvac,
      'eta_at': null,
      'window_start': '2026-12-24T14:00:00Z',
      'window_end': '2026-12-24T16:00:00Z',
      'due_at': '2026-12-24T16:00:00Z',
      'address_note': null,
      'can': allowed(cancel: true, move: true, edit: true),
    }, events: 3),
    'driving': visitDetail({}),
    'here': visitDetail(
      {
        'state': 'arrived',
        'eta_at': null,
        'version': 6,
        'can': allowed(edit: true),
        'times': times({'arrived_at': '2026-12-22T14:04:00Z'}),
      },
      more: [visitEvent('arrived', '14:04')],
    ),
    'working': visitDetail(
      {
        'state': 'working',
        'eta_at': null,
        'version': 7,
        'can': allowed(),
        'times': times({'arrived_at': '2026-12-22T13:58:00Z', 'started_at': '2026-12-22T14:00:00Z'}),
      },
      more: [visitEvent('arrived', '13:58'), visitEvent('working', '14:00')],
    ),
    'done': visitDetail(
      {
        'state': 'done',
        'eta_at': null,
        'version': 8,
        'can': allowed(),
        'proof_note': 'Battery charged and tested, 12.6 volts. The old one will last until spring.',
        'photos': [
          for (var i = 0; i < 2; i++) Examples.of('Photo', {'id': 'photo$i', 'purpose': 'proof'}),
        ],
      },
      more: [visitEvent('arrived', '13:55'), visitEvent('working', '13:57'), visitEvent('done', '14:04')],
    ),
    'not_done': visitDetail(
      {'state': 'not_done', 'eta_at': null, 'version': 8, 'end_reason': 'needs_parts', 'can': allowed()},
      more: [
        visitEvent('arrived', '13:55'),
        visitEvent('not_done', '14:02', details: {'reason': 'needs_parts'}),
      ],
    ),
    'cancelled': visitDetail(
      {
        'state': 'cancelled',
        'eta_at': null,
        'version': 6,
        'cancel_fee_fils': 5000,
        'end_reason': 'customer_changed_mind',
        'can': allowed(),
      },
      more: [
        visitEvent('cancelled', '14:01', details: {'reason': 'customer_changed_mind', 'fee_fils': 5000}),
      ],
    ),
  };
}

extension on Object {
  Json get asJson => this as Json;
}

/// A server on which the visit stands as in one of the [visitStories].
FakeApi visitServer(Json detail) => FakeApi()
  ..answer('getBooking', detail)
  ..on('trackBooking', (_) {
    final booking = detail['booking']! as Json;
    if (booking['state'] == 'en_route') return Examples.of('Track');
    return Examples.of('Track', {
      'state': booking['state'],
      'position': null,
      'legs': <Json>[],
      'eta_at': booking['eta_at'],
      'eta_from': null,
      'eta_to': null,
      'version': booking['version'],
    });
  });

Json visitBrief(String id, Json changes) => Examples.of('BookingBrief', {'id': id, ...changes});

/// Visits of every kind: one on its way, two that will come and some that are over.
FakeApi visitsServer({int over = 26}) => FakeApi()..on('listBookings', (call) => visitsAnswer(call, over: over));

/// One page of these visits, as it is asked for.
Json visitsAnswer(Call<Object?> call, {int over = 26}) {
  const services = [
    ['kitchen_tap', 'plumbing', 'Kitchen tap', 'حنفية المطبخ'],
    ['car_lockout', 'roadside', 'Locked out of the car', 'المفتاح داخل السيارة'],
    ['ac_service', 'ac', 'AC service', 'صيانة المكيف'],
  ];
  Json service(int i) {
    final [code, category, en, ar] = services[i % services.length];
    return {
      'code': code,
      'category': category,
      'name': {'en': en, 'ar': ar},
    };
  }

  final ended = '${call.query['state']}'.contains('done');
  final items = ended
      ? [
          for (var i = 0; i < over; i++)
            visitBrief('over$i', {
              'code': 'ND-4100${10 + i}',
              'state': i == 2 ? 'cancelled' : 'done',
              'kind': 'scheduled',
              'service': service(i),
              'window_start': DateTime.utc(2026, 12, 18 - i, 6).toIso8601String(),
              'window_end': DateTime.utc(2026, 12, 18 - i, 8).toIso8601String(),
              'eta_at': null,
            }),
        ]
      : [
          Examples.of('BookingBrief'),
          for (final (i, day) in [24, 27].indexed)
            visitBrief('soon$i', {
              'code': 'ND-48300$i',
              'state': 'accepted',
              'kind': 'scheduled',
              'service': service(i + 2),
              'place': {
                'area_id': 'dubai-marina',
                'area': {'en': 'Dubai Marina', 'ar': 'دبي مارينا'},
                'lat': 25.0772,
                'lng': 55.1393,
                'exact': true,
                'label': null,
              },
              'window_start': '2026-12-${day}T14:00:00Z',
              'window_end': '2026-12-${day}T16:00:00Z',
              'due_at': '2026-12-${day}T16:00:00Z',
              'eta_at': null,
            }),
        ];
  final limit = int.parse('${call.query['limit'] ?? 20}');
  final page = int.parse('${call.query['page'] ?? 1}');
  return {
    'items': items.skip((page - 1) * limit).take(limit).toList(),
    'total': items.length,
    'page': page,
    'limit': limit,
  };
}

/// A few places of Dubai, as `listPlaces` tells them.
Json dubaiPlaces() {
  Json place(String id, String en, String ar, double lat, double lng) => {
    'id': id,
    'name': {'en': en, 'ar': ar},
    'lat': lat,
    'lng': lng,
  };
  return {
    ...Examples.answer('listPlaces')! as Json,
    'areas': [
      place('al-barsha', 'Al Barsha', 'البرشاء', 25.1130, 55.2000),
      place('barsha-heights', 'Barsha Heights', 'برشا هايتس', 25.0970, 55.1750),
      place('dubai-marina', 'Dubai Marina', 'دبي مارينا', 25.0772, 55.1393),
    ],
    'landmarks': [
      {...place('moe', 'Mall of the Emirates', 'مول الإمارات', 25.1181, 55.2005), 'area_id': 'al-barsha'},
    ],
  };
}

/// A short catalogue, with something of every kind.
Json catalog() {
  Json service(String code, String category, String en, String ar, String textEn, String textAr, int price) =>
      Examples.of('Service', {
        'code': code,
        'category': category,
        'name': {'en': en, 'ar': ar},
        'description': {'en': textEn, 'ar': textAr},
        'price_fils': price,
        'from_fils': price + (category == 'roadside' ? 4900 : 7900),
      });
  return {
    'items': [
      service(
        'ac_not_cooling',
        'ac',
        'AC not cooling',
        'المكيف لا يبرّد',
        'We find out why and fix it. Gas and parts are quoted before we go on.',
        'نحدد السبب ونصلحه. الغاز والقطع بسعر نوضحه قبل المتابعة.',
        14900,
      ),
      service(
        'water_leak',
        'plumbing',
        'Water leak',
        'تسرب مياه',
        'We stop the water and repair the pipe or the joint.',
        'نوقف المياه ونصلح الأنبوب أو الوصلة.',
        15900,
      ),
      service(
        'power_trip',
        'electrical',
        'Power keeps going off',
        'انقطاع الكهرباء المتكرر',
        'We find the faulty line and make it safe.',
        'نجد الخط المعطل ونجعله آمناً.',
        13900,
      ),
      service(
        'handyman_hour',
        'handyman',
        'Handyman, one hour',
        'فني صيانة، ساعة واحدة',
        'Shelves, curtains, doors and other small things.',
        'رفوف وستائر وأبواب وأعمال صغيرة أخرى.',
        9900,
      ),
      service(
        'battery_jump',
        'roadside',
        'Battery jump-start',
        'تشغيل بطارية السيارة',
        'We start your car and test the battery.',
        'نشغّل سيارتك ونفحص البطارية.',
        9000,
      ),
      service(
        'flat_tyre',
        'roadside',
        'Flat tyre',
        'إطار مثقوب',
        'We put on your spare wheel.',
        'نركّب إطارك الاحتياطي.',
        9000,
      ),
      service(
        'tow_car',
        'roadside',
        'Tow a car',
        'سحب سيارة',
        'We bring your car to a garage of your choice.',
        'ننقل سيارتك إلى الكراج الذي تختاره.',
        25000,
      ),
    ],
  };
}
