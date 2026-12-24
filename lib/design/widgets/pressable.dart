import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';

/// What somebody does with a [Pressable] at this moment.
typedef PressState = ({bool hovered, bool pressed, bool enabled});

/// The core of everything that can be pressed: mouse, finger, keyboard and screen reader, the visible focus and a touch area of at
/// least 44 px, whatever the size of the picture. Looks come from [builder].
class Pressable extends StatefulWidget {
  const new({
    required this.onPressed,
    required this.builder,
    this.label,
    this.tooltip,
    this.radius = Radii.pill,
    this.ring,
    this.touch = Sizes.touch,
    this.link = false,
    this.role,
    this.selected,
    this.focusNode,
    this.autofocus = false,
    this.excludeFromSemantics = false,
    super.key,
  });

  /// Null switches it off.
  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, PressState state) builder;

  /// What a screen reader says instead of the words inside.
  final String? label;
  final String? tooltip;

  /// The corners of the focus ring, and its colour where `seaDeep` could not be seen.
  final double radius;
  final Color? ring;

  /// The smallest side of the touch area. Zero for rows, which are large enough by themselves.
  final double touch;

  /// Leads to another page.
  final bool link;

  /// Something that is not a button to a screen reader, for example a tab.
  final SemanticsRole? role;
  final bool? selected;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool excludeFromSemantics;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  bool _ringed = false;
  FocusNode? _own;

  bool get _enabled => widget.onPressed != null;
  FocusNode get _node => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(Pressable old) {
    super.didUpdateWidget(old);
    if (!_enabled) {
      _hovered = false;
      _pressed = false;
    }
  }

  void _press(bool pressed) {
    if (_enabled && _pressed != pressed) setState(() => _pressed = pressed);
  }

  void _activate() {
    if (!_enabled) return;
    Feedback.forTap(context).ignore();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final state = (hovered: _hovered && _enabled, pressed: _pressed && _enabled, enabled: _enabled);
    Widget child = CustomPaint(
      foregroundPainter: _ringed
          ? FocusRing(color: widget.ring ?? context.colors.seaDeep, radius: widget.radius)
          : null,
      child: widget.builder(context, state),
    );
    if (widget.touch > 0) {
      child = ConstrainedBox(
        constraints: BoxConstraints(minWidth: widget.touch, minHeight: widget.touch),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      );
    }
    if (widget.tooltip case final tip?) child = Tooltip(message: tip, excludeFromSemantics: true, child: child);
    child = FocusableActionDetector(
      enabled: _enabled,
      focusNode: _node,
      // Told below: with a label the words inside are left out, and the focus must not be left out with them.
      includeFocusSemantics: false,
      autofocus: widget.autofocus,
      mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activate()),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => _activate()),
      },
      onFocusChange: (focused) => setState(() => _focused = focused),
      onShowFocusHighlight: (ringed) => setState(() => _ringed = ringed),
      onShowHoverHighlight: (hovered) => setState(() => _hovered = hovered),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: _enabled ? _activate : null,
        child: child,
      ),
    );
    if (widget.excludeFromSemantics) return ExcludeSemantics(child: child);
    return Semantics(
      container: true,
      role: widget.role,
      button: !widget.link && widget.role == null,
      link: widget.link,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.label,
      onTap: _enabled ? _activate : null,
      focusable: _enabled,
      focused: _enabled ? _focused : null,
      // On an iPhone the focus of the screen reader is not the one of the keyboard.
      onFocus: _enabled && defaultTargetPlatform != TargetPlatform.iOS ? _node.requestFocus : null,
      excludeSemantics: widget.label != null,
      child: child,
    );
  }
}

/// The visible focus: 2.5 px in `seaDeep`, 2 px away from the thing itself.
class FocusRing extends CustomPainter {
  const new({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2 + 1.25;
    final box = (Offset.zero & size).inflate(gap);
    final corner = Radius.circular((radius + gap).clamp(0, box.shortestSide / 2));
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, corner),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(FocusRing old) => color != old.color || radius != old.radius;

  @override
  bool? hitTest(Offset position) => false;
}
