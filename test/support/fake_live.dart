import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';

/// The live connection for tests. Who follows a topic loads over HTTP first, so the examples of `FakeApi` arrive; after that the test tells what happens.
///
/// ```dart
/// final app = await tester.open('/bookings/42', role: Role.customer, live: live);
/// live.tell('booking:42', 'track', Examples.of('Track', {'version': 9}));
/// await tester.settle();
/// ```
class FakeLive implements Live {
  final Map<String, List<Topic>> _topics = {};
  final ValueNotifier<LiveStatus> _status = ValueNotifier(LiveStatus.open);

  /// The topics that somebody follows now.
  Set<String> get topics => _topics.keys.toSet();

  /// How often a page has asked for the next question to come sooner.
  int hurried = 0;

  @override
  ValueListenable<LiveStatus> get status => _status;

  // It reads better in a test than a setter: `live.become(LiveStatus.lost)`.
  // ignore: use_setters_to_change_properties
  void become(LiveStatus status) => _status.value = status;

  @override
  Following follow(Topic topic) {
    _topics.putIfAbsent(topic.name, () => []).add(topic);
    scheduleMicrotask(() => unawaited(topic.ask()));
    return _FakeFollowing(this, topic);
  }

  /// An event, as the server sends it. It has to be JSON.
  void tell(String topic, String event, Json payload) {
    for (final follower in [..._topics[topic]!]) {
      follower.event(event, jsonDecode(jsonEncode(payload)) as Json);
    }
  }

  /// The connection is back: the answer to a new join, or a new question where the topic has none.
  Future<void> join(String topic, [Json state = const {}]) async {
    for (final follower in [..._topics[topic]!]) {
      final joined = follower.joined;
      joined == null ? await follower.ask() : joined(jsonDecode(jsonEncode(state)) as Json);
    }
  }

  void refuse(String topic, ProblemCode code) {
    for (final follower in [..._topics[topic]!]) {
      follower.refused?.call(code);
    }
  }
}

class _FakeFollowing implements Following {
  new(this._live, this._topic);

  final FakeLive _live;
  final Topic _topic;

  @override
  void close() {
    final followers = _live._topics[_topic.name];
    followers?.remove(_topic);
    if (followers?.isEmpty ?? false) _live._topics.remove(_topic.name);
  }

  @override
  void hurry() => _live.hurried++;
}
