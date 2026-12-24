import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/pressable.dart';
import 'package:nida_app/design/widgets/rolling_dot.dart';

/// [sun] moves things forward and exists at most once on a screen, [ink] is the main action everywhere else, [mist] the second one,
/// [line] the third or something destructive, [bare] is text only. [white] and [whiteLine] stand on crimson.
enum ButtonLook { sun, ink, mist, line, bare, white, whiteLine }

enum ButtonSize {
  small(Sizes.buttonSmall, 14, 13.5, 18),
  medium(Sizes.button, 22, 15.5, 20),
  large(Sizes.buttonLarge, 26, 18, 24);

  new(this.height, this.padding, this.fontSize, this.icon);

  final double height;
  final double padding;
  final double fontSize;
  final double icon;
}

/// A button. The label says what happens ("Yes, book it"), never "OK". While [busy] it keeps its width, shows the rolling dot and cannot
/// be pressed again.
class NButton extends StatelessWidget {
  const new(
    this.label, {
    required this.onPressed,
    this.look = ButtonLook.ink,
    this.size = ButtonSize.medium,
    this.icon,
    this.trailing,
    this.busy = false,
    this.danger = false,
    this.expand = false,
    this.tooltip,
    this.autofocus = false,
    super.key,
  });

  const new sun(
    this.label, {
    required this.onPressed,
    this.size = ButtonSize.medium,
    this.icon,
    this.trailing,
    this.busy = false,
    this.expand = false,
    this.tooltip,
    this.autofocus = false,
    super.key,
  }) : look = ButtonLook.sun,
       danger = false;

  const new mist(
    this.label, {
    required this.onPressed,
    this.size = ButtonSize.medium,
    this.icon,
    this.trailing,
    this.busy = false,
    this.danger = false,
    this.expand = false,
    this.tooltip,
    this.autofocus = false,
    super.key,
  }) : look = ButtonLook.mist;

  const new line(
    this.label, {
    required this.onPressed,
    this.size = ButtonSize.medium,
    this.icon,
    this.trailing,
    this.busy = false,
    this.danger = false,
    this.expand = false,
    this.tooltip,
    this.autofocus = false,
    super.key,
  }) : look = ButtonLook.line;

  const new bare(
    this.label, {
    required this.onPressed,
    this.size = ButtonSize.medium,
    this.icon,
    this.trailing,
    this.busy = false,
    this.danger = false,
    this.expand = false,
    this.tooltip,
    this.autofocus = false,
    super.key,
  }) : look = ButtonLook.bare;

  final String label;
  final VoidCallback? onPressed;
  final ButtonLook look;
  final ButtonSize size;
  final NIconData? icon;

  /// After the label, for example an arrow that leads somewhere.
  final NIconData? trailing;
  final bool busy;

  /// Cancels, removes or ends something. With [ButtonLook.ink] the button turns crimson: only for the last answer in a dialog.
  final bool danger;

