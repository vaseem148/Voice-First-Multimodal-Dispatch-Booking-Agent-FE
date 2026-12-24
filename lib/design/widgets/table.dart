import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/type.dart';
import 'package:nida_app/design/widgets/pressable.dart';

/// A column of an [NTable].
@immutable
final class NColumn<T> {
  const new(
    this.label, {
    required this.cell,
    this.flex = 1,
    this.width,
    this.figures = false,
    this.ascending,
    this.onSort,
  });

  final String label;
  final Widget Function(BuildContext context, T row) cell;

  /// Its share of the width that the columns with a fixed [width] leave over.
  final int flex;
  final double? width;

  /// Numbers stand at the end and below each other.
  final bool figures;

  /// Null when the table is not sorted by this column.
  final bool? ascending;
  final VoidCallback? onSort;
}

/// A table for wide windows: hairlines, no zebra; the row is the link and the head sorts. On phones the same rows become a list of `NRow`.
class NTable<T> extends StatelessWidget {
  const new({required this.columns, required this.rows, required this.label, this.onOpen, this.isOpen, super.key});

  final List<NColumn<T>> columns;
  final List<T> rows;

  /// What the table shows, for screen readers.
  final String label;
  final ValueChanged<T>? onOpen;

  /// The row whose panel is open.
  final bool Function(T row)? isOpen;

  Widget _line(BuildContext context, Widget Function(NColumn<T> column) cell) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.x3),
    child: Row(
      children: [
        for (final (i, column) in columns.indexed) ...[
          if (i > 0) const SizedBox(width: Space.x4),
          if (column.width case final width?)
            SizedBox(width: width, child: _align(column, cell(column)))
          else
            Expanded(flex: column.flex, child: _align(column, cell(column))),
        ],
      ],
    ),
  );

  Widget _align(NColumn<T> column, Widget child) => Align(
    alignment: column.figures ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    return Semantics(
      label: label,
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(constraints: const BoxConstraints(minHeight: 40), child: _line(context, _Head.new)),
          for (final row in rows) ...[
            Container(
              height: 1,
              color: colors.line,
              margin: const EdgeInsets.symmetric(horizontal: Space.x3),
            ),
            _Row(
              onPressed: onOpen == null ? null : () => onOpen!(row),
              open: isOpen?.call(row) ?? false,
              child: _line(
                context,
                (column) => DefaultTextStyle.merge(
                  style: column.figures ? type.body.tabular : type.body,
                  child: column.cell(context, row),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const new({required this.child, required this.open, this.onPressed});

  final Widget child;
  final bool open;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    Widget box({double shade = 0}) => AnimatedContainer(
      duration: Motion.quick,
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: Space.x2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.colors.ink.withValues(alpha: shade),
        borderRadius: BorderRadius.circular(Radii.field),
      ),
      child: child,
    );
    if (onPressed == null) return MergeSemantics(child: box());
    return Pressable(
      onPressed: onPressed,
      link: true,
      selected: open ? true : null,
      radius: Radii.field,
      touch: 0,
      builder: (context, state) => box(
        shade: state.pressed
            ? .09
            : open
            ? .07
            : state.hovered
            ? .04
            : 0,
      ),
    );
  }
}

class _Head<T> extends StatelessWidget {
  const new(this.column);

  final NColumn<T> column;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sorted = column.ascending != null;
    final label = Text(
      column.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.type.tiny.copyWith(color: sorted ? colors.ink : colors.inkSoft),
    );
    if (column.onSort == null) return label;
    final arrow = switch (column.ascending) {
      null => NIcons.sort,
      true => NIcons.up,
      false => NIcons.down,
    };
    return Pressable(
      onPressed: column.onSort,
      selected: sorted ? true : null,
      radius: 8,
      touch: 0,
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: label),
            const SizedBox(width: 3),
            NIcon(arrow, size: 14, color: sorted || state.hovered ? colors.ink : colors.lineStrong),
          ],
        ),
      ),
    );
  }
}
