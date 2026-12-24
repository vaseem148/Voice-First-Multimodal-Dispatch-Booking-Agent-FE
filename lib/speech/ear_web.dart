import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:web/web.dart' as web;

/// Most browsers still have it under this name only.
@JS('webkitSpeechRecognition')
extension type _Prefixed._(web.SpeechRecognition _) implements web.SpeechRecognition {
  external new();
}

/// The recognition of the browser itself: only it tells why it does not listen.
class DeviceEar implements Ear {
  web.SpeechRecognition? _now;

  static bool get _hasPlain => globalContext.has('SpeechRecognition');
  static bool get _hasPrefixed => globalContext.has('webkitSpeechRecognition');

  /// On Android a recognition that goes on after a pause says everything twice. There one sentence is one recognition.
  static bool get _onePhrase => web.window.navigator.userAgent.contains('Android');

  @override
  Deaf? get isDeaf => _hasPlain || _hasPrefixed ? null : Deaf.browser;

  @override
  Stream<Heard> listen(Language language) {
    late final StreamController<Heard> heard;
    web.SpeechRecognition? mine;

    void end(Deaf? why) {
      if (heard.isClosed) return;
      heard.add(HeardEnd(why));
      unawaited(heard.close());
    }

    void start() {
      if (isDeaf case final why?) return end(why);
      Deaf? why;
      final it = mine = _now = (_hasPlain ? web.SpeechRecognition() : _Prefixed())
        ..lang = language == Language.ar ? 'ar-AE' : 'en-GB'
        ..interimResults = true
        ..continuous = !_onePhrase
        ..onstart = (web.Event _) {
          heard.add(const HeardReady());
        }.toJS
        ..onresult = (web.SpeechRecognitionEvent event) {
          final results = event.results;
          heard.add(
            HeardWords(joinHeard([for (var i = 0; i < results.length; i++) results.item(i).item(0).transcript])),
          );
        }.toJS
        ..onerror = (web.SpeechRecognitionErrorEvent event) {
          why = switch (event.error) {
            'not-allowed' => Deaf.refused,
            'audio-capture' => Deaf.device,
            'language-not-supported' => Deaf.language,
            'service-not-allowed' => Deaf.browser,
            // Browsers without a service of their own say this at once. Without a network it only means that nothing was heard.
            'network' when web.window.navigator.onLine => Deaf.browser,
            _ => null,
          };
        }.toJS
        ..onend = (web.Event _) {
          end(why);
        }.toJS;
      try {
        it.start();
      } on Object {
        end(Deaf.browser);
      }
    }

    void stop() {
      final it = mine;
      if (it == null) return;
      it
        ..onstart = null
        ..onresult = null
        ..onerror = null
        ..onend = null
        ..abort();
      if (identical(_now, it)) _now = null;
    }

    heard = StreamController(onListen: start, onCancel: stop);
    return heard.stream;
  }

  @override
  void finish() => _now?.stop();
}
