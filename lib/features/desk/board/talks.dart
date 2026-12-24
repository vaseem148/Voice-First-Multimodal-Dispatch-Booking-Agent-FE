import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/desk_alarm.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/promises.dart';
import 'package:nida_app/features/desk/board/steady_list.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';

/// Everybody who is talking to Nida now: who is in danger, who needs a person, then all others by their last words.
class TalkingNow extends StatelessWidget {
  const new({required this.board, required this.onOpen, this.openId, this.legend = true, this.bottom = 0, super.key});

  /// Null while it is loading.
  final DeskBoard? board;
  final ValueChanged<Conversation> onOpen;
  final String? openId;

  /// What the colours of the strokes mean.
  final bool legend;
  final double bottom;

  /// Who needs a person stands above the others.
  static List<Conversation> sorted(DeskBoard board) =>
      board.talks.values.where((talk) => talk.safety.state != SafetyState.emergency).toList()..sort((a, b) {
        if (a.needsHuman != b.needsHuman) return a.needsHuman ? -1 : 1;
        final last = b.lastMessageAt.compareTo(a.lastMessageAt);
        return last != 0 ? last : a.id.compareTo(b.id);
      });

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final board = this.board;
    final dangers = board?.emergencies ?? const [];
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColumnHead(
            title: words.talkingNow,
            count: board?.talks.length,
            trailing: legend ? const _StrokeLegend() : null,
          ),
          DangerBoxes(dangers, height: constraints.maxHeight * .6, onOpen: onOpen),
          Expanded(
            child: board == null
                ? const _TalkBones()
                : SteadyList(
                    items: sorted(board),
                    about: dangers.length,
                    padding: EdgeInsets.only(bottom: bottom + Space.x2),
                    empty: dangers.isNotEmpty
                        ? null
                        : NEmpty(title: words.talksEmpty, text: words.talksEmptyText, icon: NIcons.chats),
                    builder: (context, talk, _) =>
                        TalkRow(talk, selected: talk.id == openId, onOpen: () => onOpen(talk)),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Everybody who is in danger, above whatever list stands below. Where there are many they scroll, and the list still has its room.
class DangerBoxes extends StatelessWidget {
  const new(this.talks, {required this.height, required this.onOpen, super.key});

  final List<Conversation> talks;
  final double height;
  final ValueChanged<Conversation> onOpen;

  @override
  Widget build(BuildContext context) => talks.isEmpty
      ? const SizedBox.shrink()
      : AtMost(
          height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final talk in talks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DangerBox(talk, onOpen: () => onOpen(talk), key: ValueKey(talk.id)),
                  ),
              ],
            ),
          ),
        );
}

class _StrokeLegend extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (color, word) in [
            (colors.ink, words.columnCustomer),
            (colors.seaDeep, words.appName),
            (colors.sun, words.us),
          ])
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 12,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(width: 5),
                  Text(word, style: context.type.tiny.copyWith(fontSize: 12, color: colors.inkSoft)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A conversation in one row: who, what is going on, who talks how much, and the last words.
class TalkRow extends ConsumerWidget {
  const new(this.talk, {required this.onOpen, this.selected = false, super.key});

  final Conversation talk;
  final VoidCallback onOpen;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final colors = context.colors;
    final type = context.type;
    final last = talk.lastMessage;
    final said = last == null ? null : context.saying(text: last.text, altText: last.altText, language: last.language);
    final name = context.local(talk.customer.name);
    final (label, look, icon) = goingOn(context, talk, me: ref.watch(sessionProvider)?.id);
    return Pressable(
      onPressed: onOpen,
      link: true,
      selected: selected ? true : null,
      radius: 12,
      touch: 0,
      label: [name, label, ?said?.text].join(context.comma),
      builder: (context, state) => AnimatedContainer(
        duration: Motion.quick,
        color: colors.ink.withValues(
          alpha: selected
              ? .07
              : state.pressed
              ? .08
              : state.hovered
              ? .04
              : 0,
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.strong.copyWith(fontSize: 15),
                  ),
                ),
                if (talk.channel == ConversationChannel.whatsapp) ...[
                  const SizedBox(width: 6),
                  NIcon(NIcons.chat, size: 16, color: colors.inkSoft, label: words.channelWhatsapp),
                ],
                if (talk.language != context.language) ...[const SizedBox(width: 6), LanguageMark(talk.language)],
                const SizedBox(width: Space.x2),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 206),
                    child: NBadge(label, look: look, icon: icon),
                  ),
                ),
              ],
            ),
            if (talk.voiceprint.isNotEmpty)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: VoicePrint(strokes: talk.strokes, label: ''),
              ),
            if (said != null && said.text.isNotEmpty)
              Text(
                said.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                locale: said.locale,
                textDirection: directionOf(said.locale),
                style: type.small.copyWith(color: colors.inkSoft),
              ),
          ],
        ),
      ),
    );
  }
}

