import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/photo.dart';
import 'package:nida_app/features/desk/writer.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_talk.dart';
import 'package:nida_app/state/talk.dart' show Aloud;

/// Null for words in the language of the page.
Locale? _other(BuildContext context, Language language) => language == context.language ? null : Locale(language.code);

/// Who answers a customer now, seen by the one who has the page open.
enum _Answers { nida, me, colleague, nobody }

/// A conversation: what Nida has understood, every word, which tools she has called and what came out, and the place to take over and to give it back.
class TalkPanel extends ConsumerStatefulWidget {
  const new(this.id, {required this.onClose, required this.onJob, super.key});

  final String id;
  final VoidCallback onClose;

  /// Opens the booking that came out of it.
  final ValueChanged<String> onJob;

  @override
  ConsumerState<TalkPanel> createState() => _TalkPanelState();
}

class _TalkPanelState extends ConsumerState<TalkPanel> with Doing {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _originals = true;

  DeskTalkState get _talk => ref.read(deskTalkProvider(widget.id).notifier);

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _takeOver({bool force = false}) async {
    if (await act('take', () => _talk.takeOver(force: force))) _focus.requestFocus();
  }

  Future<void> _takeFrom(String name) async {
    final words = context.words;
    final sure = await showNDialog<bool>(
      context,
      title: words.otherAnswers(name),
      answers: [
        NAnswer(words.takeFrom(name), true, look: ButtonLook.ink),
        NAnswer(words.close, false),
      ],
    );
    if (sure ?? false) await _takeOver(force: true);
  }

  Future<void> _handBack() async {
    final note = await showNSheet<String>(
      context,
      title: context.words.handBack,
      width: 460,
      builder: (context) => const _HandBackNote(),
    );
    if (note != null) await act('back', () => _talk.handBack(note));
  }

  Future<void> _everybodyIsSafe() async {
    final words = context.words;
    final safe = await showNDialog<bool>(
      context,
      title: words.everyoneSafeAsk,
      text: words.everyoneSafeText,
      answers: [
        NAnswer(words.everyoneSafe, true, look: ButtonLook.ink),
        NAnswer(words.close, false),
      ],
    );
    if (safe ?? false) await act('safe', _talk.everybodyIsSafe);
  }

  void _send(Conversation conversation) {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    _focus.requestFocus();
    unawaited(_talk.send(text, conversation.language));
  }

  void _put(String sentence) {
    _text
      ..text = sentence
      ..selection = TextSelection.collapsed(offset: sentence.length);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final talk = ref.watch(deskTalkProvider(widget.id));
    // The board knows who it is before the conversation itself has been read.
    final conversation = talk.conversation ?? ref.watch(boardProvider.select((now) => now.board?.talks[widget.id]));
    if (conversation == null || talk.conversation == null) {
      final failure = talk.failure;
      return DeskPanel(
        title: conversation == null ? words.conversation : context.local(conversation.customer.name),
        onClose: widget.onClose,
        child: failure != null
            ? FailureView(failure, onTryAgain: _talk.load)
            : NBones(label: words.loading, child: const _LogBones()),
      );
    }
    final me = ref.watch(sessionProvider)?.id;
    final person = conversation.dispatcher;
    final answers = conversation.status == ConversationStatus.closed
        ? _Answers.nobody
        : conversation.handler != ConversationHandler.dispatcher
        ? _Answers.nida
        : person == null || person.id == me
        ? _Answers.me
        : _Answers.colleague;
    final phone = conversation.customer.phone;
    final translated = talk.messages.any((it) => it.language != context.language && it.altText != null);
    return DeskPanel(
      title: context.local(conversation.customer.name),
      onClose: widget.onClose,
      subtitle: Text(switch (answers) {
        _Answers.nida => words.nidaAnswers,
        _Answers.me => switch (talk.takenAt) {
          final since? => words.youAnswerSince(context.format.time24(since)),
          null => words.youAnswer,
        },
        _Answers.colleague => words.otherAnswers(context.local(person!.name)),
        _Answers.nobody => words.conversationEnded,
      }),
      trailing: phone == null
          ? null
          : NRound(
              NIcons.phoneCall,
              label: words.callPerson(context.local(conversation.customer.name)),
              look: RoundLook.ink,
              onPressed: () => callNumber(context, phone),
            ),
      below: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (conversation.safety.state == SafetyState.emergency)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: _DangerStrip(
                conversation.safety,
                busy: doing == 'safe',
                onSafe: answers == _Answers.nobody ? null : _everybodyIsSafe,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: _Known(conversation, onJob: widget.onJob),
          ),
          if (translated)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, end: 14),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _OriginalsSwitch(on: _originals, onChanged: (on) => setState(() => _originals = on)),
              ),
            ),
        ],
      ),
      foot: _Foot(
        conversation: conversation,
        answers: answers,
        text: _text,
        focus: _focus,
        doing: doing,
        failure: failure,
        onTake: _takeOver,
        onTakeFrom: () => _takeFrom(context.local(person!.name)),
        onHandBack: _handBack,
        onSend: () => _send(conversation),
        onSentence: _put,
      ),
      child: _Log(
        talk: talk,
        originals: _originals,
        onEarlier: _talk.earlier,
        onAgain: _talk.sendAgain,
        onForget: _talk.forget,
        onJob: widget.onJob,
      ),
    );
  }
}

