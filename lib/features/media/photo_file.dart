import 'package:flutter/foundation.dart';

/// A picture that somebody has chosen, ready to be sent.
@immutable
final class PhotoFile {
  const new(this.bytes, this.type);

  final Uint8List bytes;

  /// `image/jpeg`, `image/png` or `image/webp`.
  final String type;

  /// The longest edge and the size that a picture may have; a camera makes ten times as much, and nobody needs it here.
  static const int longest = 1600;
  static const int mostBytes = 2000000;

  /// What a file is, by its first bytes: names and endings lie. Null for everything that the server does not take.
  static String? typeOf(Uint8List bytes) {
    bool begins(List<int> sign, [int at = 0]) =>
        bytes.length >= at + sign.length && listEquals(bytes.sublist(at, at + sign.length), sign);
    if (begins(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (begins(const [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
    if (begins('RIFF'.codeUnits) && begins('WEBP'.codeUnits, 8)) return 'image/webp';
    return null;
  }
}

/// The file is no picture, or one that this device cannot read.
final class UnreadablePhoto implements Exception {
  const new();
}

/// The person or the device does not let us use the camera.
final class NoCamera implements Exception {
  const new();
}