/// What is going on in a conversation, in two or three words.
(String, BadgeLook, NIconData?) goingOn(BuildContext context, Conversation talk, {required String? me}) {
  final words = context.words;
  if (talk.needsHuman) return (context.needOf(talk.needsHumanReason), BadgeLook.warn, NIcons.takeover);
  if (talk.handler == ConversationHandler.dispatcher) {
    final person = talk.dispatcher;
    final own = person == null || person.id == me;
    return (own ? words.youAnswer : words.otherAnswers(context.local(person.name)), BadgeLook.good, NIcons.takeover);
  }
  if (talk.booking case final booking?) return (context.jobState(booking.state), BadgeLook.plain, NIcons.check);
  if (talk.openQuoteId != null) return (words.goingQuote, BadgeLook.plain, NIcons.price);
  return switch (talk.understood.missing.firstOrNull) {
    Slot.service => (words.goingService, BadgeLook.plain, NIcons.question),
    Slot.place => (words.goingPlace, BadgeLook.plain, NIcons.pin),
    Slot.destination => (words.goingDestination, BadgeLook.plain, NIcons.target),
    Slot.when => (words.goingWhen, BadgeLook.plain, NIcons.clock),
    Slot.confirmation || Slot.other || null => (words.goingTalks, BadgeLook.plain, NIcons.chat),
  };
}

/// "AR" or "EN": this conversation is in the other language.
class LanguageMark extends StatelessWidget {
  const new(this.language, {super.key});

  final Language language;

  @override
  Widget build(BuildContext context) => Semantics(
    label: language == Language.ar ? context.words.speaksArabic : context.words.speaksEnglish,
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.colors.lineStrong, width: 1.2),
      ),
      child: Text(
        language.code.toUpperCase(),
        textDirection: TextDirection.ltr,
        style: context.type.tiny.copyWith(fontSize: 11, height: 1.4, letterSpacing: 0, color: context.colors.inkSoft),
      ),
    ),
  );
}

/// What somebody in danger has said. The list has only the last words of a conversation, and those are already the answer.
final FutureProviderFamily<Message?, String> _cryProvider = FutureProvider.autoDispose.family((ref, id) async {
  final detail = await ref.watch(apiProvider).getConversation(id: id);
  final messages = detail.messages;
  final answer = messages.indexWhere((message) => message.card?.type == CardType.emergency);
  return messages
      .take(answer < 0 ? messages.length : answer)
      .where((message) => message.author == Author.customer && message.text.isNotEmpty)
      .lastOrNull;
});

/// Somebody may be in danger: their words, how long they have been waiting, and the two things that one can do.
class DangerBox extends ConsumerStatefulWidget {
  const new(this.talk, {required this.onOpen, super.key});

  final Conversation talk;
  final VoidCallback onOpen;

  @override
  ConsumerState<DangerBox> createState() => _DangerBoxState();
}

class _DangerBoxState extends ConsumerState<DangerBox> with Doing {
  Future<void> _take() async {
    final talk = widget.talk;
    try {
      await ref
          .read(apiProvider)
          .takeOver(id: talk.id, body: const TakeOverRequest(force: false))
          .then(ref.read(boardProvider.notifier).talked);
    } on Refused catch (refused) {
      // A colleague was faster: the conversation says who it is.
      if (refused.code != ProblemCode.takenByOther) rethrow;
    }
    if (mounted) widget.onOpen();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final type = context.type;
    final talk = widget.talk;
    final name = context.local(talk.customer.name);
    final phone = talk.customer.phone;
    final cry = ref.watch(_cryProvider(talk.id)).value;
    final said = cry == null ? null : context.saying(text: cry.text, altText: cry.altText, language: cry.language);
    final person = talk.dispatcher;
    final answered = talk.handler == ConversationHandler.dispatcher;
    final own = person != null && person.id == ref.watch(sessionProvider)?.id;
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(color: colors.badField, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                NIcon(iconOfDanger(talk.safety.kind), size: 20, tone: IconTone.fill, color: colors.onBad),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Text(
                    context.dangerOf(talk.safety.kind),
                    style: type.strong.copyWith(fontSize: 14, color: colors.onBad),
                  ),
                ),
                Waiting(
                  since: talk.safety.since ?? talk.lastMessageAt,
                  style: type.strong.copyWith(fontSize: 14, color: colors.onBad).tabular,
                ),
              ],
            ),
            const SizedBox(height: Space.x2),
            if (said != null)
              Text(
                words.quoted('\u2068${said.text}\u2069'),
                locale: said.locale,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: type.heading.copyWith(fontSize: 19, height: context.isArabic ? 1.45 : 1.22, color: colors.onBad),
              ),
            const SizedBox(height: 3),
            Text(
              !answered
                  ? words.waitingForPerson(name)
                  : own
                  ? words.withYou(name)
                  : words.withOther(name, context.local(person?.name ?? talk.customer.name)),
              style: type.small.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: colors.onBad),
            ),
            if (failure case final failure?) ...[const SizedBox(height: Space.x2), FailureNote(failure)],
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: NButton(
                    answered ? words.openConversation : words.takeOver,
                    look: ButtonLook.white,
                    expand: true,
                    busy: doing != null,
                    onPressed: answered ? widget.onOpen : () => act('take', _take),
                  ),
                ),
                if (phone != null) ...[
                  const SizedBox(width: Space.x2),
                  NButton(
                    words.call,
                    look: ButtonLook.whiteLine,
                    icon: NIcons.phone,
                    onPressed: () => callNumber(context, phone),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TalkBones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => NBones(
    label: context.words.loading,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      children: [
        for (var i = 0; i < 5; i++)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [NBone(width: 120), Spacer(), NBone(width: 84, height: 22)]),
                SizedBox(height: 12),
                NBone(width: 90, height: 26),
                SizedBox(height: 10),
                NBone(width: 260, height: 11),
              ],
            ),
          ),
      ],
    ),
  );
}
