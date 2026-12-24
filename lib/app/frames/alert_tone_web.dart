import 'dart:js_interop';

import 'package:web/web.dart' as web;

web.AudioContext? _context;

/// Two short notes, the second one higher. Browsers let a page sound only after somebody has touched it; before that nothing happens.
void playAlertTone() {
  try {
    final context = _context ??= web.AudioContext();
    if (context.state != 'running') context.resume().toDart.ignore();
    final start = context.currentTime + .02;
    for (final (at, pitch) in [(0.0, 660.0), (.17, 880.0)]) {
      final volume = context.createGain();
      volume.gain
        ..setValueAtTime(0, start + at)
        ..linearRampToValueAtTime(.18, start + at + .015)
        ..exponentialRampToValueAtTime(.0001, start + at + .32);
      volume.connect(context.destination);
      context.createOscillator()
        ..type = 'sine'
        ..frequency.value = pitch
        ..connect(volume)
        ..start(start + at)
        ..stop(start + at + .34);
    }
  } on Object {
    // A browser without sound still shows it.
  }
}
