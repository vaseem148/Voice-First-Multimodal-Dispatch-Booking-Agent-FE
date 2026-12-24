import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// Around the parts of a page that lie next to each other or on a map: the keyboard and a screen reader go through one part after the other, by their
/// [InOrder], and not line by line across all of them.
class PartsInOrder extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    policy: OrderedTraversalPolicy(),
    child: Semantics(container: true, explicitChildNodes: true, child: child),
  );
}

/// One of the [PartsInOrder]: the lowest number comes first.
class InOrder extends StatelessWidget {
  const new(this.at, {required this.child, super.key});

  final double at;
  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalOrder(
    order: NumericFocusOrder(at),
    child: FocusTraversalGroup(
      child: Semantics(container: true, explicitChildNodes: true, sortKey: OrdinalSortKey(at), child: child),
    ),
  );
}