/// Smoke or fire, reported at 18:04.
class _DangerStrip extends StatelessWidget {
  const new(this.safety, {required this.busy, required this.onSafe});

  final Safety safety;
  final bool busy;
  final VoidCallback? onSafe;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final since = safety.since;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 10, 8),
      decoration: BoxDecoration(color: colors.badField, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          NIcon(iconOfDanger(safety.kind), size: 20, tone: IconTone.fill, color: colors.onBad),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              since == null
                  ? context.dangerOf(safety.kind)
                  : words.reportedAt(context.dangerOf(safety.kind), context.format.time24(since)),
              style: context.type.strong.copyWith(fontSize: 14, color: colors.onBad),
            ),
          ),
          if (onSafe case final onSafe?) ...[
            const SizedBox(width: Space.x2),
            NButton(words.everyoneSafe, look: ButtonLook.white, size: ButtonSize.small, busy: busy, onPressed: onSafe),
          ],
        ],
      ),
    );
  }
}

/// What Nida has understood so far, and what she does not know yet.
class _Known extends StatelessWidget {
  const new(this.conversation, {required this.onJob});

  final Conversation conversation;
  final ValueChanged<String> onJob;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final understood = conversation.understood;
    final missing = understood.missing;
    final phone = conversation.customer.phone;
    final destination = understood.destination;
    final booking = conversation.booking;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Facts([
          if (understood.service case final service?)
            Fact(iconOfService(service), context.local(service.name))
          else
            Fact(NIcons.wrench, words.serviceUnknown, missing: true),
          if (understood.place case final place?)
            Fact(NIcons.pin, context.placeOf(place))
          else
            Fact(NIcons.pin, words.placeUnknown, missing: true),
          if (destination != null)
            Fact(NIcons.target, context.placeOf(destination))
          else if (missing.contains(Slot.destination))
            Fact(NIcons.target, words.destinationUnknown, missing: true),
          if (understood.when case final wish?) Fact(NIcons.clock, _when(context, wish)),
          if (phone != null) Fact(NIcons.phone, phone, ltr: true),
          Fact(NIcons.language, conversation.language == Language.ar ? words.speaksArabic : words.speaksEnglish),
        ]),
        if (booking != null) ...[
          const SizedBox(height: 7),
          _Line(
            icon: NIcons.check,
            text: '${booking.code}  ${context.jobState(booking.state)}',
            onPressed: () => onJob(booking.id),
          ),
        ],
      ],
    );
  }

  static String _when(BuildContext context, When wish) {
    final start = wish.windowStart;
    final end = wish.windowEnd;
    if (wish.kind == BookingKind.urgent) return context.words.asSoonAsPossible;
    if (start == null) return wish.day == null ? context.words.missingWhen : context.format.date(wish.day!);
    return end == null
        ? '${context.format.dayShort(start)} ${context.format.time24(start)}'
        : '${context.format.dayShort(start)} ${context.format.window24(start, end)}';
  }
}

class _Line extends StatelessWidget {
  const new({required this.icon, required this.text, required this.onPressed});

  final NIconData icon;
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    link: true,
    radius: 14,
    label: text,
    builder: (context, state) => Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: Color.alphaBlend(context.colors.ink.withValues(alpha: state.hovered ? .06 : 0), context.colors.seaMist),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          NIcon(icon, size: 18),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(text, style: context.type.small.copyWith(fontWeight: FontWeight.w600)),
          ),
          const NIcon(NIcons.forward, size: 16),
        ],
      ),
    ),
  );
}

