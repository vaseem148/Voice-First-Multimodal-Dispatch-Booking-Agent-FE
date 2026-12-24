import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/trip_times.dart';
import 'package:nida_app/features/bookings/visit_dial.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';

/// The visit that somebody waits for right now: how long it still takes, who comes and what for. "Follow" opens its page.
class TripCard extends ConsumerWidget {
  const new(this.trip, {this.dial = false, super.key});

  final BookingBrief trip;

  /// With the arrival dial, where there is room for it.
  final bool dial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visit = ref.watch(bookingProvider(trip.id)).value;
    return dial && visit != null ? _large(context, visit) : _small(context, visit);
  }

  String _what(BuildContext context) => context.two(context.local(trip.service.name), context.placeName(trip.place));

  void _open(BuildContext context) => context.open(Paths.booking(trip.id));

  Widget _small(BuildContext context, Visit? visit) {
    final type = context.type;
    final colors = context.colors;
    final sentence = visit == null ? null : context.sentenceOf(visit);
    return NCard(
      padding: const EdgeInsets.all(Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (visit == null) NPic(trip.service.icon) else Ticking(builder: (context) => _figure(context, visit)),
              const SizedBox(width: Space.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sentence?.title ?? context.local(trip.service.name),
                      style: type.strong.copyWith(fontSize: 17),
                    ),
                    Text(
                      sentence == null ? context.placeName(trip.place) : _what(context),
                      style: type.small.copyWith(color: colors.inkSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x4),
          NButton(context.words.follow, expand: true, onPressed: () => _open(context)),
        ],
      ),
    );
  }

  /// The minutes, large; a pictogram while nobody drives.
  Widget _figure(BuildContext context, Visit visit) {
    final eta = visit.etaAt;
    if (visit.state != BookingState.enRoute || eta == null) return NPic(trip.service.icon);
    final minutes = TripTimes(now: visit.seenAt, eta: eta).minutes;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 52),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.format.number(minutes), style: context.type.price.tabular),
            Text(context.words.minutesShort, style: context.type.small.copyWith(color: context.colors.inkSoft)),
          ],
        ),
      ),
    );
  }

  Widget _large(BuildContext context, Visit visit) {
    final sentence = context.sentenceOf(visit);
    final type = context.type;
    return NCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (VisitDial.isFor(visit.booking))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x5),
              child: VisitDial(visit, radius: 136),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x6, Space.x4, Space.x6, Space.x6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(sentence.title, textAlign: TextAlign.center, style: type.title),
                if (sentence.line case final line?)
                  Text(
                    line,
                    textAlign: TextAlign.center,
                    style: type.body.copyWith(color: context.colors.inkSoft),
                  ),
                const SizedBox(height: Space.x5),
                Row(
                  children: [
                    NPic(trip.service.icon, size: 44),
                    const SizedBox(width: 13),
                    Expanded(child: Text(_what(context), style: type.strong)),
                    const SizedBox(width: Space.x3),
                    NButton(context.words.follow, onPressed: () => _open(context)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
