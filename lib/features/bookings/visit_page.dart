import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/price_lines.dart';
import 'package:nida_app/features/bookings/trip_times.dart';
import 'package:nida_app/features/bookings/visit_dial.dart';
import 'package:nida_app/features/bookings/visit_parts.dart';
import 'package:nida_app/features/bookings/visit_story.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/below.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/features/parts/unit_sign.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/trip_map.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/opening.dart';
import 'package:nida_app/state/places.dart';

/// One visit from edge to edge: the map with the van on its way, and the ticket with everything else.
class VisitPage extends ConsumerWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(bookingProvider(id));
    return Scaffold(
      backgroundColor: context.colors.mapLand,
      body: switch (page) {
        AsyncValue(:final value?) => Ticking(
          every: const Duration(seconds: 5),
          builder: (context) => Title(
            title: _title(context, value),
            color: context.colors.land,
            child: context.isWide ? _Wide(value) : _Phone(value),
          ),
        ),
        AsyncValue(:final Failure error?) => Padding(
          padding: const EdgeInsets.only(top: 92),
          child: FailureView(error, onTryAgain: () => ref.read(bookingProvider(id).notifier).again()),
        ),
        _ => const _Loading(),
      },
    );
  }

  /// The minutes stand in the tab of the browser, for somebody who does something else meanwhile.
  static String _title(BuildContext context, Visit visit) {
    final eta = visit.etaAt;
    if (visit.state == BookingState.enRoute && eta != null) {
      final minutes = TripTimes(now: visit.seenAt, eta: eta).minutes;
      return context.words.trackTab('${context.format.number(minutes)} ${context.words.minutesShort}');
    }
    return '${visit.booking.code} · ${context.words.appName}';
  }
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final wide = context.isWide;
    return Align(
      alignment: wide ? AlignmentDirectional.centerEnd : Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.all(wide ? Space.x4 : 0),
        child: SizedBox(
          width: wide ? Sizes.panel : double.infinity,
          height: wide ? double.infinity : 388,
          child: NLate(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.sheet,
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(Radii.sheet),
                  bottom: Radius.circular(wide ? Radii.sheet : 0),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.phone, Space.x14, Space.phone, Space.phone),
                child: NBones(
                  label: context.words.loading,
                  child: const Column(
                    children: [
                      NBone.round(96),
                      SizedBox(height: Space.x6),
                      NBone(width: 220, height: 22),
                      SizedBox(height: Space.x3),
                      NBone(width: 160),
                      SizedBox(height: Space.x6),
                      NBone(height: 70, radius: Radii.bubble),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Map extends ConsumerWidget {
  const new(this.visit, {required this.room, required this.attribution});

  final Visit visit;
  final EdgeInsets room;
  final EdgeInsets attribution;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booking = visit.booking;
    return TripMap(
      place: visit.place,
      van: visit.van,
      legs: visit.legs,
      sign: signOf(booking.unit?.kind),
      arrived:
          booking.state == BookingState.arrived ||
          booking.state == BookingState.working ||
          booking.state == BookingState.done,
      room: room,
      attribution: attribution,
      labels: ref.watch(mapLabelsProvider),
      label: context.two(context.placeName(booking.place), context.sentenceOf(visit).whole),
    );
  }
}

/// The voice button of this page listens at once, and Nida knows which visit is meant.
class _Ask extends ConsumerWidget {
  const new(this.booking);

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) => VoiceButton(
    phase: VoicePhase.idle,
    size: VoiceSize.floating,
    label: context.words.talkToNida,
    onPressed: () {
      ref.read(openingProvider.notifier).leave(Listens(context.words.sayQuestion(booking.code)));
      context.open(Paths.talk);
    },
  );
}

/// "Last seen 40 seconds ago", as soon as the van has been quiet for longer than usual.
class _LastSeen extends StatelessWidget {
  const new(this.visit, {this.center = false, this.glow});

  final Visit visit;
  final bool center;
  final List<Shadow>? glow;

  @override
  Widget build(BuildContext context) => Ticking(
    builder: (context) => visit.silence == null
        ? const SizedBox()
        : Text(
            context.words.lastSeen(context.format.ago(visit.heardAt!)),
            textAlign: center ? TextAlign.center : null,
            style: context.type.body.copyWith(color: context.colors.warn, fontWeight: FontWeight.w600, shadows: glow),
          ),
  );
}

class _Phone extends StatefulWidget {
  const new(this.visit);

  final Visit visit;

  @override
  State<_Phone> createState() => _PhoneState();
}

class _PhoneState extends State<_Phone> {
  final _scroll = ScrollController();

  /// Above the sheet: the voice button, and what makes the demo faster.
  static const double _band = 78;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    final booking = visit.booking;
    final colors = context.colors;
    final safe = MediaQuery.viewPaddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        // Who waits looks at the map; what is over is read.
        final peek = booking.state.isOver ? height * .66 : math.min(388 + safe.bottom, height * .6);
        final gap = height - peek;
        double top() => gap - (_scroll.hasClients ? _scroll.offset : 0);
        return Stack(
          fit: StackFit.expand,
          children: [
            _Map(
              visit,
              room: EdgeInsets.only(top: safe.top + 60, bottom: peek + _band),
              attribution: EdgeInsets.fromLTRB(Space.x3, 0, Space.x3, peek + Space.x2),
            ),
            Below(
              edge: top,
              child: CustomScrollView(
                controller: _scroll,
                // What is left of the window lies over the shadow at the end of a short ticket: it goes on without a seam.
                paintOrder: SliverPaintOrder.lastIsTop,
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: gap)),
                  SliverToBoxAdapter(child: _Sheet(visit)),
                  // Whatever is left of the window below a short ticket.
                  SliverFillRemaining(hasScrollBody: false, child: ColoredBox(color: colors.sheet)),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: _scroll,
              builder: (context, child) {
                final edge = top();
                // It goes with the sheet, and is gone before it would reach the buttons at the top.
                final seen = ((edge - _band - safe.top - 60) / 40).clamp(0.0, 1.0);
                return Positioned(
                  top: edge - _band,
                  left: Space.phone,
                  right: Space.phone,
                  height: _band - Space.x4,
                  child: IgnorePointer(
                    ignoring: seen < .5,
                    child: Opacity(opacity: seen, child: child),
                  ),
                );
              },
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      // Large letters on a small phone: smaller is better than cut.
                      child: booking.can.speedUp ? FittedBox(fit: BoxFit.scaleDown, child: SpeedUp(booking.id)) : null,
                    ),
                  ),
                  const SizedBox(width: Space.x3),
                  _Ask(booking),
                ],
              ),
            ),
            // The ticket has been pushed up below the buttons: they get a ground of their own.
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
            PositionedDirectional(top: safe.top + 10, end: Space.phone, child: _Code(booking.code)),
          ],
        );
      },
    );
  }
}

