import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/svg_path.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';

export 'package:nida_app/design/icons.g.dart';

/// How an icon is drawn: in ink with a tint inside (from 24 px up), bold without a tint (small), or filled (on coloured buttons). Signs without a body, like an
/// arrow or a cross, are always bold.
enum IconTone { duo, bold, fill }

/// One icon in its three cuts, as SVG paths on a grid of 256. The list is `NIcons`, made by `tool/assets/icons.py`.
@immutable
final class NIconData {
  const new(
    this.name, {
    required String this.tint,
    required String this.line,
    required String this.bold,
    required String this.fill,
    this.flip = false,
  }) : stroke = null;

  /// An arrow, a line, a cross: there is nothing to tint or to fill.
  const new sign(this.name, {required String this.bold, this.flip = false})
    : tint = null,
      line = null,
      fill = null,
      stroke = null;

  /// Our own pictograms are drawn with a pen instead of as outlines.
  const new drawn(this.name, {required String this.tint, required String this.stroke, this.flip = false})
    : line = null,
      bold = null,
      fill = null;

  final String name;
  final String? tint;
  final String? line;
  final String? bold;
  final String? fill;
  final String? stroke;

  /// Points in a direction, so it is mirrored in Arabic.
  final bool flip;

  /// Paths are read once, when an icon is seen for the first time.
  static final _cuts = Map<NIconData, _Cut>.identity();

  /// Draws the icon into a square of [size] whose corner is at the origin.
  void paint(Canvas canvas, double size, {required IconTone tone, required Color color, Color? tint}) {
    final cut = _cuts[this] ??= _Cut(this);
    final ink = Paint()..color = color;
    canvas
      ..save()
      ..scale(size / 256);
    if (stroke != null) {
      if (tone != IconTone.bold) {
        final inside = tone == IconTone.fill ? color : tint;
        if (inside != null) canvas.drawPath(cut.tint, Paint()..color = inside);
      }
      canvas.drawPath(
        cut.stroke,
        ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = tone == IconTone.bold ? 24 : 16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else if (line == null) {
      canvas.drawPath(cut.bold, ink);
    } else {
      if (tone == IconTone.duo && tint != null) canvas.drawPath(cut.tint, Paint()..color = tint);
      canvas.drawPath(switch (tone) {
        IconTone.duo => cut.line,
        IconTone.bold => cut.bold,
        IconTone.fill => cut.fill,
      }, ink);
    }
    canvas.restore();
  }
}

final class _Cut {
  new(this._icon);

  final NIconData _icon;
  late final Path tint = parseSvgPath(_icon.tint!);
  late final Path line = parseSvgPath(_icon.line!);
  late final Path bold = parseSvgPath(_icon.bold!);
  late final Path fill = parseSvgPath(_icon.fill!);
  late final Path stroke = parseSvgPath(_icon.stroke!);
}

/// An icon of Nida. Without a [tone] it is two-toned from 24 px up and bold below. Without a [label] screen readers do not hear of it.
class NIcon extends StatelessWidget {
  const new(this.icon, {this.size, this.tone, this.color, this.tint, this.label, super.key});

  final NIconData icon;
  final double? size;
  final IconTone? tone;
  final Color? color;

  /// The colour inside a two-toned icon.
  final Color? tint;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? Sizes.icon;
    final picture = CustomPaint(
      size: Size.square(side),
      painter: _IconPainter(
        icon,
        tone: tone ?? (side >= 24 ? IconTone.duo : IconTone.bold),
        color: color ?? theme.color ?? context.colors.ink,
        tint: tint ?? context.colors.tint,
        mirrored: icon.flip && context.isArabic,
      ),
    );
    return label == null ? picture : Semantics(label: label, image: true, child: picture);
  }
}

class _IconPainter extends CustomPainter {
  const new(this.icon, {required this.tone, required this.color, required this.tint, required this.mirrored});

  final NIconData icon;
  final IconTone tone;
  final Color color;
  final Color tint;
  final bool mirrored;

  @override
  void paint(Canvas canvas, Size size) {
    if (mirrored) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    icon.paint(canvas, size.shortestSide, tone: tone, color: color, tint: tint);
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      icon != old.icon || tone != old.tone || color != old.color || tint != old.tint || mirrored != old.mirrored;
}
