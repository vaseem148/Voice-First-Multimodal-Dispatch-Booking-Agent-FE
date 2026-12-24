import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/earlier_talks.dart';

/// Everything that a customer has talked about with Nida, the newest first.
class TalksPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final talks = ref.watch(earlierTalksProvider);
    return Title(
      title: '${words.conversationsTitle} · ${words.appName}',
      color: context.colors.land,
      child: switch (talks) {
        AsyncValue(:final value?) when value.items.isEmpty => const _Nothing(),
        AsyncValue(:final value?) => _Talks(value),
        AsyncValue(:final Failure error?) => FailureView(error, onTryAgain: () => ref.invalidate(earlierTalksProvider)),
        _ => const _Loading(),
      },
    );
  }
}

class _Nothing extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: NEmpty(
          icon: NIcons.chats,
          title: context.words.conversationsEmpty,
          action: NButton.sun(context.words.talkToNida, icon: NIcons.mic, onPressed: () => context.open(Paths.talk)),
        ),
      ),
    ],
  );
}

class _Column extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.fromLTRB(Space.phone, Space.x2, Space.phone, 120 + MediaQuery.viewPaddingOf(context).bottom),
    children: [
      Semantics(header: true, child: Text(context.words.conversationsTitle, style: context.type.hero)),
      const SizedBox(height: Space.x4),
      ...children,
    ],
  );
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => _Column(
    children: [
      NLate(
        child: NBones(
          label: context.words.loading,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 4; i++)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: Space.x4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Space.x3,
                    children: [NBone(width: 140), NBone(width: 260, height: 18), NBone(width: 200, height: 34)],
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _Talks extends ConsumerStatefulWidget {
  const new(this.talks);

  final EarlierTalks talks;

  @override
  ConsumerState<_Talks> createState() => _TalksState();
}

class _TalksState extends ConsumerState<_Talks> {
  bool _busy = false;
  Failure? _failure;

  Future<void> _more() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await ref.read(earlierTalksProvider.notifier).more();
    } on Failure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Column(
    children: [
      for (final (i, talk) in widget.talks.items.indexed) ...[
        if (i > 0) const NLine(),
        _Row(talk, key: ValueKey(talk.id)),
      ],
      if (_failure case final failure?)
        Padding(
          padding: const EdgeInsets.only(top: Space.x4),
          child: Semantics(
            liveRegion: true,
            child: Text(
              context.explain(failure),
              textAlign: TextAlign.center,
              style: context.type.small.copyWith(color: context.colors.bad),
            ),
          ),
        ),
      if (widget.talks.hasMore)
        Padding(
          padding: const EdgeInsets.only(top: Space.x5),
          child: Center(
            child: NButton.mist(context.words.showMore, busy: _busy, onPressed: _busy ? null : _more),
          ),
        ),
    ],
  );
}

/// When it was, what it was about, who talked how much, and what came of it.
class _Row extends StatelessWidget {
  const new(this.talk, {super.key});

  final Conversation talk;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final date = context.two(format.dayShort(talk.startedAt), format.time(talk.startedAt));
    final last = talk.lastMessage;
    // Before there is a summary the last words tell the most.
    final said = talk.summary != null
        ? (text: context.local(talk.summary!), locale: null)
        : last == null
        ? (text: words.conversation, locale: null)
        : context.saying(text: last.text, altText: last.altText, language: last.language);
    final outcome = talk.status == ConversationStatus.open ? null : talk.outcome;
    final came = talk.status == ConversationStatus.open
        ? words.conversationOpen
        : outcome == null
        ? null
        : context.outcomeOf(outcome);
    final badge = came == null
        ? const SizedBox()
        : NBadge(
            came,
            look: switch (outcome) {
              ConversationOutcome.booked || ConversationOutcome.rescheduled => BadgeLook.good,
              ConversationOutcome.emergency => BadgeLook.bad,
              _ => BadgeLook.plain,
            },
          );
    final when = Text(date, style: context.type.small.copyWith(color: context.colors.inkSoft).tabular);
    final what = Text(
      said.text,
      locale: said.locale,
      maxLines: context.isWide ? 1 : 3,
      overflow: TextOverflow.ellipsis,
      style: context.type.strong,
    );
    final picture = VoicePrint(strokes: talk.strokes, label: '');
    return Pressable(
      radius: Radii.field,
      label: [date, said.text, ?came].join(', '),
      onPressed: () => context.open(Paths.conversation(talk.id)),
      builder: (context, state) => Container(
        padding: const EdgeInsets.symmetric(vertical: Space.x4),
        decoration: BoxDecoration(
          color: state.hovered ? context.colors.sunken : null,
          borderRadius: BorderRadius.circular(Radii.field),
        ),
        child: context.isWide
            ? Row(
                children: [
                  const SizedBox(width: Space.x3),
                  SizedBox(width: 170, child: when),
                  const SizedBox(width: Space.x4),
                  Expanded(child: what),
                  const SizedBox(width: Space.x6),
                  SizedBox(
                    width: 270,
                    child: Align(alignment: AlignmentDirectional.centerStart, child: picture),
                  ),
                  const SizedBox(width: Space.x4),
                  SizedBox(
                    width: 130,
                    child: Align(alignment: AlignmentDirectional.centerEnd, child: badge),
                  ),
                  const SizedBox(width: Space.x3),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: when),
                      const SizedBox(width: Space.x2),
                      badge,
                    ],
                  ),
                  const SizedBox(height: Space.x1),
                  what,
                  const SizedBox(height: Space.x2),
                  Align(alignment: AlignmentDirectional.centerStart, child: picture),
                ],
              ),
      ),
    );
  }
}
