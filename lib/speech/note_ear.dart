import 'dart:async';

import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/recorder.dart';

/// Lets somebody write down what was recorded.
typedef Scribe = Future<String> Function(Recording recording, Language language);

/// The way to be heard in a browser without recognition: what is said is recorded and written down elsewhere. No word can be shown while somebody speaks.
class NoteEar implements Ear {
  new(this._recorder, this._write);

  final Recorder _recorder;
  final Scribe _write;
  Future<void> Function()? _finish;

  @override
  Deaf? get isDeaf => _recorder.isThere ? null : Deaf.browser;

  @override
  Stream<Heard> listen(Language language) {
    late final StreamController<Heard> heard;
    Tape? tape;
    var isLeft = false;

    void tell(Heard it) {
      if (!isLeft && !heard.isClosed) heard.add(it);
    }

    void end([Deaf? why]) {
      tell(HeardEnd(why));
      if (!heard.isClosed) unawaited(heard.close());
    }

    Future<void> start() async {
      try {
        final opened = await _recorder.start(onLevel: (level) => tell(HeardLevel(level)));
        if (isLeft) return opened.discard();
        tape = opened;
        tell(const HeardReady(isRecording: true));
      } on CannotRecord catch (problem) {
        end(problem.why);
      }
    }

    Future<void> finish() async {
      final done = tape;
      if (done == null) return;
      tape = null;
      try {
        final recording = await done.stop();
        if (!isLeft && recording.bytes.isNotEmpty) tell(HeardWords(await _write(recording, language)));
        end();
      } on Failure catch (problem) {
        final hadNoWords = problem is Refused && problem.code == ProblemCode.invalid;
        end(hadNoWords ? null : Deaf.writing);
      }
    }

    heard = StreamController(
      onListen: () => unawaited(start()),
      onCancel: () {
        isLeft = true;
        tape?.discard();
        tape = null;
      },
    );
    _finish = finish;
    return heard.stream;
  }

  @override
  void finish() => unawaited(_finish?.call());
}

/// Two ways to be heard. A browser may have a recognition by name and no service behind it; that shows only in a try, and then the second way goes on at once.
class EitherEar implements Ear {
  new(this._first, this._second) : _now = _first.isDeaf == null ? _first : _second;

  final Ear _first;
  final Ear _second;
  Ear _now;
  bool _isFinished = false;

  @override
  Deaf? get isDeaf => _now.isDeaf;

  @override
  Stream<Heard> listen(Language language) {
    late final StreamController<Heard> heard;
    late StreamSubscription<Heard> source;

    void begin() => source = _now.listen(language).listen((it) {
      final isInVain = it is HeardEnd && it.why == Deaf.browser && identical(_now, _first);
      if (isInVain && !_isFinished && _second.isDeaf == null) {
        _now = _second;
        unawaited(source.cancel());
        begin();
      } else {
        heard.add(it);
      }
    }, onDone: () => unawaited(heard.close()));

    _isFinished = false;
    heard = StreamController(onListen: begin, onCancel: () => source.cancel());
    return heard.stream;
  }

  @override
  void finish() {
    _isFinished = true;
    _now.finish();
  }
}
