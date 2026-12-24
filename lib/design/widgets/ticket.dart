import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/dashes.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/cards.dart';
import 'package:nida_app/design/widgets/states.dart';

/// A visit, as a ticket: above the tear what and when, below it what it costs. Only for quotes and bookings.
///
/// While the customer still speaks it is a [NTicket.draft]: a dashed outline without a surface. When the same place in the tree becomes a
/// real ticket, the dashes close, the bites open and the surface appears.
class NTicket extends StatelessWidget {
  const new({
    required this.stub,
    this.pay,
    this.padding = const EdgeInsets.symmetric(horizontal: Space.x5, vertical: 18),
    this.top = Radii.card,
    this.bottom = Radii.card,
    this.bite = 11,
    this.expand = false,
    super.key,
  }) : draft = false;

  const new draft({
    required this.stub,
    Widget this.pay = const NTicketBones(),
    this.padding = const EdgeInsets.symmetric(horizontal: Space.x5, vertical: 18),
    super.key,
  }) : draft = true,
       top = Radii.card,
       bottom = Radii.card,
       bite = 11,
       expand = false;

  final Widget stub;

  /// Without it there is no tear.
  final Widget? pay;
  final EdgeInsetsGeometry padding;

  /// The corners. Zero below for a sheet that stands on the bottom edge of a phone.
  final double top;
  final double bottom;
  final double bite;

  /// Fills the height it gets; the tear stays right above [pay].
  final bool expand;
  final bool draft;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: draft ? 0 : 1),
    duration: context.isStill ? Duration.zero : Motion.move,
    curve: Motion.moveCurve,
    builder: (context, solid, _) => _TicketBox(
      solid: solid,
      colors: context.colors,
      top: top,
      bottom: bottom,
      bite: bite,
      expand: expand,
      children: [
        Padding(padding: padding, child: stub),
        if (pay case final pay?) Padding(padding: padding, child: pay),
      ],
    ),
  );
}

/// The outline of a ticket with its two bites at the height of [tear].
Path ticketOutline(Rect box, {required double tear, required double bite, double top = 26, double bottom = 26}) {
  final path = Path()
    ..moveTo(box.left + top, box.top)
    ..lineTo(box.right - top, box.top)
    ..arcToPoint(Offset(box.right, box.top + top), radius: Radius.circular(top));
  if (bite > 0) {
    path
      ..lineTo(box.right, box.top + tear - bite)
      ..arcToPoint(Offset(box.right, box.top + tear + bite), radius: Radius.circular(bite), clockwise: false);
  }
  path
    ..lineTo(box.right, box.bottom - bottom)
    ..arcToPoint(Offset(box.right - bottom, box.bottom), radius: Radius.circular(bottom))
    ..lineTo(box.left + bottom, box.bottom)
    ..arcToPoint(Offset(box.left, box.bottom - bottom), radius: Radius.circular(bottom));
  if (bite > 0) {
    path
      ..lineTo(box.left, box.top + tear + bite)
      ..arcToPoint(Offset(box.left, box.top + tear - bite), radius: Radius.circular(bite), clockwise: false);
  }
  return path
    ..lineTo(box.left, box.top + top)
    ..arcToPoint(Offset(box.left + top, box.top), radius: Radius.circular(top))
    ..close();
}

class _TicketBox extends MultiChildRenderObjectWidget {
  const new({
    required this.solid,
    required this.colors,
    required this.top,
    required this.bottom,
    required this.bite,
    required this.expand,
    required super.children,
  });

  final double solid;
  final NidaColors colors;
  final double top;
  final double bottom;
  final double bite;
  final bool expand;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTicket(this);

  @override
  void updateRenderObject(BuildContext context, _RenderTicket renderObject) => renderObject.wear(this);
}

class _TicketPart extends ContainerBoxParentData<RenderBox>;

class _RenderTicket extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _TicketPart>, RenderBoxContainerDefaultsMixin<RenderBox, _TicketPart> {
  new(this._look);

  _TicketBox _look;

