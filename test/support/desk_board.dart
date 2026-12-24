import 'package:clock/clock.dart';
import 'package:nida_app/api/api.dart';

import 'examples.dart';
import 'fake_api.dart';

String _id(int number) => '01975b20-0000-7000-8000-${number.toString().padLeft(12, '0')}';

Json _both(String en, String ar) => {'en': en, 'ar': ar};

String _at(Duration fromNow) => clock.now().toUtc().add(fromNow).toIso8601String();

String _in(int minutes) => _at(Duration(minutes: minutes));

/// The evening of the demo company: what is late, who drives, who is in danger. All times are seen from now.
abstract final class DeskBoardExample {
  static const _places = {
    'marina': ('Dubai Marina', 'دبي مارينا', 25.0805, 55.1403),
    'business-bay': ('Business Bay', 'الخليج التجاري', 25.1850, 55.2650),
    'garhoud': ('Al Garhoud', 'القرهود', 25.2430, 55.3480),
    'barsha': ('Al Barsha', 'البرشاء', 25.1130, 55.2000),
    'barsha-heights': ('Barsha Heights', 'برشا هايتس', 25.0980, 55.1770),
    'jumeirah': ('Jumeirah', 'جميرا', 25.2050, 55.2420),
    'springs': ('The Springs', 'الينابيع', 25.0600, 55.1880),
    'qusais': ('Al Qusais', 'القصيص', 25.2720, 55.3780),
    'creek': ('Creek Harbour', 'ميناء الخور', 25.2060, 55.3440),
    'deira': ('Deira', 'ديرة', 25.2700, 55.3170),
    'quoz': ('Al Quoz', 'القوز', 25.1400, 55.2350),
    'jvc': ('Jumeirah Village Circle', 'قرية جميرا الدائرية', 25.0566, 55.2080),
    'oasis': ('Silicon Oasis', 'واحة السيليكون', 25.1210, 55.3800),
    'ranches': ('Arabian Ranches', 'المرابع العربية', 25.0520, 55.2700),
    'palm': ('Palm Jumeirah', 'نخلة جميرا', 25.1160, 55.1380),
  };

  static Json place(String key) {
    final (en, ar, lat, lng) = _places[key]!;
    return {'area_id': key, 'area': _both(en, ar), 'lat': lat, 'lng': lng, 'exact': true, 'label': null};
  }

  static const _units = [
    // number, code, kind, name, place, moved by, activity, heading
    (202, 'ROAD-02', 'road_van', 'Bilal Hassan', 'بلال حسن', 'quoz', 'driving', 230),
    (205, 'ROAD-05', 'road_van', 'Karim Aziz', 'كريم عزيز', 'jumeirah', 'driving', 60),
    (208, 'ROAD-08', 'road_van', 'Tariq Salem', 'طارق سالم', 'creek', 'driving', 20),
    (103, 'AC-03', 'technician', 'Imran Yousuf', 'عمران يوسف', 'barsha', 'driving', 210),
    (102, 'EL-02', 'technician', 'Joel Santos', 'جويل سانتوس', 'jumeirah', 'at_customer', 0),
    (104, 'PL-02', 'technician', 'Ravi Menon', 'رافي مينون', 'springs', 'at_customer', 0),
    (301, 'REC-01', 'tow_truck', 'Hamad Nasser', 'حمد ناصر', 'qusais', 'driving', 120),
    (105, 'HM-04', 'technician', 'Samir Haddad', 'سمير حداد', 'creek', 'offered', 0),
    (106, 'AC-01', 'technician', 'Omar Qasim', 'عمر قاسم', 'deira', 'free', 0),
    (107, 'AC-05', 'technician', 'Faisal Omar', 'فيصل عمر', 'jvc', 'free', 0),
    (108, 'PL-05', 'technician', 'Nabil Aziz', 'نبيل عزيز', 'oasis', 'free', 0),
    (209, 'ROAD-09', 'road_van', 'Zain Malik', 'زين مالك', 'ranches', 'free', 0),
    (302, 'REC-02', 'tow_truck', 'Yusuf Idris', 'يوسف إدريس', 'garhoud', 'free', 0),
    (109, 'EL-04', 'technician', 'Adel Farah', 'عادل فرح', 'palm', 'off', 0),
  ];

