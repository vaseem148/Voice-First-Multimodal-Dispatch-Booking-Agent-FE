import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/outbox.dart';

/// Stands above every page of somebody who is signed in, and is only there when something is wrong with the way to the server: no connection at all, or no
/// live connection. What is on the screen stays; the line says how old it is.
class ConnectionLine extends ConsumerWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionProvider);
    final reach = ref.watch(reachProvider);
    final live = ref.watch(liveProvider).status;
    final waiting = ref.watch(outboxProvider.select((it) => it.isStuck ? it.steps.length : 0));
    return ListenableBuilder(
      listenable: Listenable.merge([reach, live]),
      child: child,
      builder: (context, page) {
        final words = context.words;
        final (icon, text) = switch (reach.last) {
          _ when me == null => (null, null),
          _ when waiting > 0 => (NIcons.offline, words.stepsWaiting(waiting, context.format.number(waiting))),
          // Who works here reads every other time in 24 hours as well.
          final last? when reach.isLost => (
            NIcons.offline,
            words.offlineLine(me.role == Role.customer ? context.format.time(last) : context.format.time24(last)),
          ),
          null when reach.isLost => (NIcons.offline, words.problemNoAnswer),
          _ when live.value == LiveStatus.lost => (NIcons.clock, words.liveLost),
          _ => (null, null),
        };
        final line = text == null ? const SizedBox(width: double.infinity) : _Line(icon: icon!, text: text);
        // The shape stays the same with and without a line: the pages below must not be built anew when it comes or goes.
        return Column(
          children: [
            if (context.isStill) line else AnimatedSize(duration: Motion.move, curve: Motion.moveCurve, child: line),
            Expanded(
              // The line has taken the room below the clock of a phone already.
              child: MediaQuery.removePadding(
                context: context,
                removeTop: text != null,
                // A page hides from screen readers what was painted before it, and that shall not be this line.
                child: Semantics(container: true, explicitChildNodes: true, child: page),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Line extends StatelessWidget {
  const new({required this.icon, required this.text});

  final NIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.sunken,
    child: SafeArea(
      bottom: false,
      child: Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.phone, vertical: 7),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              NIcon(icon, size: 16, color: context.colors.inkSoft),
              const SizedBox(width: Space.x1),
              Flexible(
                child: Text(text, style: context.type.small.copyWith(color: context.colors.inkSoft)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
