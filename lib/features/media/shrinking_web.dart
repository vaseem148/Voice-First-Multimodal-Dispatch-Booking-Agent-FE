import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:nida_app/features/media/photo_file.dart';
import 'package:web/web.dart' as web;

/// Draws the picture anew, not larger than needed, as a JPEG. The browser turns it the right way up and leaves everything else in the file behind, above all
/// the place where it was taken.
Future<PhotoFile> shrunk(Uint8List bytes) async {
  final web.ImageBitmap picture;
  try {
    picture = await web.window.createImageBitmap(web.Blob([bytes.toJS].toJS)).toDart;
  } on Object {
    throw const UnreadablePhoto();
  }
  try {
    for (final (edge, quality) in const [(PhotoFile.longest, .85), (1280, .75), (960, .6)]) {
      final scale = math.min(1, edge / math.max(picture.width, picture.height));
      final width = math.max(1, (picture.width * scale).round());
      final height = math.max(1, (picture.height * scale).round());
      final canvas = web.HTMLCanvasElement()
        ..width = width
        ..height = height;
      (canvas.getContext('2d')! as web.CanvasRenderingContext2D)
        // A JPEG has no transparency; without a ground it would become black.
        ..fillStyle = '#ffffff'.toJS
        ..fillRect(0, 0, width, height)
        ..drawImage(picture, 0, 0, width, height);
      final done = Completer<web.Blob?>();
      // The browser may only be given a function whose types it knows, and `complete` takes a future as well.
      void take(web.Blob? blob) => done.complete(blob);
      canvas.toBlob(take.toJS, 'image/jpeg', quality.toJS);
      final blob = await done.future;
      if (blob == null) throw const UnreadablePhoto();
      if (blob.size <= PhotoFile.mostBytes) {
        final small = await blob.arrayBuffer().toDart;
        return PhotoFile(small.toDart.asUint8List(), 'image/jpeg');
      }
    }
  } finally {
    picture.close();
  }
  throw const UnreadablePhoto();
}

/// Whether somebody touches the page and has no mouse to drag a file with.
bool get usesFinger => web.window.matchMedia('(pointer: coarse)').matches;

/// Files that somebody lets fall onto the window. While nobody listens the browser does with them what it always does.
Stream<List<Uint8List>> droppedFiles() {
  late final StreamController<List<Uint8List>> files;
  // Without this the browser would leave the page and show the picture.
  final over = ((web.Event event) => event.preventDefault()).toJS;
  final drop = ((web.DragEvent event) {
    event.preventDefault();
    final list = event.dataTransfer?.files;
    if (list == null || list.length == 0) return;
    // A folder lies in the list as well and has no content: it comes as an empty file, and the page says that it cannot be read.
    final reading = [
      for (var i = 0; i < list.length; i++)
        list
            .item(i)!
            .arrayBuffer()
            .toDart
            .then((buffer) => buffer.toDart.asUint8List(), onError: (Object _) => Uint8List(0)),
    ];
    unawaited(
      Future.wait(reading).then((all) {
        if (!files.isClosed) files.add(all);
      }),
    );
  }).toJS;
  files = StreamController(
    onListen: () {
      web.window.addEventListener('dragover', over);
      web.window.addEventListener('drop', drop);
    },
    onCancel: () {
      web.window.removeEventListener('dragover', over);
      web.window.removeEventListener('drop', drop);
    },
  );
  return files.stream;
}