class _OriginalsSwitch extends StatelessWidget {
  const new({required this.on, required this.onChanged});

  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!on),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.words.showOriginals,
            style: context.type.small.copyWith(fontWeight: FontWeight.w600, color: context.colors.inkSoft),
          ),
          Transform.scale(
            scale: .78,
            child: Switch(value: on, onChanged: onChanged),
          ),
        ],
      ),
    ),
  );
}

/// Everything that was said, the newest at the lower edge, and between the words what Nida did.
class _Log extends StatelessWidget {
  const new({
    required this.talk,
    required this.originals,
    required this.onEarlier,
    required this.onAgain,
    required this.onForget,
    required this.onJob,
  });

  final DeskTalk talk;
  final bool originals;
  final Future<void> Function() onEarlier;
  final ValueChanged<Unsent> onAgain;
  final ValueChanged<Unsent> onForget;
  final ValueChanged<String> onJob;

  @override
  Widget build(BuildContext context) {
    final tools = <int, List<ToolCall>>{};
    for (final tool in talk.tools) {
      (tools[tool.afterSeq] ??= []).add(tool);
    }
    final rows = <Widget>[
      for (final message in talk.messages) ...[
        _Said(message, originals: originals, onJob: onJob, key: ValueKey(message.id)),
        // They were called because of this message, and lead to the next one.
        for (final tool in tools[message.seq] ?? const <ToolCall>[]) _ToolLine(tool, key: ValueKey(tool.id)),
      ],
      if (talk.writing case final writing?)
        _Bubble(text: writing.text, by: Speaker.nida, language: writing.language, key: const ValueKey('writing')),
      for (final it in talk.unsent)
        _UnsentBubble(it, onAgain: () => onAgain(it), onForget: () => onForget(it), key: ValueKey(it.clientId)),
    ].reversed.toList();
    return ShaderMask(
      // The words go out at the upper edge instead of being cut.
      shaderCallback: (area) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00000000), Color(0xFF000000)],
      ).createShader(Rect.fromLTWH(0, 0, area.width, 26)),
      blendMode: BlendMode.dstIn,
      child: ListView.separated(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(18, 26, 18, 14),
        itemCount: rows.length + (talk.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => index < rows.length ? rows[index] : _Earlier(onEarlier),
      ),
    );
  }
}

class _Earlier extends StatefulWidget {
  const new(this.load);

  final Future<void> Function() load;

  @override
  State<_Earlier> createState() => _EarlierState();
}

class _EarlierState extends State<_Earlier> with Doing {
  @override
  Widget build(BuildContext context) => failure != null
      ? FailureNote(failure!, again: () => act('earlier', widget.load))
      : Center(
          child: NButton.mist(
            context.words.showMore,
            size: ButtonSize.small,
            busy: doing != null,
            onPressed: () => act('earlier', widget.load),
          ),
        );
}

/// One message with everything that belongs to it.
class _Said extends StatelessWidget {
  const new(this.message, {required this.originals, required this.onJob, super.key});

  final Message message;
  final bool originals;
  final ValueChanged<String> onJob;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final message = this.message;
    if (message.card?.handover case final handover?) {
      final name = switch (handover.name) {
        final name? => context.local(name),
        null => words.roleDispatcher,
      };
      final time = format.time24(message.createdAt);
      return _Between(
        icon: handover.state == HandoverState.left ? NIcons.handBack : NIcons.takeover,
        text: switch (handover.state) {
          HandoverState.joined => words.joinedAt(name, time),
          HandoverState.left => words.handedBackAt(name, time),
          HandoverState.asked || HandoverState.other => words.handoverAsked,
        },
      );
    }
    final by = speakerOf(message.author);
    final own = by == Speaker.customer;
    final under = <Widget>[
      if (message.photos.isNotEmpty)
        Wrap(spacing: Space.x2, runSpacing: Space.x2, children: [for (final photo in message.photos) DeskPhoto(photo)]),
      if (message.card?.quote case final quote?)
        _Quiet(
          icon: NIcons.price,
          text: [
            context.local(quote.service.name),
            if (quote.kind == BookingKind.urgent && quote.promiseMin != null)
              words.withinTime(format.duration(Duration(minutes: quote.promiseMin!)))
            else
              '${format.dayShort(quote.windowStart)} ${format.window24(quote.windowStart, quote.windowEnd)}',
            format.money(quote.totalFils),
          ].join(context.comma),
        ),
      if (message.card?.booking case final booking?)
        _Quiet(
          icon: NIcons.check,
          text: '${booking.code}  ${context.jobState(booking.state)}',
          onPressed: () => onJob(booking.id),
        ),
    ];
    return Column(
      crossAxisAlignment: own ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (message.text.isNotEmpty)
          _Bubble(
            text: originals || message.altText == null || message.language == context.language
                ? message.text
                : message.altText!,
            below: originals && message.language != context.language ? message.altText : null,
            by: by,
            language: originals || message.altText == null ? message.language : context.language,
            spoken: message.input?.isSpoken ?? false,
            name: by == Speaker.person && message.authorName != null ? context.local(message.authorName!) : null,
          )
        else if (message.location != null)
          _Quiet(icon: NIcons.pin, text: words.place),
        for (final widget in under) Padding(padding: const EdgeInsets.only(top: 6), child: widget),
      ],
    );
  }
}

