import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/features/media/photo_source.dart';

enum PictureState { waiting, sending, ready, failed }

/// One picture in a [PhotoTray].
final class Picture {
  new(this.bytes);

  /// As it was chosen, for the small picture on the page.
  final Uint8List bytes;
  PictureState state = PictureState.waiting;
  PhotoFile? file;

  /// What the server calls it, once it has it.
  Photo? photo;

  /// Why it did not go: a [Failure] or an [UnreadablePhoto].
  Object? failure;

  bool get isReadable => failure is! UnreadablePhoto;
}

/// The pictures that somebody has chosen. Each is made small and sent at once, one after the other, so that hardly anybody waits when the message goes.
/// With [send] null they are only made small and kept.
class PhotoTray extends ChangeNotifier {
  new({required this.source, required this.limit, this.send});

  final PhotoSource source;
  final int limit;
  final Future<Photo> Function(PhotoFile file)? send;

  final List<Picture> pictures = [];
  bool _open = true;
  bool _choosing = false;
  Future<void> _last = Future.value();

  /// A connection that breaks is often back in a moment.
  static const List<Duration> _pauses = [Duration(seconds: 2), Duration(seconds: 6)];

  int get room => limit - pictures.length;
  bool get isBusy => pictures.any((it) => it.state == PictureState.waiting || it.state == PictureState.sending);
  bool get isReady => pictures.isNotEmpty && pictures.every((it) => it.state == PictureState.ready);
  List<Photo> get photos => [for (final picture in pictures) ?picture.photo];
  List<PhotoFile> get files => [for (final picture in pictures) ?picture.file];

  /// Throws [NoCamera].
  Future<void> take() => _choose(() async => [?await source.take()]);
  Future<void> choose() => _choose(() => source.choose(room));

  /// Two taps open one window.
  Future<void> _choose(Future<List<Uint8List>> Function() ask) async {
    if (_choosing || room < 1) return;
    _choosing = true;
    try {
      add(await ask());
    } finally {
      _choosing = false;
    }
  }

  /// More than there is room for is left out.
  void add(List<Uint8List> files) {
    if (!_open) return;
    for (final bytes in files.take(room)) {
      final picture = Picture(bytes);
      pictures.add(picture);
      _go(picture);
    }
    notifyListeners();
  }

  void remove(Picture picture) {
    pictures.remove(picture);
    notifyListeners();
  }

  /// Once more, after it has failed.
  void again(Picture picture) {
    if (picture.state != PictureState.failed) return;
    picture
      ..state = PictureState.waiting
      ..failure = null;
    notifyListeners();
    _go(picture);
  }

  void _go(Picture picture) => _last = _last.then((_) => _work(picture));

  Future<void> _work(Picture picture) async {
    if (!_wants(picture)) return;
    picture.state = PictureState.sending;
    notifyListeners();
    try {
      final file = picture.file ??= await source.shrink(picture.bytes);
      if (send case final send?) picture.photo = await _sent(picture, file, send);
      picture.state = PictureState.ready;
    } on Object catch (failure) {
      // Whatever a browser says about a broken picture, for the person it is one that cannot be read.
      picture
        ..state = PictureState.failed
        ..failure = failure is Failure ? failure : const UnreadablePhoto();
    }
    if (_open) notifyListeners();
  }

  Future<Photo> _sent(Picture picture, PhotoFile file, Future<Photo> Function(PhotoFile) send) async {
    for (final pause in _pauses) {
      try {
        return await send(file);
      } on NoAnswer {
        await Future<void>.delayed(pause);
        if (!_wants(picture)) rethrow;
      }
    }
    return await send(file);
  }

  bool _wants(Picture picture) => _open && pictures.contains(picture);

  @override
  void dispose() {
    _open = false;
    super.dispose();
  }
}
