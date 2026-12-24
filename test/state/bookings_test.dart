import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/bookings.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/states.dart';

Json _brief(String id, String state, {int version = 1, int day = 23, String kind = 'scheduled'}) =>
    Examples.of('BookingBrief', {
      'id': id,
      'state': state,
      'kind': kind,
      'version': version,
      'window_start': '2026-12-${day}T04:00:00Z',
      'window_end': '2026-12-${day}T06:00:00Z',
      'due_at': '2026-12-${day}T06:00:00Z',
    });

Json _page(List<Json> items, {int? total, int page = 1, int limit = 20}) => {
  'items': items,
  'total': total ?? items.length,
  'page': page,
  'limit': limit,
};

void main() {
  late FakeApi server;
  late FakeLive live;
  late ProviderContainer container;
  late List<Json> open;
  late List<Json> over;

  Visits visits() => container.read(bookingsProvider).requireValue;
  List<String> ids(List<BookingBrief> list) => [for (final visit in list) visit.id];
  String topic() => live.topics.single;

  setUp(() {
    open = [_brief('later', 'accepted', day: 24), _brief('soon', 'assigned')];
    over = [for (var i = 0; i < 45; i++) _brief('over$i', 'done', day: 20)];
    server = FakeApi()
      ..on('listBookings', (call) {
        final states = call.query['state'].toString();
        if (!states.contains('done')) return _page(open);
        final limit = int.parse('${call.query['limit']}');
        final page = int.parse('${call.query['page'] ?? 1}');
        return _page(over.skip((page - 1) * limit).take(limit).toList(), total: over.length, page: page, limit: limit);
      });
    live = FakeLive();
    container = states(server: server, live: live);
  });

  Future<void> start() {
    container.listen(bookingsProvider, (_, _) {});
    return arrive();
  }

  test('the soonest first; an urgent visit and one that is under way stand before it', () async {
    open.addAll([_brief('driving', 'en_route', day: 26), _brief('urgent', 'confirmed', day: 25, kind: 'urgent')]);
    await start();
    expect(ids(visits().now), ['urgent', 'driving']);
    expect(ids(visits().later), ['soon', 'later']);
    expect(container.read(tripProvider)?.id, 'urgent');
  });

  test('twenty at a time; two taps at once load one page', () async {
    await start();
    expect(visits().over, hasLength(20));
    expect(visits().hasMore, isTrue);
    final state = container.read(bookingsProvider.notifier);
    await Future.wait([state.more(), state.more()]);
    expect(visits().over, hasLength(40));
    await state.more();
    expect(visits().over, hasLength(45));
    expect(visits().hasMore, isFalse);
    final asked = server.sent('listBookings').length;
    await state.more();
    expect(server.sent('listBookings'), hasLength(asked), reason: 'there is nothing more to ask for');
  });

  test('a page that does not come leaves the list as it is and can be asked for again', () async {
    await start();
    final state = container.read(bookingsProvider.notifier);
    server.silence('listBookings');
    await expectLater(state.more(), throwsA(isA<NoAnswer>()));
    expect(visits().over, hasLength(20));
    server.on('listBookings', (_) => _page(over.skip(20).take(20).toList(), total: 45, page: 2));
    await state.more();
    expect(visits().over, hasLength(40));
  });

  test('a visit that ends goes over to the finished ones, once', () async {
    await start();
    for (var i = 0; i < 2; i++) {
      live.tell(topic(), 'booking', _brief('soon', 'done', version: 9));
    }
    expect(ids(visits().open), ['later']);
    expect(visits().over.first.id, 'soon');
    expect(visits().overInAll, 46);
  });

  test('an older copy of a visit does not bring it back', () async {
    await start();
    live
      ..tell(topic(), 'booking', _brief('soon', 'cancelled', version: 9))
      ..tell(topic(), 'booking', _brief('soon', 'accepted', version: 8));
    expect(ids(visits().open), ['later']);
  });

  test('a new visit that is told while the lists are on their way is there', () async {
    final answer = server.hold('listBookings');
    await start();
    live.tell(topic(), 'booking', _brief('new', 'confirmed', day: 22));
    answer.complete(_page(open));
    await arrive();
    expect(ids(visits().open).first, 'new');
  });
  test('the same when the lists are read again later', () async {
    await start();
    final answer = server.hold('listBookings');
    final joined = live.join(topic());
    await arrive();
    live.tell(topic(), 'booking', _brief('new', 'confirmed', day: 22));
    answer.complete(_page(open));
    await joined;
    expect(ids(visits().open), ['new', 'soon', 'later']);
  });
}
