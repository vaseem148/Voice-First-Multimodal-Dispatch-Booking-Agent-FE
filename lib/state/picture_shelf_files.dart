import 'dart:io';
import 'dart:typed_data';

import 'package:nida_app/state/picture_shelf.dart';
import 'package:path_provider/path_provider.dart';

PictureShelf deviceShelf() => _FileShelf();

/// Keeps the pictures as files of the app. They are in the memory as well, so that nobody waits for the disk, and a full disk loses nothing while the app runs.
final class _FileShelf implements PictureShelf {
  final Map<String, Uint8List> _fresh = {};
  late final Future<Directory?> _folder = _open();

  static Future<Directory?> _open() async {
    try {
      final files = await getApplicationSupportDirectory();
      return await Directory('${files.path}/proof').create(recursive: true);
    } on Exception {
      return null;
    }
  }

  @override
  bool get remembers => true;

  @override
  void put(String name, Uint8List bytes) {
    _fresh[name] = bytes;
    _with(name, (file) => file.writeAsBytes(bytes, flush: true)).ignore();
  }

  @override
  Future<Uint8List?> read(String name) async => _fresh[name] ?? await _with(name, (file) => file.readAsBytes());

  @override
  void drop(String name) {
    _fresh.remove(name);
    _with(name, (file) => file.delete()).ignore();
  }

  Future<T?> _with<T>(String name, Future<T?> Function(File file) work) async {
    final folder = await _folder;
    if (folder == null) return null;
    try {
      return await work(File('${folder.path}/$name'));
    } on FileSystemException {
      return null;
    }
  }
}