  void wear(_TicketBox look) {
    final old = _look;
    _look = look;
    if (old.expand != look.expand) markNeedsLayout();
    markNeedsPaint();
  }

  double _tear = 0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TicketPart) child.parentData = _TicketPart();
  }

  Size _arrange(BoxConstraints constraints, ChildLayouter layout, {bool place = false}) {
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : getMaxIntrinsicWidth(double.infinity);
    final stub = firstChild!;
    final pay = childCount > 1 ? lastChild : null;
    final loose = BoxConstraints.tightFor(width: width);
    final below = pay == null ? 0.0 : layout(pay, loose).height;
    final full = _look.expand && constraints.hasBoundedHeight;
    final above = full
        ? layout(stub, BoxConstraints.tightFor(width: width, height: math.max(0, constraints.maxHeight - below))).height
        : layout(stub, loose).height;
    if (place) {
      _tear = above;
      (stub.parentData! as _TicketPart).offset = Offset.zero;
      (pay?.parentData as _TicketPart?)?.offset = Offset(0, above);
    }
    return constraints.constrain(Size(width, above + below));
  }

  @override
  void performLayout() => size = _arrange(constraints, ChildLayoutHelper.layoutChild, place: true);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _arrange(constraints, ChildLayoutHelper.dryLayoutChild);

  double _over(double Function(RenderBox child) measure, double Function(double a, double b) join) {
    var result = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      result = join(result, measure(child));
    }
    return result;
  }

  @override
  double computeMinIntrinsicWidth(double height) => _over((c) => c.getMinIntrinsicWidth(double.infinity), math.max);
  @override
  double computeMaxIntrinsicWidth(double height) => _over((c) => c.getMaxIntrinsicWidth(double.infinity), math.max);
  @override
  double computeMinIntrinsicHeight(double width) => _over((c) => c.getMinIntrinsicHeight(width), (a, b) => a + b);
  @override
  double computeMaxIntrinsicHeight(double width) => _over((c) => c.getMaxIntrinsicHeight(width), (a, b) => a + b);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final solid = _look.solid;
    final colors = _look.colors;
    final torn = childCount > 1;
    final outline = ticketOutline(
      offset & size,
      tear: _tear,
      bite: torn ? _look.bite * solid : 0,
      top: _look.top,
      bottom: _look.bottom,
    );
    if (solid > 0) {
      final drop = colors.shadow.withValues(alpha: (colors.isDark ? .38 : .09) * solid);
      canvas
        ..drawPath(
          outline.shift(const Offset(0, 1)),
          Paint()
            ..color = drop
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
        )
        ..drawPath(
          outline.shift(const Offset(0, 8)),
          Paint()
            ..color = drop
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        )
        ..drawPath(outline, Paint()..color = colors.sheet.withValues(alpha: solid));
    }
    if (solid < 1) {
      canvas.drawPath(
        dashed(
          Path()..addRRect(RRect.fromRectAndRadius((offset & size).deflate(.75), Radius.circular(_look.top))),
          closed: solid,
        ),
        Paint()
          ..color = colors.lineStrong.withValues(alpha: 1 - solid)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
    if (torn) {
      final dot = Paint()..color = colors.lineStrong.withValues(alpha: .6);
      final margin = _look.bite * 2;
      final count = ((size.width - 2 * margin) / 8).floor();
      final start = offset.dx + (size.width - count * 8) / 2;
      for (var i = 0; i <= count; i++) {
        canvas.drawCircle(Offset(start + i * 8, offset.dy + _tear), 1, dot);
      }
    }
    defaultPaint(context, offset);
  }
}

/// What the ticket is about: pictogram, service and place, and when.
class NTicketWhat extends StatelessWidget {
  const new({required this.icon, required this.service, this.place, this.day, this.window, super.key});

  final NIconData icon;
  final String service;
  final String? place;

