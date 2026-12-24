import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';

/// What stands in the plate over one point of a picture: the figure, and what it belongs to.
typedef Told = ({String figure, String about});

/// Round steps for an axis, with [lo] and [hi] moved outwards to them.
({double lo, double hi, List<double> ticks}) axisOf(double lo, double hi, {int most = 5}) {
  final span = math.max(hi - lo, 1e-6);
  const steps = [1.0, 2.0, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0, 2000.0, 5000.0, 10000.0];
  final step = steps.firstWhere((step) => span / step <= most - 1, orElse: () => (span / (most - 1)).ceilToDouble());
  final from = (lo / step).floorToDouble() * step;
  var to = (hi / step).ceilToDouble() * step;
  if (to <= from) to = from + step;
  return (lo: from, hi: to, ticks: [for (var tick = from; tick <= to + step / 100; tick += step) tick]);
}

/// Where a row of days lies in a picture. In Arabic time runs from right to left, and the numbers of the axis stand on the other side.
class _Across {
  const new({required this.width, required this.count, required this.rtl, required this.room});

  final double width;
  final int count;
  final bool rtl;

  /// Beside the last day, for the numbers of the axis.
  final double room;

  static const double _first = 8;

  double at(int i) {
    final x = _first + (count < 2 ? .5 : i / (count - 1)) * (width - _first - room);
    return rtl ? width - x : x;
  }

  int nearest(double x) {
    if (count < 2) return 0;
    final along = ((rtl ? width - x : x) - _first) / (width - _first - room);
    return (along * (count - 1)).round().clamp(0, count - 1);
  }

  double get slot => (width - _first - room) / math.max(count, 1);

  /// The days that have their name below: the first, the last, and what fits between them.
  List<int> named(int most) {
    if (count <= most) return [for (var i = 0; i < count; i++) i];
    return [for (var i = 0; i < most; i++) (i * (count - 1) / (most - 1)).round()];
  }
}

/// Everything that the pictures paint with.
class _Pens {
  new(BuildContext context)
    : colors = context.colors,
      rtl = context.isArabic,
      direction = Directionality.of(context),
      // The pictures have a fixed height, so their words grow only a little.
      scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.25),
      small = context.type.tiny.copyWith(
        fontSize: 12.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: context.colors.inkSoft,
      );

  final NidaColors colors;
  final bool rtl;
  final TextDirection direction;
  final TextScaler scaler;
  final TextStyle small;

  TextPainter text(String text, [TextStyle? style]) => TextPainter(
    text: TextSpan(text: text, style: style ?? small.tabular),
    textDirection: direction,
    textScaler: scaler,
    maxLines: 1,
  )..layout();

  /// [anchor] 0: begins at [x], .5: in its middle, 1: ends there, as people read.
  void write(
    Canvas canvas,
    String words,
    double x,
    double y, {
    double anchor = 0,
    TextStyle? style,
    Color? plate,
    Size? within,
  }) {
    final line = text(words, style);
    final share = rtl ? 1 - anchor : anchor;
    var left = x - line.width * share;
    if (within != null) left = left.clamp(0, math.max(0, within.width - line.width));
    final at = Offset(left, y - line.height / 2);
    if (plate != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((at & line.size).inflate(4).inflateHorizontally(4), const Radius.circular(10)),
        Paint()..color = plate,
      );
    }
    line
      ..paint(canvas, at)
      ..dispose();
  }

  void grid(Canvas canvas, double from, double to, double y) => canvas.drawLine(
    Offset(from, y),
    Offset(to, y),
    Paint()
      ..color = colors.line
      ..strokeWidth = 1,
  );

  void dashed(Canvas canvas, Offset from, Offset to) {
    final way = to - from;
    final pen = Paint()
      ..color = colors.ink
      ..strokeWidth = 1.5;
    for (var at = 0.0; at < way.distance; at += 10) {
      final end = math.min(at + 6, way.distance);
      canvas.drawLine(from + way / way.distance * at, from + way / way.distance * end, pen);
    }
  }

  /// A column with rounded shoulders that stands on the line.
  void column(Canvas canvas, double middle, double width, double top, double base, {bool lit = true}) {
    final round = Radius.circular(math.min(4, width / 2));
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(middle - width / 2, top, middle + width / 2, base, topLeft: round, topRight: round),
      Paint()..color = lit ? colors.seaDeep : colors.seaDeep.withValues(alpha: .45),
    );
  }
}

