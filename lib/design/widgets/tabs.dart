import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/pressable.dart';

@immutable
final class NTab<T> {
  const new(this.value, this.label, {this.icon, this.count});

  final T value;
  final String label;
  final NIconData? icon;

  /// How many things are behind it, already written in the digits of the page.
  final String? count;
}

/// A row of pills of which one is chosen; at most four. The arrow keys move, in Arabic the other way round.
class NTabs<T> extends StatelessWidget {
  const new({
    required this.tabs,
    required this.value,
    required this.onChanged,
    this.flat = false,
    this.dense = false,
    super.key,
  });

  final List<NTab<T>> tabs;
  final T value;
  final ValueChanged<T> onChanged;

  /// Inside a sheet: a sunken row instead of one with a shadow.
  final bool flat;

  /// Lower and closer together, at the head of a column.
  final bool dense;

  void _move(int by) {
    final at = tabs.indexWhere((tab) => tab.value == value);
    onChanged(tabs[(at + by) % tabs.length].value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final forward = context.isArabic ? -1 : 1;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _move(forward),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _move(-forward),
        const SingleActivator(LogicalKeyboardKey.home): () => onChanged(tabs.first.value),
        const SingleActivator(LogicalKeyboardKey.end): () => onChanged(tabs.last.value),
      },
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: flat ? colors.sunken : colors.sheet,
          shape: const StadiumBorder(),
          shadows: flat ? null : colors.low,
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Space.x1),
          // Inside of the scrolling part: a row of tabs may have nothing but tabs as its children.
          child: Semantics(
            role: SemanticsRole.tabBar,
            container: true,
            explicitChildNodes: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final tab in tabs)
                  _Tab(tab, chosen: tab.value == value, dense: dense, onPressed: () => onChanged(tab.value)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab<T> extends StatefulWidget {
  const new(this.tab, {required this.chosen, required this.dense, required this.onPressed});

  final NTab<T> tab;
  final bool chosen;
  final bool dense;
  final VoidCallback onPressed;

  @override
  State<_Tab<T>> createState() => _TabState<T>();
}

class _TabState<T> extends State<_Tab<T>> {
  final _focus = FocusNode();

  /// Only the chosen tab is a stop of the Tab key; when the arrow keys choose another one, the focus goes with it.
  @override
  void didUpdateWidget(_Tab<T> old) {
    super.didUpdateWidget(old);
    if (widget.chosen && !old.chosen && Focus.of(context).hasFocus) _focus.requestFocus();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    _focus.skipTraversal = !widget.chosen;
    return Pressable(
      role: SemanticsRole.tab,
      selected: widget.chosen,
      onPressed: widget.onPressed,
      focusNode: _focus,
      builder: (context, state) {
        final ink = widget.chosen ? colors.onInk : colors.ink;
        return AnimatedContainer(
          duration: context.isStill ? Duration.zero : Motion.move,
          curve: Motion.moveCurve,
          height: widget.dense ? 32 : 38,
          padding: EdgeInsets.symmetric(horizontal: widget.dense ? 12 : 17),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: widget.chosen ? colors.ink : colors.ink.withValues(alpha: state.hovered ? .06 : 0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.tab.icon case final icon?) ...[NIcon(icon, size: 18, color: ink), const SizedBox(width: 7)],
              Text(
                widget.tab.label,
                style: context.type.strong.copyWith(
                  fontSize: widget.dense ? 13.5 : 14.5,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              if (widget.tab.count case final count?) ...[
                const SizedBox(width: 6),
                Text(
                  count,
                  style: context.type.small.copyWith(
                    fontWeight: FontWeight.w600,
                    color: widget.chosen ? colors.onInk.withValues(alpha: .78) : colors.inkSoft,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
