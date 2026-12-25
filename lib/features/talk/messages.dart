import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/media/server_photo.dart';
import 'package:nida_app/features/talk/cards.dart';
import 'package:nida_app/features/talk/stage.dart';
import 'package:nida_app/features/talk/understood.dart';
import 'package:nida_app/features/talk/words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/talk.dart';

/// The conversation from the first word to the last, the newest at the lower edge.
///
/// On a phone what Nida says now stands there large and without a bubble, and what she has said before is small above it. In a wide window the large sentence
/// stands over the map, so here everything is a bubble.
class TalkList extends ConsumerWidget {
  const new(
    this.talk, {
    required this.isPhone,
    required this.voice,
    required this.onCorrect,
    required this.onSuggestion,
    this.scroll,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Talk talk;
  final bool isPhone;
  final void Function(Slot slot, String label) onCorrect;
  final ValueChanged<Suggestion> onSuggestion;
  final ScrollController? scroll;
  final EdgeInsets padding;

  /// What is being said aloud. On a phone it stands here, in a wide window over the map.
  final VoiceView voice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = _items(context, ref);
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (scrolled) {
        final it = scrolled.metrics;
        if (talk.hasOlder && it.maxScrollExtent - it.pixels < 200) {
          unawaited(ref.read(talkProvider.notifier).loadOlder());
        }
        return false;
      },
      child: ListView(
        controller: scroll,
        reverse: true,
        // While somebody speaks, a swipe down throws away what they say.
        physics: isPhone && voice.isListening ? const NeverScrollableScrollPhysics() : null,
        padding: EdgeInsets.only(top: padding.top, bottom: padding.bottom),
        children: [
          for (final (key, item) in items.reversed)
            Padding(
              key: ValueKey(key),
              // A row that scrolls to the side reaches from edge to edge.
              padding: item is SuggestionRow
                  ? const EdgeInsets.only(top: Space.x2)
                  : EdgeInsets.fromLTRB(padding.left, Space.x3, padding.right, 0),
              child: item,
            ),
        ],
      ),
    );
  }

  List<(String, Widget)> _items(BuildContext context, WidgetRef ref) {
    final talk = this.talk;
    final emergency = talk.isEmergency ? talk.messages.where((it) => it.card?.emergency != null).lastOrNull : null;
    final now = _now;

    final suggestions = [
      for (final it in talk.suggestions)
        if ((!talk.isEmergency || it.kind == SuggestionKind.safe) &&
            (talk.messages.last.card?.quote == null || !QuoteCard.isOnTicket(it)))
          it,
    ];
    final last = talk.messages.lastOrNull;
    final locale = last == null ? null : context.localeOf(last.language);
    return [
      for (final message in talk.messages) ...[
        // While it lasts, the card stands right above the last sentence, however long the conversation goes on.
        if (emergency != null && message == last) ('danger', EmergencyCard(emergency.card!.emergency!)),
        ..._message(context, message, isNow: message.seq == now),
      ],
      for (final it in talk.unsent) (it.id, _Pending(it)),
      if (talk.writing case final writing?)
        (
          'writing',
          isPhone
              ? _Sentence(writing.text, language: writing.language, spoken: voice.spokenOf(writing.seq))
              : NBubble(writing.text, by: Speaker.nida, locale: context.localeOf(writing.language)),
        )
      else if (talk.isWaiting && !isPhone)
        ('waiting', const _Thinking()),
      if (isPhone && voice.isListening) ('heard', HeardWords(voice)),
      if (talk.isGathering) ...[
        if (isPhone && UnderstoodPills.isNeeded(talk)) ('pills', UnderstoodPills(talk, onCorrect: onCorrect)),
        if (!isPhone && DraftTicket.isNeeded(talk)) ('draft', DraftTicket(talk)),
      ],
      if (suggestions.isNotEmpty && !voice.isListening)
        (
          'suggestions',
          isPhone
              ? SuggestionRow(suggestions, onPressed: onSuggestion, side: padding.left, locale: locale)
              : SuggestionChips(suggestions, onPressed: onSuggestion, flat: true, locale: locale),
        ),
    ];
  }

  /// The number of the message that Nida or a colleague says right now. None while the customer waits for an answer.
  int? get _now =>
      !isPhone ||
          voice.isListening ||
          talk.unsent.isNotEmpty ||
          talk.writing != null ||
          talk.messages.lastOrNull?.author == Author.customer
      ? null
      : talk.answer?.seq;