/// The number of a visit, over the map.
class _Code extends StatelessWidget {
  const new(this.code);

  final String code;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 46),
    padding: const EdgeInsets.symmetric(horizontal: 17, vertical: Space.x2),
    alignment: Alignment.center,
    decoration: ShapeDecoration(color: context.colors.sheet, shape: const StadiumBorder(), shadows: context.colors.low),
    child: Ltr(code, style: context.type.strong.tabular),
  );
}

/// The ticket of a phone. It hangs over the lower half of the map and can be pushed up like any other page.
class _Sheet extends StatelessWidget {
  const new(this.visit);

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final booking = visit.booking;
    final type = context.type;
    final sentence = context.sentenceOf(visit);
    final dial = VisitDial.isFor(booking);
    return NTicket(
      top: Radii.sheet,
      bottom: 0,
      bite: 12,
      padding: EdgeInsets.zero,
      stub: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.phone),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (dial) VisitDial(visit),
            SizedBox(height: dial ? 22 : Space.x8),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(sentence.title, textAlign: TextAlign.center, style: type.title),
            ),
            if (sentence.line case final line?)
              Text(
                line,
                textAlign: TextAlign.center,
                style: type.body.copyWith(color: context.colors.inkSoft),
              ),
            _LastSeen(visit, center: true),
            const SizedBox(height: Space.x4),
            if (ProofPart.isFor(booking)) ...[ProofPart(booking), const SizedBox(height: Space.x5)],
            DriverCard(booking),
            const SizedBox(height: Space.x5),
          ],
        ),
      ),
      pay: Padding(
        padding: EdgeInsets.fromLTRB(
          Space.phone,
          Space.x5,
          Space.phone,
          Space.x8 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VisitFoot(booking),
            const SizedBox(height: Space.x2),
            PriceFold(lines: booking.lines, totalFils: booking.totalFils, vatFils: booking.vatFils),
            const SizedBox(height: Space.x3),
            VisitButtons(visit),
            const SizedBox(height: Space.x8),
            VisitStory(storyOf(context, visit)),
          ],
        ),
      ),
    );
  }
}

