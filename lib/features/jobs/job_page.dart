import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/technician_frame.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/price_lines.dart';
import 'package:nida_app/features/bookings/visit_parts.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/jobs/answer_gauge.dart';
import 'package:nida_app/features/jobs/day_page.dart';
import 'package:nida_app/features/jobs/job_dial.dart';
import 'package:nida_app/features/jobs/job_words.dart';
import 'package:nida_app/features/jobs/next_step.dart';
import 'package:nida_app/features/jobs/way_there.dart';
import 'package:nida_app/features/media/server_photo.dart';
import 'package:nida_app/features/parts/below.dart';
import 'package:nida_app/features/parts/calling.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/features/parts/unit_sign.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/trip_map.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/job.dart';
import 'package:nida_app/state/my_day.dart';
import 'package:nida_app/state/outbox.dart';
import 'package:nida_app/state/places.dart';

/// One job: the way to it, who waits there, what is wrong, and the next step under the thumb.
class JobPage extends ConsumerStatefulWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  ConsumerState<JobPage> createState() => _JobPageState();
}

class _JobPageState extends ConsumerState<JobPage> {
  late final Timer _looking;

  @override
  void initState() {
    super.initState();
    // The live connection tells a technician about jobs, not about the own van.
    _looking = Timer.periodic(const Duration(seconds: 5), (_) {
      final visit = ref.read(jobProvider(widget.id)).value;
      if (visit?.state == BookingState.enRoute) ref.read(jobProvider(widget.id).notifier).look().ignore();
    });
  }

  @override
  void dispose() {
    _looking.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(jobProvider(widget.id));
    final wide = context.isWide;
    final body = switch (page) {
      AsyncValue(:final value?) => _found(context, value),
      AsyncValue(:final Failure error?) => _alone(
        context,
        FailureView(error, onTryAgain: () => ref.read(jobProvider(widget.id).notifier).again()),
      ),
      _ => _alone(context, NLate(child: _Bones(wide: wide))),
    };
    return Scaffold(
      backgroundColor: context.colors.mapLand,
      body: wide
          ? Stack(
              fit: StackFit.expand,
              children: [
                body,
                DaySide(selected: widget.id),
              ],
            )
          : body,
    );
  }

  Widget _found(BuildContext context, Visit visit) {
    final job = ref.watch(outboxProvider.select((it) => it.job(visit.booking)));
    final unit = ref.watch(sessionProvider.select((me) => me?.unit?.id));
    if (unit != null && !job.isWith(unit)) return _alone(context, _Gone(job));
    return Title(
      title: context.two(context.local(visit.booking.service.name), context.placeName(visit.booking.place)),
      color: context.colors.land,
      child: context.isWide ? _Wide(job, visit) : _Phone(job, visit),
    );
  }

  /// Without a map: beside the day in a wide window, below the way back on a phone.
  Widget _alone(BuildContext context, Widget child) => ColoredBox(
    color: context.colors.land,
    child: Padding(
      padding: context.isWide
          ? const EdgeInsetsDirectional.only(start: TechnicianFrame.dayWidth + Space.x4)
          : const EdgeInsets.only(top: 76),
      child: Center(child: child),
    ),
  );
}

/// The job is not with this unit any more.
class _Gone extends StatelessWidget {
  const new(this.job);

  final Job job;

  @override
  Widget build(BuildContext context) => NEmpty(
    title: job.booking.state == BookingState.cancelled ? context.words.trackCancelled : context.words.jobGone,
    text: context.two(context.local(job.booking.service.name), context.placeName(job.booking.place)),
    icon: NIcons.info,
    action: NButton(context.words.navMyDay, onPressed: () => context.open(Paths.jobs)),
  );
}

class _Bones extends StatelessWidget {
  const new({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: wide ? Sizes.panel : double.infinity,
    child: Padding(
      padding: const EdgeInsets.all(Space.phone),
      child: NBones(
        label: context.words.loading,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NBone.round(96),
            SizedBox(height: Space.x6),
            NBone(width: 220, height: 22),
            SizedBox(height: Space.x3),
            NBone(width: 180),
            SizedBox(height: Space.x6),
            NBone(height: 56, radius: Radii.bubble),
            SizedBox(height: Space.x3),
            NBone(height: 76, radius: Radii.bubble),
          ],
        ),
      ),
    ),
  );
}