  /// "Thursday 24 Dec", and "6 to 8 pm" next to it.
  final String? day;
  final String? window;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    Widget fact(NIconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NIcon(icon, size: 20),
        const SizedBox(width: 7),
        Flexible(child: Text(text, style: type.strong)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            NPic(icon),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service, style: type.heading),
                  if (place case final place?) Text(place, style: type.body.copyWith(color: context.colors.inkSoft)),
                ],
              ),
            ),
          ],
        ),
        if (day != null || window != null) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: Space.x5,
            runSpacing: Space.x1,
            children: [
              if (day case final day?) fact(NIcons.calendar, day),
              if (window case final window?) fact(NIcons.clock, window),
            ],
          ),
        ],
      ],
    );
  }
}

/// The two answers at the bottom of a ticket. The second one takes the room of its words and the first one all the rest; where that would break the
/// words of one of them (a small phone, large letters), they stand below each other.
class NTicketButtons extends StatelessWidget {
  const new({required this.first, this.second, super.key});

  /// A button with `expand`.
  final Widget first;

  /// One without.
  final Widget? second;

  @override
  Widget build(BuildContext context) => switch (second) {
    null => first,
    final second => _Answers(direction: Directionality.of(context), children: [first, second]),
  };
}

class _Answers extends MultiChildRenderObjectWidget {
  const new({required this.direction, required super.children});

  final TextDirection direction;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAnswers(direction);

  @override
  void updateRenderObject(BuildContext context, _RenderAnswers renderObject) => renderObject.wear(direction);
}

class _RenderAnswers extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _TicketPart>, RenderBoxContainerDefaultsMixin<RenderBox, _TicketPart> {
  new(this._direction);

  static const double _gap = 9;

  TextDirection _direction;

  void wear(TextDirection direction) {
    if (direction == _direction) return;
    _direction = direction;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TicketPart) child.parentData = _TicketPart();
  }

  /// The width of a button with all its words in one line.
  static double _whole(RenderBox button) => button.getMaxIntrinsicWidth(double.infinity).ceilToDouble();

  Size _arrange(BoxConstraints constraints, ChildLayouter layout, {bool place = false}) {
    final (first, second) = (firstChild!, lastChild!);
    final rest = _whole(second);
    final both = _whole(first) + _gap + rest;
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : both;
    final beside = both <= width;
    final one = layout(first, BoxConstraints.tightFor(width: beside ? width - _gap - rest : width));
    final two = layout(second, beside ? BoxConstraints.tightFor(width: rest) : BoxConstraints(maxWidth: width));
    final height = beside ? math.max(one.height, two.height) : one.height + _gap + two.height;
    if (place) {
      final (Offset at, Offset next) = switch (_direction) {
        _ when !beside => (Offset.zero, Offset((width - two.width) / 2, one.height + _gap)),
        TextDirection.ltr => (Offset(0, (height - one.height) / 2), Offset(width - rest, (height - two.height) / 2)),
        TextDirection.rtl => (Offset(rest + _gap, (height - one.height) / 2), Offset(0, (height - two.height) / 2)),
      };
      (first.parentData! as _TicketPart).offset = at;
      (second.parentData! as _TicketPart).offset = next;
    }
    return constraints.constrain(Size(width, height));
  }

  @override
  void performLayout() => size = _arrange(constraints, ChildLayoutHelper.layoutChild, place: true);

  @override
  Size computeDryLayout(BoxConstraints constraints) => _arrange(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(firstChild!.getMinIntrinsicWidth(double.infinity), lastChild!.getMinIntrinsicWidth(double.infinity));
  @override
  double computeMaxIntrinsicWidth(double height) => _whole(firstChild!) + _gap + _whole(lastChild!);
  @override
  double computeMinIntrinsicHeight(double width) => getDryLayout(BoxConstraints(maxWidth: width)).height;
  @override
  double computeMaxIntrinsicHeight(double width) => computeMinIntrinsicHeight(width);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}

/// The empty price of a draft.
class NTicketBones extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      NBone(width: 132, height: 28),
      SizedBox(height: 11),
      NBone(width: 210, height: 13),
      SizedBox(height: 15),
      Row(
        children: [
          Expanded(child: NBone(height: 46, radius: 23)),
          SizedBox(width: 9),
          Expanded(child: NBone(height: 46, radius: 23)),
        ],
      ),
    ],
  );
}
