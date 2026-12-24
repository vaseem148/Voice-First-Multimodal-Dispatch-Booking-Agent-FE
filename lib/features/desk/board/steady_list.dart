import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';

/// A list that is alive and still calm: what stands in a row changes at once, but rows change their places, come and go at most every 5 seconds, and not
/// while a hand is at work above them. Otherwise one would press the wrong one. A mouse that was left lying there holds nothing.
class SteadyList<T extends Listed> extends StatefulWidget {
  const new({
    required this.items,
    required this.builder,
    this.about,
    this.empty,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// Sorted as they should stand.
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) builder;

  /// What the list shows. When somebody chooses something else, the rows change at once.
  final Object? about;
  final Widget? empty;
  final EdgeInsetsGeometry padding;

  static const pace = Duration(seconds: 5);

  /// How long a pointer lies still before it is not looking for a row any more.
  static const hand = Duration(seconds: 3);

  @override
  State<SteadyList<T>> createState() => _SteadyListState<T>();
}

class _SteadyListState<T extends Listed> extends State<SteadyList<T>> {
  late List<T> _rows = widget.items;

  /// Runs while the rows rest after a change.
  Timer? _rest;

  /// Runs while a hand is at work above the rows.
  Timer? _hand;
  bool _isPressed = false;

  bool get _maySort =>
      _rest == null &&
      _hand == null &&
      !_isPressed &&
      !listEquals([for (final row in _rows) row.id], [for (final item in widget.items) item.id]);

  @override
  void didUpdateWidget(SteadyList<T> old) {
    super.didUpdateWidget(old);
    if (widget.about != old.about || _rows.isEmpty) {
      _rows = widget.items;
    } else if (_maySort) {
      _take();
    } else {
      // A row that has gone stays as it was until the list is sorted again.
      final fresh = {for (final item in widget.items) item.id: item};
      _rows = [for (final row in _rows) fresh[row.id] ?? row];
    }
  }

  void _take() {
    _rows = widget.items;
    _rest = Timer(SteadyList.pace, () {
      _rest = null;
      _sort();
    });
  }

  void _sort() {
    if (_maySort) setState(_take);
  }

  void _moves(PointerEvent _) {
    _hand?.cancel();
    _hand = Timer(SteadyList.hand, _leaves);
  }

  void _leaves() {
    _hand?.cancel();
    _hand = null;
    _sort();
  }

  void _lifts(PointerEvent event) {
    _isPressed = false;
    _moves(event);
  }

  @override
  void dispose() {
    _rest?.cancel();
    _hand?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_rows.isEmpty) return widget.empty ?? const SizedBox.shrink();
    return MouseRegion(
      onEnter: _moves,
      onHover: _moves,
      onExit: (_) => _leaves(),
      child: Listener(
        // A finger holds the rows while it is down.
        onPointerDown: (_) => _isPressed = true,
        onPointerUp: _lifts,
        onPointerCancel: _lifts,
        child: ListView.builder(
          padding: widget.padding,
          itemCount: _rows.length,
          itemBuilder: (context, index) {
            final row = _rows[index];
            return KeyedSubtree(
              key: ValueKey(row.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [if (index > 0) const NLine(indent: 18), widget.builder(context, row, index)],
              ),
            );
          },
        ),
      ),
    );
  }
}
