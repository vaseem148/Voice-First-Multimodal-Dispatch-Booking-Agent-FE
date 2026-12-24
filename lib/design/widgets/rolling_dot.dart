import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';

/// Work is going on: the dot of the letter rolls from side to side in its bowl like a marble. For buttons, the voice and the start of a
/// page; everything that has a shape loads as bones instead.
class RollingDot extends StatefulWidget {
  const new({this.size = 24, this.bowl, this.dot, super.key});

  final double size;
  final Color? bowl;
  final Color? dot;

  @override
  State<RollingDot> createState() => _RollingDotState();
}

class _RollingDotState extends State<RollingDot> with SingleTickerProviderStateMixin {
  late final _roll = AnimationController(vsync: this, duration: Motion.roll);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.isStill) {
      _roll
        ..stop()
        ..value = .5;
    } else if (!_roll.isAnimating) {
      _roll.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(widget.size),
    painter: _RollPainter(
      _roll,
      bowl: widget.bowl ?? context.colors.ink,
      dot: widget.dot ?? widget.bowl ?? context.colors.sun,
    ),
  );
}

class _RollPainter extends CustomPainter {
  new(this.roll, {required this.bowl, required this.dot}) : super(repaint: roll);

  final Animation<double> roll;
  final Color bowl;
  final Color dot;

  /// The bowl on a grid of 28, thinner than in the logo, so that the dot has room to roll.
  static const _centre = Offset(14, 9.5);
  static const double _radius = 11.2;
  static const double _stroke = 3.4;
  static const double _marble = 3.3;

  @override
  void paint(Canvas canvas, Size size) {
    final swing = Curves.easeInOutSine.transform(roll.value) * 2 - 1;
    final angle = math.pi / 2 - swing * 1.12;
    canvas
      ..save()
      ..scale(size.shortestSide / 28)
      ..drawArc(
        Rect.fromCircle(center: _centre, radius: _radius),
        0,
        math.pi,
        false,
        Paint()
          ..color = bowl
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(
        _centre + Offset.fromDirection(angle, _radius - _stroke / 2 - _marble - .5),
        _marble,
        Paint()..color = dot,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_RollPainter old) => bowl != old.bowl || dot != old.dot;
}
