import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/languages.dart';
import 'package:nida_app/speech/mouth.dart';

/// The voice of a phone.
class DeviceMouth implements Mouth {
  final _voice = FlutterTts();
  late final Future<void> _ready = _prepare();
  StreamController<int>? _said;
  List<String> _known = const [];

  Future<void> _prepare() async {
    _voice
      ..setStartHandler(() => _said?.add(0))
      ..setProgressHandler((_, _, end, _) => _said?.add(end))
      ..setCompletionHandler(_end)
      ..setCancelHandler(_end)
      ..setErrorHandler((_) => _end());
    // After somebody has spoken, an iPhone would go on in the small speaker for the ear.
    await _voice.setSharedInstance(true);
    _known = [for (final it in await _voice.getLanguages as List? ?? const []) '$it'];
  }

  void _end() {
    final said = _said;
    _said = null;
    if (said != null && !said.isClosed) unawaited(said.close());
  }

  @override
  void wake() => unawaited(_ready.catchError((_) {}));

  @override
  bool tellsWords(Language language) => bestOf(_known, language) != null;

  @override
  Stream<int> say(String sentence, {required Language language, double speed = 1}) {
    late final StreamController<int> said;
    Timer? patience;

    Future<void> start() async {
      try {
        await _ready;
        final locale = bestOf(_known, language);
        if (locale == null || !identical(_said, said)) return _end();
        await _voice.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, const []);
        await _voice.setLanguage(locale);
        // Half of the scale is the ordinary speed.
        await _voice.setSpeechRate(.5 * speed);
        if (!identical(_said, said)) return;
        patience = Timer(patienceFor(sentence, speed), () => unawaited(_voice.stop()));
        await _voice.speak(sentence);
      } on PlatformException {
        _end();
      }
    }

    Future<void> stop() async {
      patience?.cancel();
      if (!identical(_said, said)) return;
      _said = null;
      await _voice.stop();
    }

    said = StreamController(onListen: () => unawaited(start()), onCancel: stop);
    _said = said;
    return said.stream;
  }
}