/// Words, in the direction in which they are read, and below them what they mean.
class _Bubble extends StatelessWidget {
  const new({
    required this.text,
    required this.by,
    required this.language,
    this.below,
    this.spoken = false,
    this.name,
    super.key,
  });

  final String text;
  final String? below;
  final Speaker by;
  final Language language;
  final bool spoken;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final own = by == Speaker.customer;
    return Column(
      crossAxisAlignment: own ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        NBubble(text, by: by, spoken: spoken, name: name, locale: _other(context, language)),
        if (below case final below?)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
            child: Text(
              below,
              textAlign: own ? TextAlign.end : TextAlign.start,
              style: context.type.small.copyWith(color: context.colors.inkSoft),
            ),
          ),
      ],
    );
  }
}

class _UnsentBubble extends StatelessWidget {
  const new(this.it, {required this.onAgain, required this.onForget, super.key});

  final Unsent it;
  final VoidCallback onAgain;
  final VoidCallback onForget;

  @override
  Widget build(BuildContext context) {
    final failure = it.failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NBubble(it.text, by: Speaker.person, pending: failure == null, locale: _other(context, it.language)),
        if (failure != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    context.explain(failure),
                    style: context.type.small.copyWith(fontWeight: FontWeight.w600, color: context.colors.bad),
                  ),
                ),
              ),
              NButton.bare(context.words.remove, size: ButtonSize.small, onPressed: onForget),
              NButton.bare(context.words.tryAgain, size: ButtonSize.small, danger: true, onPressed: onAgain),
            ],
          ),
        ],
      ],
    );
  }
}

/// Somebody joined, or gave the conversation back.
class _Between extends StatelessWidget {
  const new({required this.icon, required this.text});

  final NIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      NIcon(icon, size: 18, color: context.colors.inkSoft),
      const SizedBox(width: 7),
      Flexible(
        child: Text(
          text,
          style: context.type.small.copyWith(fontWeight: FontWeight.w600, color: context.colors.inkSoft),
        ),
      ),
    ],
  );
}

/// What Nida showed under her words, in one line.
class _Quiet extends StatelessWidget {
  const new({required this.icon, required this.text, this.onPressed});

  final NIconData icon;
  final String text;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final line = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NIcon(icon, size: 16, color: context.colors.inkSoft),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: context.type.small.copyWith(fontWeight: FontWeight.w600, color: context.colors.inkSoft),
          ),
        ),
        if (onPressed != null) NIcon(NIcons.forward, size: 16, color: context.colors.inkSoft),
      ],
    );
    if (onPressed == null) return Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: line);
    return Pressable(
      onPressed: onPressed,
      link: true,
      label: text,
      builder: (context, state) =>
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4), child: line),
    );
  }
}

/// Which tool was called, what came out, and how long it took. A tap shows everything that went in and came back.
class _ToolLine extends StatelessWidget {
  const new(this.tool, {super.key});

