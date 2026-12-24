import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/dashes.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/pressable.dart';

/// A suggestion to tap, or something Nida has understood. [empty] (dashed) stands for what she still has to know.
class NChip extends StatelessWidget {
  const new(
    this.label, {
    this.icon,
    this.onPressed,
    this.empty = false,
    this.selected,
    this.flat = false,
    this.locale,
    super.key,
  });

  final String label;
  final NIconData? icon;
  final VoidCallback? onPressed;
  final bool empty;

  /// For a choice of several: the chosen one is ink.
  final bool? selected;

  /// Inside a sheet: a quiet colour instead of a shadow.
  final bool flat;

  /// The language of the words, when it is not the one of the page.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget picture(BuildContext context, PressState state) {
      final chosen = selected ?? false;
      final fill = chosen
          ? colors.ink
          : flat
          ? colors.seaMist
          : colors.sheet;
      final ink = chosen
          ? colors.onInk
          : empty
          ? colors.inkSoft
          : colors.ink;
      return CustomPaint(
        foregroundPainter: empty ? DashedBorder(color: colors.lineStrong, radius: Radii.pill) : null,
        child: AnimatedContainer(
          duration: Motion.quick,
          constraints: const BoxConstraints(minHeight: Sizes.chip),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: Space.x1),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: empty
                ? null
                : state.hovered || state.pressed
                ? Color.alphaBlend(ink.withValues(alpha: state.pressed ? .12 : .06), fill)
                : fill,
            shadows: empty || flat || chosen ? null : colors.low,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final icon?) ...[NIcon(icon, size: 20, color: ink), const SizedBox(width: 7)],
              Flexible(
                child: Text(
                  label,
                  locale: locale,
                  style: context.type.strong.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600, color: ink),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (onPressed == null && selected == null) return picture(context, (hovered: false, pressed: false, enabled: true));
    return Pressable(onPressed: onPressed, selected: selected, builder: picture);
  }
}

/// What a badge says about the thing it hangs on.
enum BadgeLook { plain, good, warn, bad }

/// One or two words about a state. Never a colour alone: [BadgeLook.warn] and [BadgeLook.bad] bring their icon.
class NBadge extends StatelessWidget {
  const new(this.label, {this.look = BadgeLook.plain, this.icon, super.key});

  const new good(this.label, {this.icon = NIcons.check, super.key}) : look = BadgeLook.good;
  const new warn(this.label, {this.icon = NIcons.clock, super.key}) : look = BadgeLook.warn;
  const new bad(this.label, {this.icon = NIcons.warning, super.key}) : look = BadgeLook.bad;

  final String label;
  final BadgeLook look;
  final NIconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (fill, ink) = switch (look) {
      BadgeLook.plain => (colors.seaMist, colors.ink),
      BadgeLook.good => (colors.goodMist, colors.good),
      BadgeLook.warn => (colors.warnMist, colors.warn),
      BadgeLook.bad => (colors.badMist, colors.bad),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            NIcon(icon, size: 14, color: ink, tone: IconTone.bold),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.tiny.copyWith(fontWeight: FontWeight.w700, color: ink),
            ),
          ),
        ],
      ),
    );
  }
}
