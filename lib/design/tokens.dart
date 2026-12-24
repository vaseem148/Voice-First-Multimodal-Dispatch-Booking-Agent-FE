import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// All colours of Nida: once for the morning at the coast (light), once for the evening (dark).
///
/// What each one is for stands next to it below; `test/design/contrast_test.dart` measures the contrasts.
/// Screens take colours from here (`context.colors`) and nowhere else.
@immutable
final class NidaColors extends ThemeExtension<NidaColors> {
  const new({
    required this.brightness,
    required this.land,
    required this.sheet,
    required this.sunken,
    required this.sea,
    required this.seaMist,
    required this.seaDeep,
    required this.road,
    required this.onRoad,
    required this.roadMist,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.onInk,
    required this.line,
    required this.lineStrong,
    required this.sun,
    required this.sunPress,
    required this.onSun,
    required this.good,
    required this.goodMist,
    required this.warn,
    required this.warnMist,
    required this.warnMark,
    required this.bad,
    required this.badMist,
    required this.badField,
    required this.onBad,
    required this.ripple1,
    required this.ripple2,
    required this.ripple3,
    required this.ripple4,
    required this.mapLand,
    required this.mapGreen,
    required this.mapSmall,
    required this.mapMid,
    required this.mapBig,
    required this.mapRail,
    required this.mapAir,
    required this.mapLabel,
    required this.shadow,
  });

  factory _from(Brightness brightness, List<Color> c) => NidaColors(
    brightness: brightness,
    land: c[0],
    sheet: c[1],
    sunken: c[2],
    sea: c[3],
    seaMist: c[4],
    seaDeep: c[5],
    road: c[6],
    onRoad: c[7],
    roadMist: c[8],
    ink: c[9],
    inkSoft: c[10],
    inkFaint: c[11],
    onInk: c[12],
    line: c[13],
    lineStrong: c[14],
    sun: c[15],
    sunPress: c[16],
    onSun: c[17],
    good: c[18],
    goodMist: c[19],
    warn: c[20],
    warnMist: c[21],
    warnMark: c[22],
    bad: c[23],
    badMist: c[24],
    badField: c[25],
    onBad: c[26],
    ripple1: c[27],
    ripple2: c[28],
    ripple3: c[29],
    ripple4: c[30],
    mapLand: c[31],
    mapGreen: c[32],
    mapSmall: c[33],
    mapMid: c[34],
    mapBig: c[35],
    mapRail: c[36],
    mapAir: c[37],
    mapLabel: c[38],
    shadow: c[39],
  );

  static const morning = NidaColors(
    brightness: Brightness.light,
    land: Color(0xFFFFF8F1),
    sheet: Color(0xFFFFFFFF),
    sunken: Color(0xFFF7EEE6),
    sea: Color(0xFFBCE2F6),
    seaMist: Color(0xFFE3F3FC),
    seaDeep: Color(0xFF1F6FA8),
    road: Color(0xFFFFCFB2),
    onRoad: Color(0xFF171C4A),
    roadMist: Color(0xFFFFE9DC),
    ink: Color(0xFF171C4A),
    inkSoft: Color(0xFF51567F),
    inkFaint: Color(0xFF686D94),
    onInk: Color(0xFFFFFFFF),
    line: Color(0xFFEADFD5),
    lineStrong: Color(0xFF8E8AA0),
    sun: Color(0xFFFA5B24),
    sunPress: Color(0xFFF4511E),
    onSun: Color(0xFF171C4A),
    good: Color(0xFF16704F),
    goodMist: Color(0xFFDCF3E7),
    warn: Color(0xFF805300),
    warnMist: Color(0xFFFFF0C9),
    warnMark: Color(0xFFF5B81C),
    bad: Color(0xFFBE1838),
    badMist: Color(0xFFFFE4E8),
    badField: Color(0xFFC81E3F),
    onBad: Color(0xFFFFFFFF),
    ripple1: Color(0xFFFFB48C),
    ripple2: Color(0xFFFFCFB2),
    ripple3: Color(0xFFFFE2D0),
    ripple4: Color(0xFFFFF0E6),
    mapLand: Color(0xFFFFF8F1),
    mapGreen: Color(0xFFE6F0DA),
    mapSmall: Color(0xFFF5EBE2),
    mapMid: Color(0xFFF1E1D5),
    mapBig: Color(0xFFFFCFB2),
    mapRail: Color(0xFFCDCFEA),
    mapAir: Color(0xFFDFE0EE),
    mapLabel: Color(0xFF51567F),
    shadow: Color(0xFF171C4A),
  );

