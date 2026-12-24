import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Two things in a room of a given height: [child] at its lower edge, and [above] at its upper edge, but only when there is room for the whole of it. On a small
/// phone or with large letters it is left out instead of being cut off.
class WholeOrNot extends StatefulWidget {
  const new({required this.height, required this.child, this.above, this.gap = 0, super.key});

  final double height;

  /// At least so much stays free between the two.
  final double gap;
  final Widget? above;
  final Widget child;

  @override
  State<WholeOrNot> createState() => _WholeOrNotState();
}

class _WholeOrNotState extends State<WholeOrNot> {
  bool _fits = true;

  void _changed(bool fits) => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (mounted && fits != _fits) setState(() => _fits = fits);
  });

  @override
  Widget build(BuildContext context) => _Room(
    height: widget.height,
    gap: widget.gap,
    onChanged: _changed,
    // What nobody sees is not found with the keyboard either.
    above: widget.above == null ? null : ExcludeFocus(excluding: !_fits, child: widget.above!),
    child: widget.child,
  );
}

enum _Part { above, child }

class _Room extends SlottedMultiChildRenderObjectWidget<_Part, RenderBox> {
  const new({
    required this.height,
    required this.gap,
    required this.onChanged,
    required this.above,
    required this.child,
  });

  final double height;
  final double gap;
  final ValueChanged<bool> onChanged;
  final Widget? above;
  final Widget child;

  @override
  Iterable<_Part> get slots => _Part.values;

  @override
  Widget? childForSlot(_Part slot) => switch (slot) {
    _Part.above => above,
    _Part.child => child,
  };

  @override
  _RenderRoom createRenderObject(BuildContext context) => _RenderRoom(height, gap, onChanged);

  @override
  void updateRenderObject(BuildContext context, _RenderRoom renderObject) =>
      renderObject.change(height, gap, onChanged);
}

class _RenderRoom extends RenderBox with SlottedContainerRenderObjectMixin<_Part, RenderBox> {
  new(this._height, this._gap, this._onChanged);

  double _height;
  double _gap;
  ValueChanged<bool> _onChanged;
  bool _fits = true;

  void change(double height, double gap, ValueChanged<bool> onChanged) {
    _onChanged = onChanged;
    if (height == _height && gap == _gap) return;
    _height = height;
    _gap = gap;
    markNeedsLayout();
  }

  RenderBox? get _above => childForSlot(_Part.above);
  RenderBox get _child => childForSlot(_Part.child)!;

  /// What can be seen, in the order of reading.
  List<RenderBox> get _shown => [if (_fits) ?_above, _child];

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) => _shown.forEach(visitor);

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final inside = BoxConstraints.tightFor(width: width);
    final child = _child..layout(inside, parentUsesSize: true);
    final above = _above?..layout(inside, parentUsesSize: true);
    size = constraints.constrain(Size(width, math.max(_height, child.size.height)));
    _place(child, size.height - child.size.height);
    if (above == null) return;
    _place(above, 0);
    final fits = above.size.height + _gap + child.size.height <= _height;
    if (fits == _fits) return;
    _fits = fits;
    markNeedsSemanticsUpdate();
    _onChanged(fits);
  }

  static void _place(RenderBox part, double top) => (part.parentData! as BoxParentData).offset = Offset(0, top);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! BoxParentData) child.parentData = BoxParentData();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final part in _shown) {
      context.paintChild(part, offset + (part.parentData! as BoxParentData).offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => _shown.any((part) {
    return result.addWithPaintOffset(
      offset: (part.parentData! as BoxParentData).offset,
      position: position,
      hitTest: (result, at) => part.hitTest(result, position: at),
    );
  });
}
