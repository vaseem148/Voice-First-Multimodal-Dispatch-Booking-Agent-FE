import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/tokens.dart';

/// The text styles of Nida. One family for both scripts; Arabic gets more room between the lines and never tracking,
/// because its letters are joined.
@immutable
final class NidaType extends ThemeExtension<NidaType> {
  const new({
    required this.voice,
    required this.hero,
    required this.say,
    required this.title,
    required this.heading,
    required this.strong,
    required this.body,
    required this.small,
    required this.tiny,
    required this.price,
    required this.figure,
  });

  factory of(NidaColors colors, {required bool arabic}) {
    TextStyle style(
      double size,
      double weight,
      double height, {
      double tracking = 0,
      double? arabicSize,
      double? arabicHeight,
      Color? color,
      bool tabular = false,
    }) {
      final points = arabic ? arabicSize ?? size : size;
      return TextStyle(
        fontFamily: family,
        fontSize: points,
        fontWeight: FontWeight(weight.toInt()),
        height: arabic ? arabicHeight ?? height + .15 : height,
        letterSpacing: arabic ? 0 : tracking * points,
        leadingDistribution: TextLeadingDistribution.even,
        color: color ?? colors.ink,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
        decoration: TextDecoration.none,
      );
    }

    return NidaType(
      voice: style(47, 800, 1.07, tracking: -.032, arabicSize: 43, arabicHeight: 1.34),
      hero: style(31, 800, 1.13, tracking: -.03, arabicSize: 29, arabicHeight: 1.4),
      say: style(23, 700, 1.2, tracking: -.015, arabicSize: 22, arabicHeight: 1.45),
      title: style(23, 800, 1.2, tracking: -.02, arabicSize: 22, arabicHeight: 1.45),
      heading: style(18, 800, 1.3, tracking: -.01, arabicHeight: 1.5),
      strong: style(15.5, 700, 1.4, arabicHeight: 1.55),
      body: style(15, 400, 1.45, arabicHeight: 1.6),
      small: style(13.5, 400, 1.4, arabicHeight: 1.55),
      tiny: style(12.5, 600, 1.35, arabicHeight: 1.45),
      price: style(31, 800, 1, tracking: -.025, arabicHeight: 1.2),
      figure: style(25, 800, 1.15, tracking: -.03, arabicHeight: 1.25, tabular: true),
    );
  }

  static const family = 'Alan Sans';

  /// The sentence over the map in a wide window.
  final TextStyle voice;

  /// The same on a phone, when nothing else is there.
  final TextStyle hero;

  /// What Nida says now.
  final TextStyle say;

  /// Titles of pages and sheets.
  final TextStyle title;

  /// Titles of cards.
  final TextStyle heading;

  /// Buttons, names, the first line of a row.
  final TextStyle strong;
  final TextStyle body;

  /// The second line of a row.
  final TextStyle small;

  /// Badges and captions.
  final TextStyle tiny;

  /// The price on a ticket.
  final TextStyle price;

  /// Figures of the board.
  final TextStyle figure;

  @override
  NidaType copyWith() => this;

  @override
  NidaType lerp(NidaType? other, double t) {
    if (other == null) return this;
    TextStyle between(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return NidaType(
      voice: between(voice, other.voice),
      hero: between(hero, other.hero),
      say: between(say, other.say),
      title: between(title, other.title),
      heading: between(heading, other.heading),
      strong: between(strong, other.strong),
      body: between(body, other.body),
      small: between(small, other.small),
      tiny: between(tiny, other.tiny),
      price: between(price, other.price),
      figure: between(figure, other.figure),
    );
  }
}

extension Tabular on TextStyle {
  /// For numbers that stand below each other or change while one looks at them.
  TextStyle get tabular => copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
