import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/vans.dart';

import '../support/desk_board.dart';
import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';

void main() {
  late FakeApi server;
  late FakeLive live;
  late ProviderContainer app;

  setUp(() {
    server = DeskBoardExample.server();
    live = FakeLive();
    app = ProviderContainer(
      retry: (_, _) => null,
      overrides: [apiProvider.overrideWithValue(Api(server)), liveProvider.overrideWithValue(live)],
    )..listen(boardProvider, (_, _) {});
    addTearDown(app.dispose);
  });

  DeskBoard board() => app.read(boardProvider).board!;
  Json job(int number, Json changes) => {...DeskBoardExample.job(number), ...changes};

  test('everything is read when the topic is joined, and again after every reconnect', () async {
    await pumpEventQueue();
    expect(server.sent('getBoard'), hasLength(1));
    await live.join('board');
    expect(server.sent('getBoard'), hasLength(2));
    expect(board().jobs, hasLength(10));
    expect(board().talks, hasLength(6));
    expect(board().emergencies.single.customer.name.en, 'Omar Farouk');
  });

  test('a higher version wins, an older one is ignored, a job that ended goes', () async {
    await pumpEventQueue();
    final id = board().jobs.keys.first;
    live.tell('board', 'job', job(1, {'version': 3, 'state': 'assigned'}));
    expect(board().jobs[id]!.state, BookingState.assigned);
    live.tell('board', 'job', job(1, {'version': 2, 'state': 'confirmed'}));
    expect(board().jobs[id]!.state, BookingState.assigned);
    live.tell('board', 'job_gone', {'id': id});
    expect(board().jobs, isNot(contains(id)));
  });

  test('what happens while the board is being read is not lost', () async {
    final answer = server.hold('getBoard');
    await pumpEventQueue();
    live.tell('board', 'job', job(1, {'version': 9, 'state': 'accepted'}));
    answer.complete(DeskBoardExample.board());
    await pumpEventQueue();
    expect(board().jobs.values.first.state, BookingState.accepted);
  });

  test('a conversation that is closed leaves the board', () async {
    await pumpEventQueue();
    live.tell(
      'board',
      'conversation',
      DeskBoardExample.conversation(2, {'status': 'closed', 'closed_at': '2026-12-24T10:00:00.000000Z', 'version': 9}),
    );
    expect(board().talks, hasLength(5));
  });

  test('an emergency that a colleague has taken over sounds no more, but stays an emergency', () async {
    await pumpEventQueue();
    expect(board().unanswered, hasLength(1));
    live.tell(
      'board',
      'conversation',
      DeskBoardExample.conversation(1, {
        'handler': 'dispatcher',
        'dispatcher': {
          'id': '01975b20-0000-7000-8000-000000000999',
          'name': {'en': 'Sara Noor', 'ar': 'سارة نور'},
          'phone': null,
        },
        'version': 9,
      }),
    );
    expect(board().unanswered, isEmpty);
    expect(board().emergencies, hasLength(1));
  });

  test('when it cannot be read, the old board stays with the reason', () async {
    await pumpEventQueue();
    server.silence('getBoard');
    await app.read(boardProvider.notifier).load();
    final now = app.read(boardProvider);
    expect(now.failure, isA<NoAnswer>());
    expect(now.board!.jobs, hasLength(10));
    server.on('getBoard', (_) => DeskBoardExample.board(empty: true));
    await app.read(boardProvider.notifier).load();
    expect(app.read(boardProvider).failure, isNull);
    expect(board().jobs, isEmpty);
  });

  test('asked twice at the same time it is read twice, one after the other', () async {
    await pumpEventQueue();
    final first = server.hold('getBoard');
    final loading = app.read(boardProvider.notifier).load();
    unawaited(app.read(boardProvider.notifier).load());
    server.on('getBoard', (_) => DeskBoardExample.board(empty: true));
    first.complete(DeskBoardExample.board());
    await loading;
    expect(board().jobs, isEmpty);
    expect(server.sent('getBoard'), hasLength(3));
  });

  group('units on the map', () {
    Unit unit(double lat, double lng, {int version = 1}) =>
        Unit.fromJson(Examples.of('Unit', {'id': 'a', 'lat': lat, 'lng': lng, 'heading': 0, 'version': version}));
    UnitMoves move(double lat, double lng) => UnitMoves.fromJson({
      'at': '2026-12-24T10:00:00.000000Z',
      'items': [
        {'id': 'a', 'lat': lat, 'lng': lng, 'heading': 90, 'eta_at': null},
      ],
    });
    final start = DateTime.utc(2026, 12, 24, 10);

    test('glide for two seconds to where they are now', () {
      final vans = Vans();
      withClock(Clock.fixed(start), () => vans.put([unit(25, 55)]));
      withClock(Clock.fixed(start.add(const Duration(seconds: 5))), () => vans.hear(move(25.001, 55)));
      final half = vans.of('a', start.add(const Duration(seconds: 6)))!;
      expect(half.at.latitude, closeTo(25.0005, .0002));
      expect(vans.moving(start.add(const Duration(seconds: 6))), isTrue);
      final there = vans.of('a', start.add(const Duration(seconds: 8)))!;
      expect(there.at.latitude, closeTo(25.001, 1e-9));
      expect(vans.moving(start.add(const Duration(seconds: 8))), isFalse);
    });

    test('do not glide over half of the city', () {
      final vans = Vans();
      withClock(Clock.fixed(start), () {
        vans
          ..put([unit(25, 55)])
          ..hear(move(25.2, 55.3));
      });
      expect(vans.of('a', start)!.at.latitude, closeTo(25.2, 1e-9));
    });

    test('that do not exist any more are forgotten', () {
      final vans = Vans()
        ..put([unit(25, 55)])
        ..keep(const {});
      expect(vans.of('a', start), isNull);
    });
  });
}
