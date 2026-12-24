import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/note_ear.dart';
import 'package:nida_app/speech/recorder.dart';

import '../support/fake_api.dart';
import '../support/fake_speech.dart';

class _Recorder implements Recorder {
  @override
  bool isThere = true;

  /// How somebody answers when they are asked for the microphone.
  Completer<Deaf?> asked = Completer()..complete(null);
  Uint8List bytes = Uint8List.fromList([1, 2, 3]);
  final tapes = <_Tape>[];

  @override
  Future<Tape> start({required void Function(double level) onLevel}) async {
    if (await asked.future case final why?) throw CannotRecord(why);
    final tape = _Tape(bytes, onLevel);
    tapes.add(tape);
    return tape;
  }
}

class _Tape implements Tape {
  new(this._bytes, this.onLevel);

  final Uint8List _bytes;
  final void Function(double level) onLevel;
  String end = '';

  @override
  Future<Recording> stop() async {
    end += 'stopped';
    return (bytes: _bytes, type: 'audio/webm');
  }

  @override
  void discard() => end += 'discarded';
}

/// What was heard, in words that can be compared.
String _of(Heard it) => switch (it) {
  HeardReady(:final isRecording) => isRecording ? 'recording' : 'ready',
  HeardWords(:final words) => words,
  HeardLevel(:final level) => '$level',
  HeardEnd(:final why) => 'end ${why?.name ?? ''}'.trim(),
};

void main() {
  late _Recorder recorder;
  late List<(Recording, Language)> written;
  late Future<String> Function() answer;
  late NoteEar ear;
  late List<String> heard;
  late StreamSubscription<Heard> listener;

  setUp(() {
    recorder = _Recorder();
    written = [];
    answer = () async => 'my AC is leaking';
    ear = NoteEar(recorder, (recording, language) {
      written.add((recording, language));
      return answer();
    });
    heard = [];
  });

  Future<void> listen(Ear ear) async {
    listener = ear.listen(Language.ar).listen((it) => heard.add(_of(it)), onDone: () => heard.add('done'));
    await pumpEventQueue();
  }

  Future<void> finish(Ear ear) async {
    ear.finish();
    await pumpEventQueue();
  }

  group('a recording', () {
    test('is written down after the end, in the language of the customer', () async {
      await listen(ear);
      recorder.tapes.single.onLevel(.4);
      await pumpEventQueue();
      expect(heard, ['recording', '0.4']);
      expect(written, isEmpty);
      await finish(ear);
      expect(heard, ['recording', '0.4', 'my AC is leaking', 'end', 'done']);
      expect(written.single.$1.type, 'audio/webm');
      expect(written.single.$1.bytes, [1, 2, 3]);
      expect(written.single.$2, Language.ar);
      expect(recorder.tapes.single.end, 'stopped');
    });

    test('says why the microphone stays closed', () async {
      recorder.asked = Completer()..complete(Deaf.refused);
      await listen(ear);
      expect(heard, ['end refused', 'done']);
    });

    test('is thrown away with everything in it', () async {
      await listen(ear);
      await listener.cancel();
      await finish(ear);
      expect(recorder.tapes.single.end, 'discarded');
      expect(written, isEmpty);
    });

    test('does not begin when somebody changes their mind before they allow it', () async {
      recorder.asked = Completer();
      await listen(ear);
      await listener.cancel();
      recorder.asked.complete(null);
      await pumpEventQueue();
      expect(recorder.tapes.single.end, 'discarded');
      expect(heard, isEmpty);
    });

    test('with nothing in it is only silence, and one that nobody could read is told', () async {
      final ends = <(Failure, String)>[
        (FakeApi.refusal(ProblemCode.invalid), 'end'),
        (FakeApi.refusal(ProblemCode.speechFailed), 'end writing'),
        (FakeApi.refusal(ProblemCode.tooManyRequests), 'end writing'),
        (const NoAnswer(), 'end writing'),
      ];
      for (final (problem, end) in ends) {
        heard.clear();
        answer = () => Future.error(problem);
        await listen(ear);
        await finish(ear);
        expect(heard, ['recording', end, 'done']);
      }
      recorder.bytes = Uint8List(0);
      written.clear();
      heard.clear();
      await listen(ear);
      await finish(ear);
      expect(heard, ['recording', 'end', 'done']);
      expect(written, isEmpty);
    });

    test('cannot be made without a recorder', () {
      expect(ear.isDeaf, isNull);
      recorder.isThere = false;
      expect(ear.isDeaf, Deaf.browser);
    });
  });

  group('two ways', () {
    test('the recognition comes first, and nothing is recorded where it works', () async {
      final first = FakeEar();
      final both = EitherEar(first, ear);
      await listen(both);
      first.hear('my AC');
      await finish(both);
      expect(first.isFinished, isTrue);
      first.end();
      await pumpEventQueue();
      expect(heard, ['ready', 'my AC', 'end', 'done']);
      expect(recorder.tapes, isEmpty);
    });

    test('a recognition that nobody serves is followed by a recording, at once and from then on', () async {
      final first = FakeEar();
      final both = EitherEar(first, ear);
      await listen(both);
      first.end(Deaf.browser);
      await pumpEventQueue();
      expect(heard, ['ready', 'recording']);
      expect(first.isOpen, isFalse);
      await finish(both);
      expect(heard.skip(2), ['my AC is leaking', 'end', 'done']);

      heard.clear();
      await listen(both);
      expect(heard, ['recording']);
      expect(first.languages, hasLength(1));
    });

    test('a browser without recognition records from the beginning', () async {
      final both = EitherEar(FakeEar(isDeaf: Deaf.browser), ear);
      expect(both.isDeaf, isNull);
      await listen(both);
      expect(heard, ['recording']);
    });

    test('whoever says no is not asked in another way', () async {
      final first = FakeEar(asks: true);
      final both = EitherEar(first, ear);
      await listen(both);
      first.end(Deaf.refused);
      await pumpEventQueue();
      expect(heard, ['end refused', 'done']);
      expect(recorder.tapes, isEmpty);
    });

    test('without a recorder it is told that this browser cannot listen', () async {
      recorder.isThere = false;
      final first = FakeEar();
      final both = EitherEar(first, ear);
      await listen(both);
      first.end(Deaf.browser);
      await pumpEventQueue();
      expect(heard, ['ready', 'end browser', 'done']);
      expect(EitherEar(FakeEar(isDeaf: Deaf.browser), ear).isDeaf, Deaf.browser);
    });

    test('whoever has finished already is not recorded afterwards', () async {
      final first = FakeEar();
      final both = EitherEar(first, ear);
      await listen(both);
      await finish(both);
      first.end(Deaf.browser);
      await pumpEventQueue();
      expect(heard, ['ready', 'end browser', 'done']);
      expect(recorder.tapes, isEmpty);
    });

    test('leaving closes the microphone, whichever it is', () async {
      final first = FakeEar();
      final both = EitherEar(first, ear);
      await listen(both);
      await listener.cancel();
      expect(first.isOpen, isFalse);
      await listen(both);
      first.end(Deaf.browser);
      await pumpEventQueue();
      await listener.cancel();
      await pumpEventQueue();
      expect(recorder.tapes.single.end, 'discarded');
    });
  });
}
