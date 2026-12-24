import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/outbox.dart';

/// The same page in the other language. Its label is written in the language that it leads to.
class LanguageButton extends StatelessWidget {
  const new({this.raised = true, super.key});

  /// On the map: with a surface and a shadow.
  final bool raised;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: context.switchLanguage,
    label: context.words.otherLanguageHint,
    link: true,
    builder: (context, state) {
      final colors = context.colors;
      final fill = raised ? colors.sheet : colors.sheet.withValues(alpha: 0);
      return AnimatedContainer(
        duration: Motion.quick,
        height: Sizes.roundSmall,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: state.hovered ? Color.alphaBlend(colors.ink.withValues(alpha: .07), fill) : fill,
          shadows: raised ? colors.low : null,
        ),
        child: Text(
          context.words.otherLanguage,
          // The word belongs to the other language, and so does its shape.
          locale: Locale(context.isArabic ? 'en' : 'ar'),
          textDirection: context.isArabic ? TextDirection.ltr : TextDirection.rtl,
          style: context.type.strong.copyWith(fontSize: 14, height: 1.4),
        ),
      );
    },
  );
}

/// Morning or evening.
class LookButton extends ConsumerWidget {
  const new({this.look = RoundLook.sheet, super.key});

  final RoundLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = context.colors.isDark;
    return NRound(
      dark ? NIcons.sun : NIcons.moon,
      label: dark ? context.words.themeToMorning : context.words.themeToEvening,
      look: look,
      onPressed: () => ref.read(lookProvider.notifier).choose(dark ? Look.morning : Look.evening),
    );
  }
}

/// Sound on or off, for good.
class SoundButton extends ConsumerWidget {
  const new({this.look = RoundLook.flat, super.key});

  final RoundLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(soundProvider);
    return NRound(
      on ? NIcons.sound : NIcons.soundOff,
      label: on ? context.words.soundIsOn : context.words.soundIsOff,
      look: look,
      onPressed: ref.read(soundProvider.notifier).toggle,
    );
  }
}

/// Everything that is not on the bar: other pages, the language, the look, the way out.
class FrameMenu extends ConsumerWidget {
  const new({required this.builder, this.pages = const [], this.extra = const [], this.onAbout, this.note, super.key});

  final Widget Function(BuildContext context, VoidCallback open) builder;

  /// Pages of this role that have no place of their own.
  final List<({String label, NIconData icon, String path})> pages;

  /// What only this role can choose, after the settings.
  final List<NMenuItem> extra;

  /// Tells somebody who only wants to try it what is real here.
  final VoidCallback? onAbout;

  /// A quiet line at the end.
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final dark = context.colors.isDark;
    return NMenu(
      title: ref.watch(sessionProvider)?.name.of(arabic: context.isArabic) ?? words.menu,
      note: note,
      items: [
        for (final page in pages) NMenuItem(page.label, icon: page.icon, onPressed: () => context.open(page.path)),
        NMenuItem(words.settingsTitle, icon: NIcons.settings, onPressed: () => context.open(Paths.settings)),
        ...extra,
        NMenuItem(words.otherLanguage, icon: NIcons.language, line: true, onPressed: context.switchLanguage),
        NMenuItem(
          dark ? words.themeMorning : words.themeEvening,
          icon: dark ? NIcons.sun : NIcons.moon,
          onPressed: () => ref.read(lookProvider.notifier).choose(dark ? Look.morning : Look.evening),
        ),
        if (onAbout case final onAbout?) NMenuItem(words.aboutDemo, icon: NIcons.info, onPressed: onAbout),
        NMenuItem(words.signOut, icon: NIcons.signOut, line: true, onPressed: () => signOut(context, ref)),
      ],
      builder: builder,
    );
  }
}

/// Ends the session. When the server cannot be reached, nobody is signed out, and the page says so.
Future<void> signOut(BuildContext context, WidgetRef ref) async {
  if (!await _mayLoseSteps(context, ref)) return;
  try {
    await ref.read(accessProvider.notifier).leave();
  } on Failure catch (failure) {
    if (context.mounted) showNToast(context, context.explain(failure));
  }
}

/// Steps of a technician that the server does not know yet are lost with the session: only when they want it.
Future<bool> _mayLoseSteps(BuildContext context, WidgetRef ref) async {
  if (ref.read(outboxProvider).steps.isEmpty) return true;
  final words = context.words;
  final leaves = await showNDialog<bool>(
    context,
    title: words.stepsLostTitle,
    text: words.stepsLostText,
    answers: [
      NAnswer(words.signOut, true, look: ButtonLook.line, danger: true),
      NAnswer(words.staySignedIn, false),
    ],
  );
  if (leaves != true) return false;
  ref.read(outboxProvider.notifier).forget();
  return true;
}

/// The initials of the person, as the button of the menu.
class AccountButton extends ConsumerWidget {
  const new({required this.onPressed, this.raised = true, super.key});

  final VoidCallback onPressed;
  final bool raised;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(sessionProvider)?.name.of(arabic: context.isArabic) ?? '';
    return Pressable(
      onPressed: onPressed,
      label: name,
      tooltip: name,
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: raised ? context.colors.low : null),
        child: NAvatar(NAvatar.initialsOf(name), size: Sizes.roundSmall),
      ),
    );
  }
}

/// The logo with the word, as the way home.
class HomeMark extends StatelessWidget {
  const new({required this.path, this.size = 27, this.word = true, super.key});

  final String path;
  final double size;
  final bool word;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: () => context.open(path),
    link: true,
    label: context.words.appName,
    radius: 12,
    builder: (context, _) => NMark(size: size, word: word ? context.words.appName : null),
  );
}
