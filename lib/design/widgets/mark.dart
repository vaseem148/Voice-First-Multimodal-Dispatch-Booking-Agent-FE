import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/theme.dart';

/// The logo: the letter nun, a dot in a bowl. It is symmetrical, so it is the same in both reading directions.
class NMark extends StatelessWidget {
  const new({this.size = 27, this.word, this.dot, this.bowl, super.key});

  final double size;

  /// "Nida" or "نداء" next to the letter.
  final String? word;
  final Color? dot;
  final Color? bowl;

  @override
  Widget build(BuildContext context) {
    final letter = CustomPaint(
      size: Size.square(size),
      painter: MarkPainter(dot: dot ?? context.colors.sun, bowl: bowl ?? context.colors.ink),
    );
    if (word == null) return letter;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        letter,
        SizedBox(width: size / 3),
        Text(
          word!,
          style: context.type.title.copyWith(fontSize: size * .8, height: context.isArabic ? 1.5 : 1),
        ),
      ],
    );
  }
}

class MarkPainter extends CustomPainter {
  const new({required this.dot, required this.bowl});

  /// Without a dot the bowl is empty: nobody is there.
  final Color? dot;
  final Color bowl;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.shortestSide / 28)
      ..drawArc(
        Rect.fromCircle(center: const Offset(14, 11.8), radius: 10.6),
        0,
        3.1415927,
        false,
        Paint()
          ..color = bowl
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    if (dot case final dot?) canvas.drawCircle(const Offset(14, 8.2), 4.7, Paint()..color = dot);
    canvas.restore();
  }

  @override
  bool shouldRepaint(MarkPainter old) => dot != old.dot || bowl != old.bowl;
}

/// The letter with an empty or filled bowl and a pictogram in it, for pages that have nothing to show.
class NBowl extends StatelessWidget {
  const new({required this.child, this.size = 120, this.color, super.key});

  final Widget child;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _BowlPainter(color ?? context.colors.ripple2, context.colors.ripple3),
      child: Align(alignment: const Alignment(0, -.42), child: child),
    ),
  );
}

class _BowlPainter extends CustomPainter {
  const new(this.inner, this.outer);

  final Color inner;
  final Color outer;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * .36);
    for (final (share, width, color) in [(.36, .1, inner), (.5, .06, outer)]) {
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: size.width * (share - width / 2)),
        0,
        3.1415927,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * width
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_BowlPainter old) => inner != old.inner || outer != old.outer;
}
