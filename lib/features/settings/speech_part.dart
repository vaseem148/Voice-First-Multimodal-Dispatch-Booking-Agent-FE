import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/settings/settings_page.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/speech/mouth.dart';

/// Whether Nida speaks, whether she listens by herself, and how fast she is, with one sentence to try it.
class SpeechPart extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SpeechPart> createState() => _SpeechPartState();
}

class _SpeechPartState extends ConsumerState<SpeechPart> {
  StreamSubscription<int>? _trial;
  bool _hasNoVoice = false;

  @override
  void dispose() {
    unawaited(_trial?.cancel());
    super.dispose();
  }

  void _stop() {
    unawaited(_trial?.cancel());
    setState(() => _trial = null);
  }

  void _try() {
    if (_trial != null) return _stop();
    final mouth = ref.read(mouthProvider)..wake();
    var spoke = false;
    void finish() {
      if (!mounted) return;
      setState(() {
        _trial = null;
        _hasNoVoice = !spoke;
      });
    }

    _trial = mouth
        .say(context.words.settingsTrial, language: context.language, speed: ref.read(paceProvider).speed)
        .listen((_) => spoke = true, onDone: finish, onError: (Object _) => finish());
    setState(() => _hasNoVoice = false);
  }

  void _saved() => showNToast(context, context.words.saved, icon: NIcons.check);

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final small = context.type.small;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSwitch(
          words.settingsSpeaks,
          text: words.settingsSpeaksHelp,
          value: ref.watch(soundProvider),
          onChanged: () {
            ref.read(soundProvider.notifier).toggle();
            _saved();
          },
        ),
        const SizedBox(height: Space.x3),
        SettingsSwitch(
          words.settingsHandsFree,
          text: words.settingsHandsFreeHelp,
          value: ref.watch(handsFreeProvider),
          onChanged: () {
            ref.read(handsFreeProvider.notifier).toggle();
            _saved();
          },
        ),
        const SizedBox(height: Space.x4),
        Text(words.settingsSpeed, style: context.type.strong),
        const SizedBox(height: Space.x2),
        Wrap(
          spacing: Space.x3,
          runSpacing: Space.x3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              container: true,
              label: words.settingsSpeed,
              child: NTabs(
                tabs: [
                  NTab(Pace.slow, words.speedSlow),
                  NTab(Pace.normal, words.speedNormal),
                  NTab(Pace.fast, words.speedFast),
                ],
                value: ref.watch(paceProvider),
                onChanged: (pace) {
                  if (_trial != null) _stop();
                  ref.read(paceProvider.notifier).choose(pace);
                  _saved();
                },
              ),
            ),
            NButton.mist(
              _trial == null ? words.settingsTryVoice : words.settingsStopVoice,
              icon: _trial == null ? NIcons.sound : NIcons.stop,
              onPressed: _try,
            ),
          ],
        ),
        if (_hasNoVoice)
          Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: Semantics(
              liveRegion: true,
              child: Text(words.settingsNoVoice, style: small.copyWith(color: context.colors.warn)),
            ),
          ),
      ],
    );
  }
}