  static const evening = NidaColors(
    brightness: Brightness.dark,
    land: Color(0xFF11153A),
    sheet: Color(0xFF222865),
    sunken: Color(0xFF191E4F),
    sea: Color(0xFF090C27),
    seaMist: Color(0xFF2C3A7C),
    seaDeep: Color(0xFF8ED0F4),
    road: Color(0xFFFFC3A1),
    onRoad: Color(0xFF171C4A),
    roadMist: Color(0xFF4A3763),
    ink: Color(0xFFF5F2FF),
    inkSoft: Color(0xFFBDC0E4),
    inkFaint: Color(0xFFA3A7D3),
    onInk: Color(0xFF11153A),
    line: Color(0xFF363D82),
    lineStrong: Color(0xFF7F85C4),
    sun: Color(0xFFFF7D4B),
    sunPress: Color(0xFFFF9266),
    onSun: Color(0xFF11153A),
    good: Color(0xFF6FDDB0),
    goodMist: Color(0xFF174A55),
    warn: Color(0xFFFFCF5C),
    warnMist: Color(0xFF4C4148),
    warnMark: Color(0xFFFFC53D),
    bad: Color(0xFFFFA3B0),
    badMist: Color(0xFF5A2650),
    badField: Color(0xFFC81E3F),
    onBad: Color(0xFFFFFFFF),
    ripple1: Color(0xFFC06F55),
    ripple2: Color(0xFF84505F),
    ripple3: Color(0xFF573F69),
    ripple4: Color(0xFF39356B),
    mapLand: Color(0xFF161B47),
    mapGreen: Color(0xFF182A50),
    mapSmall: Color(0xFF20265C),
    mapMid: Color(0xFF30366F),
    mapBig: Color(0xFFA5756B),
    mapRail: Color(0xFF474F92),
    mapAir: Color(0xFF333974),
    mapLabel: Color(0xFFBDC0E4),
    shadow: Color(0xFF040618),
  );

  final Brightness brightness;

  /// The page.
  final Color land;

  /// Cards, sheets, panels, chips on the map.
  final Color sheet;

  /// Fields and quiet areas inside a sheet.
  final Color sunken;

  /// Water.
  final Color sea;

  /// Quiet buttons, neutral badges, what Nida says.
  final Color seaMist;

  /// Links, "at work", and the only colour for data.
  final Color seaDeep;

  /// Avatars. Text on it is [onRoad] in both themes.
  final Color road;
  final Color onRoad;

  /// What the customer says; the empty part of the arrival dial.
  final Color roadMist;

  final Color ink;
  final Color inkSoft;

  /// Placeholders and words that are not spoken yet. Not for small text on [sunken].
  final Color inkFaint;
  final Color onInk;

  /// Hairlines.
  final Color line;

  /// Borders that carry meaning, such as those of a field.
  final Color lineStrong;

  /// The signal: the voice, and the one step that moves things forward. Never for data, never as text.
  final Color sun;
  final Color sunPress;
  final Color onSun;

  final Color good;
  final Color goodMist;
  final Color warn;
  final Color warnMist;

  /// For shapes only, with words next to it.
  final Color warnMark;
  final Color bad;
  final Color badMist;

  /// Danger to people, and the destructive answer in a dialog.
  final Color badField;
  final Color onBad;

  /// The waves around the voice button, from the inside out.
  final Color ripple1;
  final Color ripple2;
  final Color ripple3;
  final Color ripple4;