  final ToolCall tool;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.type.small.copyWith(fontSize: 12.5, color: colors.inkSoft);
    final outcome = tool.ok ? outcomeOfTool(context, tool) : context.toolProblem(tool.errorCode);
    final took = '${context.format.number(tool.durationMs)} ${context.words.millisecondsShort}';
    return Pressable(
      onPressed: () =>
          showNSheet<void>(context, title: tool.name, width: 560, builder: (context) => _ToolDetails(tool)),
      radius: 10,
      touch: 0,
      label: '${tool.name}, $outcome, $took',
      builder: (context, state) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        decoration: BoxDecoration(
          color: colors.ink.withValues(alpha: state.hovered ? .05 : 0),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(shape: BoxShape.circle, color: tool.ok ? colors.seaDeep : colors.bad),
            ),
            const SizedBox(width: Space.x2),
            Ltr(
              tool.name,
              style: style.copyWith(fontWeight: FontWeight.w700, color: colors.ink),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                outcome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tool.ok ? style : style.copyWith(color: colors.bad, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: Space.x2),
            Text(took, style: style.tabular),
          ],
        ),
      ),
    );
  }
}

/// What a tool gave back, in a few words. The names of the server are English and Arabic; what a tool works with are codes, which are the same for everybody.
String outcomeOfTool(BuildContext context, ToolCall tool) {
  final words = context.words;
  final format = context.format;
  final result = tool.result;
  String code(Object? value) => '\u2066$value\u2069';
  List<Json> list(String key) => switch (result[key]) {
    final List<dynamic> items => items.whereType<Json>().toList(),
    _ => const [],
  };
  switch (tool.name) {
    case 'find_service':
      final first = list('services').firstOrNull;
      return first == null ? words.toolNotFound : code(first['code']);
    case 'locate':
      final places = list('places');
      return places.isEmpty ? words.toolNotFound : code(places.map((place) => place['place']).join(', '));
    case 'check_availability':
      if (result['soonest'] case {'promise_min': final int minutes}) {
        return words.withinTime(format.duration(Duration(minutes: minutes)));
      }
      return words.windowsFound(list('windows').length, format.number(list('windows').length));
    case 'quote' || 'reschedule':
      if (result['total_dirhams'] case final num total) return format.money((total * 100).round());
    case 'create_booking':
      if (result['booking'] case {'code': final String booking}) return code(booking);
    case 'cancel':
      if (result['cancelled'] == true) return words.stateCancelled;
      if (result['fee_dirhams'] case final num fee) return words.feeOf(format.money((fee * 100).round()));
    case 'booking_status':
      final bookings = list('bookings');
      return bookings.isEmpty ? words.toolNotFound : code(bookings.map((it) => it['code']).join(', '));
    case 'add_note':
      return words.saved;
    case 'escalate_to_human':
      return context.needOf(HumanReason.read(tool.arguments['reason']));
    case 'report_emergency':
      return context.dangerOf(EmergencyKind.read(tool.arguments['kind']));
  }
  return words.done;
}

class _ToolDetails extends StatelessWidget {
  const new(this.tool);

  final ToolCall tool;

  static const _pretty = JsonEncoder.withIndent('  ');

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, value) in [
          (words.toolArguments, tool.arguments),
          (words.toolResult, tool.ok ? tool.result : {'error': tool.errorCode, ...tool.result}),
        ]) ...[
          Text(title, style: context.type.small.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: Space.x4),
            decoration: BoxDecoration(color: context.colors.sunken, borderRadius: BorderRadius.circular(Radii.field)),
            child: SelectionArea(
              child: Text(
                _pretty.convert(value),
                textDirection: TextDirection.ltr,
                style: context.type.small.copyWith(height: 1.5),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The lower edge: taking over, or writing and giving back.
class _Foot extends StatelessWidget {
  const new({
    required this.conversation,
    required this.answers,
    required this.text,
    required this.focus,
    required this.doing,
    required this.failure,
    required this.onTake,
    required this.onTakeFrom,
    required this.onHandBack,
    required this.onSend,
    required this.onSentence,
  });

  final Conversation conversation;
  final _Answers answers;
  final TextEditingController text;
  final FocusNode focus;
  final Object? doing;
  final Failure? failure;
  final VoidCallback onTake;
  final VoidCallback onTakeFrom;
  final VoidCallback onHandBack;
  final VoidCallback onSend;
  final ValueChanged<String> onSentence;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failure case final failure?) ...[FailureNote(failure), const SizedBox(height: Space.x2)],
          ...switch (answers) {
            _Answers.nida => [
              NButton(words.takeOver, icon: NIcons.takeover, expand: true, busy: doing == 'take', onPressed: onTake),
            ],
            _Answers.colleague => [
              NButton.mist(
                words.takeFrom(context.local(conversation.dispatcher!.name)),
                icon: NIcons.takeover,
                expand: true,
                busy: doing == 'take',
                onPressed: onTakeFrom,
              ),
            ],
            _Answers.me => [
              _Sentences(conversation, onChosen: onSentence),
              const SizedBox(height: 10),
              Writer(
                label: words.messageAsPerson,
                hint: conversation.language == Language.ar ? words.writeInArabic : words.writeInEnglish,
                direction: directionOf(Locale(conversation.language.code)),
                text: text,
                focus: focus,
                onSend: onSend,
              ),
              const SizedBox(height: 10),
              NButton.mist(
                words.handBack,
                size: ButtonSize.small,
                icon: NIcons.handBack,
                expand: true,
                busy: doing == 'back',
                onPressed: onHandBack,
              ),
            ],
            _Answers.nobody => [
              if (conversation.outcome case final outcome?)
                Row(
                  children: [
                    NBadge(context.outcomeOf(outcome)),
                    const SizedBox(width: Space.x2),
                    if (conversation.summary case final summary?)
                      Expanded(
                        child: Text(
                          context.local(summary),
                          style: context.type.small.copyWith(color: context.colors.inkSoft),
                        ),
                      ),
                  ],
                ),
            ],
          },
        ],
      ),
    );
  }
}

