import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/live/signals.dart';

import '../support/fake_socket.dart';

class _Signals implements DeviceSignals {
  final StreamController<DeviceSignal> _all = StreamController.broadcast(sync: true);

  void say(DeviceSignal signal) => _all.add(signal);

  @override
  Stream<DeviceSignal> get stream => _all.stream;

  @override
  void dispose() {}
}

/// A server that lets sockets in, or not, and a page that writes down what it hears.
class _World {
  new(this.async) {
    live = LiveConnection(
      ticket: () async {
        tickets++;
        if (noTickets case final failure?) throw failure;
        return SocketToken(token: 'key-$tickets', expiresIn: 60, url: 'wss://nida.example/socket/websocket');
      },
      signals: signals,
      onOffline: () => heard.add('offline'),
      connect: (address, protocols) {
        final socket = FakeSocket(address, protocols, ready: isBlocked ? Future.error(Exception('blocked')) : null);
        sockets.add(socket);
        return socket;
      },
    );
  }

  final FakeAsync async;
  final _Signals signals = _Signals();
  late final LiveConnection live;
  final List<FakeSocket> sockets = [];
  final List<String> heard = [];
  int tickets = 0;
  bool isBlocked = false;
  Failure? noTickets;

  FakeSocket get socket => sockets.last;
  int get asked => heard.where((it) => it.startsWith('ask')).length;

  Following follow(String name, {bool answers = true, Duration pace = const Duration(seconds: 10), Json? params}) {
    final following = live.follow(
      Topic(
        name,
        ask: () async => heard.add('ask $name'),
        event: (event, payload) => heard.add('$event $payload'),
        joined: answers ? (state) => heard.add('joined $state') : null,
        refused: (code) => heard.add('refused ${code.code}'),
        params: params == null ? null : () => params,
        pace: () => pace,
      ),
    );
    run();
    return following;
  }

  void run([Duration time = const Duration(milliseconds: 50)]) => async.elapse(time);
}

void _test(String name, void Function(_World world) body) => test(name, () {
  fakeAsync((async) {
    final world = _World(async);
    body(world);
    world.live.dispose();
    async.flushMicrotasks();
    expect(async.pendingTimers, isEmpty, reason: 'something is still running after the end');
  });
});

