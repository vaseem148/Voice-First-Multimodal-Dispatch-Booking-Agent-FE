import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/type.dart';

/// The theme for one brightness and one script. Material widgets that are used on the inside (text selection, scroll bars, tooltips) get
/// the colours of Nida too, so that nothing falls out of the picture.
ThemeData nidaTheme(NidaColors colors, {required bool arabic}) {
  final type = NidaType.of(colors, arabic: arabic);
  final scheme = ColorScheme(
    brightness: colors.brightness,
    primary: colors.ink,
    onPrimary: colors.onInk,
    secondary: colors.seaDeep,
    onSecondary: colors.sheet,
    error: colors.bad,
    onError: colors.sheet,
    surface: colors.sheet,
    onSurface: colors.ink,
    onSurfaceVariant: colors.inkSoft,
    outline: colors.lineStrong,
    outlineVariant: colors.line,
    shadow: colors.shadow,
    surfaceTint: colors.sheet,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.land,
    canvasColor: colors.sheet,
    dividerColor: colors.line,
    fontFamily: NidaType.family,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    textTheme: TextTheme(
      displayLarge: type.voice,
      displaySmall: type.hero,
      headlineSmall: type.say,
      titleLarge: type.title,
      titleMedium: type.heading,
      titleSmall: type.strong,
      bodyLarge: type.body,
      bodyMedium: type.body,
      bodySmall: type.small,
      labelLarge: type.strong,
      labelSmall: type.tiny,
    ),
    iconTheme: IconThemeData(color: colors.ink, size: Sizes.icon),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.sun,
      selectionColor: colors.seaDeep.withValues(alpha: .28),
      selectionHandleColor: colors.seaDeep,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStatePropertyAll(colors.lineStrong.withValues(alpha: .6)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: colors.ink, borderRadius: BorderRadius.circular(12)),
      textStyle: type.tiny.copyWith(color: colors.onInk),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      waitDuration: const Duration(milliseconds: 450),
    ),
    extensions: [colors, type],
  );
}

extension NidaTheme on BuildContext {
  NidaColors get colors => Theme.of(this).extension<NidaColors>()!;
  NidaType get type => Theme.of(this).extension<NidaType>()!;

  /// Phone or wide window: the two layouts of every screen.
  bool get isWide => MediaQuery.sizeOf(this).width >= Breakpoints.wide;

  /// No breathing, no rolling, no gliding.
  bool get isStill => MediaQuery.disableAnimationsOf(this);

  bool get isArabic => Directionality.of(this) == TextDirection.rtl;
}
