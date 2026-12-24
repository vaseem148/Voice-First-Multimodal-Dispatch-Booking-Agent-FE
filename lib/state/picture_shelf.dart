import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nida_app/state/picture_shelf_memory.dart'
    if (dart.library.io) 'package:nida_app/state/picture_shelf_files.dart';

/// Where the pictures of finished work lie until the server has them.
abstract interface class PictureShelf {
  /// Whether they are still there when the app is opened the next time. A browser forgets them.
  bool get remembers;

  void put(String name, Uint8List bytes);

  /// Null when it is not there any more.
  Future<Uint8List?> read(String name);
  void drop(String name);
}

/// Forgets everything at the end.
final class MemoryShelf implements PictureShelf {
  final Map<String, Uint8List> _pictures = {};

  @override
  bool get remembers => false;

  @override
  void put(String name, Uint8List bytes) => _pictures[name] = bytes;

  @override
  Future<Uint8List?> read(String name) => SynchronousFuture(_pictures[name]);

  @override
  void drop(String name) => _pictures.remove(name);
}

final pictureShelfProvider = Provider<PictureShelf>((ref) => deviceShelf());
