import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump.dart';

/// Where pictures of pages go. `LOOK=<folder> flutter test test/look` writes them in seconds, without a browser; without the variable these tests are
/// skipped. A quick look while something is built: the browser has the last word.
final String? lookFolder = Platform.environment['LOOK'];

extension Shoot on WidgetTester {
  /// A picture of a page that a test has opened anyway, when somebody wants to look. Otherwise nothing happens.
  Future<void> keep(String page, Glance glance) async {
    if (lookFolder == null) return;
    final size = '${glance.size.width.round()}x${glance.size.height.round()}';
    await shoot(
      [
        page.replaceAll(RegExp('[^a-z0-9]+'), '-').replaceFirst('-', ''),
        size,
        if (glance.arabic) 'ar',
        if (glance.dark) 'dark',
        if (glance.text != 1) 'large',
      ].join('_'),
    );
  }

  /// Writes what is on the screen now as `<name>.png`.
  Future<void> shoot(String name, {double ratio = 1}) async {
    // Tests draw shadows as hard edges unless they are told otherwise.
    debugDisableShadows = false;
    void repaint(Element element) {
      element.renderObject?.markNeedsPaint();
      element.visitChildren(repaint);
    }

    repaint(binding.rootElement!);
    await pump();
    final view = binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    await runAsync(() async {
      final image = await layer.toImage(Offset.zero & view.size, pixelRatio: ratio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$lookFolder/$name.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    debugDisableShadows = true;
  }
}
