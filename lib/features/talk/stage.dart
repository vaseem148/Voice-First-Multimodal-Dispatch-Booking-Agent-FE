import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/talk/compose.dart';
import 'package:nida_app/l10n/words.dart';

/// What the voice does at this moment, as the page shows it.
@immutable
final class VoiceView {
  const new({
    required this.phase,
    required this.label,
    required this.caption,
    this.person = false,
    this.level,
    this.heard,
    this.hint,
    this.about,
    this.saying,
    this.note,
    this.onSettings,
    this.isMute = false,
  });

  final VoicePhase phase;

  /// What a tap does now. A screen reader says it.
  final String label;

  /// What stands below the button.
  final String caption;

  /// A colleague answers instead of Nida.
  final bool person;

  /// How loud somebody speaks, when the device tells it.
  final ValueListenable<double>? level;

  /// What the customer is saying, as far as it was understood. Null when nobody listens.
  final String? heard;

  /// What stands in the place of these words where they are only known after the end.
  final String? hint;

  /// What a button has said already, for example the name of a service.
  final String? about;

  /// The message that is read aloud, and how many characters of it were said.
  final ({int seq, int? said})? saying;

  /// Why nothing was heard, when somebody has to know.
  final String? note;

  /// The way to the settings of the device, when these are the reason.
  final VoidCallback? onSettings;

  /// This browser never listens: on a phone there is only the field.
  final bool isMute;

  bool get isListening => heard != null;

  /// How many characters of [message] have been spoken. Null: it stands there as usual.
  int? spokenOf(int? message) => saying?.seq == message ? saying?.said : null;
}

/// What can be done on the page, the same on a phone and in a wide window.
@immutable
final class TalkHands {
  const new({
    required this.words,
    required this.field,
    required this.scroll,
    required this.onSend,
    required this.onVoice,
    required this.onWrite,
    required this.onCorrect,
    required this.onSuggestion,
    required this.onBegin,
    required this.onTryAgain,
    this.onPhoto,
    this.onPlace,
  });

  /// What is being written, and the field for it.
  final TextEditingController words;
  final FocusNode field;
  final ScrollController scroll;
  final ValueChanged<String> onSend;

  final VoidCallback onVoice;

  /// Instead of speaking.
  final VoidCallback onWrite;
  final void Function(Slot slot, String label) onCorrect;
  final ValueChanged<Suggestion> onSuggestion;

  /// A new conversation after one that has ended.
  final VoidCallback onBegin;
  final VoidCallback onTryAgain;
  final VoidCallback? onPhoto;
  final VoidCallback? onPlace;
}

/// The lower end of the page on a phone: the voice on the map, with a photo and a place at its sides. For somebody who writes it is the field, and the voice stands
/// small next to it.
class PhoneStage extends StatelessWidget {
  const new({required this.voice, required this.hands, required this.isLow, this.isTight = false, super.key});

  final VoiceView voice;
  final TalkHands hands;

  /// The field instead of the large button.
  final bool isLow;

  /// A small phone: the waves come closer to what is around them, and the conversation gets the room.
  final bool isTight;

  static double heightOf({required bool isTight}) => isTight ? 196 : 252;

  /// The middle of the button, from the upper edge of the stage.
  static double voiceAt({required bool isTight}) => isTight ? 66 : 98;

  @override
  Widget build(BuildContext context) => isLow ? _low(context) : _high(context);