  final Color mapLand;
  final Color mapGreen;
  final Color mapSmall;
  final Color mapMid;
  final Color mapBig;
  final Color mapRail;
  final Color mapAir;
  final Color mapLabel;

  final Color shadow;

  bool get isDark => brightness == Brightness.dark;

  List<Color> get ripples => [ripple1, ripple2, ripple3, ripple4];

  /// The inside of icons in two tones.
  Color get tint => isDark ? const Color(0xFF4A5CB0) : sea;

  /// Chips and small cards on the map.
  List<BoxShadow> get low => [
    BoxShadow(
      color: shadow.withValues(alpha: isDark ? .4 : .06),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
    BoxShadow(
      color: shadow.withValues(alpha: isDark ? .35 : .07),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  /// Panels, sheets, dialogs.
  List<BoxShadow> get high => [
    BoxShadow(
      color: shadow.withValues(alpha: isDark ? .45 : .08),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
    BoxShadow(
      color: shadow.withValues(alpha: isDark ? .55 : .16),
      blurRadius: 48,
      offset: const Offset(0, 18),
    ),
  ];

  List<Color> get _all => [
    land, sheet, sunken, sea, seaMist, seaDeep, road, onRoad, roadMist, ink, //
    inkSoft, inkFaint, onInk, line, lineStrong, sun, sunPress, onSun, good, goodMist,
    warn, warnMist, warnMark, bad, badMist, badField, onBad, ripple1, ripple2, ripple3,
    ripple4, mapLand, mapGreen, mapSmall, mapMid, mapBig, mapRail, mapAir, mapLabel, shadow,
  ];

  @override
  NidaColors copyWith() => this;

  @override
  NidaColors lerp(NidaColors? other, double t) {
    if (other == null || identical(this, other)) return this;
    final a = _all;
    final b = other._all;
    return NidaColors._from(t < .5 ? brightness : other.brightness, [
      for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!,
    ]);
  }
}

/// Distances. Between things that belong together 4 to 12, between groups 20 to 32.
abstract final class Space {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x14 = 56;

  /// The margin at the sides of a phone.
  static const double phone = 18;
}

/// Everything that is pressed is a pill; everything that lies is a sheet.
abstract final class Radii {
  static const double pill = 99;
  static const double sheet = 28;
  static const double card = 26;
  static const double bubble = 22;
  static const double tail = 6;
  static const double pic = 18;
  static const double field = 16;
}

abstract final class Sizes {
  static const double touch = 44;
  static const double button = 48;
  static const double buttonSmall = 36;
  static const double buttonLarge = 60;
  static const double round = 52;
  static const double roundSmall = 40;
  static const double chip = 38;
  static const double field = 52;
  static const double icon = 24;

  /// Diameters of the voice button: floating, on the stage of a phone, in a wide window.
  static const double voiceSmall = 48;
  static const double voiceFloating = 62;
  static const double voicePhone = 82;
  static const double voiceWide = 116;

  static const double panel = 468;

  /// The same in a window of this width: a narrow one keeps some of its room for the map.
  static double panelIn(double width) => width < 1110 ? width * .42 : panel;

  static const double rail = 82;
  static const double content = 1080;
}

/// From here on the wide layouts begin; from [board] on the board has room for both columns.
abstract final class Breakpoints {
  static const double wide = 900;
  static const double board = 1240;
}

abstract final class Motion {
  static const quick = Duration(milliseconds: 140);
  static const move = Duration(milliseconds: 260);
  static const glide = Duration(milliseconds: 900);
  static const breathe = Duration(milliseconds: 3400);
  static const beat = Duration(milliseconds: 720);
  static const roll = Duration(milliseconds: 1100);
  static const drive = Duration(seconds: 2);

  static const Curve quickCurve = Curves.easeOut;
  static const Curve moveCurve = Curves.easeOutCubic;
  static const Curve glideCurve = Curves.easeInOutCubic;
}

/// Interpolates between two plain numbers (for painters).
double mix(double a, double b, double t) => lerpDouble(a, b, t)!;
