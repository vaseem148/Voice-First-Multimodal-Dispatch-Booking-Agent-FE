import 'package:flutter/rendering.dart';

/// Cuts a path into dashes. [closed] from 0 to 1 closes the gaps, for the moment in which a draft becomes a ticket.
Path dashed(Path path, {double dash = 5, double gap = 4, double closed = 0}) {
  final result = Path();
  for (final metric in path.computeMetrics()) {
    // The step is stretched a little, so that the last dash meets the first one.
    final count = (metric.length / (dash + gap)).round().clamp(1, 10000);
    final step = metric.length / count;
    final drawn = step * (dash / (dash + gap)) * (1 - closed) + step * closed;
    for (var i = 0; i < count; i++) {
      result.addPath(metric.extractPath(i * step, i * step + drawn), Offset.zero);
    }
  }
  return result;
}

/// A dashed outline: something that is still missing.
class DashedBorder extends CustomPainter {
  const new({required this.color, required this.radius, this.width = 1.5});

  final Color color;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(width / 2);
    final corner = Radius.circular(radius.clamp(0, box.shortestSide / 2));
    canvas.drawPath(
      dashed(Path()..addRRect(RRect.fromRectAndRadius(box, corner))),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(DashedBorder old) => color != old.color || radius != old.radius || width != old.width;
}
