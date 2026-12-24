import 'dart:typed_data';

import 'package:nida_app/speech/ear.dart';

export 'package:nida_app/speech/recorder_none.dart'
    if (dart.library.js_interop) 'package:nida_app/speech/recorder_web.dart';

/// A sound with the name of its kind, "audio/webm".
typedef Recording = ({Uint8List bytes, String type});

/// The microphone could not be opened.
final class CannotRecord implements Exception {
  const new(this.why);

  final Deaf why;
}

/// Something that records while the microphone is open.
abstract interface class Recorder {
  bool get isThere;

  /// Opens the microphone, or says with [CannotRecord] why not. [onLevel] tells how loud it is, from 0 to 1.
  Future<Tape> start({required void Function(double level) onLevel});
}

/// A recording that goes on until one of these is called. Both close the microphone.
abstract interface class Tape {
  Future<Recording> stop();
  void discard();
}
