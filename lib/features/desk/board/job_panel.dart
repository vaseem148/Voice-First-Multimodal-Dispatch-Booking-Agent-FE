import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/history.dart';
import 'package:nida_app/features/desk/board/promises.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/photo.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_jobs.dart';

/// A job: everything about it, who can go, what happened, and what the staff may do with it.
class JobPanel extends ConsumerStatefulWidget {
  const new(this.id, {required this.onClose, required this.onTalk, required this.onUnit, super.key});

  final String id;
  final VoidCallback onClose;
  final ValueChanged<String> onTalk;
  final ValueChanged<String> onUnit;

  @override
  ConsumerState<JobPanel> createState() => _JobPanelState();
}

class _JobPanelState extends ConsumerState<JobPanel> with Doing {
  String? _chosen;

  @override
  void didUpdateWidget(JobPanel old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _chosen = null;
      failure = null;
    }
  }

  void _again() {
    ref
      ..invalidate(deskBookingProvider(widget.id))
      ..invalidate(candidatesProvider(widget.id));
  }

  /// What was asked for is done, or somebody was faster: either way the panel reads how it stands now.
  Future<void> _change(Object what, Future<void> Function(Api api) work) async {
    await act(what, () => work(ref.read(apiProvider)));
    if (mounted) _again();
  }

  Future<void> _send(UnitRef unit) async {
    await _change(
      'send',
      (api) => api.assignUnit(
        id: widget.id,
        body: AssignUnitRequest(unitId: unit.id),
      ),
    );
    if (mounted && failure == null) setState(() => _chosen = null);
  }

  Future<void> _takeAway(Booking job) async {
    final why = await showNSheet<String>(
      context,
      title: context.words.takeAwayAsk(job.unit?.code ?? ''),
      width: 460,
      builder: (context) => const _TakeAwayForm(),
    );
    if (why == null) return;
    await _change(
      'release',
      (api) => api.takeStep(
        id: widget.id,
        body: TakeStepRequest(step: JobStep.release, occurredAt: clock.now().toUtc(), note: why),
      ),
    );
  }

  Future<void> _cancel(Booking job) async {
    final answer = await showNSheet<CancelBookingRequest>(
      context,
      title: context.words.cancelAsk,
      width: 460,
      builder: (context) => _CancelForm(job),
    );
    if (answer != null) await _change('cancel', (api) => api.cancelBooking(id: widget.id, body: answer));
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final loaded = ref.watch(deskBookingProvider(widget.id));
    final brief = ref.watch(boardProvider.select((now) => now.board?.jobs[widget.id]));
    final detail = loaded.value;
    if (detail == null) {
      return DeskPanel(
        title: brief == null ? words.navBookings : context.local(brief.service.name),
        subtitle: brief == null ? null : Ltr(brief.code),
        onClose: widget.onClose,
        child: switch (loaded.error) {
          final Failure failure when !loaded.isLoading => FailureView(failure, onTryAgain: _again),
          _ => NBones(label: words.loading, child: const _JobBones()),
        },
      );
    }
    final job = detail.booking;
    final phone = job.customer.phone;
    final candidates = job.can.assign ? ref.watch(candidatesProvider(widget.id)) : null;
    final needs = job.unit == null || (job.risk != null && job.risk!.level != RiskLevel.ok);
    final chosen = _chosenOf(job, candidates?.value);
    final who = candidates == null
        ? null
        : _WhoCanGo(
            candidates: candidates,
            chosen: chosen?.unit.id,
            onChoose: (unit) => setState(() => _chosen = unit.id),
            onAgain: _again,
          );
    return DeskPanel(
      title: context.local(job.service.name),
      onClose: widget.onClose,
      subtitle: Row(
        children: [
          Ltr(job.code),
          const SizedBox(width: Space.x2),
          Flexible(child: NBadge(context.jobState(job.state), look: _lookOf(job.state))),
        ],
      ),
      trailing: phone == null
          ? null
          : NRound(
              NIcons.phone,
              label: words.callPerson(context.local(job.customer.name)),
              look: RoundLook.ink,
              onPressed: () => callNumber(context, phone),
            ),
      foot: chosen == null && failure == null
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(14, Space.x2, 14, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failure case final failure?) FailureNote(failure),
                  if (failure != null && chosen != null) const SizedBox(height: Space.x2),
                  if (chosen != null)
                    NButton(
                      words.sendUnit('\u2066${chosen.unit.code}\u2069'),
                      expand: true,
                      busy: doing == 'send',
                      onPressed: () => _send(chosen.unit),
                    ),
                ],
              ),
            ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
        children: [
          _JobFacts(job, onUnit: widget.onUnit),
          if (needs && who != null) who,
          if (job.photos.isNotEmpty || job.proofNote != null || job.endNote != null) _Proof(job),
          _Section(words.whatHappened),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.x1),
            child: History(detail.events),
          ),
          if (!needs && who != null) who,
          const SizedBox(height: Space.x3),
          Wrap(
            spacing: Space.x2,
            runSpacing: Space.x2,
            children: [
              if (job.conversationId case final talk?)
                NButton.mist(
                  words.openConversation,
                  size: ButtonSize.small,
                  icon: NIcons.chats,
                  onPressed: () => widget.onTalk(talk),
                ),
              if (job.can.unassign)
                NButton.mist(
                  words.takeAway,
                  size: ButtonSize.small,
                  busy: doing == 'release',
                  onPressed: () => _takeAway(job),
                ),
              if (job.can.cancel)
                NButton.bare(
                  words.cancel,
                  size: ButtonSize.small,
                  danger: true,
                  busy: doing == 'cancel',
                  onPressed: () => _cancel(job),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Whom the main button sends: the one that was tapped, otherwise the best one when nobody goes yet.
  Candidate? _chosenOf(Booking job, List<Candidate>? candidates) {
    if (candidates == null) return null;
    final able = candidates.where((it) => it.fits && !it.current);
    if (_chosen case final chosen?) {
      final still = able.where((it) => it.unit.id == chosen).firstOrNull;
      if (still != null) return still;
    }
    return job.unit == null ? able.firstOrNull : null;
  }

  static BadgeLook _lookOf(BookingState state) => switch (state) {
    BookingState.done => BadgeLook.good,
    BookingState.notDone || BookingState.cancelled => BadgeLook.bad,
    _ => BadgeLook.plain,
  };
}

class _Section extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 10),
    child: Semantics(header: true, child: Text(title, style: context.type.strong.copyWith(fontSize: 15))),
  );
}