class _Map extends ConsumerWidget {
  const new(this.job, this.visit, {required this.room, required this.attribution});

  final Job job;
  final Visit visit;
  final EdgeInsets room;
  final EdgeInsets attribution;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booking = job.booking;
    final isThere = job.state == BookingState.arrived || job.state == BookingState.working || job.state.isOver;
    return TripMap(
      place: LatLng(booking.place.lat, booking.place.lng),
      van: isThere ? null : visit.van,
      legs: isThere ? const [] : visit.legs,
      sign: signOf(booking.unit?.kind),
      arrived: isThere,
      room: room,
      attribution: attribution,
      labels: ref.watch(mapLabelsProvider),
      label: context.two(context.placeName(booking.place), context.lineOfJob(job, eta: visit.etaAt)),
    );
  }
}

/// Over the map: the way there, and what is needed seldom.
class _Tools extends ConsumerWidget {
  const new(this.job);

  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final place = job.booking.place;
    final steps = job.steps;
    NMenuItem item(JobStep step, NIconData icon) =>
        NMenuItem(context.stepOf(step), icon: icon, onPressed: () => takeStep(context, ref, job, step));
    final items = [
      if (steps.contains(JobStep.fail)) item(JobStep.fail, NIcons.prohibit),
      if (steps.contains(JobStep.release)) item(JobStep.release, NIcons.swap),
      if (ref.watch(mapsAppProvider) != null && !job.state.isOver)
        NMenuItem(
          words.mapsOther,
          icon: NIcons.map,
          line: true,
          onPressed: () => openWay(context, ref, place, choose: true),
        ),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Space.x2,
      children: [
        if (!job.state.isOver) Flexible(child: _Navigate(onPressed: () => openWay(context, ref, place))),
        if (items.isNotEmpty)
          NMenu(
            title: context.local(job.booking.service.name),
            items: items,
            builder: (context, open) => NRound(NIcons.more, label: words.menu, look: RoundLook.sheet, onPressed: open),
          ),
      ],
    );
  }
}

/// A pill on the map, as big as the round buttons beside it.
class _Navigate extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Pressable(
      onPressed: onPressed,
      label: context.words.navigate,
      builder: (context, state) => Container(
        constraints: const BoxConstraints(minHeight: Sizes.roundSmall),
        padding: const EdgeInsetsDirectional.only(start: Space.x5, end: Space.x6),
        decoration: ShapeDecoration(color: colors.sheet, shape: const StadiumBorder(), shadows: colors.low),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NIcon(NIcons.navigate, size: 20, tone: IconTone.bold),
            const SizedBox(width: Space.x2),
            Flexible(
              child: Text(
                context.words.navigate,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.strong,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Phone extends StatefulWidget {
  const new(this.job, this.visit);

  final Job job;
  final Visit visit;

  @override
  State<_Phone> createState() => _PhoneState();
}

class _PhoneState extends State<_Phone> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    final colors = context.colors;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // A third of the window for the way; on a small one the dial has to be seen as well.
              final gap = safe.top + math.min(262, constraints.maxHeight * .38);
              double top() => gap - (_scroll.hasClients ? _scroll.offset : 0);
              return Stack(
                fit: StackFit.expand,
                children: [
                  _Map(
                    widget.job,
                    widget.visit,
                    room: EdgeInsets.only(top: safe.top + 52, bottom: constraints.maxHeight - gap),
                    attribution: EdgeInsets.fromLTRB(Space.x3, 0, Space.x3, constraints.maxHeight - gap + Space.x2),
                  ),
                  Below(
                    edge: top,
                    child: CustomScrollView(
                      controller: _scroll,
                      // What is left of the window lies over the shadow at the end of a short sheet: it goes on without a seam.
                      paintOrder: SliverPaintOrder.lastIsTop,
                      slivers: [
                        SliverToBoxAdapter(child: SizedBox(height: gap)),
                        SliverToBoxAdapter(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.sheet,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
                              boxShadow: colors.high,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: Space.phone),
                              child: _Body(widget.job, widget.visit),
                            ),
                          ),
                        ),
                        SliverFillRemaining(hasScrollBody: false, child: ColoredBox(color: colors.sheet)),
                      ],
                    ),
                  ),
                  // Pushed up below the buttons, the sheet gives them a ground of their own.
                  ListenableBuilder(
                    listenable: _scroll,
                    builder: (context, _) => Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: safe.top + 66,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: ((safe.top + 66 - top()) / 24).clamp(0, 1),
                          child: ColoredBox(color: colors.sheet),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: safe.top + Space.x3,
                    start: 70,
                    end: Space.phone,
                    child: Align(alignment: AlignmentDirectional.topEnd, child: _Tools(widget.job)),
                  ),
                ],
              );
            },
          ),
        ),
        _Foot(widget.job),
      ],
    );
  }
}

