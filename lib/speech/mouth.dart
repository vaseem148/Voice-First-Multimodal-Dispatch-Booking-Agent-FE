import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/mouth_device.dart'
    if (dart.library.js_interop) 'package:nida_app/speech/mouth_web.dart';

/// The voice that the device or the browser brings.
abstract interface class Mouth {
  /// Called with a tap. Some browsers let a page speak only when it has spoken once while somebody touched it.
  void wake();

  /// Whether there is a voice for this language that tells its words while it says them. A first guess: some promise it and then do not.
  bool tellsWords(Language language);

  /// Says a sentence as long as somebody listens to the stream; cancelling is silence at once. The events are the characters that were said so far, the first one
  /// is 0 and comes with the first sound. The stream ends with the last word, or without any event when there is no voice for this language or when it breaks: then
  /// the written sentence has to do.
  Stream<int> say(String sentence, {required Language language, double speed = 1});
}

final mouthProvider = Provider<Mouth>((ref) => DeviceMouth());

/// Where the word ends that begins at [start].
int endOfWord(String sentence, int start) {
  final end = sentence.indexOf(RegExp(r'\s'), start.clamp(0, sentence.length));
  return end < 0 ? sentence.length : end;
}

/// Much longer than a sentence takes. A voice that never says that it has finished must not hold up everything after it.
Duration patienceFor(String sentence, double speed) =>
    const Duration(seconds: 5) + Duration(milliseconds: (sentence.length * 160 / speed).round());
