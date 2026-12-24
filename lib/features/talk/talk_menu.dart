import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/talk/end.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/config.dart';
import 'package:nida_app/state/talk.dart';

/// The menu of a customer. On the page of the conversation it also ends the conversation, and says who or what gives the answers.
class TalkMenu extends ConsumerWidget {
  const new({required this.isOnTalk, required this.pages, required this.builder, super.key});

  final bool isOnTalk;
  final List<({String label, NIconData icon, String path})> pages;
  final Widget Function(BuildContext context, VoidCallback open) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final talk = isOnTalk ? ref.watch(talkProvider).value : null;
    return FrameMenu(
      pages: pages,
      extra: [
        // In a wide window the head of the panel has a cross for it.
        if (talk != null && talk.hasBegun && !talk.isClosed && !context.isWide)
          NMenuItem(words.conversationEnd, icon: NIcons.close, onPressed: () => endConversation(context, ref)),
      ],
      onAbout: ref.watch(configProvider.select((config) => config.value?.demo ?? false)) ? () => _tell(context) : null,
      note: switch (talk?.conversation.brain) {
        null => null,
        Brain.claude => words.brainClaude,
        _ => words.brainRules,
      },
      builder: builder,
    );
  }

  /// What is real here and what is not, and how to see the other side of it.
  void _tell(BuildContext context) => unawaited(
    showNSheet<void>(
      context,
      title: context.words.aboutDemo,
      width: 460,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Space.x3,
        children: [
          for (final text in [context.words.aboutDemoStreets, context.words.aboutDemoOthers])
            Text(text, style: context.type.body.copyWith(color: context.colors.inkSoft)),
        ],
      ),
    ),
  );
}