/// Two or three sentences that fit now. They stand here in our language and go into the field in the language of the customer.
class _Sentences extends StatelessWidget {
  const new(this.conversation, {required this.onChosen});

  final Conversation conversation;
  final ValueChanged<String> onChosen;

  @override
  Widget build(BuildContext context) {
    final danger = conversation.safety.state == SafetyState.emergency;
    final theirs = lookupWords(Locale(conversation.language.code));
    final ours = context.words;
    List<String> sentences(Words words, {required bool arabic}) {
      final number = arabicOrNot(_numberFor(conversation.safety.kind), arabic: arabic);
      return [
        if (danger) words.sayCalled(number),
        if (danger || conversation.understood.place == null) words.sayWhere,
        if (danger) words.sayOutside else words.sayMoment,
        if (!danger) words.sayCallYou,
      ];
    }

    final labels = sentences(ours, arabic: context.isArabic);
    final texts = sentences(theirs, arabic: conversation.language == Language.ar);
    return SizedBox(
      height: 36 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) => NChip(labels[index], flat: true, onPressed: () => onChosen(texts[index])),
      ),
    );
  }

  /// Whom one calls in Dubai.
  static String _numberFor(EmergencyKind? kind) => switch (kind) {
    EmergencyKind.fire || EmergencyKind.gas => '997',
    EmergencyKind.medical => '998',
    EmergencyKind.crime || EmergencyKind.other || null => '999',
  };
}

/// Digits as they are written in the language.
String arabicOrNot(String digits, {required bool arabic}) =>
    arabic ? String.fromCharCodes([for (final unit in digits.codeUnits) unit - 0x30 + 0x660]) : digits;

class _HandBackNote extends StatefulWidget {
  const new();

  @override
  State<_HandBackNote> createState() => _HandBackNoteState();
}

class _HandBackNoteState extends State<_HandBackNote> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NField(
          label: words.handBackNote,
          help: words.handBackNoteExample,
          controller: _note,
          autofocus: true,
          maxLines: 3,
          maxLength: 300,
        ),
        const SizedBox(height: Space.x4),
        NButton(
          words.handBack,
          icon: NIcons.handBack,
          expand: true,
          onPressed: () => Navigator.of(context).pop(_note.text.trim()),
        ),
      ],
    );
  }
}

class _LogBones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(18, 8, 18, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: NBone(height: 40)),
            SizedBox(width: 7),
            Expanded(child: NBone(height: 40)),
          ],
        ),
        SizedBox(height: 7),
        Row(
          children: [
            Expanded(child: NBone(height: 40)),
            SizedBox(width: 7),
            Expanded(child: NBone(height: 40)),
          ],
        ),
        Spacer(),
        Align(alignment: AlignmentDirectional.centerStart, child: NBone(width: 240, height: 44)),
        SizedBox(height: 10),
        Align(alignment: AlignmentDirectional.centerEnd, child: NBone(width: 200, height: 44)),
        SizedBox(height: 10),
        Align(alignment: AlignmentDirectional.centerStart, child: NBone(width: 280, height: 66)),
      ],
    ),
  );
}