  static Json unit(int number) {
    final (_, code, kind, en, ar, where, activity, heading) = _units.firstWhere((unit) => unit.$1 == number);
    final (_, _, lat, lng) = _places[where]!;
    return Examples.of('Unit', {
      'id': _id(number),
      'code': code,
      'kind': kind,
      'name': _both(en, ar),
      'plate': 'N 0$number',
      'phone': '+971500000$number',
      'lat': lat + (number % 7 - 3) * .0042,
      'lng': lng + (number % 5 - 2) * .0051,
      'heading': heading,
      'duty': activity == 'off' ? 'off' : 'on',
      'activity': activity,
      'shift_start': _in(-300),
      'shift_end': _in(300),
      'off_until': activity == 'off' ? _in(180) : null,
      'off_reason': activity == 'off' ? 'Van in the workshop' : null,
      'booking_id': activity == 'driving' || activity == 'at_customer' ? _id(800 + number) : null,
      'eta_at': activity == 'driving' ? _in(6) : null,
      'jobs_today': number % 4 + 2,
      'version': 3,
    });
  }

  static Json _ref(int number) {
    final all = unit(number);
    return {
      for (final key in ['id', 'code', 'kind', 'name', 'vehicle', 'plate']) key: all[key],
    };
  }

  static const List<(int, String, String, String, String, String, String, String, int, String, int?, int?)> _jobs = [
    // number, service, category, name, place, customer, unit, state, minutes in hand, arrives in
    (
      1,
      'pipe_leak',
      'plumbing',
      'Leaking pipe or tap',
      'تسريب ماسورة أو صنبور',
      'marina',
      'Hana Idris',
      'هناء إدريس',
      0,
      'confirmed',
      null,
      null,
    ),
    (
      2,
      'flat_tyre',
      'roadside',
      'Flat tyre',
      'إطار مثقوب',
      'business-bay',
      'Daniel Reyes',
      'دانيال رييس',
      205,
      'en_route',
      4,
      13,
    ),
    (
      3,
      'car_lockout',
      'roadside',
      'Locked out of the car',
      'المفتاح داخل السيارة',
      'garhoud',
      'Amina Saleh',
      'أمينة صالح',
      208,
      'en_route',
      8,
      9,
    ),
    (
      4,
      'battery_jump',
      'roadside',
      'Battery jump-start',
      'تشغيل بطارية السيارة',
      'barsha',
      'Layla Mansour',
      'ليلى منصور',
      202,
      'en_route',
      22,
      6,
    ),
    (
      5,
      'ac_leak',
      'ac',
      'AC leaking water',
      'المكيف يسرّب ماء',
      'barsha-heights',
      'Priya Raman',
      'بريا رامان',
      103,
      'accepted',
      35,
      20,
    ),
    (
      6,
      'power_out',
      'electrical',
      'Power is out',
      'الكهرباء مقطوعة',
      'jumeirah',
      'Sara Nasser',
      'سارة ناصر',
      102,
      'working',
      48,
      27,
    ),
    (
      7,
      'blocked_drain',
      'plumbing',
      'Blocked drain',
      'انسداد التصريف',
      'springs',
      'Marco Silva',
      'ماركو سيلفا',
      104,
      'arrived',
      64,
      35,
    ),
    (
      8,
      'tow',
      'roadside',
      'Car to the workshop',
      'نقل السيارة إلى الورشة',
      'qusais',
      'Yousef Haddad',
      'يوسف حداد',
      301,
      'accepted',
      71,
      39,
    ),
    (
      9,
      'tv_mount',
      'handyman',
      'TV on the wall',
      'تثبيت تلفاز',
      'creek',
      'Noor Aziz',
      'نور عزيز',
      105,
      'assigned',
      98,
      65,
    ),
    (
      10,
      'ac_service',
      'ac',
      'AC service',
      'صيانة المكيف',
      'oasis',
      'George Mathew',
      'جورج ماثيو',
      0,
      'confirmed',
      340,
      null,
    ),
  ];

  static Json job(int number) {
    final (_, code, category, en, ar, where, nameEn, nameAr, unit, state, slack, arrives) = _jobs.firstWhere(
      (job) => job.$1 == number,
    );
    return Examples.of('BookingBrief', {
      'id': _id(800 + number),
      'code': 'ND-48210$number',
      'state': state,
      'kind': number > 8 ? 'scheduled' : 'urgent',
      'service': {'code': code, 'category': category, 'name': _both(en, ar)},
      'place': place(where),
      'window_start': _in(-10),
      'window_end': _in(80),
      'due_at': _in((arrives ?? -9) + (slack ?? 0)),
      'eta_at': arrives == null ? null : _in(arrives),
      'unit': unit == 0 ? null : _ref(unit),
      'customer_name': _both(nameEn, nameAr),
      'customer_phone': '+9715000001${number.toString().padLeft(2, '0')}',
      'risk': {
        'level': slack == null
            ? 'late'
            : slack < 15
            ? 'at_risk'
            : 'ok',
        'slack_min': slack,
      },
      'version': 2,
    });
  }

