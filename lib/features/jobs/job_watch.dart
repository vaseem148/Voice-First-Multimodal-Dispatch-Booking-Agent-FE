import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/frames/alert_tone.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/web/leaving.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/my_day.dart';
import 'package:nida_app/state/outbox.dart';
import 'package:nida_app/state/picture_shelf.dart';

/// Stands around all pages of a technician. A new job is heard and felt wherever they are; a job that has gone and a step that the server did not take are said.
class JobWatch extends ConsumerStatefulWidget {
  const new({required this.path, required this.child, super.key});

  final String path;
  final Widget child;

  @override
  ConsumerState<JobWatch> createState() => _JobWatchState();
}

class _JobWatchState extends ConsumerState<JobWatch> {
  static final ProviderListenable<bool> _picturesWait = outboxProvider.select(
    (it) => it.steps.any((step) => step.pictures.any((picture) => picture.id == null)),
  );

  /// The offers that have been there already. Null until the day is known: what is there when the app opens is seen, not heard.
  Set<String>? _heard;
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    // Midnight comes, a shift begins, somebody takes the unit off duty: none of this is an event.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => ref.read(myDayProvider(null).notifier).look().ignore());
    _listen(ref.read(jobsOfDayProvider(null)).value);
    _mind(waits: ref.read(_picturesWait));
  }

  /// A browser forgets the pictures that are still on their way.
  void _mind({required bool waits}) => askBeforeLeaving(ask: waits && !ref.read(pictureShelfProvider).remembers);

  @override
  void dispose() {
    _clock.cancel();
    askBeforeLeaving(ask: false);
    super.dispose();
  }

  void _listen(JobsOfDay? day) {
    if (day == null) return;
    final offers = {for (final job in day.offers) job.id: job};
    final known = _heard;
    _heard = {...?known, ...offers.keys};
    if (known == null) return;
    final fresh = [
      for (final MapEntry(:key, :value) in offers.entries)
        if (!known.contains(key)) value,
    ];
    if (fresh.isEmpty) return;
    HapticFeedback.vibrate().ignore();
    if (ref.read(soundProvider)) playAlertTone();
    final job = fresh.first;
    showNToast(
      context,
      context.words.newJobIn(context.placeName(job.booking.place)),
      icon: NIcons.bell,
      action: widget.path == Paths.jobs ? null : context.words.showJob,
      onAction: () => context.open('${Paths.jobs}/${job.id}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(jobsOfDayProvider(null).select((day) => day.value), (_, day) => _listen(day))
      ..listen(goneJobProvider, (_, job) {
        if (job == null) return;
        final words = context.words;
        showNToast(
          context,
          job.state == BookingState.cancelled ? words.trackCancelled : words.jobGone,
          icon: NIcons.info,
        );
      })
      ..listen(outboxProvider.select((it) => it.refused), (_, refused) {
        if (refused != null) showNToast(context, context.explain(refused.refusal), icon: NIcons.warning);
      })
      ..listen(_picturesWait, (_, waits) => _mind(waits: waits));
    return widget.child;
  }
}

/// Whether new jobs come to this unit now.
class DutyBadge extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duty = ref.watch(jobsOfDayProvider(null).select((day) => day.value?.unit.duty));
    return switch (duty) {
      UnitDuty.on => NBadge(context.words.onDuty, look: BadgeLook.good),
      UnitDuty.off => NBadge(context.words.offDuty),
      _ => const SizedBox(),
    };
  }
}
