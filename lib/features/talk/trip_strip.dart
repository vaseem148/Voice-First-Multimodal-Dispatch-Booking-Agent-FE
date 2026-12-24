import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/trip_times.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';

/// The visit that matters most right now, in one line on top of the conversation of a phone: the minutes until somebody is there, or the day of the next visit.
class TripStrip extends ConsumerWidget {
  const new(this.trip, {required this.isNow, super.key});

  final BookingBrief trip;

  /// Somebody is coming, or is there. Otherwise it is on another day.
  final bool isNow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.type;
    final colors = context.colors;
    final visit = isNow ? ref.watch(bookingProvider(trip.id)).value : null;
    final title = visit == null ? context.local(trip.service.name) : context.sentenceOf(visit).title;
    final what = isNow
        ? visit == null
              ? context.placeName(trip.place)
              : context.two(context.local(trip.service.name), context.placeName(trip.place))
        : context.windowOf(trip.windowStart, trip.windowEnd);
    return NCard(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 9, 12, 9),
      onPressed: isNow ? null : () => context.open(Paths.booking(trip.id)),
      child: Row(
        children: [
          if (visit != null)
            Ticking(builder: (context) => _minutes(context, visit))
          else if (isNow)
            NPic(trip.service.icon, size: 46)
          else
            _Day(trip.windowStart),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.strong),
                Text(what, style: type.small.copyWith(color: colors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(width: Space.x2),
          if (isNow)
            NButton(context.words.follow, size: ButtonSize.small, onPressed: () => context.open(Paths.booking(trip.id)))
          else
            const NIcon(NIcons.forward, size: 20),
        ],
      ),
    );
  }

  Widget _minutes(BuildContext context, Visit visit) {
    final eta = visit.etaAt;
    if (visit.state != BookingState.enRoute || eta == null) return NPic(trip.service.icon, size: 46);
    final minutes = TripTimes(now: visit.seenAt, eta: eta).minutes;
    return _Figure(figure: context.format.number(minutes), below: context.words.minutesShort);
  }
}

class _Day extends StatelessWidget {
  const new(this.at);

  final DateTime at;

  @override
  Widget build(BuildContext context) {
    final (:day, :month) = context.format.dayParts(at);
    return _Figure(figure: day, below: month);
  }
}

class _Figure extends StatelessWidget {
  const new({required this.figure, required this.below});

  final String figure;
  final String below;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 42),
      child: Column(
        children: [
          Text(figure, style: context.type.price.copyWith(fontSize: 33, height: context.isArabic ? 1.1 : 1).tabular),
          Text(
            below,
            style: context.type.tiny.copyWith(fontWeight: FontWeight.w700, color: context.colors.inkSoft),
          ),
        ],
      ),
    ),
  );
}
