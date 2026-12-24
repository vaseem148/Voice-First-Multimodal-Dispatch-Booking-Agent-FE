import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/talk/messages.dart';
import 'package:nida_app/features/talk/stage.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/earlier_talks.dart';
import 'package:nida_app/state/talk.dart';

/// A conversation as it was, to be read. Whoever wants to say something more goes to Nida.
class EarlierTalkPage extends ConsumerWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final talk = ref.watch(earlierTalkProvider(id));
    return Title(
      title: '${words.conversation} · ${words.appName}',
      color: context.colors.land,
      child: switch (talk) {
        AsyncValue(:final value?) => _Talk(value),
        AsyncValue(:final Failure error?) => FailureView(
          error,
          onTryAgain: () => ref.invalidate(earlierTalkProvider(id)),
        ),
        _ => const _Loading(),
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.phone),
    child: NLate(
      child: NBones(
        label: context.words.loading,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.x4,
          children: [
            NBone(width: 220, height: 30),
            Align(alignment: AlignmentDirectional.centerEnd, child: NBone(width: 230, height: 46)),
            Align(alignment: AlignmentDirectional.centerStart, child: NBone(width: 280, height: 64)),
            Align(alignment: AlignmentDirectional.centerEnd, child: NBone(width: 160, height: 46)),
          ],
        ),
      ),
    ),
  );
}

class _Talk extends StatelessWidget {
  const new(this.talk);

  final Talk talk;

  /// Nobody listens and nobody speaks here.
  static const _quiet = VoiceView(phase: VoicePhase.idle, label: '', caption: '');

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final conversation = talk.conversation;
    final colors = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.phone, Space.x2, Space.phone, Space.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      conversation.summary == null ? words.conversation : context.local(conversation.summary!),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.title,
                    ),
                  ),
                  const SizedBox(height: Space.x1),
                  Text(
                    context.two(format.day(conversation.startedAt), format.time(conversation.startedAt)),
                    style: context.type.small.copyWith(color: colors.inkSoft).tabular,
                  ),
                ],
              ),
            ),
            const NLine(),
            Expanded(
              child: TalkList(
                talk,
                // Nothing is being said now, so there is no large sentence either: everything is a bubble.
                isPhone: false,
                voice: _quiet,
                onCorrect: (_, _) {},
                onSuggestion: (_) {},
                padding: const EdgeInsets.fromLTRB(Space.phone, Space.x2, Space.phone, Space.x5),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.land,
                border: Border(top: BorderSide(color: colors.line)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.phone, Space.x3, Space.phone, Space.x4),
                  child: NButton.sun(
                    words.talkToNida,
                    icon: NIcons.mic,
                    size: ButtonSize.large,
                    expand: true,
                    onPressed: () => context.open(Paths.talk),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