extension on Rect {
  Rect inflateHorizontally(double by) => Rect.fromLTRB(left - by, top, right + by, bottom);
}

/// A picture that tells about the point below the pointer or the finger, in a plate next to it. The arrow keys go from one point to the next.
class _Pointed extends StatefulWidget {
  const new({
    required this.height,
    required this.label,
    required this.count,
    required this.nearest,
    required this.at,
    required this.told,
    required this.painter,
  });

  final double height;
  final String label;
  final int count;
  final int Function(double x, double width) nearest;

  /// Where the plate points to.
  final Offset Function(int i, Size size) at;
  final Told? Function(int i) told;
  final CustomPainter Function(int? pointed) painter;

  @override
  State<_Pointed> createState() => _PointedState();
}

class _PointedState extends State<_Pointed> {
  int? _at;
  bool _focused = false;

  @override
  void didUpdateWidget(_Pointed old) {
    super.didUpdateWidget(old);
    if (_at case final at? when at >= widget.count) _at = null;
  }

  void _point(int? at) {
    if (at != _at) setState(() => _at = at);
  }

  void _step(TraversalDirection direction) {
    final by = (direction == TraversalDirection.right) == !context.isArabic ? 1 : -1;
    _point(((_at ?? (by > 0 ? -1 : widget.count)) + by).clamp(0, widget.count - 1));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = Size(constraints.maxWidth, widget.height);
      final at = _at;
      final told = at == null ? null : widget.told(at);
      return Semantics(
        label: widget.label,
        value: told == null ? null : '${told.figure}, ${told.about}',
        image: true,
        child: FocusableActionDetector(
          onShowFocusHighlight: (focused) => setState(() {
            _focused = focused;
            if (!focused) _at = null;
          }),
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(TraversalDirection.left),
            SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(TraversalDirection.right),
          },
          actions: {
            DirectionalFocusIntent: CallbackAction<DirectionalFocusIntent>(
              onInvoke: (intent) => _step(intent.direction),
            ),
          },
          child: MouseRegion(
            onHover: (event) => _point(widget.nearest(event.localPosition.dx, size.width)),
            onExit: (_) => _point(null),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: (details) {
                final next = widget.nearest(details.localPosition.dx, size.width);
                if (details.kind != PointerDeviceKind.mouse) _point(next == _at ? null : next);
              },
              child: SizedBox.fromSize(
                size: size,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: widget.painter(at),
                        foregroundPainter: _focused ? FocusRing(color: context.colors.seaDeep, radius: 8) : null,
                      ),
                    ),
                    if (told != null)
                      Positioned.fill(
                        child: CustomSingleChildLayout(
                          delegate: _Beside(widget.at(at!, size)),
                          child: IgnorePointer(child: _Plate(told)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Above the point where there is room, otherwise below it; never outside of the picture to the sides.
class _Beside extends SingleChildLayoutDelegate {
  const new(this.point);

  final Offset point;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: math.max(constraints.maxWidth, 200));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final above = point.dy - child.height - 14;
    return Offset(
      (point.dx - child.width / 2).clamp(0, math.max(0, size.width - child.width)),
      above > -46 ? above : point.dy + 14,
    );
  }

  @override
  bool shouldRelayout(_Beside old) => point != old.point;
}

class _Plate extends StatelessWidget {
  const new(this.told);

  final Told told;

  @override
  Widget build(BuildContext context) {
    final style = context.type.small.copyWith(color: context.colors.onInk, fontSize: 13.5, height: 1.4);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.ink,
          borderRadius: BorderRadius.circular(14),
          boxShadow: context.colors.high,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(told.figure, style: style.copyWith(fontWeight: FontWeight.w800).tabular),
              Text(told.about, style: style),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line per day with its last value, and the time before as a dashed line. Days without a case leave a gap.
class LinePlot extends StatelessWidget {
  const new({
    required this.label,
    required this.days,
    required this.values,
    required this.told,
    required this.write,
    this.before,
    this.beforeText,
    this.fromZero = false,
    this.most = double.infinity,
    this.height = 190,
    super.key,
  });

  final String label;
  final List<DateTime> days;
  final List<double?> values;
  final Told Function(int i, double value) told;

  /// A value on the axis.
  final String Function(double value) write;
  final double? before;
  final String? beforeText;
  final bool fromZero;

  /// The axis never goes over it: 100 for shares.
  final double most;
  final double height;

  static const double _top = 14;

  @override
  Widget build(BuildContext context) {
    final known = [...values.nonNulls, ?before];
    final pens = _Pens(context);
    final low = fromZero || known.isEmpty ? 0.0 : known.reduce(math.min);
    final high = known.isEmpty ? 1.0 : known.reduce(math.max);
    final spread = axisOf(math.max(0, low == high ? low - 1 : low), math.min(most, high == 0 ? 1 : high));
    final axis = (lo: spread.lo, hi: math.min(spread.hi, most), ticks: spread.ticks.where((it) => it <= most).toList());
    final room = axis.ticks.map((tick) => pens.text(write(tick)).width).reduce(math.max) + 14;
    final base = height - 26;
    double y(double value) => base - (value - axis.lo) / (axis.hi - axis.lo) * (base - _top);
    _Across across(double width) => _Across(width: width, count: values.length, rtl: pens.rtl, room: room);
    return _Pointed(
      height: height,
      label: label,
      count: values.length,
      nearest: (x, width) => across(width).nearest(x),
      at: (i, size) => Offset(across(size.width).at(i), values[i] == null ? base : y(values[i]!)),
      told: (i) => values[i] == null ? null : told(i, values[i]!),
      painter: (pointed) => _LinePainter(
        pens: pens,
        across: across,
        values: values,
        names: days.map(context.format.dayAxis).toList(),
        ticks: [for (final tick in axis.ticks) (y(tick), write(tick))],
        y: y,
        base: base,
        before: before,
        beforeText: beforeText,
        pointed: pointed,
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const new({
    required this.pens,
    required this.across,
    required this.values,
    required this.names,
    required this.ticks,
    required this.y,
    required this.base,
    required this.before,
    required this.beforeText,
    required this.pointed,
  });

  final _Pens pens;
  final _Across Function(double width) across;
  final List<double?> values;
  final List<String> names;
  final List<(double, String)> ticks;
  final double Function(double value) y;
  final double base;
  final double? before;
  final String? beforeText;
  final int? pointed;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = pens.colors;
    final x = across(size.width);
    final edge = pens.rtl ? 0.0 : size.width;
    for (final (at, text) in ticks) {
      pens
        ..grid(canvas, size.width - edge, x.at(values.length - 1), at)
        ..write(canvas, text, edge, at, anchor: 1);
    }
    for (final piece in _pieces()) {
      final line = Path()..moveTo(x.at(piece.first.$1), y(piece.first.$2));
      for (final (i, value) in piece.skip(1)) {
        line.lineTo(x.at(i), y(value));
      }
      final wash = Path.from(line)
        ..lineTo(x.at(piece.last.$1), base)
        ..lineTo(x.at(piece.first.$1), base)
        ..close();
      canvas
        ..drawPath(wash, Paint()..color = colors.seaDeep.withValues(alpha: .1))
        ..drawPath(
          line,
          Paint()
            ..color = colors.seaDeep
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
        );
      if (piece.length == 1) _dot(canvas, Offset(x.at(piece.first.$1), y(piece.first.$2)), 3);
    }
    if (before case final before?) {
      final at = y(before);
      pens.dashed(canvas, Offset(x.at(0), at), Offset(x.at(values.length - 1), at));
      if (beforeText case final text?) {
        // Where the line itself is not: above it when the days lie below, and the other way round.
        final last = values.nonNulls.lastOrNull;
        final above = last != null && last < before;
        pens.write(
          canvas,
          text,
          x.at(values.length - 1),
          at + (above ? -13 : 13),
          anchor: 1,
          plate: colors.land.withValues(alpha: .8),
        );
      }
    }
    if (pointed case final i? when values[i] != null) {
      final at = Offset(x.at(i), y(values[i]!));
      canvas.drawLine(
        Offset(at.dx, LinePlot._top),
        Offset(at.dx, base),
        Paint()
          ..color = colors.ink.withValues(alpha: .35)
          ..strokeWidth = 1,
      );
      _dot(canvas, at, 5);
    }
    final last = values.lastIndexWhere((value) => value != null);
    if (last >= 0) _dot(canvas, Offset(x.at(last), y(values[last]!)), 4.5);
    _writeDays(canvas, size, pens, x, names, size.height - 9);
  }

  void _dot(Canvas canvas, Offset at, double radius) => canvas
    ..drawCircle(at, radius + 2, Paint()..color = pens.colors.land)
    ..drawCircle(at, radius, Paint()..color = pens.colors.seaDeep);

  Iterable<List<(int, double)>> _pieces() sync* {
    var piece = <(int, double)>[];
    for (final (i, value) in values.indexed) {
      if (value != null) {
        piece.add((i, value));
      } else if (piece.isNotEmpty) {
        yield piece;
        piece = [];
      }
    }
    if (piece.isNotEmpty) yield piece;
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}

void _writeDays(Canvas canvas, Size size, _Pens pens, _Across x, List<String> names, double y) {
  if (names.isEmpty) return;
  final widest = names.map((name) => pens.text(name).width).reduce(math.max) + 18;
  final shown = x.named(math.max(2, math.min(5, (size.width - x.room) ~/ widest)));
  for (final (nth, i) in shown.indexed) {
    final anchor = shown.length < 2
        ? .5
        : nth == 0
        ? 0.0
        : nth == shown.length - 1
        ? 1.0
        : .5;
    pens.write(canvas, names[i], x.at(i), y, anchor: anchor);
  }
}

/// Thin columns per day, for a count.
class ColumnPlot extends StatelessWidget {
  const new({
    required this.label,
    required this.days,
    required this.values,
    required this.told,
    this.height = 96,
    super.key,
  });

  final String label;
  final List<DateTime> days;
  final List<double> values;
  final Told Function(int i, double value) told;
  final double height;

  @override
  Widget build(BuildContext context) {
    final pens = _Pens(context);
    final high = values.isEmpty ? 1.0 : math.max<double>(1, values.reduce(math.max));
    // One line is enough: the largest round number that a day has reached.
    final mark = axisOf(0, high, most: 4).ticks.lastWhere((tick) => tick > 0 && tick <= high, orElse: () => high);
    final text = context.format.number(mark);
    final room = pens.text(text).width + 14;
    final base = height - 26;
    double y(double value) => base - value / high * (base - 10);
    _Across across(double width) => _Across(width: width, count: values.length, rtl: pens.rtl, room: room);
    return _Pointed(
      height: height,
      label: label,
      count: values.length,
      nearest: (x, width) => across(width).nearest(x),
      at: (i, size) => Offset(across(size.width).at(i), y(values[i])),
      told: (i) => told(i, values[i]),
      painter: (pointed) => _ColumnPainter(
        pens: pens,
        across: across,
        values: values,
        names: days.map(context.format.dayAxis).toList(),
        mark: (y(mark), text),
        y: y,
        base: base,
        pointed: pointed,
      ),
    );
  }
}

class _ColumnPainter extends CustomPainter {
  const new({
    required this.pens,
    required this.across,
    required this.values,
    required this.names,
    required this.mark,
    required this.y,
    required this.base,
    required this.pointed,
  });

  final _Pens pens;
  final _Across Function(double width) across;
  final List<double> values;
  final List<String> names;
  final (double, String) mark;
  final double Function(double value) y;
  final double base;
  final int? pointed;

  @override
  void paint(Canvas canvas, Size size) {
    final x = across(size.width);
    final edge = pens.rtl ? 0.0 : size.width;
    final last = x.at(values.length - 1) + (pens.rtl ? -6 : 6);
    pens
      ..grid(canvas, size.width - edge, last, mark.$1)
      ..grid(canvas, size.width - edge, last, base)
      ..write(canvas, mark.$2, edge, mark.$1, anchor: 1);
    final width = math.min(9, math.max(1.5, x.slot - 2)).toDouble();
    for (final (i, value) in values.indexed) {
      if (value > 0) pens.column(canvas, x.at(i), width, y(value), base, lit: pointed == null || pointed == i);
    }
    _writeDays(canvas, size, pens, x, names, size.height - 9);
  }

  @override
  bool shouldRepaint(_ColumnPainter old) => true;
}

/// How far something was off: a column for every bin, with a dashed line through the one in which it was right.
class Histogram extends StatelessWidget {
  const new({
    required this.label,
    required this.bins,
    required this.right,
    required this.rightText,
    required this.first,
    required this.last,
    required this.told,
    this.height = 216,
    super.key,
  });

  final String label;
  final List<int> bins;

  /// The bin in which the dashed line stands.
  final int right;
  final String rightText;

  /// Below the first and the last bin.
  final String first;
  final String last;
  final Told Function(int i) told;
  final double height;

  double _middle(int i, double width, {required bool rtl}) {
    final x = 4 + (width - 8) / bins.length * (i + .5);
    return rtl ? width - x : x;
  }

  @override
  Widget build(BuildContext context) {
    final pens = _Pens(context);
    final high = bins.isEmpty ? 1 : math.max(1, bins.reduce(math.max));
    final base = height - 26;
    double y(int value) => base - math.max(value == 0 ? 0 : 3, value / high * (base - 34));
    return _Pointed(
      height: height,
      label: label,
      count: bins.length,
      nearest: (x, width) =>
          (((pens.rtl ? width - x : x) - 4) / (width - 8) * bins.length).floor().clamp(0, bins.length - 1),
      at: (i, size) => Offset(_middle(i, size.width, rtl: pens.rtl), y(bins[i])),
      told: told,
      painter: (pointed) => _HistogramPainter(this, pens: pens, y: y, base: base, pointed: pointed),
    );
  }
}

class _HistogramPainter extends CustomPainter {
  const new(this.plot, {required this.pens, required this.y, required this.base, required this.pointed});

  final Histogram plot;
  final _Pens pens;
  final double Function(int value) y;
  final double base;
  final int? pointed;

  @override
  void paint(Canvas canvas, Size size) {
    double middle(int i) => plot._middle(i, size.width, rtl: pens.rtl);
    pens.grid(canvas, 0, size.width, base);
    final width = math.min(44, (size.width - 8) / plot.bins.length - 4).toDouble();
    for (final (i, value) in plot.bins.indexed) {
      if (value > 0) pens.column(canvas, middle(i), width, y(value), base, lit: pointed == null || pointed == i);
    }
    final x = middle(plot.right);
    pens
      ..dashed(canvas, Offset(x, 20), Offset(x, base))
      ..write(
        canvas,
        plot.rightText,
        x,
        9,
        anchor: .5,
        style: pens.small.copyWith(color: pens.colors.ink, fontWeight: FontWeight.w700, fontSize: 14),
        within: size,
      )
      ..write(canvas, plot.first, pens.rtl ? size.width : 0, size.height - 9)
      ..write(canvas, plot.last, pens.rtl ? 0 : size.width, size.height - 9, anchor: 1);
  }

  @override
  bool shouldRepaint(_HistogramPainter old) => true;
}

/// A share that fills the bowl of the letter, with the number in it.
class ShareBowl extends StatelessWidget {
  const new({required this.share, required this.figure, this.soft = false, super.key});

  /// Null: there was nothing to count.
  final double? share;
  final String figure;

  /// So few cases that the number says little.
  final bool soft;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 264,
    height: 156,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: share ?? 0),
      duration: context.isStill ? Duration.zero : Motion.glide,
      curve: Motion.glideCurve,
      builder: (context, share, child) => CustomPaint(
        painter: _BowlPainter(share, colors: context.colors, rtl: context.isArabic),
        child: child,
      ),
      child: Align(
        alignment: const Alignment(0, -.55),
        child: Text(
          figure,
          textScaler: TextScaler.noScaling,
          style: context.type.hero
              .copyWith(fontSize: 60, height: 1, color: soft ? context.colors.inkSoft : null)
              .tabular,
        ),
      ),
    ),
  );
}

class _BowlPainter extends CustomPainter {
  const new(this.share, {required this.colors, required this.rtl});

  final double share;
  final NidaColors colors;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Rect.fromCircle(center: Offset(size.width / 2, 16), radius: 112);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(ring, 0, math.pi, false, pen..color = colors.line);
    if (share <= 0) return;
    canvas.drawArc(ring, rtl ? 0 : math.pi, math.pi * share * (rtl ? 1 : -1), false, pen..color = colors.seaDeep);
  }

  @override
  bool shouldRepaint(_BowlPainter old) => share != old.share || colors != old.colors || rtl != old.rtl;
}
