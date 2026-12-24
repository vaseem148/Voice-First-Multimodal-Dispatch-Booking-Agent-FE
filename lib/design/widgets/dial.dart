import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/type.dart';

/// Where a visit stands, as the dial shows it.
enum DialLook {
  /// Nobody is chosen yet: a point rolls along the empty bowl.
  looking,

  /// It is on another day: the bowl is empty, the figure is the day.
  planned,

  /// The van drives through the bowl.
  driving,

  /// The bowl is full and green.
  here,
}

/// A label and a time at the start and at the end of the way.
typedef DialEnd = ({String label, String time});

/// The arrival dial: the bowl of the letter hangs from the edge of a sheet, and the van drives through it towards the arrival.
///
/// Put it at the very top of its sheet, without a gap. [share] is the time since the departure divided by the whole time; let it never go back,
/// and hold it at 0.97 until the arrival is reported. The times at its ends have little room beside it: write them without "pm".
class ArrivalDial extends StatelessWidget {
  const new({
    required this.look,
    required this.label,
    this.share = 0,
    this.figure,
    this.caption,
    this.left,
    this.here,
    this.radius = 114,
    super.key,
  });

  final DialLook look;

  /// The whole dial in one sentence, for screen readers.
  final String label;
  final double share;

  /// The big number, already in the digits of the page. Without one, [DialLook.here] shows a tick.
  final String? figure;

  /// "minutes", "December".
  final String? caption;
  final DialEnd? left;
  final DialEnd? here;

  /// 114 on phones, 136 in a panel, 150 on the page of the trip. In a narrow window it is less, so that the times fit beside it.
  final double radius;

