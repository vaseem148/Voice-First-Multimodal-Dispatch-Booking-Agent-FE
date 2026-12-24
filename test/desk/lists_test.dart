import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';

import '../support/desk_board.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';
import '../support/shoot.dart';

const _bilal = '01975b20-0000-7000-8000-000000000202';
const Glance _wide = (arabic: false, dark: false, size: wide, text: 1);

void main() {
  late FakeApi server;

  Json pageOf(List<Json> items, {int page = 1, int? total}) => {
    'items': items,
    'page': page,
    'limit': 25,
    'total': total ?? items.length,
  };

  setUp(() {
    server = DeskBoardExample.server()
      ..answer('listBookings', pageOf([for (var i = 1; i <= 7; i++) DeskBoardExample.job(i)], total: 60))
      ..answer(
        'listConversations',
        pageOf([for (final id in DeskBoardExample.conversationIds) DeskBoardExample.conversation(id)]),
      );
  });

  Future<ProviderContainer> open(WidgetTester tester, String address, {Glance glance = _wide}) =>
      tester.open(address, role: Role.dispatcher, glance: glance, server: server, live: FakeLive());

  group('the lists fit', () {
    for (final glance in [
      ...glances,
      (arabic: false, dark: false, size: const Size(1024, 768), text: 1.0),
      (arabic: true, dark: false, size: const Size(920, 640), text: 1.6),
    ]) {
      testWidgets(nameOf(glance), (tester) async {
        for (final address in [
          '/desk/bookings',
          '/desk/bookings?state=done&day=last&category=ac&q=Omar&sort=due&page=2',
          '/desk/conversations',
          '/desk/conversations?status=closed&handler=agent',
          '/desk/units',
          '/desk/units?kind=technician&skill=plumbing',
        ]) {
          await open(tester, glance.arabic ? '/ar$address' : address, glance: glance);
          expect(tester.takeException(), isNull, reason: address);
          await tester.keep(address, glance);
        }
      });
    }
  });

  testWidgets('what is typed is looked for a moment after the last letter, and stands in the address', (tester) async {
    final app = await open(tester, '/desk/bookings?page=2');
    expect(server.sent('listBookings').single.query['page'], '2');

    await tester.enterText(find.byType(TextField), 'Oma');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), 'Omar');
    await tester.pump(const Duration(milliseconds: 200));
    expect(server.sent('listBookings'), hasLength(1), reason: 'nobody looks for half a word');
    await tester.pump(const Duration(milliseconds: 150));
    await tester.settle();
    expect(server.sent('listBookings'), hasLength(2));
    expect(server.sent('listBookings').last.query, containsPair('q', 'Omar'));
    expect(server.sent('listBookings').last.query['page'], '1', reason: 'another question begins at the first page');
    expect(app.address, '/desk/bookings?q=Omar');

    await tester.tap(find.bySemanticsLabel('Remove').last);
    await tester.settle();
    expect(app.address, '/desk/bookings');
  });

  testWidgets('a filter goes into the address and comes back with it', (tester) async {
    final app = await open(tester, '/desk/bookings');
    expect(find.text('60 in total'), findsOne);
    await tester.tap(find.text('State').first);
    await tester.settle();
    await tester.tap(find.text('Done').last);
    await tester.settle();
    expect(app.address, '/desk/bookings?state=done');
    expect('${server.sent('listBookings').last.query['state']}', contains('done'));

    await tester.tap(find.text('Clear filters'));
    await tester.settle();
    expect(app.address, '/desk/bookings');
  });

  testWidgets('the next page, and a row that opens beside the list', (tester) async {
    final app = await open(tester, '/desk/bookings');
    await tester.scrollUntilVisible(find.bySemanticsLabel('Next page'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.bySemanticsLabel('Next page'));
    await tester.settle();
    expect(app.address, '/desk/bookings?page=2');

    app.router.go('/desk/bookings');
    await tester.settle();
    await tester.tap(find.text(DeskBoardExample.job(1)['code']! as String).first);
    await tester.settle();
    expect(app.address, '/desk/bookings?job=${DeskBoardExample.job(1)['id']}');
    expect(tester.takeException(), isNull);
  });

  testWidgets('nothing fits what somebody looks for', (tester) async {
    server.answer('listConversations', pageOf([]));
    final app = await open(tester, '/desk/conversations?q=xyz');
    expect(find.textContaining('Nothing matches'), findsOne);
    await tester.tap(find.text('Clear filters').last);
    await tester.settle();
    expect(app.address, '/desk/conversations');
  });

  testWidgets('a list that does not come says so and is asked for again', (tester) async {
    server.refuse('listBookings', ProblemCode.internal, status: 500);
    await open(tester, '/desk/bookings');
    expect(find.text('Try again'), findsOne);
    server.answer('listBookings', pageOf([DeskBoardExample.job(1)]));
    await tester.tap(find.text('Try again'));
    await tester.settle();
    expect(find.text(DeskBoardExample.job(1)['code']! as String), findsWidgets);
  });

  testWidgets('units are searched here, without a question to the server', (tester) async {
    await open(tester, '/desk/units');
    await tester.enterText(find.byType(TextField), 'PL-02');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.settle();
    expect(find.text('PL-02'), findsWidgets);
    expect(find.text('ROAD-02'), findsNothing);
  });

  testWidgets('a unit comes back on duty with one tap, and a second tap changes nothing', (tester) async {
    final off = {...DeskBoardExample.unit(109), 'duty': 'off', 'activity': 'off'};
    server.on(
      'getBoard',
      (_) => {
        ...DeskBoardExample.board(),
        'units': [off, DeskBoardExample.unit(106)],
      },
    );
    await open(tester, '/desk/units');
    final answer = server.hold('setDuty');
    final turn = find.byType(Switch).first;
    final which = tester.widget<Switch>(find.byType(Switch).first).value ? find.byType(Switch).last : turn;
    await tester.tap(which);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(which);
    await tester.pump(const Duration(milliseconds: 100));
    expect(server.sent('setDuty'), hasLength(1));
    answer.complete({
      'unit': {...off, 'duty': 'on', 'activity': 'free', 'version': (off['version']! as int) + 1},
      'moved': 0,
      'without_unit': <Object?>[],
    });
    await tester.settle();
    expect(tester.widgetList<Switch>(find.byType(Switch)).every((it) => it.value), isTrue);
  });

  testWidgets('a duty that the server refuses is said in words, and the switch stays where it was', (tester) async {
    server
      ..on(
        'getBoard',
        (_) => {
          ...DeskBoardExample.board(),
          'units': [
            {...DeskBoardExample.unit(109), 'duty': 'off', 'activity': 'off'},
          ],
        },
      )
      ..silence('setDuty');
    await open(tester, '/desk/units');
    await tester.tap(find.byType(Switch));
    await tester.settle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.textContaining('Nida does not answer'), findsWidgets);
  });

  testWidgets('a unit opens beside the list', (tester) async {
    await open(tester, '/desk/units?unit=$_bilal');
    expect(find.text('Bilal Hassan'), findsAtLeast(2));
    expect(tester.takeException(), isNull);
  });
}
