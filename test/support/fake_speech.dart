import 'dart:async';

import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/mouth.dart';

/// A microphone that hears what a test says.
class FakeEar implements Ear {
  new({this.isDeaf, this.asks = false, this.records = false});

  @override
  Deaf? isDeaf;

  /// The words come after the end.
  bool records;

  /// The device asks first whether the microphone may be opened; [allow] or [end] is the answer.
  bool asks;

  /// In which languages somebody has listened, one after the other.
  final languages = <Language>[];
  bool isFinished = false;
  StreamController<Heard>? _now;

  bool get isOpen => _now != null;

  @override
  Stream<Heard> listen(Language language) {
    languages.add(language);
    isFinished = false;
    final now = StreamController<Heard>(onCancel: () => _now = null);
    _now = now;
    if (!asks) now.add(HeardReady(isRecording: records));
    return now.stream;
  }

  void allow() => _now!.add(HeardReady(isRecording: records));
  void hear(String words) => _now!.add(HeardWords(words));
  void measure(double level) => _now!.add(HeardLevel(level));

  void end([Deaf? why]) {
    _now!.add(HeardEnd(why));
    unawaited(_now!.close());
  }

  @override
  void finish() => isFinished = true;
}

/// A voice that says a sentence as fast as a test wants it.
class FakeMouth implements Mouth {
  new({this.hasVoice = true, this.tells = true});

  bool hasVoice;
  bool tells;
  int wakes = 0;

  /// What goes wrong as soon as it shall say something.
  Exception? broken;

  /// Every sentence that was begun.
  final said = <String>[];
  final languages = <Language>[];
  final speeds = <double>[];

  /// The sentence that is being said right now.
  String? now;
  StreamController<int>? _events;

  @override
  void wake() => wakes++;

  @override
  bool tellsWords(Language language) => hasVoice && tells;

  @override
  Stream<int> say(String sentence, {required Language language, double speed = 1}) {
    if (broken case final broken?) throw broken;
    if (!hasVoice) return const Stream.empty();
    said.add(sentence);
    languages.add(language);
    speeds.add(speed);
    now = sentence;
    final events = StreamController<int>(onCancel: () => now = null);
    _events = events;
    events.add(0);
    return events.stream;
  }

  /// So many characters of the present sentence have been said.
  void tell(int at) => _events!.add(at);

  /// The voice breaks in the middle of the present sentence.
  void fail(Object error) => _events!.addError(error);

  /// The last word of the present sentence was said.
  void end() {
    now = null;
    unawaited(_events!.close());
  }
}
