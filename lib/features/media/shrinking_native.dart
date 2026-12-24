import 'dart:typed_data';

import 'package:nida_app/features/media/photo_file.dart';

/// On phones the picker has made the picture small already; only its kind is still open.
Future<PhotoFile> shrunk(Uint8List bytes) async => switch (PhotoFile.typeOf(bytes)) {
  final type? => PhotoFile(bytes, type),
  null => throw const UnreadablePhoto(),
};

/// Whether somebody touches the page and has no mouse to drag a file with. Only a browser has to ask.
bool get usesFinger => false;

/// Files that somebody lets fall onto the window. Only browsers have that.
Stream<List<Uint8List>> droppedFiles() => const Stream.empty();
