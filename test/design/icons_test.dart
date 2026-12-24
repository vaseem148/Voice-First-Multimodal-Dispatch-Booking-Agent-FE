import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/svg_path.dart';

/// The box that is really painted. `getBounds` also counts the handles of the curves, which may lie far outside of them.
Rect? _painted(Path path) {
  Rect? box;
  for (final outline in path.computeMetrics()) {
    for (var at = 0.0; at < outline.length; at++) {
      final dot = Rect.fromCircle(center: outline.getTangentForOffset(at)!.position, radius: 0);
      box = box?.expandToInclude(dot) ?? dot;
    }
  }
  return box;
}

void main() {
  group('parseSvgPath', () {
    test('reads lines, closed shapes and relative steps', () {
      final path = parseSvgPath('M10 10H30V30h-20Z');
      expect(path.getBounds(), const Rect.fromLTRB(10, 10, 30, 30));
      expect(path.contains(const Offset(20, 20)), isTrue);
      expect(path.contains(const Offset(31, 20)), isFalse);
    });

    test('reads numbers without spaces between them', () {
      expect(parseSvgPath('M0,0l10-5.5.5.5').getBounds(), const Rect.fromLTRB(0, -5.5, 10.5, 0));
    });

    test('reads arcs with their two flags written together', () {
      final half = parseSvgPath('M0,10a10,10,0,0120,0').getBounds();
      expect(half.width, closeTo(20, .01));
      expect(half.top, closeTo(0, .01));
    });

    test('goes on with lines after a move with several points', () {
      expect(parseSvgPath('M0 0 10 0 10 10z').contains(const Offset(8, 4)), isTrue);
    });
  });

  test('every icon has its own name', () {
    expect(NIcons.all.map((icon) => icon.name).toSet(), hasLength(NIcons.all.length));
  });

  test('a sign is drawn once, in one colour, in every tone', () {
    final sign = NIcons.all.firstWhere((icon) => icon.tint == null);
    for (final tone in IconTone.values) {
      expect(
        (Canvas canvas) =>
            sign.paint(canvas, 24, tone: tone, color: const Color(0xFF102030), tint: const Color(0xFFCCCCCC)),
        allOf(paints..path(color: const Color(0xFF102030)), paintsExactlyCountTimes(#drawPath, 1)),
      );
    }
  });

  for (final icon in NIcons.all) {
    test('${icon.name} is drawn inside its square', () {
      for (final data in [icon.tint, icon.line, icon.bold, icon.fill, icon.stroke].nonNulls) {
        final box = _painted(parseSvgPath(data));
        expect(box, isNotNull);
        for (final edge in [box!.left, box.top, box.right, box.bottom]) {
          expect(edge, inInclusiveRange(-.05, 256.05));
        }
      }
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      for (final tone in IconTone.values) {
        icon.paint(canvas, 24, tone: tone, color: const Color(0xFF000000), tint: const Color(0xFFCCCCCC));
      }
      recorder.endRecording().dispose();
    });
  }
}
