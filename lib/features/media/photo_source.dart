import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/features/media/shrinking.dart';

/// Where pictures come from. Tests put their own in its place.
abstract interface class PhotoSource {
  /// A phone or a tablet, in the app and in the browser.
  bool get hasCamera;

  /// Null when somebody goes back without a picture.
  Future<Uint8List?> take();
  Future<List<Uint8List>> choose(int atMost);
  Stream<List<Uint8List>> get dropped;

  /// Makes it small enough to be sent. Throws [UnreadablePhoto].
  Future<PhotoFile> shrink(Uint8List bytes);
}

final photoSourceProvider = Provider<PhotoSource>((ref) => const DevicePhotos());

class DevicePhotos implements PhotoSource {
  const new();

  static final _picker = ImagePicker();

  // In a browser the picture is made small by the page itself, which also turns it and takes the place out of it.
  static const double? _edge = kIsWeb ? null : 1600;
  static const int? _quality = kIsWeb ? null : 85;

  @override
  bool get hasCamera => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => usesFinger,
  };

  @override
  Future<Uint8List?> take() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: _edge,
        maxHeight: _edge,
        imageQuality: _quality,
        requestFullMetadata: false,
      );
      return file == null ? null : await _read(file);
    } on PlatformException {
      throw const NoCamera();
    }
  }

  @override
  Future<List<Uint8List>> choose(int atMost) async {
    final List<XFile> files;
    if (atMost > 1) {
      files = await _picker.pickMultiImage(
        maxWidth: _edge,
        maxHeight: _edge,
        imageQuality: _quality,
        limit: atMost,
        requestFullMetadata: false,
      );
    } else {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _edge,
        maxHeight: _edge,
        imageQuality: _quality,
        requestFullMetadata: false,
      );
      files = [?file];
    }
    // Not every system keeps to the limit.
    return await Future.wait([for (final file in files.take(atMost)) _read(file)]);
  }

  /// A file that has gone meanwhile, or that still lies in a cloud, comes as an empty one: the page shows that it cannot be read.
  static Future<Uint8List> _read(XFile file) async {
    try {
      return await file.readAsBytes();
    } on Object {
      return Uint8List(0);
    }
  }

  @override
  Stream<List<Uint8List>> get dropped => droppedFiles();

  @override
  Future<PhotoFile> shrink(Uint8List bytes) => shrunk(bytes);
}