  static const conversationIds = [1, 2, 3, 4, 5, 6];

  static Json conversation(int number, [Json changes = const {}]) {
    Json talk(String en, String ar, String print, Json more) => Examples.of('Conversation', {
      'id': _id(number),
      'customer': {'id': _id(900 + number), 'name': _both(en, ar), 'phone': '+97150000016$number'},
      'voiceprint': [
        for (var i = 0; i < print.length; i += 2)
          {
            'by': switch (print[i]) {
              'c' => 'customer',
              'd' => 'dispatcher',
              _ => 'agent',
            },
            'size': int.parse(print[i + 1]),
          },
      ],
      'last_message_at': _at(Duration(seconds: -20 * number)),
      'started_at': _in(-4 - number),
      'version': 5,
      ...more,
    });

    Json said(String author, String text, String other, [String language = 'en']) => {
      'last_message': {
        'author': author,
        'text': text,
        'alt_text': other,
        'language': language,
        'at': _at(Duration(seconds: -20 * number)),
      },
    };

    final json = switch (number) {
      1 => talk('Omar Farouk', 'عمر فاروق', 'a2c3a5', {
        'needs_human': true,
        'needs_human_reason': 'emergency',
        'safety': {'state': 'emergency', 'kind': 'fire', 'since': _at(const Duration(seconds: -42))},
        'understood': {
          'service': {'code': 'ac_not_cooling', 'category': 'ac', 'name': _both('AC not cooling', 'المكيف لا يبرّد')},
          'place': null,
          'destination': null,
          'when': null,
          'missing': ['place', 'when'],
        },
        'open_quote_id': null,
        ...said(
          'agent',
          'This sounds like a fire. Leave the room now, close the door and call Civil Defence on 997 from outside. A colleague of mine is joining you.',
          'يبدو أن هناك حريقًا. اخرج من الغرفة الآن وأغلق الباب واتصل بالدفاع المدني على ٩٩٧ من الخارج. ينضم إليك أحد زملائي.',
        ),
      }),
      2 => talk('Layla Mansour', 'ليلى منصور', 'a3c5a4c2a4', {
        ...said(
          'agent',
          'Shall I book it? Thursday, 18:00 to 20:00, AED 228',
          'أحجز الموعد؟ الخميس ١٨:٠٠ – ٢٠:٠٠، ٢٢٨ درهمًا',
        ),
      }),
      3 => talk('Yousef Haddad', 'يوسف حداد', 'a2c5a3c4a2c3a4', {
        'channel': 'whatsapp',
        'language': 'ar',
        'open_quote_id': null,
        'booking': {'id': _id(808), 'code': 'ND-482108', 'state': 'accepted'},
        ...said('agent', 'السطحة على بُعد ١٤ دقيقة', 'The recovery truck is 14 minutes away', 'ar'),
      }),
      4 => talk('Priya Raman', 'بريا رامان', 'a3c5a2c2d3c2d2c3', {
        'open_quote_id': null,
        'booking': {'id': _id(805), 'code': 'ND-482105', 'state': 'accepted'},
        'takeovers': 1,
        ...said('agent', 'Booked. Imran comes at 18:25.', 'تم الحجز. يصل عمران في ١٨:٢٥.'),
      }),
      5 => talk('Daniel Reyes', 'دانيال رييس', 'a2c3a2', {
        'open_quote_id': null,
        'understood': {
          'place': null,
          'missing': ['place'],
        },
        ...said('agent', 'Which community are you in?', 'في أي منطقة أنت؟'),
      }),
      _ => talk('Amina Saleh', 'أمينة صالح', 'a2c4a3c4a3', {
        'language': 'ar',
        'open_quote_id': null,
        'needs_human': true,
        'needs_human_reason': 'asked',
        ...said('customer', 'أريد أن أتحدث مع موظف', 'I want to talk to a person', 'ar'),
      }),
    };
    return {...json, ...changes};
  }

