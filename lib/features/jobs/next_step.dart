import 'package:clock/clock.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/jobs/job_sheets.dart';
import 'package:nida_app/features/jobs/job_words.dart';
import 'package:nida_app/features/jobs/way_there.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/my_day.dart';
import 'package:nida_app/state/outbox.dart';

/// Takes a step of a job, and first asks for what belongs to it. True when it was taken.
Future<bool> takeStep(BuildContext context, WidgetRef ref, Job job, JobStep step) async {
  EndReason? reason;
  String? note;
  Proof? proof;
  switch (step) {
    case JobStep.finish:
      proof = await askForProof(context, ref, job.id);
      if (proof == null) return false;
      note = proof.note;
    case JobStep.decline:
      note = await askWhyNot(context);
      if (note == null) return false;
    case JobStep.release:
      note = await askToGiveBack(context);
      if (note == null) return false;
    case JobStep.fail:
      final why = await askWhyFailed(context);
      if (why == null) return false;
      (:reason, :note) = why;
    case _:
  }
  if (!context.mounted) return false;
  final outbox = ref.read(outboxProvider.notifier);
  final taken = outbox.take(job.booking, step, reason: reason, note: note, photos: proof?.photos ?? const []);
  if (!taken) return false;
  if (proof != null) ref.read(proofDraftsProvider).remove(job.id)?.isSent = true;
  if (step == JobStep.depart) {
    await askForWay(context, ref, job.booking.place);
  } else if (step == JobStep.accept) {
    _sayAccepted(context, ref);
  } else if (step != JobStep.decline && step != JobStep.release) {
    showNToast(context, context.stateOf(ref.read(outboxProvider).job(job.booking).state), icon: NIcons.check);
  }
  return true;
}

/// With another offer on the page nothing may lie over its buttons, and the job is seen going to its place in the day. Who does not see it hears it.
void _sayAccepted(BuildContext context, WidgetRef ref) {
  final said = context.words.stateAccepted;
  if (ref.read(jobsOfDayProvider(null)).value?.offers.isEmpty ?? true) {
    showNToast(context, said, icon: NIcons.check);
  } else {
    SemanticsService.sendAnnouncement(View.of(context), said, Directionality.of(context)).ignore();
  }
}

/// The one big button of a job: its word changes with every step.
class NextStep extends ConsumerWidget {
  const new(this.job, {this.look = ButtonLook.sun, super.key});

  final Job job;
  final ButtonLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = job.next;
    if (step == null) return const SizedBox();
    final first = ref.watch(jobsOfDayProvider(null)).value?.open.firstOrNull;
    // Nobody drives to two places.
    final other = step == JobStep.depart && first != null && first.id != job.id && first.state.isUnderWay
        ? first
        : null;
    return Ticking(
      every: const Duration(seconds: 15),
      builder: (context) {
        final words = context.words;
        final from = job.leaveFrom;
        final isEarly = step == JobStep.depart && !job.canLeaveAt(clock.now());
        final why = other != null
            ? context.two(words.now, context.placeName(other.booking.place))
            : isEarly
            ? words.stepLeaveFrom(
                context.isToday(from!)
                    ? context.format.time24(from)
                    : context.two(context.format.dayShort(from), context.format.time24(from)),
              )
            : null;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NButton(
              context.stepOf(step),
              look: look,
              size: ButtonSize.large,
              expand: true,
              onPressed: why == null ? () => takeStep(context, ref, job, step) : null,
            ),
            if (why != null) ...[
              const SizedBox(height: Space.x1),
              Text(
                why,
                textAlign: TextAlign.center,
                style: context.type.small.copyWith(color: context.colors.inkSoft).tabular,
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Yes or no to an offer.
class AnswerButtons extends ConsumerWidget {
  const new(this.job, {this.onAnswered, this.isCalm = false, super.key});

  final Job job;
  final void Function(JobStep step)? onAnswered;

  /// Something else on the page is more urgent and has the colour.
  final bool isCalm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> answer(JobStep step) async {
      if (await takeStep(context, ref, job, step)) onAnswered?.call(step);
    }

    return NTicketButtons(
      first: NButton(
        context.words.accept,
        look: isCalm ? ButtonLook.ink : ButtonLook.sun,
        size: ButtonSize.large,
        expand: true,
        onPressed: () => answer(JobStep.accept),
      ),
      second: job.steps.contains(JobStep.decline)
          ? NButton.mist(context.words.decline, size: ButtonSize.large, onPressed: () => answer(JobStep.decline))
          : null,
    );
  }
}
