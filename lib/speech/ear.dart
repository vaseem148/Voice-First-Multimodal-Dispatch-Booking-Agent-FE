import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/ear_device.dart' if (dart.library.js_interop) 'package:nida_app/speech/ear_web.dart';
import 'package:nida_app/speech/note_ear.dart';
import 'package:nida_app/speech/recorder.dart';
import 'package:nida_app/state/config.dart';

/// Why nobody can be heard.
enum Deaf {
  /// This browser has no recognition of speech.
  browser,

  /// This device has none, or no microphone.
  device,

  /// The person or the settings have said no.
  refused,

  /// The device does not know this language.
  language,

  /// It was recorded, and could not be written down.
  writing,
}

/// What comes in while somebody speaks.
sealed class Heard {
  const new();
}

/// The microphone is open. Before that the device may still ask whether it may be.
final class HeardReady extends Heard {
  const new({this.isRecording = false});

  /// No words come while somebody speaks. All of them come after the end, and may be wrong where nobody has seen it.
  final bool isRecording;
}

/// Everything that was understood since the beginning, not only what is new.
final class HeardWords extends Heard {
  const new(this.words);

  final String words;
}

/// How loud it is, from 0 to 1. Browsers do not tell.
final class HeardLevel extends Heard {
  const new(this.level);

  final double level;
}

/// The device has stopped by itself: after a pause, after its longest time, or because it cannot listen.
final class HeardEnd extends Heard {
  const new([this.why]);

  final Deaf? why;
}

/// The microphone and the recognition of speech that the device or the browser brings. Sound never leaves this place, only words do.
abstract interface class Ear {
  /// Known without a try: a browser that cannot listen at all.
  Deaf? get isDeaf;

  /// Listens as long as somebody listens to the stream. Cancelling throws away what was said.
  Stream<Heard> listen(Language language);

  /// Nothing new is heard any more. The last words may still get better; then the stream ends.
  void finish();
}

/// The recognition of the device itself. In a browser without one what is said can be recorded, when the server knows how to write it down.
final earProvider = Provider<Ear>((ref) {
  final ear = DeviceEar();
  final canWrite = kIsWeb && ref.watch(configProvider.select((config) => config.value?.voiceNotes ?? false));
  if (!canWrite) return ear;
  final api = ref.watch(apiProvider);
  return EitherEar(
    ear,
    NoteEar(const DeviceRecorder(), (recording, language) async {
      final it = await api.transcribeVoiceNote(language: language, bytes: recording.bytes, contentType: recording.type);
      return it.text;
    }),
  );
});

/// Puts the parts together that a recognition gives. Some browsers begin every part with the words of the one before it, so a part that begins like the last one
/// takes its place.
String joinHeard(Iterable<String> parts) {
  final words = <String>[];
  for (final part in parts.map((it) => it.trim()).where((it) => it.isNotEmpty)) {
    final (now, before) = (part.toLowerCase(), words.lastOrNull?.toLowerCase());
    if (before != null && now.startsWith(before)) {
      words.last = part;
    } else if (before == null || !before.startsWith(now)) {
      words.add(part);
    }
  }
  return words.join(' ');
}