class _JobFacts extends StatelessWidget {
  const new(this.job, {required this.onUnit});

  final Booking job;
  final ValueChanged<String> onUnit;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final colors = context.colors;
    final type = context.type;
    final open = job.risk;
    final notes = [?job.notes, ?job.addressNote];
    final unit = job.unit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (open != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 12),
            child: Row(
              children: [
                JobGauge(open),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(words.beThereBy(format.time24(job.dueAt)), style: type.strong),
                      Text(switch (job.etaAt) {
                        final eta? => words.arrivesAt(format.time24(eta)),
                        null => words.riskNoUnit,
                      }, style: type.small.copyWith(color: colors.inkSoft)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Facts([
          Fact(NIcons.pin, context.placeOf(job.place)),
          if (job.destination case final destination?) Fact(NIcons.target, context.placeOf(destination)),
          Fact(
            NIcons.clock,
            job.kind == BookingKind.urgent
                ? '${format.dayShort(job.windowStart)} ${format.time24(job.windowStart)}'
                : '${format.dayShort(job.windowStart)} ${format.window24(job.windowStart, job.windowEnd)}',
          ),
          Fact(NIcons.user, context.local(job.customer.name)),
          if (job.customer.phone case final phone?) Fact(NIcons.phone, phone, ltr: true),
          Fact(NIcons.price, '${format.money(job.totalFils)} ${words.withVat}'),
        ]),
        for (final note in notes) Padding(padding: const EdgeInsets.only(top: 7), child: Fact(NIcons.note, note)),
        if (unit != null) ...[
          const SizedBox(height: Space.x3),
          NRow(
            leading: NPic(iconOfUnit(unit.kind), size: 42),
            title: context.local(unit.name),
            subtitle: '\u2066${unit.code}\u2069, ${context.local(unit.vehicle)}, \u2066${unit.plate}\u2069',
            trailing: NIcon(NIcons.forward, size: 18, color: colors.inkSoft),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: Space.x2),
            onPressed: () => onUnit(unit.id),
          ),
        ],
      ],
    );
  }
}

