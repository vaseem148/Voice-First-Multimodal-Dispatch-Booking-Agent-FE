import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/recorder.dart';
import 'package:web/web.dart' as web;

/// The recorder of the browser. Every browser of today has one, also those without recognition of speech.
class DeviceRecorder implements Recorder {
  const new();

  /// What the server takes, the smallest one first. Safari records only the last one.
  static const _kinds = ['audio/webm', 'audio/ogg', 'audio/mp4'];

  @override
  bool get isThere =>
      globalContext.has('MediaRecorder') && (web.window.navigator as JSObject).has('mediaDevices') && _kind != null;

  static String? get _kind {
    for (final kind in _kinds) {
      if (web.MediaRecorder.isTypeSupported(kind)) return kind;
    }
    return null;
  }

  @override
  Future<Tape> start({required void Function(double level) onLevel}) async {
    final web.MediaStream sound;
    try {
      sound = await web.window.navigator.mediaDevices.getUserMedia(web.MediaStreamConstraints(audio: true.toJS)).toDart;
    } on Object catch (problem) {
      // Browsers tell the reason only by the name of their error.
      final text = '$problem';
      throw CannotRecord(text.contains('NotAllowed') || text.contains('ermission') ? Deaf.refused : Deaf.device);
    }
    try {
      return _Tape(sound, _kind!, onLevel);
    } on Object {
      _close(sound);
      throw const CannotRecord(Deaf.browser);
    }
  }
}

/// The sign of the open microphone in the browser goes out.
void _close(web.MediaStream sound) {
  for (final track in sound.getTracks().toDart) {
    track.stop();
  }
}

class _Tape implements Tape {
  new(this._sound, this._kind, void Function(double level) onLevel)
    // Speech needs no more. A minute of it is less than half of what the server takes.
    : _recorder = web.MediaRecorder(_sound, web.MediaRecorderOptions(mimeType: _kind, audioBitsPerSecond: 48000)),
      _meter = _Meter(_sound, onLevel) {
    _recorder
      ..ondataavailable = (web.BlobEvent event) {
        _parts.add(event.data);
      }.toJS
      ..start();
  }

  final web.MediaStream _sound;
  final String _kind;
  final web.MediaRecorder _recorder;
  final _Meter _meter;
  final List<web.Blob> _parts = [];

  @override
  Future<Recording> stop() async {
    // It stops by itself when the microphone is taken away. Then what it had until that moment is there already.
    if (_recorder.state != 'inactive') {
      final done = Completer<void>();
      _recorder
        ..onstop = (web.Event _) {
          done.complete();
        }.toJS
        ..stop();
      await done.future;
    }
    _end();
    final whole = web.Blob([for (final part in _parts) part as JSAny].toJS, web.BlobPropertyBag(type: _kind));
    final bytes = await whole.arrayBuffer().toDart;
    return (bytes: bytes.toDart.asUint8List(), type: _kind);
  }

  @override
  void discard() {
    _recorder.ondataavailable = null;
    if (_recorder.state != 'inactive') _recorder.stop();
    _end();
  }

  void _end() {
    _meter.stop();
    _close(_sound);
  }
}

/// How loud it is, a few times in a second.
class _Meter {
  new(web.MediaStream sound, void Function(double level) onLevel) {
    _analyser.fftSize = _length;
    _context.createMediaStreamSource(sound).connect(_analyser);
    final wave = Float32List(_length).toJS;
    _timer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      _analyser.getFloatTimeDomainData(wave);
      var sum = 0.0;
      for (final it in wave.toDart) {
        sum += it * it;
      }
      // Somebody who speaks into a phone reaches about a fifth of what is possible.
      onLevel((math.sqrt(sum / _length) * 5).clamp(0, 1));
    });
  }

  static const _length = 512;

  final web.AudioContext _context = web.AudioContext();
  late final web.AnalyserNode _analyser = _context.createAnalyser();
  late final Timer _timer;

  void stop() {
    _timer.cancel();
    unawaited(_context.close().toDart);
  }
}
