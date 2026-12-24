import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/languages.dart';
import 'package:nida_app/speech/mouth.dart';
import 'package:web/web.dart' as web;

/// The voices of the browser itself.
class DeviceMouth implements Mouth {
  new() {
    final synth = _synth;
    if (synth == null) return;
    void read() => _voices = synth.getVoices().toDart;
    read();
    // Some browsers bring their voices a moment later.
    synth.onvoiceschanged = (web.Event _) {
      read();
    }.toJS;
  }

  List<web.SpeechSynthesisVoice> _voices = const [];
  bool _isAwake = false;

  /// Held while it is spoken: some browsers forget an utterance that nobody holds, and then it never ends.
  web.SpeechSynthesisUtterance? _now;

  static web.SpeechSynthesis? get _synth => globalContext.has('speechSynthesis') ? web.window.speechSynthesis : null;

  /// Nida is a woman's name. Browsers do not say whose voice it is, only what it is called.
  static final _hers = RegExp(
    'female|sonia|libby|hazel|susan|kate|serena|martha|stephanie|samantha|karen|zira|aria|jenny|'
    'fatima|salma|zariyah|hoda|laila|mariam|amina',
    caseSensitive: false,
  );

  web.SpeechSynthesisVoice? _voice(Language language) {
    final tag = bestOf([for (final voice in _voices) voice.lang], language);
    if (tag == null) return null;
    // Of the voices of this language those of the device itself: they tell their words, and no sentence leaves the device.
    int rank(web.SpeechSynthesisVoice voice) => (voice.localService ? 0 : 2) + (_hers.hasMatch(voice.name) ? 0 : 1);
    return (_voices.where((voice) => voice.lang == tag).toList()..sort((a, b) => rank(a) - rank(b))).first;
  }

  @override
  void wake() {
    final synth = _synth;
    if (synth == null || _isAwake) return;
    _isAwake = true;
    synth.speak(web.SpeechSynthesisUtterance('')..volume = 0);
  }

  @override
  bool tellsWords(Language language) => _voice(language)?.localService ?? false;

  @override
  Stream<int> say(String sentence, {required Language language, double speed = 1}) {
    late final StreamController<int> said;
    Timer? patience;

    void end() {
      patience?.cancel();
      if (!said.isClosed) unawaited(said.close());
    }

    void speak() {
      final (synth, voice) = (_synth, _voice(language));
      if (synth == null || voice == null) return end();
      _now = web.SpeechSynthesisUtterance(sentence)
        ..voice = voice
        ..lang = voice.lang
        ..rate = speed
        ..onstart = (web.SpeechSynthesisEvent _) {
          if (!said.isClosed) said.add(0);
        }.toJS
        ..onboundary = (web.SpeechSynthesisEvent event) {
          if (event.name != 'sentence' && !said.isClosed) said.add(endOfWord(sentence, event.charIndex));
        }.toJS
        ..onend = (web.Event _) {
          end();
        }.toJS
        ..onerror = (web.Event _) {
          end();
        }.toJS;
      patience = Timer(patienceFor(sentence, speed), () {
        synth.cancel();
        end();
      });
      synth.speak(_now!);
    }

    void start() {
      try {
        speak();
      } on Object catch (error, trace) {
        said.addError(error, trace);
        end();
      }
    }

    void stop() {
      // After the last word there is nothing to stop.
      if (patience?.isActive ?? false) _synth?.cancel();
      patience?.cancel();
    }

    said = StreamController(onListen: start, onCancel: stop);
    return said.stream;
  }
}
