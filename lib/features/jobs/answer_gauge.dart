import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/words.dart';

/// How long an offer waits for its answer. The bowl is full at the time that somebody gets: ninety seconds, ten minutes or an hour, whichever of them holds what
/// was left when the offer came. Nothing happens at zero: a late yes is still a yes until somebody else has the job.
class AnswerGauge extends StatefulWidget {
  const new(this.until, {super.key});

  final DateTime until;

  @override
  State<AnswerGauge> createState() => _AnswerGaugeState();
}

class _AnswerGaugeState extends State<AnswerGauge> {
  static const List<Duration> _bowls = [Duration(seconds: 90), Duration(minutes: 10), Duration(hours: 1)];

  late Duration _full;

  Duration get _left => widget.until.difference(clock.now());

  @override
  void initState() {
    super.initState();
    _full = _bowlFor(_left);
  }

  @override
  void didUpdateWidget(AnswerGauge old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _full = _bowlFor(_left);
  }

  static Duration _bowlFor(Duration left) => _bowls.firstWhere((bowl) => left <= bowl, orElse: () => _bowls.last);

  @override
  Widget build(BuildContext context) => Ticking(
    builder: (context) {
      final left = _left;
      // Until tomorrow is no time that runs.
      if (left > _bowls.last) return const SizedBox();
      final seconds = left.isNegative ? 0 : left.inSeconds;
      final inMinutes = seconds >= 120;
      final minutes = (seconds / 60).ceil();
      final words = context.words;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ExcludeSemantics(
              child: Text(
                words.timeToAnswer,
                textAlign: TextAlign.end,
                style: context.type.small.copyWith(color: context.colors.inkSoft),
              ),
            ),
          ),
          const SizedBox(width: Space.x3),
          PromiseGauge(
            minutes: minutes,
            risk: seconds < 60 ? PromiseLook.risk : PromiseLook.ok,
            figure: context.format.number(inMinutes ? minutes : seconds),
            unit: inMinutes ? words.minutesShort : words.secondsShort,
            share: seconds / _full.inSeconds,
            label: context.two(
              words.timeToAnswer,
              // Read aloud in steps: a number that changes every second would never be silent.
              context.format.wait(
                inMinutes ? Duration(minutes: minutes) : Duration(seconds: (seconds / 15).ceil() * 15),
              ),
            ),
          ),
        ],
      );
    },
  );
}