  static double strokeOf(double radius) => radius * .145;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    excludeSemantics: true,
    child: LayoutBuilder(
      builder: (context, constraints) {
        // At the start and at the end of the way the van is the widest thing here. The times get at least 40 pixels beside it.
        double reach(double radius) => radius * 1.136 + 2 + Space.x1;
        final half = constraints.maxWidth / 2;
        final alone = left == null && here == null;
        final radius = alone ? this.radius : math.min(this.radius, math.max<double>(60, (half - 46) / 1.136));
        return _bowl(context, radius: radius, beside: math.max(24, half - reach(radius)));
      },
    ),
  );

  Widget _bowl(BuildContext context, {required double radius, required double beside}) {
    final colors = context.colors;
    final type = context.type;
    // Figure and word end above the van when it drives through the lowest point of the bowl.
    final big = radius * .54;
    Widget end(DialEnd end, {required bool last}) => PositionedDirectional(
      top: Space.x4,
      start: last ? null : 0,
      end: last ? 0 : null,
      width: beside,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: last ? AlignmentDirectional.topEnd : AlignmentDirectional.topStart,
        child: Column(
          crossAxisAlignment: last ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              end.label,
              style: type.small.copyWith(fontWeight: FontWeight.w600, color: colors.inkSoft),
            ),
            Text(end.time, style: type.heading.copyWith(fontSize: 17, height: 1.3).tabular),
          ],
        ),
      ),
    );
    return SizedBox(
      height: radius + 28,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: look == DialLook.here ? 1 : share.clamp(0, 1)),
        duration: context.isStill ? Duration.zero : Motion.glide,
        curve: Motion.glideCurve,
        builder: (context, share, _) => Stack(
          children: [
            Positioned.fill(
              child: look == DialLook.looking && !context.isStill
                  ? _Looking(radius: radius)
                  : CustomPaint(
                      painter: _DialPainter(
                        colors: colors,
                        look: look,
                        share: share,
                        radius: radius,
                        rtl: context.isArabic,
                      ),
                    ),
            ),
            if (left case final left?) end(left, last: false),
            if (here case final here?) end(here, last: true),
            PositionedDirectional(
              start: 0,
              end: 0,
              top: radius * .1,
              child: Column(
                children: [
                  if (figure case final figure?)
                    Text(
                      figure,
                      maxLines: 1,
                      textScaler: TextScaler.noScaling,
                      style: type.price
                          .copyWith(fontSize: big, height: .95, letterSpacing: context.isArabic ? 0 : big * -.045)
                          .tabular,
                    )
                  else if (look == DialLook.here)
                    Padding(
                      padding: EdgeInsets.only(top: radius * .06),
                      child: NIcon(NIcons.check, size: radius * .5, tone: IconTone.bold, color: colors.good),
                    ),
                  if (caption case final caption?)
                    Text(
                      caption,
                      textScaler: TextScaler.noScaling,
                      maxLines: 1,
                      style: type.strong.copyWith(
                        fontSize: (radius * .125).clamp(12, 18),
                        height: 1.25,
                        color: colors.inkSoft,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Looking extends StatefulWidget {
  const new({required this.radius});

  final double radius;

  @override
  State<_Looking> createState() => _LookingState();
}

class _LookingState extends State<_Looking> with SingleTickerProviderStateMixin {
  late final _roll = AnimationController(vsync: this, duration: Motion.roll * 1.6)..repeat(reverse: true);

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DialPainter(
      colors: context.colors,
      look: DialLook.looking,
      share: .5,
      radius: widget.radius,
      rtl: false,
      roll: _roll,
    ),
  );
}

class _DialPainter extends CustomPainter {
  new({
    required this.colors,
    required this.look,
    required this.share,
    required this.radius,
    required this.rtl,
    this.roll,
  }) : super(repaint: roll);

  final NidaColors colors;
  final DialLook look;
  final double share;
  final double radius;
  final bool rtl;
  final Animation<double>? roll;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = ArrivalDial.strokeOf(radius);
    final centre = Offset(size.width / 2, 0);
    final ring = Rect.fromCircle(center: centre, radius: radius);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    /// From the start of the line of reading (left, in Arabic right) down through the bowl to the end.
    double angle(double share) => math.pi * (rtl ? share : 1 - share);
    canvas.drawArc(ring, 0, math.pi, false, pen..color = colors.roadMist);
    switch (look) {
      case DialLook.planned:
        return;
      case DialLook.looking:
        final swing = roll == null ? .5 : Curves.easeInOutSine.transform(roll!.value);
        canvas.drawCircle(
          centre + Offset.fromDirection(math.pi * (.14 + swing * .72), radius),
          stroke * .72,
          Paint()..color = colors.sun,
        );
      case DialLook.here:
        canvas.drawArc(ring, 0, math.pi, false, pen..color = colors.good);
      case DialLook.driving:
        canvas.drawArc(ring, angle(0), angle(share) - angle(0), false, pen..color = colors.sun);
        // The van keeps clear of the edge of the sheet at the start and at the end.
        final at = centre + Offset.fromDirection(angle(share.clamp(.085, .915)), radius);
        canvas
          ..drawCircle(at, stroke * 1.18 + 2, Paint()..color = colors.sheet)
          ..drawCircle(at, stroke * 1.18, Paint()..color = colors.ink)
          ..save()
          ..translate(at.dx, at.dy);
        if (rtl) canvas.scale(-1, 1);
        canvas.translate(-stroke * .76, -stroke * .76);
        NIcons.van.paint(canvas, stroke * 1.52, tone: IconTone.fill, color: colors.onInk);
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      colors != old.colors ||
      look != old.look ||
      share != old.share ||
      radius != old.radius ||
      rtl != old.rtl ||
      roll != old.roll;
}

/// How a promise stands.
enum PromiseLook { ok, risk, late }

/// The bowl as a gauge: how much of the promised time is left. Sixty minutes fill it. Late, or without a unit, it is empty and says "!".
class PromiseGauge extends StatelessWidget {
  const new({
    required this.minutes,
    required this.risk,
    required this.figure,
    this.unit,
    this.share,
    this.sign,
    this.label,
    super.key,
  });

  /// Minutes in hand; below zero it is late.
  final int minutes;
  final PromiseLook risk;

  /// [minutes] in the digits of the page.
  final String figure;

  /// "min", small below the figure.
  final String? unit;

  /// How full the bowl is, when it does not count [minutes] of an hour: the time that is left to answer an offer.
  final double? share;

  /// Stands in the bowl instead of the figure, where nothing is counted any more.
  final NIconData? sign;

  /// The gauge in words, for screen readers. Without one it is silent, because the row says the same.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final late = risk == PromiseLook.late;
    final picture = SizedBox(
      width: 50,
      height: 42,
      child: CustomPaint(
        painter: _GaugePainter(
          colors: context.colors,
          risk: risk,
          share: late ? 0 : (share ?? minutes / 60).clamp(.03, 1),
          rtl: context.isArabic,
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            children: [
              if (sign case final sign? when !late)
                Padding(padding: const EdgeInsets.only(top: 1), child: NIcon(sign, size: 20))
              else
                Text(
                  late ? '!' : figure,
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: context.type.strong
                      .copyWith(
                        fontSize: figure.length > 2 && !late ? 13 : 15,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: late ? context.colors.bad : null,
                      )
                      .tabular,
                ),
              if (unit != null && sign == null && !late)
                Text(
                  unit!,
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: context.type.tiny.copyWith(
                    fontSize: 9.5,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    color: context.colors.inkSoft,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return Semantics(label: label, excludeSemantics: true, child: picture);
  }
}

class _GaugePainter extends CustomPainter {
  const new({required this.colors, required this.risk, required this.share, required this.rtl});

  final NidaColors colors;
  final PromiseLook risk;
  final double share;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Rect.fromCircle(center: const Offset(25, 14), radius: 21);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      ring,
      0,
      math.pi,
      false,
      pen..color = risk == PromiseLook.late ? colors.bad.withValues(alpha: .32) : colors.line,
    );
    if (share <= 0) return;
    canvas.drawArc(
      ring,
      rtl ? 0 : math.pi,
      math.pi * (rtl ? share : -share),
      false,
      pen..color = risk == PromiseLook.risk ? colors.warnMark : colors.seaDeep,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      colors != old.colors || risk != old.risk || share != old.share || rtl != old.rtl;
}
