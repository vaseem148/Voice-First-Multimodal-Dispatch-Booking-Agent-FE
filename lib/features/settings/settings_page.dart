import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/frames/desk_frame.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/settings/account_part.dart';
import 'package:nida_app/features/settings/speech_part.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/config.dart';

/// What everybody decides for themselves: who they are for us, how Nida sounds and looks, the language, and what is kept about them. Everything counts at once.
class SettingsPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final wide = context.isWide;
    final me = ref.watch(sessionProvider);
    if (me == null) return const SizedBox();
    final talks = me.role == Role.customer;
    // At the desk no bar stands above a page: it begins where every other page there does.
    final isDesk = me.role == Role.dispatcher || me.role == Role.admin;
    final side = isDesk ? DeskFrame.sideOf(context) : Space.phone;
    final top = isDesk ? DeskFrame.topOf(context) + MediaQuery.viewPaddingOf(context).top : Space.x2;
    Widget column(List<Widget> children) => Flexible(
      flex: wide ? 1 : 0,
      fit: FlexFit.tight,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
    return Title(
      title: '${words.settingsTitle} · ${words.appName}',
      color: context.colors.land,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(side, top, side, 120 + MediaQuery.viewPaddingOf(context).bottom),
        child: Align(
          alignment: isDesk ? AlignmentDirectional.topStart : Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 980 : 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(words.settingsTitle, style: isDesk ? DeskFrame.titleOf(context) : context.type.hero),
                ),
                // One tree for both widths, so that nothing typed is lost when somebody turns the device.
                Flex(
                  direction: wide ? Axis.horizontal : Axis.vertical,
                  mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
                  crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
                  children: [
                    column([
                      SettingsPart(words.settingsAccount, children: [AccountPart(me, key: ValueKey(me.id))]),
                      SettingsPart(words.settingsLook, children: const [_Looks()]),
                      SettingsPart(words.settingsLanguage, children: [_Languages(me)]),
                    ]),
                    if (wide) const SizedBox(width: Space.x14),
                    column([
                      if (talks)
                        SettingsPart(words.settingsVoice, children: const [SpeechPart()])
                      else
                        SettingsPart(words.settingsSound, children: [_Tones(me.role)]),
                      if (talks) SettingsPart(words.settingsPrivacy, children: [_Kept(me)]),
                      const SizedBox(height: Space.x6),
                      const _Rest(),
                    ]),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A heading and what belongs to it.
class SettingsPart extends StatelessWidget {
  const new(this.title, {required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: context.type.heading)),
        const SizedBox(height: Space.x3),
        ...children,
      ],
    ),
  );
}

class _Looks extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: NTabs(
        tabs: [
          NTab(Look.morning, words.themeMorning),
          NTab(Look.evening, words.themeEvening),
          NTab(Look.device, words.themeDevice),
        ],
        value: ref.watch(lookProvider),
        onChanged: (look) {
          ref.read(lookProvider.notifier).choose(look);
          showNToast(context, words.saved, icon: NIcons.check);
        },
      ),
    );
  }
}

/// The address decides the language of the page. The server is told as well, for what it says when nobody has a page open.
class _Languages extends ConsumerWidget {
  const new(this.me);

  final Me me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: NTabs(
        tabs: [
          NTab(Language.en, context.isArabic ? words.otherLanguage : words.thisLanguage),
          NTab(Language.ar, context.isArabic ? words.thisLanguage : words.otherLanguage),
        ],
        value: context.language,
        onChanged: (language) {
          if (language == context.language) return;
          if (!me.sharedDemo && !me.guest && me.language != language) {
            final access = ref.read(accessProvider.notifier);
            unawaited(
              ref
                  .read(apiProvider)
                  .updateMe(body: UpdateMeRequest(language: language))
                  .then(access.changed)
                  // The page has its new language in any case, and nobody has to do anything about this.
                  .onError<Failure>((_, _) {}),
            );
          }
          context.switchLanguage();
        },
      ),
    );
  }
}

/// Technicians and the desk do not talk with Nida here, but a tone calls them.
class _Tones extends ConsumerWidget {
  const new(this.role);

  final Role role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    return SettingsSwitch(
      role == Role.technician ? words.settingsSoundJobs : words.settingsSoundDesk,
      value: ref.watch(soundProvider),
      onChanged: () {
        ref.read(soundProvider.notifier).toggle();
        showNToast(context, words.saved, icon: NIcons.check);
      },
    );
  }
}

/// What is stored, and for how long.
class _Kept extends ConsumerWidget {
  const new(this.me);

  final Me me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final canRecord = kIsWeb && ref.watch(configProvider.select((config) => config.value?.voiceNotes ?? false));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.x2,
      children: [
        Text(words.settingsPrivacyVoice, style: context.type.body),
        if (kIsWeb) Text(words.settingsPrivacyChrome, style: context.type.body),
        if (canRecord) Text(words.settingsPrivacyRecorded, style: context.type.body),
        if (!me.guest) Text(words.settingsPrivacyKept, style: context.type.body),
      ],
    );
  }
}

class _Rest extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Rest> createState() => _RestState();
}

class _RestState extends ConsumerState<_Rest> {
  bool _leaving = false;

  Future<void> _leave() async {
    setState(() => _leaving = true);
    await signOut(context, ref);
    if (mounted) setState(() => _leaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NLine(),
        NRow(
          title: words.settingsLicences,
          trailing: const NIcon(NIcons.forward, size: 20),
          onPressed: () => showLicensePage(context: context, applicationName: words.appName),
        ),
        const NLine(),
        const SizedBox(height: Space.x5),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: NButton.line(
            words.signOut,
            icon: NIcons.signOut,
            danger: true,
            busy: _leaving,
            onPressed: _leaving ? null : _leave,
          ),
        ),
      ],
    );
  }
}

/// A sentence with a switch behind it. The whole line can be pressed.
class SettingsSwitch extends StatelessWidget {
  const new(this.title, {required this.value, required this.onChanged, this.text, super.key});

  final String title;
  final String? text;
  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onChanged,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Sizes.round),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.type.strong),
                  if (text case final text?)
                    Text(text, style: context.type.small.copyWith(color: context.colors.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: Space.x4),
            Switch(value: value, onChanged: (_) => onChanged()),
          ],
        ),
      ),
    ),
  );
}