class _Wide extends StatelessWidget {
  const new(this.visit);

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final booking = visit.booking;
    final type = context.type;
    final colors = context.colors;
    final size = MediaQuery.sizeOf(context);
    final tall = size.height >= 820;
    final sentence = context.sentenceOf(visit);
    const panel = Sizes.panel + Space.x4;
    // On narrow windows the large letters would need five lines.
    final style = size.width < 1180 ? type.hero : type.voice;
    // The land shines through around the letters. While no van comes from far away the map is so near that its streets and their names run below them, and one
    // soft light would not be enough.
    final isClose = visit.van == null || visit.isNear;
    final glow = [
      for (final blur in isClose ? const [3.0, 6.0, 12.0, 24.0] : const [14.0])
        Shadow(color: colors.mapLand, blurRadius: blur),
    ];
    return Stack(
      fit: StackFit.expand,
      children: [
        _Map(
          visit,
          room: context.isArabic
              ? const EdgeInsets.fromLTRB(panel, 230, 0, 60)
              : const EdgeInsets.fromLTRB(0, 230, panel, 60),
          attribution: const EdgeInsetsDirectional.fromSTEB(
            118,
            0,
            panel,
            Space.x3,
          ).resolve(Directionality.of(context)),
        ),
        PositionedDirectional(
          start: Space.x10,
          top: 116,
          width: math.min(640, size.width - Sizes.panel - 104),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.x3,
            children: [
              Semantics(
                header: true,
                liveRegion: true,
                child: NBalanced.text(sentence.whole, style: style.copyWith(shadows: glow)),
              ),
              if (sentence.line case final line? when sentence.whole == sentence.title)
                Text(
                  line,
                  style: type.title.copyWith(color: colors.inkSoft, shadows: glow),
                ),
              _LastSeen(visit, glow: glow),
              if (booking.can.speedUp) SpeedUp(booking.id),
            ],
          ),
        ),
        PositionedDirectional(start: Space.x10, bottom: Space.x8, child: _Ask(booking)),
        PositionedDirectional(
          end: Space.x4,
          top: Space.x4,
          bottom: Space.x4,
          width: Sizes.panel,
          child: NTicket(
            top: Radii.sheet,
            bottom: Radii.sheet,
            bite: 12,
            expand: true,
            padding: EdgeInsets.zero,
            stub: _WideStub(visit, tall: tall),
            pay: Padding(
              padding: const EdgeInsets.fromLTRB(Space.x6, Space.x5, Space.x6, Space.x5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VisitFoot(booking),
                  const SizedBox(height: Space.x4),
                  VisitButtons(visit),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The upper part of the panel: the dial and the technician stand still, the history below them can be pushed.
class _WideStub extends StatelessWidget {
  const new(this.visit, {required this.tall});

  final Visit visit;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final booking = visit.booking;
    final dial = VisitDial.isFor(booking);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Space.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (dial) VisitDial(visit, radius: tall ? 150 : 114),
          SizedBox(height: dial ? Space.x8 : Space.x6),
          DriverCard(booking),
          const SizedBox(height: Space.x6),
          if (ProofPart.isFor(booking)) ...[ProofPart(booking), const SizedBox(height: Space.x6)],
          VisitStory(storyOf(context, visit)),
          const SizedBox(height: Space.x5),
          PriceFold(lines: booking.lines, totalFils: booking.totalFils, vatFils: booking.vatFils),
          const SizedBox(height: Space.x2),
          Align(
            child: Ltr(booking.code, style: context.type.small.copyWith(color: context.colors.inkSoft)),
          ),
          const SizedBox(height: Space.x5),
        ],
      ),
    );
  }
}
