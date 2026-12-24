import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/languages.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// The recognition of a phone.
class DeviceEar implements Ear {
  final _speech = SpeechToText();
  StreamController<Heard>? _heard;

  /// Every device measures on its own scale, so it is learned while somebody speaks.
  double _quietest = 0;
  double _loudest = 0;

  @override
  Deaf? get isDeaf => null;

  @override
  Stream<Heard> listen(Language language) {
    late final StreamController<Heard> heard;
    heard = StreamController(
      onListen: () => unawaited(_start(heard, language)),
      onCancel: () {
        if (identical(_heard, heard)) _heard = null;
        return _speech.cancel();
      },
    );
    _heard = heard;
    return heard.stream;
  }

  Future<void> _start(StreamController<Heard> heard, Language language) async {
    bool isOver() => !identical(_heard, heard) || heard.isClosed;
    try {
      final isReady = await _speech.initialize(
        // They are given once, so they always speak about the present listening.
        onError: (error) => _end(_why(error.errorMsg)),
        onStatus: (status) {
          if (status == SpeechToText.listeningStatus) _heard?.add(const HeardReady());
          if (status == SpeechToText.doneStatus) _end(null);
        },
      );
      if (isOver()) return;
      if (!isReady) return _end(await _speech.hasPermission ? Deaf.device : Deaf.refused);
      final locales = await _speech.locales();
      if (isOver()) return;
      final locale = bestOf([for (final it in locales) it.localeId], language);
      if (locale == null && locales.isNotEmpty) return _end(Deaf.language);
      _quietest = 0;
      _loudest = 0;
      await _speech.listen(
        onResult: (result) => _heard?.add(HeardWords(result.recognizedWords)),
        onSoundLevelChange: (level) => _heard?.add(HeardLevel(_share(level))),
        listenOptions: SpeechListenOptions(
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          localeId: locale ?? tagsOf(language).first,
        ),
      );
    } on PlatformException {
      _end(Deaf.device);
    } on ListenFailedException {
      _end(Deaf.device);
    }
  }

  void _end(Deaf? why) {
    final heard = _heard;
    if (heard == null || heard.isClosed) return;
    _heard = null;
    heard.add(HeardEnd(why));
    unawaited(heard.close());
  }

  double _share(double level) {
    _quietest = math.min(_quietest, level);
    _loudest = math.max(_loudest, level);
    final width = _loudest - _quietest;
    return width <= 0 ? 0 : (level - _quietest) / width;
  }

  static Deaf? _why(String error) => switch (error) {
    'error_permission' || 'error_insufficient_permissions' => Deaf.refused,
    'error_language_not_supported' || 'error_language_unavailable' => Deaf.language,
    'error_speech_recognizer_disabled' || 'error_audio_error' => Deaf.device,
    // Nothing was said, or nothing was understood.
    _ => null,
  };

  @override
  void finish() => unawaited(_speech.stop());
}