  /// As wide as there is room.
  final bool expand;
  final String? tooltip;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: busy ? null : onPressed,
      tooltip: tooltip,
      autofocus: autofocus,
      ring: look == ButtonLook.white || look == ButtonLook.whiteLine ? context.colors.onBad : null,
      builder: (context, state) {
        final colors = context.colors;
        final off = !state.enabled && !busy;
        final (fill, ink) = switch (look) {
          ButtonLook.sun => (state.hovered || state.pressed ? colors.sunPress : colors.sun, colors.onSun),
          ButtonLook.ink when danger => (colors.badField, colors.onBad),
          ButtonLook.ink => (colors.ink, colors.onInk),
          ButtonLook.mist => (colors.seaMist, danger ? colors.bad : colors.ink),
          ButtonLook.line => (null, danger ? colors.bad : colors.ink),
          ButtonLook.bare => (null, danger ? colors.bad : (state.hovered ? colors.ink : colors.inkSoft)),
          ButtonLook.white => (colors.onBad, colors.onRoad),
          ButtonLook.whiteLine => (null, colors.onBad),
        };
        // Hover lifts the colour a little towards the page, a press gives in.
        final shade = switch (look) {
          ButtonLook.sun => null,
          ButtonLook.ink => state.hovered ? colors.sheet.withValues(alpha: .12) : null,
          _ =>
            state.pressed
                ? ink.withValues(alpha: .1)
                : state.hovered
                ? ink.withValues(alpha: .055)
                : null,
        };
        final style = context.type.strong.copyWith(
          fontSize: size.fontSize,
          color: ink,
          height: context.isArabic ? 1.5 : 1.2,
          fontWeight: look == ButtonLook.bare ? FontWeight.w600 : FontWeight.w700,
        );
        final tone = switch (look) {
          ButtonLook.sun || ButtonLook.ink || ButtonLook.white => IconTone.fill,
          _ => IconTone.bold,
        };
        final iconColor = look == ButtonLook.white ? colors.badField : ink;
        Widget label = Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon case final icon?) ...[
              NIcon(icon, size: size.icon, tone: tone, color: iconColor),
              const SizedBox(width: Space.x2),
            ],
            Flexible(
              child: Text(this.label, style: style, maxLines: 2, textAlign: TextAlign.center),
            ),
            if (trailing case final trailing?) ...[
              const SizedBox(width: Space.x2),
              NIcon(trailing, size: size.icon, tone: IconTone.bold, color: ink),
            ],
          ],
        );
        if (busy) {
          label = Stack(
            alignment: Alignment.center,
            children: [
              Opacity(opacity: 0, alwaysIncludeSemantics: true, child: label),
              Positioned.fill(
                child: Center(
                  child: RollingDot(size: size.icon + 4, bowl: ink),
                ),
              ),
            ],
          );
        }
        return AnimatedScale(
          scale: state.pressed && !context.isStill ? .975 : 1,
          duration: Motion.quick,
          curve: Motion.quickCurve,
          child: AnimatedOpacity(
            opacity: off ? .45 : 1,
            duration: Motion.quick,
            child: AnimatedContainer(
              duration: Motion.quick,
              constraints: BoxConstraints(minHeight: size.height),
              padding: EdgeInsets.symmetric(
                horizontal: look == ButtonLook.bare ? Space.x3 : size.padding,
                vertical: Space.x1,
              ),
              decoration: ShapeDecoration(
                color: shade == null ? fill : Color.alphaBlend(shade, fill ?? colors.sheet.withValues(alpha: 0)),
                shape: StadiumBorder(
                  side: switch (look) {
                    ButtonLook.line => BorderSide(color: colors.lineStrong, width: 1.5),
                    ButtonLook.whiteLine => BorderSide(color: colors.onBad, width: 1.5),
                    _ => BorderSide.none,
                  },
                ),
              ),
              child: Center(widthFactor: expand ? null : 1, heightFactor: 1, child: label),
            ),
          ),
        );
      },
    );
  }
}

/// [sheet] lies on the map and has a shadow, [flat] stands inside a bar or a sheet, [ink] is the main action, [sunken] a quiet one.
enum RoundLook { sheet, flat, ink, sunken }

/// A round button with an icon only. The label is what a screen reader says and what the tooltip shows.
class NRound extends StatelessWidget {
  const new(
    this.icon, {
    required this.label,
    required this.onPressed,
    this.look = RoundLook.flat,
    this.small = true,
    this.dot = false,
    this.selected,
    super.key,
  });

  final NIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final RoundLook look;
  final bool small;

  /// A point in the colour of the sun: something is going on there.
  final bool dot;
  final bool? selected;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    label: label,
    tooltip: label,
    selected: selected,
    builder: (context, state) {
      final colors = context.colors;
      final side = small ? Sizes.roundSmall : Sizes.round;
      final (fill, ink) = switch (look) {
        RoundLook.sheet => (colors.sheet, colors.ink),
        RoundLook.flat => (colors.sheet.withValues(alpha: 0), colors.ink),
        RoundLook.ink => (colors.ink, colors.onInk),
        RoundLook.sunken => (colors.sunken, colors.ink),
      };
      return AnimatedOpacity(
        opacity: state.enabled ? 1 : .45,
        duration: Motion.quick,
        child: AnimatedContainer(
          duration: Motion.quick,
          width: side,
          height: side,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: state.hovered || state.pressed
                ? Color.alphaBlend(ink.withValues(alpha: state.pressed ? .16 : .08), fill)
                : fill,
            boxShadow: look == RoundLook.sheet ? colors.low : null,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              NIcon(
                icon,
                size: look == RoundLook.ink ? 20 : 24,
                color: ink,
                tone: look == RoundLook.ink ? IconTone.fill : null,
              ),
              if (dot)
                PositionedDirectional(
                  top: -1,
                  end: -2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.sun,
                      border: Border.all(color: look == RoundLook.sheet ? colors.sheet : colors.land, width: 2),
                    ),
                    child: const SizedBox.square(dimension: 12),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
