import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/dial.dart';
import 'package:nida_app/map/labels.dart';

/// What a unit does (`UnitActivity` of the contract).
enum UnitLook { free, offered, driving, atCustomer, off }

/// What a unit drives and carries.
enum UnitSign { van, tools, tow }

/// A unit on the map: a disc. Free is an empty one, asked has a second ring, driving is full with a nose in the direction of travel, at work is blue,
/// off is pale. Discs answer calls; the letters are the calls.
class UnitMarker extends StatelessWidget {
  const new({
    required this.look,
    required this.kind,
    this.heading = 0,
    this.radius = 11.5,
    this.halo = false,
    this.label,
    super.key,
  });

  final UnitLook look;
  final UnitSign kind;

  /// Degrees, clockwise from the north.
  final double heading;

  /// 11.5 on the board, 24 on the page of a trip.
  final double radius;

  /// A pale disc below it, on the page of a trip and for the chosen unit.
  final bool halo;
  final String? label;

  static Size sizeOf(double radius) => Size.square(radius * 3.4);

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: CustomPaint(
      size: sizeOf(radius),
      painter: _UnitPainter(
        colors: context.colors,
        look: look,
        kind: kind,
        heading: heading,
        radius: radius,
        halo: halo,
        rtl: context.isArabic,
      ),
    ),
  );
}

class _UnitPainter extends CustomPainter {
  const new({
    required this.colors,
    required this.look,
    required this.kind,
    required this.heading,
    required this.radius,
    required this.halo,
    required this.rtl,
  });

  final NidaColors colors;
  final UnitLook look;
  final UnitSign kind;
  final double heading;
  final double radius;
  final bool halo;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) => paintUnit(
    canvas,
    size.center(Offset.zero),
    colors: colors,
    look: look,
    kind: kind,
    heading: heading,
    radius: radius,
    halo: halo,
    rtl: rtl,
  );

  @override
  bool shouldRepaint(_UnitPainter old) =>
      colors != old.colors ||
      look != old.look ||
      kind != old.kind ||
      heading != old.heading ||
      radius != old.radius ||
      halo != old.halo ||
      rtl != old.rtl;
}

