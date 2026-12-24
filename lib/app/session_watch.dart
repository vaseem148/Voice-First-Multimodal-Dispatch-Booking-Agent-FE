import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/live/live.dart';

/// Hears it when the server ends the session of this person, wherever they are in the app.
final _sessionEnds = Provider<void>((ref) {
  final id = ref.watch(sessionProvider.select((me) => me?.id));
  if (id == null) return;
  final following = ref
      .watch(liveProvider)
      .follow(
        Topic(
          'user:$id',
          ask: () async {},
          event: (event, _) {
            if (event == 'session_ended') ref.read(accessProvider.notifier).end();
          },
        ),
      );
  ref.onDispose(following.close);
});

/// Stands above every page and listens for the end of the session.
class SessionWatch extends ConsumerWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(_sessionEnds);
    return child;
  }
}

/// Says that a session has ended by itself. It belongs to the sign-in, because that is where everybody lands then, and it leads back to where they were. A
/// dialog that opened on the page before would go away together with that page.
class SessionEnded extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SessionEnded> createState() => _SessionEndedState();
}

class _SessionEndedState extends ConsumerState<SessionEnded> {
  @override
  void initState() {
    super.initState();
    if (ref.read(accessProvider) case Outside(ended: true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_say()));
    }
  }

  Future<void> _say() async {
    if (!mounted) return;
    final words = context.words;
    await showNDialog<void>(
      context,
      title: words.sessionEndedTitle,
      text: words.sessionEndedText,
      answers: [NAnswer(words.signIn, null, look: ButtonLook.ink)],
    );
    if (mounted) ref.read(accessProvider.notifier).understood();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