/// Which units could go, how long they need, and why somebody cannot.
class _WhoCanGo extends StatelessWidget {
  const new({required this.candidates, required this.chosen, required this.onChoose, required this.onAgain});

  final AsyncValue<List<Candidate>> candidates;
  final String? chosen;
  final ValueChanged<UnitRef> onChoose;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(words.whoCanGo),
        Loaded<List<Candidate>>(
          value: candidates,
          again: onAgain,
          bones: Column(
            children: [
              for (final width in const [180.0, 150.0, 170.0])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
                  child: Row(
                    children: [
                      NBone(width: width),
                      const Spacer(),
                      const NBone(width: 54),
                    ],
                  ),
                ),
            ],
          ),
          builder: (context, list, {required fresh}) => list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(words.needNoUnit, style: context.type.body.copyWith(color: context.colors.inkSoft)),
                )
              : Column(
                  children: [
                    for (final candidate in list)
                      _CandidateRow(
                        candidate,
                        chosen: candidate.unit.id == chosen,
                        onPressed: candidate.fits && !candidate.current ? () => onChoose(candidate.unit) : null,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const new(this.candidate, {required this.chosen, required this.onPressed});

  final Candidate candidate;
  final bool chosen;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final colors = context.colors;
    final type = context.type;
    final unit = candidate.unit;
    final travel = candidate.travelMin;
    final free = candidate.freeAt;
    final now = clock.now();
    final why = switch (candidate.whyNot) {
      null =>
        candidate.current
            ? words.goesAlready
            : free != null && free.isAfter(now.add(const Duration(minutes: 1)))
            ? words.freeFrom(format.time24(free))
            : words.unitFree,
      CandidateWhyNot.offDuty => words.whyOffDuty,
      CandidateWhyNot.busy when free != null => words.whyBusy(format.time24(free)),
      CandidateWhyNot.busy => words.unitAtCustomer,
      CandidateWhyNot.wouldBreakBooking => words.whyBreaks,
      CandidateWhyNot.other => words.somethingElse,
    };
    final quiet = onPressed == null && !candidate.current;
    return Pressable(
      onPressed: onPressed,
      selected: onPressed == null ? null : chosen,
      radius: 14,
      touch: 0,
      builder: (context, state) => AnimatedContainer(
        duration: Motion.quick,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: chosen ? colors.seaMist : colors.ink.withValues(alpha: state.hovered ? .045 : 0),
          border: Border.all(color: chosen ? colors.ink : colors.ink.withValues(alpha: 0), width: 2),
        ),
        child: Row(
          children: [
            NIcon(iconOfUnit(unit.kind), size: 20, color: quiet ? colors.inkSoft : colors.ink),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '\u2066${unit.code}\u2069 ',
                          style: TextStyle(fontWeight: quiet ? FontWeight.w500 : FontWeight.w700),
                        ),
                        TextSpan(text: context.local(unit.name)),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.small.copyWith(fontSize: 14, color: quiet ? colors.inkSoft : colors.ink),
                  ),
                  Text(why, style: type.small.copyWith(fontSize: 13, color: colors.inkSoft)),
                ],
              ),
            ),
            if (travel != null) ...[
              const SizedBox(width: Space.x2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    format.duration(Duration(minutes: travel)),
                    style: type.small
                        .copyWith(fontWeight: FontWeight.w700, color: quiet ? colors.inkSoft : colors.ink)
                        .tabular,
                  ),
                  if (candidate.arrivesAt case final arrives? when !quiet)
                    Text(
                      format.time24(arrives),
                      style: type.small.copyWith(fontSize: 13, color: colors.inkSoft).tabular,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Proof extends StatelessWidget {
  const new(this.job);

  final Booking job;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Section(context.words.proofTitle),
      if (job.photos.isNotEmpty)
        Wrap(spacing: Space.x2, runSpacing: Space.x2, children: [for (final photo in job.photos) DeskPhoto(photo)]),
      for (final note in [?job.proofNote, ?job.endNote])
        Padding(padding: const EdgeInsets.only(top: 7), child: Fact(NIcons.note, note)),
    ],
  );
}

/// Why a job is taken away. It stands in the history then, and the server does not do it without.
class _TakeAwayForm extends StatefulWidget {
  const new();

  @override
  State<_TakeAwayForm> createState() => _TakeAwayFormState();
}

class _TakeAwayFormState extends State<_TakeAwayForm> {
  final _why = TextEditingController();

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return ListenableBuilder(
      listenable: _why,
      builder: (context, _) {
        final why = _why.text.trim();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(words.takeAwayText, style: context.type.body.copyWith(color: context.colors.inkSoft)),
            const SizedBox(height: Space.x4),
            Wrap(
              spacing: Space.x2,
              runSpacing: Space.x2,
              children: [
                for (final reason in [words.declineVan, words.declineTools, words.declineFar])
                  NChip(reason, flat: true, selected: why == reason, onPressed: () => _why.text = reason),
              ],
            ),
            const SizedBox(height: Space.x3),
            NField(label: words.reason, controller: _why, maxLength: 300),
            const SizedBox(height: Space.x5),
            NButton(words.takeAway, expand: true, onPressed: why.isEmpty ? null : () => Navigator.of(context).pop(why)),
            const SizedBox(height: Space.x2),
            NButton.mist(words.cancelKeep, expand: true, onPressed: () => Navigator.of(context).pop()),
          ],
        );
      },
    );
  }
}