void main() {
  _test('the key travels as a subprotocol and stands in no address', (world) {
    world.follow('user:1');
    expect('${world.socket.address}', 'wss://nida.example/socket/websocket?vsn=2.0.0');
    // "key-1" in base64url without the sign at the end
    expect(world.socket.protocols, ['phoenix', 'base64url.bearer.phx.a2V5LTE']);
  });

  _test('joins with what the page knows, and hears its topic', (world) {
    world.follow('conversation:7', params: {'after_seq': 4});
    expect(world.socket.joins('conversation:7').single.last, {'after_seq': 4});
    world.socket
      ..accept('conversation:7', {'has_more': false})
      ..tellAlone('conversation:7', 'message', {'seq': 4})
      ..tell('conversation:7', 'message', {'seq': 5})
      ..say([
        '99',
        null,
        'conversation:7',
        'message',
        {'seq': 6},
      ])
      ..say([
        '1',
        null,
        'conversation:8',
        'message',
        {'seq': 7},
      ]);
    world.run();
    expect(world.heard, ['ask conversation:7', 'joined {has_more: false}', 'message {seq: 4}', 'message {seq: 5}']);
    expect(world.live.status.value, LiveStatus.open);
  });

  _test('a topic without an answer of its own is loaded after the join, never before', (world) {
    world.follow('user:1');
    world.socket.accept('user:1');
    world.run();
    world.heard.clear();
    world.follow('board', answers: false);
    expect(world.heard, isEmpty);
    world.socket.accept('board');
    world.run();
    expect(world.heard, ['ask board']);
  });

  _test('two pages follow one topic with one join, and the second one is loaded as well', (world) {
    world.follow('user:1');
    world.socket.accept('user:1');
    world.run();
    world.heard.clear();
    final second = world.follow('user:1');
    expect(world.heard, ['ask user:1']);
    expect(world.socket.joins('user:1'), hasLength(1));
    world.socket.tell('user:1', 'booking', {'id': 1});
    world.run();
    expect(world.heard.where((it) => it.startsWith('booking')), hasLength(2));
    second.close();
    expect(world.socket.sent.where((it) => it[3] == 'phx_leave'), isEmpty);
  });

  _test('what is not theirs is refused and not tried again', (world) {
    world.follow('booking:9');
    world.socket.accept('booking:9', {'code': 'not_found'}, 'error');
    world.run(const Duration(minutes: 1));
    expect(world.heard, contains('refused not_found'));
    expect(world.socket.joins('booking:9'), hasLength(1));
  });

  _test('a topic that breaks is joined again while the others go on', (world) {
    world
      ..follow('user:1')
      ..follow('board');
    world.socket
      ..accept('user:1')
      ..accept('board')
      ..tell('board', 'phx_error', <String, Object?>{});
    world.run(const Duration(seconds: 2));
    expect(world.socket.joins('board'), hasLength(2));
    expect(world.socket.joins('user:1'), hasLength(1));
    expect(world.sockets, hasLength(1));
  });

  _test('after a lost connection everything is joined again, with a new key', (world) {
    world.follow('user:1');
    world.socket.accept('user:1');
    world.run(const Duration(seconds: 20));
    world.sockets.first.drop();
    world.run(const Duration(milliseconds: 500));
    expect(world.sockets, hasLength(1), reason: 'not at once');
    world.run(const Duration(milliseconds: 800));
    expect(world.sockets, hasLength(2));
    expect(world.socket.joins('user:1'), hasLength(1));
    expect(world.socket.protocols.last, isNot(world.sockets.first.protocols.last));
    expect(world.live.status.value, LiveStatus.open, reason: 'nobody notices one second');
  });

  _test('a line that is dead without a word is noticed by its silence', (world) {
    world.follow('user:1');
    world.socket.isAlive = false;
    world.run(const Duration(seconds: 39));
    expect(world.sockets, hasLength(1));
    world.run(const Duration(seconds: 3));
    expect(world.sockets.first.isClosed, isTrue);
    expect(world.sockets, hasLength(2));
  });

  _test('a network without WebSockets: the pages ask and never hear of a connection that is lost', (world) {
    world
      ..isBlocked = true
      ..follow('conversation:7', pace: const Duration(seconds: 2));
    expect(world.asked, 1, reason: 'at once');
    world.run(const Duration(seconds: 30));
    expect(world.asked, inInclusiveRange(12, 15));
    expect(world.live.status.value, LiveStatus.quiet);
    final tried = world.sockets.length;
    world.run(const Duration(minutes: 3));
    expect(world.sockets.length - tried, inInclusiveRange(2, 4), reason: 'a WebSocket is tried again once a minute');
    world
      ..isBlocked = false
      ..run(const Duration(seconds: 80));
    expect(world.live.status.value, LiveStatus.open);
    final asked = world.asked;
    world.socket.accept('conversation:7');
    world.run(const Duration(minutes: 1));
    expect(world.asked, asked, reason: 'nobody asks while the server tells');
  });

  _test('a connection that was there and stays away is said after five seconds', (world) {
    world
      ..follow('user:1')
      ..run(const Duration(seconds: 20))
      ..isBlocked = true
      ..socket.drop()
      ..run(const Duration(seconds: 4));
    expect(world.live.status.value, LiveStatus.open);
    world.run(const Duration(seconds: 2));
    expect(world.live.status.value, LiveStatus.lost);
    expect(world.asked, greaterThan(1));
  });

  _test('a server that lets in and closes at once is not asked every second', (world) {
    world.follow('user:1');
    for (var i = 0; i < 60; i++) {
      world.socket.drop();
      world.run(const Duration(seconds: 1));
    }
    expect(world.sockets.length, lessThan(8));
  });

  _test('too many keys: waits as long as the server says', (world) {
    world
      ..noTickets = const Refused(
        Problem(
          status: 429,
          code: ProblemCode.tooManyRequests,
          title: '',
          details: {'retry_after': 25},
          fields: [],
          requestId: null,
        ),
      )
      ..follow('user:1')
      ..run(const Duration(seconds: 24));
    expect(world.tickets, 1);
    world.run(const Duration(seconds: 2));
    expect(world.tickets, 2);
  });

  _test('the network comes back: at once, not after the pause', (world) {
    world
      ..isBlocked = true
      ..follow('user:1')
      ..run(const Duration(seconds: 40));
    final (tried, asked) = (world.sockets.length, world.asked);
    world
      ..isBlocked = false
      ..signals.say(DeviceSignal.online)
      ..run();
    expect(world.sockets.length, tried + 1);
    expect(world.asked, asked + 1);
    world
      ..run(const Duration(seconds: 1))
      ..signals.say(DeviceSignal.offline);
    expect(world.heard.last, 'offline');
    expect(world.socket.isClosed, isTrue);
  });

  _test(
    'a page in the background gives its connection back after five minutes and reads everything when it is seen again',
    (world) {
      world.follow('booking:3');
      world.signals.say(DeviceSignal.hidden);
      world.run(const Duration(minutes: 4));
      expect(world.sockets.single.isClosed, isFalse);
      world.run(const Duration(minutes: 10));
      expect(world.sockets.single.isClosed, isTrue);
      expect(world.sockets, hasLength(1));
      world.signals.say(DeviceSignal.visible);
      world.run();
      expect(world.sockets, hasLength(2));
      expect(world.socket.joins('booking:3'), hasLength(1));
    },
  );

  _test('a quick look at another page costs nothing', (world) {
    world
      ..follow('user:1')
      ..signals.say(DeviceSignal.hidden)
      ..run(const Duration(minutes: 1))
      ..signals.say(DeviceSignal.visible)
      ..run(const Duration(minutes: 10));
    expect(world.sockets, hasLength(1));
  });

  _test('who does not follow any more hears nothing', (world) {
    final following = world.follow('booking:3');
    world.socket.accept('booking:3');
    world.run();
    world.heard.clear();
    world.socket.tell('booking:3', 'track', {'version': 1});
    following.close();
    world.run();
    expect(world.heard, isEmpty);
    expect(world.socket.sent.last[3], 'phx_leave');
  });
}