class _Wide extends StatelessWidget {
  const new(this.job, this.visit);

  final Job job;
  final Visit visit;

  @override
  Widget build(BuildContext context) {
    const start = TechnicianFrame.dayWidth + 2 * Space.x4;
    const end = Sizes.panel + Space.x4;
    final direction = Directionality.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        _Map(
          job,
          visit,
          room: const EdgeInsetsDirectional.fromSTEB(start, 70, end, 30).resolve(direction),
          attribution: const EdgeInsetsDirectional.fromSTEB(start + 6, 0, end, Space.x3).resolve(direction),
        ),
        PositionedDirectional(
          start: start,
          top: Space.x4,
          end: end + Space.x4,
          child: Align(alignment: AlignmentDirectional.topStart, child: _Tools(job)),
        ),
        PositionedDirectional(
          end: Space.x4,
          top: Space.x4,
          bottom: Space.x4,
          width: Sizes.panel,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.sheet,
              borderRadius: BorderRadius.circular(Radii.sheet),
              boxShadow: context.colors.high,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radii.sheet),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: Space.x6),
                      child: _Body(job, visit, radius: MediaQuery.sizeOf(context).height >= 820 ? 150 : 114),
                    ),
                  ),
                  _Foot(job, isPanel: true),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Everything that has to be known at the door, the most important first.
class _Body extends StatelessWidget {
  const new(this.job, this.visit, {this.radius = 112});

  final Job job;
  final Visit visit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final booking = job.booking;
    final soft = type.body.copyWith(color: colors.inkSoft);
    final dial = JobDial.isFor(job);
    final note = (booking.addressNote ?? '').trim();
    final destination = booking.destination;
    final said = (booking.notes ?? '').trim();
    final problems = [
      for (final photo in booking.photos)
        if (photo.purpose == PhotoPurpose.problem) photo,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dial) JobDial(job, visit, radius: radius),
        SizedBox(height: dial ? Space.x6 : Space.x8),
        Semantics(
          header: true,
          child: Text(context.placeName(booking.place), textAlign: TextAlign.center, style: type.title),
        ),
        const SizedBox(height: 3),
        Ticking(
          every: const Duration(seconds: 10),
          builder: (context) => Semantics(
            liveRegion: true,
            child: Text(
              context.lineOfJob(job, eta: job.state == BookingState.enRoute ? visit.etaAt : null),
              textAlign: TextAlign.center,
              style: soft.tabular,
            ),
          ),
        ),
        const SizedBox(height: Space.x4),
        _Customer(booking, isOver: job.state.isOver),
        if (note.isNotEmpty) ...[const SizedBox(height: Space.x3), _Fact(NIcons.pin, note)],
        if (destination != null) ...[
          const SizedBox(height: Space.x3),
          _Fact(NIcons.route, context.placeName(destination)),
        ],
        if (said.isNotEmpty || problems.isNotEmpty) ...[
          const SizedBox(height: Space.x3),
          _Said(said, photos: problems),
        ],
        const SizedBox(height: Space.x3),
        if (job.state.isOver && ProofPart.isFor(booking)) ...[
          const SizedBox(height: Space.x2),
          ProofPart(booking),
          const SizedBox(height: Space.x3),
        ],
        PriceFold(lines: booking.lines, totalFils: booking.totalFils, vatFils: booking.vatFils),
        const SizedBox(height: Space.x2),
        Align(
          child: Ltr(booking.code, style: type.small.copyWith(color: colors.inkSoft)),
        ),
        const SizedBox(height: Space.x5),
      ],
    );
  }
}

