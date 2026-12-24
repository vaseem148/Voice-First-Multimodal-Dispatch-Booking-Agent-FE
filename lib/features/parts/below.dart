import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// A sheet that hangs over a map and can be pushed up: it takes touches only below its [edge], above it they reach the map.
class Below extends SingleChildRenderObjectWidget {
  const new({required this.edge, required super.child, super.key});

  final double Function() edge;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderBelow(edge);

  @override
  void updateRenderObject(BuildContext context, RenderBelow renderObject) => renderObject.edge = edge;
}

class RenderBelow extends RenderProxyBox {
  new(this.edge);

  double Function() edge;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      position.dy >= edge() && super.hitTest(result, position: position);
}
