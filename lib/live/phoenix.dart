import 'dart:async';
import 'dart:convert';

import 'package:nida_app/api/model.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Opens a WebSocket; tests hand in one of their own.
typedef Connector = WebSocketChannel Function(Uri address, List<String> protocols);

/// What somebody who joins a topic hears.
typedef ChannelEars = ({
  void Function(Json answer) joined,
  void Function(String code) refused,
  void Function(String event, Json payload) event,

  /// The server has closed the topic, the connection is still there.
  void Function() lost,
});

/// One connection that speaks the protocol of Phoenix Channels 2.0: every message is `[join_ref, ref, topic, event, payload]`.
///
/// It only listens. Everything that the app wants goes over HTTP, so that it is checked and can be repeated.
final class PhoenixSocket {
  new _(this._channel, this._onClosed) {
    _listening = _channel.stream.listen(_receive, onDone: close, onError: (Object _) => close());
    _beating = Timer.periodic(beat, (_) => _beat());
  }

  /// The server closes a connection that was silent for 45 seconds.
  static const beat = Duration(seconds: 30);

  /// A beat without an answer: the line is dead, although nobody has said so.
  static const beatPatience = Duration(seconds: 10);

  static const patience = Duration(seconds: 10);

  /// The key travels as a subprotocol, because a browser cannot set a header here and an address would stand in logs.
  static Future<PhoenixSocket> open({
    required String address,
    required String token,
    required void Function() onClosed,
    Connector? connect,
  }) async {
    final key = base64Url.encode(utf8.encode(token)).replaceAll('=', '');
    final channel = (connect ?? _connect)(Uri.parse('$address?vsn=2.0.0'), ['phoenix', 'base64url.bearer.phx.$key']);
    try {
      await channel.ready.timeout(patience);
    } on Object {
      unawaited(channel.sink.close().catchError((Object _) {}));
      rethrow;
    }
    return PhoenixSocket._(channel, onClosed);
  }

  static WebSocketChannel _connect(Uri address, List<String> protocols) =>
      WebSocketChannel.connect(address, protocols: protocols);

  final WebSocketChannel _channel;
  final void Function() _onClosed;
  final Map<String, ({String ref, ChannelEars ears})> _topics = {};

  late final StreamSubscription<Object?> _listening;
  late final Timer _beating;
  Timer? _noBeat;
  int _ref = 0;
  bool _closed = false;

  bool get isClosed => _closed;

  void join(String topic, Json params, ChannelEars ears) {
    final ref = '${++_ref}';
    _topics[topic] = (ref: ref, ears: ears);
    _send([ref, ref, topic, 'phx_join', params]);
  }

  void leave(String topic) {
    final joined = _topics.remove(topic);
    if (joined != null) _send([joined.ref, '${++_ref}', topic, 'phx_leave', const <String, Object?>{}]);
  }

  /// Ends the connection. It is told once, whoever has ended it.
  void close() {
    if (_closed) return;
    _closed = true;
    _beating.cancel();
    _noBeat?.cancel();
    unawaited(_listening.cancel());
    unawaited(_channel.sink.close().catchError((Object _) {}));
    _onClosed();
  }

  void _send(List<Object?> message) {
    if (!_closed) _channel.sink.add(jsonEncode(message));
  }

  void _beat() {
    _send([null, '${++_ref}', 'phoenix', 'heartbeat', const <String, Object?>{}]);
    _noBeat ??= Timer(beatPatience, close);
  }

  void _receive(Object? frame) {
    final [joinRef, ref, topic as String, event as String, payload] = jsonDecode(frame! as String) as List<Object?>;
    if (topic == 'phoenix') {
      _noBeat?.cancel();
      _noBeat = null;
      return;
    }
    // What is told to everybody in a topic bears no join. What still comes for an older join of the same topic is not meant for this one.
    final joined = _topics[topic];
    if (joined == null || (joinRef != null && joinRef != joined.ref)) return;
    switch (event) {
      case 'phx_reply':
        if (ref != joined.ref) return;
        final {'status': status, 'response': response as Json} = payload! as Json;
        if (status == 'ok') return joined.ears.joined(response);
        _topics.remove(topic);
        joined.ears.refused('${response['code'] ?? response['reason']}');
      case 'phx_error' || 'phx_close':
        _topics.remove(topic);
        joined.ears.lost();
      default:
        joined.ears.event(event, payload! as Json);
    }
  }
}
