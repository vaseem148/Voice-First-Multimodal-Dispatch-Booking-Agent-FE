import 'dart:async';
import 'dart:convert';

import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// The other end of a WebSocket.
class FakeSocket with StreamChannelMixin<Object?> implements WebSocketChannel {
  new(this.address, this.protocols, {Future<void>? ready}) : ready = ready ?? Future.value();

  final Uri address;
  final List<String> protocols;

  final StreamController<Object?> _in = StreamController();
  late final _Sink _sink = _Sink(this);

  /// What the app has sent, as `[join_ref, ref, topic, event, payload]`.
  final List<List<Object?>> sent = [];
  bool isClosed = false;

  /// Answers beats by itself.
  bool isAlive = true;

  @override
  final Future<void> ready;

  @override
  Stream<Object?> get stream => _in.stream;

  @override
  WebSocketSink get sink => _sink;

  @override
  String? get protocol => 'phoenix';

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  List<List<Object?>> joins(String topic) => [
    for (final message in sent)
      if (message[2] == topic && message[3] == 'phx_join') message,
  ];

  void say(List<Object?> message) => _in.add(jsonEncode(message));

  /// Answers the newest join of a topic.
  void accept(String topic, [Object response = const <String, Object?>{}, String status = 'ok']) {
    final [joinRef, ref, ...] = joins(topic).last;
    say([
      joinRef,
      ref,
      topic,
      'phx_reply',
      {'status': status, 'response': response},
    ]);
  }

  /// What the server tells everybody in a topic: it bears no join.
  void tell(String topic, String event, Object payload) => say([null, null, topic, event, payload]);

  /// What it tells only this one, like the messages between reading a conversation and hearing its topic.
  void tellAlone(String topic, String event, Object payload) =>
      say([joins(topic).last.first, null, topic, event, payload]);

  /// The connection ends, from the side of the server or on the way.
  void drop() => unawaited(_in.close());

  void _receive(Object? text) {
    final message = jsonDecode(text! as String) as List<Object?>;
    sent.add(message);
    if (message[3] == 'heartbeat' && isAlive) {
      say([
        null,
        message[1],
        'phoenix',
        'phx_reply',
        {'status': 'ok', 'response': <String, Object?>{}},
      ]);
    }
  }
}

class _Sink implements WebSocketSink {
  new(this._socket);

  final FakeSocket _socket;

  @override
  void add(Object? data) => _socket._receive(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<Object?> stream) => stream.forEach(add);

  @override
  Future<void> close([int? closeCode, String? closeReason]) async => _socket.isClosed = true;

  @override
  Future<void> get done => Future.value();
}
