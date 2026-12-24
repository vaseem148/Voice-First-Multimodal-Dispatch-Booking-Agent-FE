import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/frames/alert_tone.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';

/// Stands around the pages of the staff: when somebody new is in danger it sounds once, and above every page but the board there is a bar with who it is.
class DeskAlarm extends ConsumerStatefulWidget {
  const new({required this.bar, required this.child, this.start = 14, super.key});

  /// Not on the board: there the emergency has its own place.
  final bool bar;

  /// What lies over the page at its start, so that the bar begins behind it.
  final double start;
  final Widget child;

  @override
  ConsumerState<DeskAlarm> createState() => _DeskAlarmState();
}

class _DeskAlarmState extends ConsumerState<DeskAlarm> {
  /// Who has been heard already. Null until the board is known: what is there when the page opens is seen, not heard.
  Set<String>? _heard;

  void _listen(DeskBoard? board) {
    if (board == null) return;
    final waiting = {for (final talk in board.unanswered) talk.id};
    final known = _heard;
    _heard = {...?known, ...waiting};
    if (known != null && waiting.difference(known).isNotEmpty && ref.read(soundProvider)) playAlertTone();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(boardProvider.select((now) => now.board), (_, board) => _listen(board));
    final waiting = widget.bar && ref.watch(boardProvider.select((now) => now.board?.unanswered.isNotEmpty ?? false));
    return Column(
      children: [
        // It pushes the page down: nothing that somebody needs may lie below it.
        if (waiting)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(widget.start, 14, 14, 0),
            child: const SafeArea(bottom: false, child: Center(heightFactor: 1, child: DangerBar())),
          ),
        Expanded(
          child: MediaQuery.removePadding(context: context, removeTop: waiting, child: widget.child),
        ),
      ],
    );
  }
}

/// How long somebody has been waiting: a clock that runs.
class Waiting extends StatefulWidget {
  const new({required this.since, required this.style, super.key});

  final DateTime since;
  final TextStyle style;

  @override
  State<Waiting> createState() => _WaitingState();
}

class _WaitingState extends State<Waiting> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _timer.isActive;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = clock.now().difference(widget.since);
    // A live region that says every second what time it is would never be silent.
    return ExcludeSemantics(
      child: Text(
        time.inHours >= 1 ? context.format.duration(time) : context.format.countdown(time),
        style: widget.style,
      ),
    );
  }
}

/// Above every page of the desk that is not the board: somebody is in danger, and nobody has answered yet.
class DangerBar extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(boardProvider.select((now) => now.board?.unanswered ?? const <Conversation>[]));
    if (waiting.isEmpty) return const SizedBox.shrink();
    final talk = waiting.first;
    final colors = context.colors;
    final style = context.type.strong.copyWith(fontSize: 14.5, color: colors.onBad);
    final wide = context.isWide;
    final open = NButton(
      context.words.openConversation,
      look: ButtonLook.white,
      size: ButtonSize.small,
      expand: !wide,
      onPressed: () => context.open('${Paths.desk}?talk=${talk.id}'),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 640),
          padding: wide ? const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8) : const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.badField,
            borderRadius: BorderRadius.circular(Radii.sheet),
            boxShadow: colors.high,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NIcon(iconOfDanger(talk.safety.kind), size: 20, tone: IconTone.fill, color: colors.onBad),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      '${context.dangerOf(talk.safety.kind)}: ${context.words.waitingForPerson(context.local(talk.customer.name))}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Waiting(since: talk.safety.since ?? talk.lastMessageAt, style: style.tabular),
                  if (wide) ...[const SizedBox(width: 12), open],
                ],
              ),
              if (!wide) ...[const SizedBox(height: 10), open],
            ],
          ),
        ),
      ),
    );
  }
}