/// Who waits, and the way to talk to them.
class _Customer extends StatelessWidget {
  const new(this.booking, {required this.isOver});

  final Booking booking;
  final bool isOver;

  @override
  Widget build(BuildContext context) {
    final name = context.local(booking.customer.name);
    final phone = booking.customer.phone;
    return Row(
      children: [
        NAvatar(NAvatar.initialsOf(name), size: 46),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: context.type.strong),
              Text(
                context.local(booking.service.name),
                style: context.type.body.copyWith(color: context.colors.inkSoft),
              ),
            ],
          ),
        ),
        if (phone != null && !isOver) ...[
          const SizedBox(width: Space.x3),
          CallButton(name: name, phone: phone, small: false),
        ],
      ],
    );
  }
}

/// How to find the door: in letters that can be read at arm's length.
class _Fact extends StatelessWidget {
  const new(this.icon, this.text);

  final NIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => NCard.sunken(
    padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 13),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NIcon(icon, size: 26),
        const SizedBox(width: Space.x3),
        Expanded(child: Text(text, style: context.type.strong.copyWith(fontSize: 17))),
      ],
    ),
  );
}

/// What is wrong, in the words of the customer, with the pictures.
class _Said extends StatelessWidget {
  const new(this.words, {required this.photos});

  final String words;
  final List<Photo> photos;

  static final _arabic = RegExp('[\u0600-\u06FF]');

  @override
  Widget build(BuildContext context) {
    // It may be in the other language: people write as they speak.
    final isArabic = _arabic.hasMatch(words);
    final bubble = Semantics(
      label: context.words.customerSaid,
      child: NBubble(
        isArabic ? '«$words»' : '“$words”',
        by: Speaker.customer,
        locale: isArabic == context.isArabic ? null : Locale(isArabic ? 'ar' : 'en'),
      ),
    );
    if (words.isEmpty) return PhotoRow(photos);
    if (photos.isEmpty) return Align(alignment: AlignmentDirectional.centerStart, child: bubble);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bubble,
        const SizedBox(height: Space.x3),
        PhotoRow(photos),
      ],
    );
  }
}

/// What it costs and the next step, where the thumb is.
class _Foot extends StatelessWidget {
  const new(this.job, {this.isPanel = false});

  final Job job;
  final bool isPanel;

  @override
  Widget build(BuildContext context) {
    final booking = job.booking;
    final words = context.words;
    final type = context.type;
    final colors = context.colors;
    final isOffer = job.steps.contains(JobStep.accept);
    if (job.next == null) return const SizedBox();
    final cost = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.format.money(booking.totalFils), style: type.heading.tabular),
          Text(words.toCollect, style: type.small.copyWith(color: colors.inkSoft)),
        ],
      ),
    );
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    return NToastLift(
      height: isPanel ? 0 : (isOffer ? 150 : 90),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.sheet,
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: colors.isDark ? .5 : .12),
              offset: const Offset(0, -10),
              blurRadius: 24,
              spreadRadius: -8,
            ),
          ],
        ),
        child: Padding(
          padding: isPanel
              ? const EdgeInsets.fromLTRB(Space.x6, 14, Space.x6, Space.x5)
              : EdgeInsets.fromLTRB(Space.phone, Space.x3, Space.phone, Space.x4 + safe),
          child: isOffer
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        cost,
                        const SizedBox(width: Space.x3),
                        Expanded(
                          child: booking.answerBy == null
                              ? const SizedBox()
                              : Align(alignment: AlignmentDirectional.centerEnd, child: AnswerGauge(booking.answerBy!)),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.x3),
                    AnswerButtons(job),
                  ],
                )
              : Row(
                  children: [
                    cost,
                    const SizedBox(width: 14),
                    Expanded(child: NextStep(job)),
                  ],
                ),
        ),
      ),
    );
  }
}