  List<(String, Widget)> _message(BuildContext context, Message message, {required bool isNow}) {
    final card = message.card;
    final locale = context.localeOf(message.language);
    if (card?.handover case final handover?) return [(message.id, HandoverLine(handover))];
    if (message.author == Author.customer) {
      if (message.photos case final photos when photos.isNotEmpty) {
        return [
          (
            message.id,
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: PhotoRow(photos, size: _pictureSize(photos.length)),
            ),
          ),
        ];
      }
      return [
        (
          message.id,
          NBubble(
            message.text,
            by: Speaker.customer,
            spoken: message.input?.isSpoken ?? false,
            icon: switch (message.kind) {
              MessageKind.location => NIcons.pin,
              MessageKind.photo => NIcons.camera,
              _ => null,
            },
            locale: locale,
          ),
        ),
      ];
    }
    final person = message.author == Author.dispatcher;
    final text = besidesAdvice(message);
    return [
      if (text.isNotEmpty)
        (
          message.id,
          isNow
              ? _Sentence(
                  text,
                  language: message.language,
                  name: person && message.authorName != null ? context.local(message.authorName!) : null,
                  // Where a part of it stands on a card, the places of the words are others.
                  spoken: text == message.text ? voice.spokenOf(message.seq) : null,
                )
              : isPhone && !person
              ? Text(
                  text,
                  locale: locale,
                  textDirection: switch (locale?.languageCode) {
                    null => null,
                    'ar' => TextDirection.rtl,
                    _ => TextDirection.ltr,
                  },
                  style: context.type.body.copyWith(color: context.colors.inkSoft),
                )
              : NBubble(
                  text,
                  by: person ? Speaker.person : Speaker.nida,
                  name: person && message.authorName != null ? context.local(message.authorName!) : null,
                  locale: locale,
                ),
        ),
      if (card?.quote case final quote?)
        ('${message.id}-card', QuoteCard(quote, talk: talk, message: message))
      else if (card?.booking case final visit?)
        ('${message.id}-card', BookedCard(visit))
      else if (card?.finding case final finding? when message.seq == talk.lastSeq)
        ('${message.id}-card', FindingAnswers(finding, talk: talk)),
    ];
  }
}

/// What is said right now, large.
class _Sentence extends StatelessWidget {
  const new(this.text, {required this.language, this.name, this.spoken});

  final String text;
  final Language language;

  /// A colleague who says it.
  final String? name;
  final int? spoken;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (name case final name?) ...[
        Text(
          name,
          style: context.type.small.copyWith(fontWeight: FontWeight.w700, color: context.colors.inkSoft),
        ),
        const SizedBox(height: Space.x1),
      ],
      Semantics(
        header: true,
        child: NSay(text, spoken: spoken, locale: context.localeOf(language)),
      ),
    ],
  );
}

/// A single picture has more to say than one of four.
double _pictureSize(int count) => count == 1 ? 168 : 96;

/// Something that the server does not have yet, or that did not arrive.
class _Pending extends ConsumerWidget {
  const new(this.unsent);

  final Unsent unsent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final notifier = ref.read(talkProvider.notifier);
    final request = unsent.request;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (request.photoIds case final photos? when photos.isNotEmpty)
          Opacity(
            opacity: .6,
            child: Wrap(
              spacing: Space.x2,
              runSpacing: Space.x2,
              children: [
                for (final id in photos)
                  ServerPhoto(
                    id,
                    label: words.sentPhoto,
                    width: _pictureSize(photos.length),
                    height: _pictureSize(photos.length),
                  ),
              ],
            ),
          )
        else
          NBubble(
            unsent.words,
            by: Speaker.customer,
            pending: true,
            spoken: request.input?.isSpoken ?? false,
            icon: request.kind == MessageKind.location ? NIcons.pin : null,
          ),
        if (unsent.failure case final failure?) ...[
          // Without an answer the button says everything; a refusal has a reason.
          if (failure is Refused)
            Padding(
              padding: const EdgeInsets.only(top: Space.x1),
              child: Text(
                context.explain(failure),
                textAlign: TextAlign.end,
                style: context.type.small.copyWith(color: context.colors.bad),
              ),
            ),
          Semantics(
            liveRegion: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                NButton.bare(
                  words.messageNotSent,
                  size: ButtonSize.small,
                  icon: NIcons.refresh,
                  danger: true,
                  onPressed: notifier.trySending,
                ),
                NRound(NIcons.close, label: words.remove, onPressed: () => notifier.forget(unsent.id)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Nida has heard it and thinks.
class _Thinking extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Semantics(
      label: context.words.voiceThinking,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: Space.x2),
        decoration: BoxDecoration(
          color: context.colors.seaMist,
          borderRadius: const BorderRadiusDirectional.only(
            topStart: Radius.circular(Radii.bubble),
            topEnd: Radius.circular(Radii.bubble),
            bottomEnd: Radius.circular(Radii.bubble),
            bottomStart: Radius.circular(Radii.tail),
          ),
        ),
        child: const RollingDot(size: 26),
      ),
    ),
  );
}

/// What can be tapped instead of saying it.
class SuggestionChips extends StatelessWidget {
  const new(this.suggestions, {required this.onPressed, this.flat = false, this.locale, super.key});

  final List<Suggestion> suggestions;
  final ValueChanged<Suggestion> onPressed;

  /// In the panel, where a shadow would have nothing to lie on.
  final bool flat;

  /// The language of the words, when it is not the one of the page.
  final Locale? locale;

  @override
  Widget build(BuildContext context) => NChips(
    children: [
      for (final it in suggestions)
        NChip(it.label, icon: iconOfSuggestion(it), flat: flat, locale: locale, onPressed: () => onPressed(it)),
    ],
  );
}

/// The same in one row that scrolls to the side: on a phone the height belongs to what is said.
class SuggestionRow extends StatelessWidget {
  const new(this.suggestions, {required this.onPressed, required this.side, this.locale, super.key});

  final List<Suggestion> suggestions;
  final ValueChanged<Suggestion> onPressed;

  /// Free at both ends.
  final double side;
  final Locale? locale;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    padding: EdgeInsets.symmetric(horizontal: side),
    child: Row(
      children: [
        for (final (i, it) in suggestions.indexed) ...[
          if (i > 0) const SizedBox(width: Space.x2),
          NChip(it.label, icon: iconOfSuggestion(it), locale: locale, onPressed: () => onPressed(it)),
        ],
      ],
    ),
  );
}