  static Json board({bool danger = true, bool empty = false}) => {
    'at': _in(0),
    'units': [for (final unit in _units) DeskBoardExample.unit(unit.$1)],
    'jobs': [
      if (!empty)
        for (final job in _jobs) DeskBoardExample.job(job.$1),
    ],
    'conversations': [
      if (!empty)
        for (final number in conversationIds)
          if (danger || number != 1) conversation(number),
    ],
    'alerts': const <Object?>[],
    'today': {
      'open_jobs': empty ? 0 : _jobs.length,
      'at_risk_jobs': empty ? 0 : 2,
      'late_jobs': empty ? 0 : 1,
      'done_jobs': 19,
      'units_on_duty': 13,
      'units_free': 5,
      'conversations_open': 6,
      'waiting_for_human': danger ? 2 : 1,
      'assign_seconds_median': 36,
      'agent_alone_percent': 88.5,
    },
    'online': {'dispatchers': 3, 'technicians': 1, 'customers': 2},
  };

  static Json message(int seq, String author, String text, [Json changes = const {}]) => Examples.of('Message', {
    'id': _id(7000 + seq),
    'conversation_id': _id(1),
    'seq': seq,
    'client_id': author == 'customer' ? _id(7500 + seq) : null,
    'author': author,
    'author_name': null,
    'kind': 'text',
    'input': author == 'customer' ? 'voice' : null,
    'language': 'en',
    'text': text,
    'alt_text': null,
    'card': null,
    'suggestions': const <Object?>[],
    'photos': const <Object?>[],
    'created_at': _at(Duration(seconds: -60 + seq * 4)),
    ...changes,
  });

  static Json _card(String type, Json more) => {
    'type': type,
    'quote': null,
    'booking': null,
    'emergency': null,
    'finding': null,
    'handover': null,
    ...more,
  };

  static Json tool(int number, int afterSeq, String name, Json arguments, Json result, {String? error, int ms = 3}) => {
    'id': _id(7700 + number),
    'conversation_id': _id(1),
    'after_seq': afterSeq,
    'position': number,
    'name': name,
    'arguments': arguments,
    'result': result,
    'ok': error == null,
    'error_code': error,
    'duration_ms': ms,
    'at': _at(const Duration(seconds: -50)),
  };

  /// The conversation with Omar, before somebody has taken it over or after it.
  static Json detail({bool taken = false, Json changes = const {}}) => {
    'conversation': conversation(1, {
      if (taken) ...{
        'handler': 'dispatcher',
        'dispatcher': {
          'id': personOf(Role.dispatcher)['id'],
          'name': _both('Mariam Saeed', 'مريم سعيد'),
          'phone': null,
        },
        'needs_human': false,
        'needs_human_reason': null,
        'version': 6,
      },
      ...changes,
    }),
    'messages': [
      message(1, 'agent', 'Hello Omar, this is Nida. What can we do for you?', {
        'alt_text': 'مرحبًا عمر، معك نداء. كيف نساعدك؟',
      }),
      message(2, 'customer', 'My AC is not cooling and there is smoke coming out of my AC'),
      message(
        3,
        'agent',
        'This sounds like a fire. Leave the room now, close the door and call Civil Defence on 997 from outside. A colleague of mine is joining you.',
        {
          'alt_text': 'يبدو أن هناك حريقًا. اخرج من الغرفة الآن وأغلق الباب واتصل بالدفاع المدني على ٩٩٧ من الخارج. ينضم إليك أحد زملائي.',
          'card': _card('emergency', {'emergency': Examples.of('Emergency')}),
        },
      ),
      if (taken) ...[
        message(4, 'system', '', {
          'card': _card('handover', {
            'handover': {'state': 'joined', 'name': _both('Mariam Saeed', 'مريم سعيد')},
          }),
        }),
        message(5, 'dispatcher', 'Omar, this is Mariam. Are you outside now, and is anyone still in the flat?', {
          'author_name': _both('Mariam Saeed', 'مريم سعيد'),
        }),
        message(6, 'customer', 'I am outside. Nobody is inside', {'input': 'typed'}),
      ],
    ],
    'has_more': false,
    'tool_calls': [
      tool(
        1,
        2,
        'find_service',
        {'text': 'My AC is not cooling'},
        {
          'services': [
            {'code': 'ac_not_cooling', 'name': 'AC not cooling'},
          ],
        },
        ms: 2,
      ),
      tool(2, 2, 'locate', {'text': 'flat'}, const {}, error: 'outside_area', ms: 1),
      tool(3, 2, 'report_emergency', {'kind': 'fire'}, const {}),
    ],
  };

  /// A server with this board behind it.
  static FakeApi server({bool danger = true, bool empty = false}) => FakeApi()
    ..on('getBoard', (_) => board(danger: danger, empty: empty))
    ..on('getConversation', (_) => detail());
}