/// Draws a unit around [at]. The board has many of them and paints all in one layer, every picture of a move anew.
void paintUnit(
  Canvas canvas,
  Offset at, {
  required NidaColors colors,
  required UnitLook look,
  required UnitSign kind,
  double heading = 0,
  double radius = 11.5,
  bool halo = false,
  bool rtl = false,
}) {
  final r = radius;
  final (fill, icon, edge) = switch (look) {
    UnitLook.free || UnitLook.offered => (colors.sheet, colors.ink, colors.ink),
    UnitLook.driving => (colors.ink, colors.onInk, colors.ink),
    UnitLook.atCustomer => (colors.seaDeep, colors.sheet, colors.seaDeep),
    UnitLook.off => (colors.sunken, colors.inkFaint, colors.lineStrong),
  };
  canvas
    ..save()
    ..translate(at.dx, at.dy);
  if (halo) canvas.drawCircle(Offset.zero, r * 1.67, Paint()..color = colors.seaDeep.withValues(alpha: .16));
  if (look == UnitLook.driving) {
    final nose = Path()
      ..moveTo(0, -r * 1.42 - 2)
      ..lineTo(r * .42, -r * .9)
      ..lineTo(-r * .42, -r * .9)
      ..close();
    canvas
      ..save()
      ..rotate(heading * math.pi / 180);
    for (final style in PaintingStyle.values) {
      canvas.drawPath(
        nose,
        Paint()
          ..color = colors.ink
          ..style = style
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();
  }
  final line = Paint()
    ..color = edge
    ..style = PaintingStyle.stroke
    ..strokeWidth = r > 16 ? 2.5 : 2;
  canvas.drawCircle(Offset.zero, r, Paint()..color = fill);
  if (look == UnitLook.off) {
    const pieces = 10;
    for (var i = 0; i < pieces; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        i * 2 * math.pi / pieces,
        1.15 * math.pi / pieces,
        false,
        line..strokeWidth = 1.5,
      );
    }
  } else {
    canvas.drawCircle(Offset.zero, r, line);
  }
  if (look == UnitLook.offered) canvas.drawCircle(Offset.zero, r + 4, line..strokeWidth = 1.4);
  final side = r * 1.25;
  if (rtl && kind != UnitSign.tools) canvas.scale(-1, 1);
  canvas.translate(-side / 2, -side / 2);
  (switch (kind) {
    UnitSign.van => NIcons.van,
    UnitSign.tools => NIcons.wrench,
    UnitSign.tow => NIcons.truck,
  }).paint(canvas, side, tone: IconTone.fill, color: icon);
  canvas.restore();
}

/// A place on the map: the letter. [PlaceMarker.job] stands on the board and shows by its colour how the promise is doing; [PlaceMarker.home] is where the
/// customer waits, with the sun and the waves; [PlaceMarker.call] is somebody who is speaking right now. No name of the map is written below it.
class PlaceMarker extends StatelessWidget {
  const new job({required PromiseLook this.risk, this.label, super.key})
    : _home = false,
      _call = false,
      arrived = false;
  const new home({this.label, this.arrived = false, super.key}) : risk = null, _home = true, _call = false;
  const new call({this.label, super.key}) : risk = null, _home = false, _call = true, arrived = false;

  final PromiseLook? risk;
  final bool _home;
  final bool _call;

  /// The unit is there: green instead of the sun.
  final bool arrived;
  final String? label;

  Size get size => Size.square(
    _home
        ? 142
        : _call
        ? 68
        : 44,
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: KeepFree(
      round: true,
      child: CustomPaint(
        size: size,
        painter: _PlacePainter(colors: context.colors, risk: risk, home: _home, arrived: arrived),
      ),
    ),
  );
}

class _PlacePainter extends CustomPainter {
  const new({required this.colors, required this.risk, required this.home, required this.arrived});

  final NidaColors colors;
  final PromiseLook? risk;
  final bool home;
  final bool arrived;

  @override
  void paint(Canvas canvas, Size size) =>
      paintPlace(canvas, size.center(Offset.zero), colors: colors, risk: risk, home: home, arrived: arrived);

  @override
  bool shouldRepaint(_PlacePainter old) =>
      colors != old.colors || risk != old.risk || home != old.home || arrived != old.arrived;
}

/// Draws a place around [centre]: a job when it has a [risk], where the customer waits with [home], otherwise somebody who is speaking now.
void paintPlace(
  Canvas canvas,
  Offset centre, {
  required NidaColors colors,
  PromiseLook? risk,
  bool home = false,
  bool arrived = false,
}) {
  void bowl(double radius, double width, Color color) => canvas.drawArc(
    Rect.fromCircle(center: centre, radius: radius),
    0,
    math.pi,
    false,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );
  if (risk case final risk?) {
    final color = switch (risk) {
      PromiseLook.ok => colors.inkSoft,
      PromiseLook.risk => colors.warnMark,
      PromiseLook.late => colors.isDark ? colors.bad : colors.badField,
    };
    final r = risk == PromiseLook.ok ? 8.5 : 12.0;
    canvas
      ..drawCircle(centre, r + 7, Paint()..color = colors.mapLand.withValues(alpha: .8))
      ..drawCircle(centre.translate(0, -r * .32), r * .48, Paint()..color = color);
    bowl(r, r * .48, color);
    return;
  }
  final rings = home ? const [(34.0, 9.0), (50.0, 6.5), (66.0, 4.5)] : const [(15.0, 5.0), (23.0, 4.0), (31.0, 3.0)];
  for (final (i, (radius, width)) in rings.indexed) {
    if (arrived) {
      if (i == 0) {
        canvas.drawCircle(
          centre,
          radius,
          Paint()
            ..color = colors.good
            ..style = PaintingStyle.stroke
            ..strokeWidth = width * .8,
        );
      }
    } else {
      bowl(radius, width, colors.ripples[i]);
    }
  }
  final r = home ? 20.0 : 8.0;
  canvas
    ..drawCircle(centre, r + (home ? 2 : 1), Paint()..color = colors.mapLand)
    ..drawCircle(centre, home ? r - 2 : r, Paint()..color = arrived ? colors.good : colors.sun);
  if (home) {
    canvas
      ..save()
      ..translate(centre.dx - 12, centre.dy - 12);
    NIcons.home.paint(
      canvas,
      24,
      tone: IconTone.fill,
      color: arrived ? (colors.isDark ? colors.onInk : colors.sheet) : colors.onSun,
    );
    canvas.restore();
  }
}

/// The way that is left, as steps: "about along here", never "exactly this road", because the server knows a sketch of the way and not the streets.
class WayPainter extends CustomPainter {
  const new({
    required this.points,
    required this.color,
    required this.ground,
    this.dot = 4.6,
    this.gap = 15,
    this.start = 42,
    this.end = 26,
  });

  /// The same, smaller, for the board.
  const new small({required this.points, required this.color, required this.ground})
    : dot = 2.4,
      gap = 9,
      start = 24,
      end = 16;

  /// On the screen, from the unit to the place.
  final List<Offset> points;
  final Color color;
  final Color ground;
  final double dot;
  final double gap;

  /// Free room next to the unit and next to the place.
  final double start;
  final double end;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    if (points.length == 2) path.lineTo(points.last.dx, points.last.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final p = points[i];
      final next = i == points.length - 2 ? points[i + 1] : Offset.lerp(p, points[i + 1], .5)!;
      path.quadraticBezierTo(p.dx, p.dy, next.dx, next.dy);
    }
    for (final metric in path.computeMetrics()) {
      for (var at = start; at < metric.length - end; at += gap) {
        final point = metric.getTangentForOffset(at)!.position;
        if (dot > 3) canvas.drawCircle(point, dot + 1.1, Paint()..color = ground);
        canvas.drawCircle(point, dot > 3 ? dot - 1.1 + .4 : dot, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(WayPainter old) => points != old.points || color != old.color || ground != old.ground;
}