  Widget _low(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.phone, 0, Space.phone, Space.x3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!voice.isMute) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 1),
            child: VoiceButton(
              phase: voice.phase,
              size: VoiceSize.small,
              label: switch (voice.phase) {
                VoicePhase.idle || VoicePhase.off => context.words.speakInstead,
                _ => voice.label,
              },
              person: voice.person,
              onPressed: hands.onVoice,
            ),
          ),
          const SizedBox(width: Space.x2),
        ],
        Expanded(
          child: voice.isListening
              // Nobody writes while they speak.
              ? SizedBox(
                  height: Sizes.voiceSmall + 2,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ExcludeSemantics(child: NChip(voice.caption)),
                  ),
                )
              : TalkField(
                  controller: hands.words,
                  focusNode: hands.field,
                  onSend: hands.onSend,
                  onPhoto: hands.onPhoto,
                  onPlace: hands.onPlace,
                  isRaised: true,
                ),
        ),
      ],
    ),
  );

  Widget _high(BuildContext context) {
    final words = context.words;
    // While Nida thinks the button shows it. Writing stays possible: an answer may never come.
    final canWrite = voice.phase != VoicePhase.listening && voice.phase != VoicePhase.speaking;
    return SizedBox(
      height: heightOf(isTight: isTight),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: voiceAt(isTight: isTight) - VoiceSize.phone.diameter / 2,
            child: Center(
              child: VoiceButton(
                phase: voice.phase,
                label: voice.label,
                level: voice.level,
                person: voice.person,
                onPressed: hands.onVoice,
              ),
            ),
          ),
          for (final (isStart, icon, label, onPressed) in [
            (true, NIcons.camera, words.photo, hands.onPhoto),
            (false, NIcons.pin, words.place, hands.onPlace),
          ])
            if (onPressed != null)
              PositionedDirectional(
                start: isStart ? 18 : null,
                end: isStart ? null : 18,
                bottom: isTight ? 70 : 100,
                width: 76,
                child: Column(
                  children: [
                    NRound(icon, label: label, look: RoundLook.sheet, small: false, onPressed: onPressed),
                    const SizedBox(height: 6),
                    ExcludeSemantics(child: Text(label, style: context.type.tiny)),
                  ],
                ),
              ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 14,
            child: Center(
              child: canWrite
                  ? NChip(words.typeInstead, icon: NIcons.keyboard, onPressed: hands.onWrite)
                  : ExcludeSemantics(child: NChip(voice.caption)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Why nothing was heard, in one sentence. It stands where somebody looks who has just tapped the button, and a screen reader says it at once.
class VoiceNote extends StatelessWidget {
  const new(this.voice, {super.key});

  final VoiceView voice;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.sheet,
        borderRadius: BorderRadius.circular(Radii.field),
        boxShadow: context.colors.low,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 11),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(voice.note!, textAlign: TextAlign.center, style: context.type.strong),
            if (voice.onSettings case final onSettings?)
              Padding(
                padding: const EdgeInsets.only(top: Space.x2),
                child: NButton(context.words.openSettings, size: ButtonSize.small, onPressed: onSettings),
              ),
          ],
        ),
      ),
    ),
  );
}

/// What the customer is saying, while they say it: large, with a caret in the colour of the sun, and below it what a button has said already.
class HeardWords extends StatelessWidget {
  const new(this.voice, {super.key});

  final VoiceView voice;

  /// Longer sentences are smaller, so that the beginning can still be read.
  static const _long = 110;

  @override
  Widget build(BuildContext context) {
    final words = voice.heard!;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (voice.hint case final hint?)
          Text(hint, style: type.hero.copyWith(color: context.colors.inkSoft))
        else
          NSay(words, style: words.length > _long ? type.say : type.hero, caret: true),
        if (voice.about case final about?) ...[const SizedBox(height: Space.x3), AboutChip(about)],
      ],
    );
  }
}

/// What a button has said already. It is sent together with the words.
class AboutChip extends StatelessWidget {
  const new(this.about, {super.key});

  final String about;

  @override
  Widget build(BuildContext context) => Align(alignment: AlignmentDirectional.centerStart, child: NChip(about));
}

/// A conversation that is over: the way to the next one stands where the voice was.
class TalkEnded extends StatelessWidget {
  const new({required this.onBegin, super.key});

  final VoidCallback onBegin;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(
          context.words.conversationEnded,
          textAlign: TextAlign.center,
          style: context.type.body.copyWith(color: context.colors.inkSoft),
        ),
      ),
      const SizedBox(height: Space.x3),
      NButton.sun(context.words.conversationNew, size: ButtonSize.large, expand: true, onPressed: onBegin),
    ],
  );
}