/// Why, and what it costs the customer.
class _CancelForm extends StatefulWidget {
  const new(this.job);

  final Booking job;

  @override
  State<_CancelForm> createState() => _CancelFormState();
}

class _CancelFormState extends State<_CancelForm> {
  static const _fee = 5000;
  static const List<EndReason> _reasons = [
    EndReason.customerChangedMind,
    EndReason.customerFoundOther,
    EndReason.noCapacity,
    EndReason.duplicate,
    EndReason.other,
  ];

  final _note = TextEditingController();
  EndReason _reason = EndReason.customerChangedMind;
  late int _costs = widget.job.can.cancelFeeFils == 0 ? 0 : _fee;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final note = _note.text.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(words.cancelWhy, style: context.type.strong),
        const SizedBox(height: Space.x2),
        Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          children: [
            for (final reason in _reasons)
              NChip(
                context.reasonOf(reason),
                flat: true,
                selected: reason == _reason,
                onPressed: () => setState(() => _reason = reason),
              ),
          ],
        ),
        const SizedBox(height: Space.x4),
        Text(words.cancelCosts, style: context.type.strong),
        const SizedBox(height: Space.x2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: NTabs(
            flat: true,
            value: _costs,
            onChanged: (fee) => setState(() => _costs = fee),
            tabs: [NTab(0, words.nothing), NTab(_fee, context.format.money(_fee))],
          ),
        ),
        const SizedBox(height: Space.x4),
        NField(label: words.finishNote, controller: _note, help: words.optional, maxLength: 300),
        const SizedBox(height: Space.x5),
        NButton(
          words.cancelVisit,
          danger: true,
          expand: true,
          onPressed: () => Navigator.of(
            context,
          ).pop(CancelBookingRequest(reason: _reason, note: note.isEmpty ? null : _note.text.trim(), feeFils: _costs)),
        ),
        const SizedBox(height: Space.x2),
        NButton.mist(words.cancelKeep, expand: true, onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}

class _JobBones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 3; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 7),
            child: Row(
              children: [
                Expanded(child: NBone(height: 40)),
                SizedBox(width: 7),
                Expanded(child: NBone(height: 40)),
              ],
            ),
          ),
        const SizedBox(height: 24),
        const NBone(width: 90),
        const SizedBox(height: 18),
        for (final width in [220.0, 180.0, 200.0, 160.0])
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: NBone(width: width),
          ),
      ],
    ),
  );
}
