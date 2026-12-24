import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/cards.dart';
import 'package:nida_app/design/widgets/dialog.dart';

/// One thing that a menu offers.
@immutable
final class NMenuItem {
  const new(this.label, {required this.onPressed, this.icon, this.danger = false, this.line = false});

  final String label;
  final VoidCallback? onPressed;
  final NIconData? icon;
  final bool danger;

  /// A hairline above it: another kind of thing begins.
  final bool line;
}

/// A menu behind a button: a popover in wide windows, a sheet on phones. Arrow keys, Escape and the way back to the button work by themselves.
class NMenu extends StatefulWidget {
  const new({required this.title, required this.items, required this.builder, this.note, super.key});

  /// The head of the sheet on phones.
  final String title;
  final List<NMenuItem> items;

  /// A quiet line below everything.
  final String? note;

  /// The button. What it is given opens or closes the menu.
  final Widget Function(BuildContext context, VoidCallback open) builder;

  @override
  State<NMenu> createState() => _NMenuState();
}

class _NMenuState extends State<NMenu> {
  final _controller = MenuController();

  Future<void> _sheet() async {
    final chosen = await showNSheet<NMenuItem>(
      context,
      title: widget.title,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in widget.items) ...[
            if (item.line)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.x1),
                child: NLine(),
              ),
            NRow(
              title: item.label,
              leading: item.icon == null ? null : NIcon(item.icon!, color: item.danger ? context.colors.bad : null),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: Space.x1),
              onPressed: item.onPressed == null ? null : () => Navigator.of(context).pop(item),
            ),
          ],
          if (widget.note case final note?)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.x1, Space.x3, Space.x1, 0),
              child: Text(note, style: context.type.small.copyWith(color: context.colors.inkSoft)),
            ),
        ],
      ),
    );
    chosen?.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isWide) return widget.builder(context, _sheet);
    final colors = context.colors;
    return MenuAnchor(
      controller: _controller,
      alignmentOffset: const Offset(0, 8),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(colors.sheet),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: WidgetStatePropertyAll(colors.shadow.withValues(alpha: .4)),
        elevation: const WidgetStatePropertyAll(12),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(Space.x2)),
      ),
      menuChildren: [
        for (final item in widget.items) ...[
          if (item.line)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Space.x1),
              child: NLine(indent: 12),
            ),
          MenuItemButton(
            onPressed: item.onPressed,
            leadingIcon: item.icon == null
                ? null
                : NIcon(item.icon!, size: 20, color: item.danger ? colors.bad : colors.ink),
            style: ButtonStyle(
              foregroundColor: WidgetStatePropertyAll(item.danger ? colors.bad : colors.ink),
              textStyle: WidgetStatePropertyAll(context.type.strong.copyWith(fontWeight: FontWeight.w600)),
              overlayColor: WidgetStatePropertyAll(colors.ink.withValues(alpha: .07)),
              shape: const WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
              ),
              padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
              minimumSize: const WidgetStatePropertyAll(Size(210, Sizes.touch)),
            ),
            child: Text(item.label),
          ),
        ],
        if (widget.note case final note?)
          Container(
            width: 238,
            padding: const EdgeInsets.fromLTRB(14, Space.x2, 14, Space.x2),
            child: Text(note, style: context.type.small.copyWith(color: colors.inkSoft)),
          ),
      ],
      builder: (context, controller, _) =>
          widget.builder(context, () => controller.isOpen ? controller.close() : controller.open()),
    );
  }
}
