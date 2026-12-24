import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/features/media/locator.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/features/media/photo_source.dart';

/// A camera and an album for tests.
class FakePhotos implements PhotoSource {
  new({this.hasCamera = true});

  @override
  final bool hasCamera;

  /// What the next look into the album brings.
  List<Uint8List> album = [];

  /// The person has said no to the camera.
  bool refused = false;
  int asked = 0;
  Completer<void>? wait;
  final StreamController<List<Uint8List>> drops = StreamController.broadcast();

  static final Uint8List picture = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
  static final Uint8List broken = utf8.encode('this is no picture');

  @override
  Future<Uint8List?> take() async {
    asked++;
    if (refused) throw const NoCamera();
    return picture;
  }

  @override
  Future<List<Uint8List>> choose(int atMost) async {
    asked++;
    await wait?.future;
    return album.isEmpty ? [picture] : album;
  }

  @override
  Stream<List<Uint8List>> get dropped => drops.stream;

  @override
  Future<PhotoFile> shrink(Uint8List bytes) async => switch (PhotoFile.typeOf(bytes)) {
    final type? => PhotoFile(bytes, type),
    null => throw const UnreadablePhoto(),
  };
}

/// Knows where it is, or not.
class FakeLocator implements Locator {
  new([this.at]);

  LatLng? at;

  @override
  Future<Here?> here() async => at == null ? null : (place: at!, accuracyM: 12);
}
