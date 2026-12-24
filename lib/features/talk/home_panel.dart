import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_dial.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/bookings.dart';
import 'package:nida_app/state/catalog.dart';
import 'package:nida_app/state/config.dart';
import 'package:nida_app/state/talk.dart';

/// What stands beside the greeting in a wide window: who is coming now, what comes next, and what was done before.
class HomePanel extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final visits = ref.watch(bookingsProvider);
    final units = ref.watch(configProvider).value?.live.unitsOnDuty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: switch (visits) {
            AsyncValue(:final value?) => _Visits(value),
            // The conversation works without this list, so nothing is said about it: the services stand there instead.
            AsyncError() => const _Services(),
            _ => const Padding(padding: EdgeInsets.all(22), child: _Bones()),
          },
        ),
        if (units != null && units > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, Space.x2, 22, Space.x3),
            child: Row(
              children: [
                NIcon(NIcons.van, size: 20, color: context.colors.inkSoft),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Text(
                    words.unitsNow(units, context.format.number(units)),
                    style: context.type.small.copyWith(color: context.colors.inkSoft),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Visits extends StatelessWidget {
  const new(this.visits);

  final Visits visits;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final trip = visits.now.firstOrNull;
    final later = visits.later;
    // Without somebody on the way the next visit is the first thing, as the ticket that it is.
    final ticket = trip == null ? later.firstOrNull : null;
    final next = (trip == null ? later.skip(1) : later).take(2).toList();
    final done = visits.over.where((visit) => visit.state == BookingState.done).take(2).toList();
    if (trip == null && ticket == null && done.isEmpty) return const _Services();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(22, trip == null ? 22 : 0, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (trip != null) _Trip(trip),
          if (ticket != null) ...[
            Text(words.comingUp, style: context.type.title),
            const SizedBox(height: Space.x4),
            _Next(ticket),
          ],
          if (next.isNotEmpty) ...[
            _Label(words.comingUp),
            for (final visit in next)
              NRow(
                leading: NPic(visit.service.icon, size: 46),
                title: context.local(visit.service.name),
                subtitle: context.windowOf(visit.windowStart, visit.windowEnd),
                trailing: NBadge(words.booked),
                onPressed: () => context.open(Paths.booking(visit.id)),
              ),
          ],
          if (done.isNotEmpty) ...[_Label(words.earlier), for (final visit in done) _Done(visit)],
          if (trip == null && ticket == null) const _Services(isBelow: true),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.type.small.copyWith(fontWeight: FontWeight.w700, color: context.colors.inkSoft),
      ),
    ),
  );
}

/// The visit that is under way, with the arrival as a dial that hangs from the upper edge.
class _Trip extends ConsumerWidget {
  const new(this.trip);

  final BookingBrief trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visit = ref.watch(bookingProvider(trip.id)).value;
    final what = context.two(context.local(trip.service.name), context.placeName(trip.place));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (visit != null && VisitDial.isFor(visit.booking))
          VisitDial(visit, radius: 130)
        else
          const SizedBox(height: 22),
        NRow(
          leading: trip.unit == null
              ? NPic(trip.service.icon, size: 48)
              : NAvatar(NAvatar.initialsOf(context.local(trip.unit!.name)), size: 48),
          title: visit == null ? context.local(trip.service.name) : context.sentenceOf(visit).title,
          subtitle: what,
          trailing: NButton(context.words.follow, onPressed: () => context.open(Paths.booking(trip.id))),
        ),
      ],
    );
  }
}

class _Next extends StatelessWidget {
  const new(this.visit);

  final BookingBrief visit;

  @override
  Widget build(BuildContext context) => Pressable(
    link: true,
    radius: Radii.card,
    touch: 0,
    onPressed: () => context.open(Paths.booking(visit.id)),
    builder: (context, _) => NTicket(
      stub: NTicketWhat(
        icon: visit.service.icon,
        service: context.local(visit.service.name),
        place: context.placeName(visit.place),
        day: context.format.day(visit.windowStart),
        window: context.format.window(visit.windowStart, visit.windowEnd),
      ),
    ),
  );
}

class _Done extends ConsumerWidget {
  const new(this.visit);

  final BookingBrief visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final date = context.format.dayOfMonth(visit.windowStart);
    final who = visit.unit == null ? null : context.local(visit.unit!.name);
    return NRow(
      leading: NPic(visit.service.icon, size: 46),
      title: context.local(visit.service.name),
      subtitle: who == null ? date : context.two(date, who),
      trailing: NButton.mist(
        words.bookAgain,
        size: ButtonSize.small,
        onPressed: () => ref.read(talkProvider.notifier).say(words.sayBookAgain(visit.code), input: InputMode.button),
      ),
    );
  }
}

/// For somebody who has no visit yet: what is asked for most, and what it costs.
class _Services extends ConsumerWidget {
  const new({this.isBelow = false});

  /// Below other things, instead of alone in the panel.
  final bool isBelow;

  static const _asked = ['ac_not_cooling', 'water_leak', 'flat_tyre'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final services = ref.watch(servicesProvider).value;
    if (services == null) return const SizedBox.shrink();
    final first = [for (final code in _asked) ?services.where((it) => it.code == code).firstOrNull];
    final three = [
      ...first,
      for (final service in services)
        if (!first.contains(service)) service,
    ].take(3);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isBelow) _Label(words.servicesTitle) else Text(words.servicesTitle, style: context.type.title),
        for (final service in three)
          NRow(
            leading: NPic(service.icon, size: 46),
            title: context.local(service.name),
            subtitle: words.priceFrom(context.format.money(service.fromFils)),
            trailing: NButton.mist(
              words.book,
              size: ButtonSize.small,
              onPressed: () =>
                  ref.read(talkProvider.notifier).say(context.local(service.name), input: InputMode.button),
            ),
          ),
      ],
    );
    return isBelow ? column : SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 26, 22, 18), child: column);
  }
}

class _Bones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => NLate(
    child: NBones(
      label: context.words.loading,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NBone(width: double.infinity, height: 120, radius: Radii.card),
          SizedBox(height: Space.x5),
          NBone(width: 120),
          SizedBox(height: Space.x4),
          NBone(width: double.infinity, height: 46, radius: Radii.pic),
          SizedBox(height: Space.x3),
          NBone(width: double.infinity, height: 46, radius: Radii.pic),
        ],
      ),
    ),
  );
}
