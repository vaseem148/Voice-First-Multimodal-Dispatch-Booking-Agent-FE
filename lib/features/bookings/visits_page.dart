import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/trip_card.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/features/parts/unit_sign.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/trip_map.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/bookings.dart';
import 'package:nida_app/state/opening.dart';
import 'package:nida_app/state/places.dart';

/// All visits of a customer: the one that comes now, those that will come, and those that are over.
class VisitsPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(bookingsProvider);
    return Title(
      title: '${context.words.navBookings} · ${context.words.appName}',
      color: context.colors.land,
      child: switch (visits) {
        AsyncValue(:final value?) when value.isEmpty => _Nothing(),
        AsyncValue(:final value?) => _Lists(value),
        AsyncValue(:final Failure error?) => FailureView(
          error,
          onTryAgain: () => ref.read(bookingsProvider.notifier).again(),
        ),
        _ => const _Loading(),
      },
    );
  }
}

class _Nothing extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: NEmpty(
          icon: NIcons.calendar,
          title: context.words.bookingsEmpty,
          text: context.words.bookingsEmptyText,
          action: NButton.sun(context.words.talkToNida, icon: NIcons.mic, onPressed: () => context.open(Paths.talk)),
        ),
      ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => _Column(
    children: [
      Padding(
        padding: const EdgeInsets.only(top: Space.x14),
        child: NLate(
          child: NBones(
            label: context.words.loading,
            child: const Column(spacing: Space.x4, children: [NTicketBones(), NTicketBones()]),
          ),
        ),
      ),
    ],
  );
}

/// The column of the page: its edges, and room below for the voice button.
class _Column extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.fromLTRB(Space.phone, Space.x2, Space.phone, 120 + MediaQuery.viewPaddingOf(context).bottom),
    children: children,
  );
}

class _Lists extends ConsumerWidget {
  const new(this.visits);

  final Visits visits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final wide = context.isWide;
    final Visits(:now, :later, :over) = visits;
    final list = _Column(
      children: [
        Semantics(header: true, child: Text(words.navBookings, style: context.type.hero)),
        if (now.isNotEmpty) ...[
          _Heading(words.onTheWay),
          for (final trip in now)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x4),
              child: TripCard(trip, dial: wide),
            ),
        ],
        if (later.isNotEmpty) ...[
          _Heading(words.comingUp),
          for (final visit in later)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x3),
              child: _Ticket(visit),
            ),
        ],
        if (over.isNotEmpty) ...[_Heading(words.finished), _Finished(visits)],
      ],
    );
    final next = visits.open.firstOrNull;
    if (!wide || next == null) {
      return Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: list),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: list),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.phone, Space.x2, Space.phone, Space.x8),
            child: _NextMap(next, now: now.contains(next)),
          ),
        ),
      ],
    );
  }
}

/// Where the next visit is, and the van when somebody is on the way already.
class _NextMap extends ConsumerWidget {
  const new(this.visit, {required this.now});

  final BookingBrief visit;
  final bool now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = now ? ref.watch(bookingProvider(visit.id)).value : null;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 520),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card),
        child: TripMap(
          // A map of its own for each visit: it begins where the visit is.
          key: ValueKey(visit.id),
          place: LatLng(visit.place.lat, visit.place.lng),
          van: trip?.van,
          legs: trip?.legs ?? const [],
          sign: signOf(visit.unit?.kind),
          arrived: visit.state == BookingState.arrived || visit.state == BookingState.working,
          label: context.placeName(visit.place),
          labels: ref.watch(mapLabelsProvider),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x6, bottom: Space.x3),
    child: Semantics(header: true, child: Text(text, style: context.type.heading)),
  );
}

/// A visit that will come: the upper part of a ticket, with the day as large as in a calendar.
class _Ticket extends StatelessWidget {
  const new(this.visit);

  final BookingBrief visit;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final format = context.format;
    final soft = type.small.copyWith(color: colors.inkSoft);
    final (:day, :month) = format.dayParts(visit.windowStart);
    final when = context.two(format.dayShort(visit.windowStart), format.window(visit.windowStart, visit.windowEnd));
    final unit = visit.unit;
    return Pressable(
      link: true,
      radius: Radii.card,
      onPressed: () => context.open(Paths.booking(visit.id)),
      builder: (context, state) => AnimatedSlide(
        duration: context.isStill ? Duration.zero : Motion.quick,
        offset: Offset(0, state.hovered && !state.pressed ? -.015 : 0),
        child: NTicket(
          stub: Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 64),
                child: ExcludeSemantics(
                  child: Column(
                    children: [
                      Text(day, style: type.price.tabular),
                      const SizedBox(height: Space.x1),
                      Text(month, style: soft),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Space.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.local(visit.service.name), style: type.strong.copyWith(fontSize: 17)),
                    Text(when, style: type.body),
                    Text(
                      unit == null
                          ? context.placeName(visit.place)
                          : context.two(context.placeName(visit.place), context.local(unit.name)),
                      style: soft,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.x3),
              NPic(visit.service.icon, size: 44),
            ],
          ),
        ),
      ),
    );
  }
}

class _Finished extends ConsumerStatefulWidget {
  const new(this.visits);

  final Visits visits;

  @override
  ConsumerState<_Finished> createState() => _FinishedState();
}

class _FinishedState extends ConsumerState<_Finished> {
  bool _busy = false;
  Failure? _failure;

  Future<void> _more() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await ref.read(bookingsProvider.notifier).more();
    } on Failure catch (failure) {
      _failure = failure;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, visit) in widget.visits.over.indexed) ...[if (i > 0) const NLine(indent: 57), _Row(visit)],
      if (widget.visits.hasMore)
        Padding(
          padding: const EdgeInsets.only(top: Space.x4),
          child: Column(
            spacing: Space.x2,
            children: [
              if (_failure case final failure?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    context.explain(failure),
                    textAlign: TextAlign.center,
                    style: context.type.small.copyWith(color: context.colors.bad),
                  ),
                ),
              NButton.mist(context.words.showMore, busy: _busy, onPressed: _more),
            ],
          ),
        ),
    ],
  );
}

class _Row extends ConsumerWidget {
  const new(this.visit);

  final BookingBrief visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    final unit = visit.unit;
    final done = visit.state == BookingState.done;
    final facts = [
      inOnePiece(format.dayShort(visit.windowStart)),
      if (unit != null && done) context.firstName(unit.name),
      if (done) inOnePiece(format.money(visit.totalFils)) else context.stateOf(visit.state),
    ];
    return NRow(
      leading: NPic(visit.service.icon, size: 44),
      title: context.local(visit.service.name),
      subtitle: facts.join(' · '),
      onPressed: () => context.open(Paths.booking(visit.id)),
      trailing: NButton.mist(
        words.bookAgain,
        size: ButtonSize.small,
        onPressed: () {
          ref.read(openingProvider.notifier).leave(Says(words.sayBookAgain(visit.code)));
          context.open(Paths.talk);
        },
      ),
    );
  }
}
