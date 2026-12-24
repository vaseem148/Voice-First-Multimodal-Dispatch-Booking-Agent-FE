import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';

/// Stands in the place of a page while the server is asked who this is: after a reload, or when somebody has opened a link.
class WaitingPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: context.colors.land,
    body: switch (ref.watch(accessProvider)) {
      Unknown(:final failure) => NEmpty(
        title: context.explain(failure),
        action: NButton(context.words.tryAgain, onPressed: ref.read(accessProvider.notifier).askAgain),
      ),
      _ => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NLate(
              child: Semantics(label: context.words.loading, child: const RollingDot(size: 56)),
            ),
            const WakingLine(),
          ],
        ),
      ),
    },
  );
}

/// Says why it takes so long when the free server has to wake up first. Nothing as long as it answers.
class WakingLine extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reach = ref.watch(reachProvider);
    return ListenableBuilder(
      listenable: reach,
      builder: (context, _) => reach.isWaking
          ? Padding(
              padding: const EdgeInsets.fromLTRB(Space.phone, Space.x4, Space.phone, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Semantics(
                  liveRegion: true,
                  child: NBalanced.text(
                    context.words.serverWaking,
                    textAlign: TextAlign.center,
                    style: context.type.body.copyWith(color: context.colors.inkSoft),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
