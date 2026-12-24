import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/pressable.dart';

/// A card on the page. Never one inside another: use [NCard.sunken] or a hairline.
class NCard extends StatelessWidget {
  const new({required this.child, this.onPressed, this.padding = const EdgeInsets.all(Space.x5), this.label, super.key})
    : sunken = false;

  /// A quiet area inside a sheet, without a shadow.
  const new sunken({
    required this.child,
    this.onPressed,
    this.padding = const EdgeInsets.all(Space.x3),
    this.label,
    super.key,
  }) : sunken = true;

  final Widget child;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry padding;
  final bool sunken;

  /// For screen readers, when the card can be pressed.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = sunken ? Radii.bubble : Radii.card;
    Widget picture({bool hovered = false, bool pressed = false}) => AnimatedContainer(
      duration: Motion.quick,
      padding: padding,
      decoration: BoxDecoration(
        color: hovered || pressed
            ? Color.alphaBlend(
                colors.ink.withValues(alpha: pressed ? .07 : .035),
                sunken ? colors.sunken : colors.sheet,
              )
            : (sunken ? colors.sunken : colors.sheet),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: sunken ? null : colors.low,
      ),
      child: child,
    );
    if (onPressed == null) return picture();
    return Pressable(
      onPressed: onPressed,
      link: true,
      radius: radius,
      touch: 0,
      label: label,
      builder: (context, state) => picture(hovered: state.hovered, pressed: state.pressed),
    );
  }
}

/// The square behind the pictogram of a service.
class NPic extends StatelessWidget {
  const new(this.icon, {this.size = 52, super.key});

  final NIconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.seaMist,
      borderRadius: BorderRadius.circular(size * Radii.pic / 52),
    ),
    child: SizedBox.square(
      dimension: size,
      child: Center(child: NIcon(icon, size: size * 32 / 52)),
    ),
  );
}

/// One line of a list: something in front, a first and a second line, something at the end. With [onPressed] the whole row is the link.
class NRow extends StatelessWidget {
  const new({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onPressed,
    this.selected = false,
    this.padding = const EdgeInsets.symmetric(vertical: Space.x3),
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final bool selected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final content = Row(
      children: [
        if (leading case final leading?) ...[leading, const SizedBox(width: 13)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: type.strong),
              if (subtitle case final subtitle?) Text(subtitle, style: type.small.copyWith(color: colors.inkSoft)),
            ],
          ),
        ),
        if (trailing case final trailing?) ...[const SizedBox(width: Space.x3), trailing],
      ],
    );
    if (onPressed == null) return Padding(padding: padding, child: content);
    return Pressable(
      onPressed: onPressed,
      link: true,
      selected: selected ? true : null,
      radius: Radii.field,
      touch: 0,
      builder: (context, state) => AnimatedContainer(
        duration: Motion.quick,
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.field),
          color: colors.ink.withValues(
            alpha: state.pressed
                ? .09
                : selected
                ? .07
                : state.hovered
                ? .045
                : 0,
          ),
        ),
        child: content,
      ),
    );
  }
}

/// A line of 1 px between things that belong together.
class NLine extends StatelessWidget {
  const new({this.indent = 0, super.key});

  final double indent;

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: EdgeInsets.symmetric(horizontal: indent),
    color: context.colors.line,
  );
}

/// A person as initials. Nida herself is the letter, never a face.
class NAvatar extends StatelessWidget {
  const new(this.initials, {this.size = 44, super.key});

  /// "BH" from "Bilal Hassan"; in Arabic the first letters of the first two names as well.
  static String initialsOf(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part.characters.first)
      .join();

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.colors.road, shape: BoxShape.circle),
      child: Text(
        initials,
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: context.type.strong.copyWith(
          fontSize: size * .34,
          height: 1,
          fontWeight: FontWeight.w800,
          color: context.colors.onRoad,
        ),
      ),
    ),
  );
}

/// Codes, plates, phone numbers and e-mail addresses run from left to right on every page.
class Ltr extends StatelessWidget {
  const new(this.text, {this.style, super.key});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(text, textDirection: TextDirection.ltr, style: style);
}

/// A number plate of Dubai: white with a dark edge in both themes. The zero in front makes it nobody's.
class NPlate extends StatelessWidget {
  const new(this.plate, {super.key});

  /// As the server sends it: "N 04821".
  final String plate;

  @override
  Widget build(BuildContext context) {
    final parts = plate.split(' ');
    final style = context.type.tiny.copyWith(
      fontSize: 13,
      height: 1.2,
      fontWeight: FontWeight.w800,
      letterSpacing: .26,
      color: const Color(0xFF171C4A),
    );
    return Semantics(
      label: plate,
      excludeSemantics: true,
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF171C4A), width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.ltr,
          children: [
            if (parts.length > 1) ...[
              Text(
                parts.first,
                textScaler: TextScaler.noScaling,
                style: style.copyWith(color: const Color(0xFF1F6FA8)),
              ),
              const SizedBox(width: 7),
            ],
            Text(parts.last, textScaler: TextScaler.noScaling, textDirection: TextDirection.ltr, style: style),
          ],
        ),
      ),
    );
  }
}

/// A figure with its unit in small and one line about it. An icon comes only when it needs attention.
class NStat extends StatelessWidget {
  const new({required this.figure, required this.label, this.unit, this.icon, this.color, this.onPressed, super.key});

  final String figure;
  final String label;
  final String? unit;
  final NIconData? icon;

  /// `warn` or `bad`, together with an [icon].
  final Color? color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final icon?) ...[
                NIcon(icon, size: 20, color: color ?? colors.ink),
                const SizedBox(width: 6),
              ],
              Text(figure, style: type.figure.copyWith(color: color)),
              if (unit case final unit?) ...[
                const SizedBox(width: 6),
                Text(
                  unit,
                  style: type.small.copyWith(fontWeight: FontWeight.w600, color: colors.inkSoft),
                ),
              ],
            ],
          ),
          Text(label, style: type.tiny.copyWith(color: colors.inkSoft)),
        ],
      ),
    );
    if (onPressed == null) return MergeSemantics(child: content);
    return Pressable(
      onPressed: onPressed,
      radius: Radii.field,
      touch: 0,
      builder: (context, state) => AnimatedContainer(
        duration: Motion.quick,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.field),
          color: colors.ink.withValues(alpha: state.hovered ? .05 : 0),
        ),
        child: content,
      ),
    );
  }
}
