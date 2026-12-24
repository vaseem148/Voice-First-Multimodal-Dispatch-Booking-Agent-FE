import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/calls.dart';
import 'package:nida_app/app/paths.dart';

import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/price_lines.dart';
import 'package:nida_app/features/bookings/to_calendar.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/features/parts/ticking.dart';

import 'package:nida_app/features/talk/words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/talk.dart';

/// What an offer looks like at this moment.
enum QuoteLook {
  /// It can be accepted.
  open,

  /// Its time is over, and nothing has come after it.
  expired,

  /// A newer one has taken its place, or nobody wanted it.
  replaced,

  /// It was accepted: the ticket of the booking stands below it.
  taken;

  static QuoteLook of(Quote quote, Talk talk, DateTime now) {
    final own = talk.messages.where((it) => it.card?.quote?.id == quote.id).lastOrNull;
    final later = [
      for (final message in talk.messages)
        if (own != null && message.seq > own.seq) message,
    ];
    if (later.any((it) => it.card?.booking != null)) return taken;
    if (later.any((it) => it.card?.quote != null)) return replaced;
    if (!now.isBefore(quote.expiresAt)) return expired;
    return talk.conversation.openQuoteId == quote.id ? open : replaced;
  }
}

/// An offer as a ticket: what, where and when above the tear, the price and the yes below it.
class QuoteCard extends ConsumerWidget {
  const new(this.quote, {required this.talk, required this.message, super.key});

  final Quote quote;
  final Talk talk;

  /// The message with the offer: its suggestions are the answers that the ticket shows as buttons.
  final Message message;

  /// "Another time" under the offer: a button of the ticket, not one more chip below it.
  static bool isOnTicket(Suggestion suggestion) =>
      suggestion.kind == SuggestionKind.confirm || _anotherTime.contains(suggestion.label);
  static final Set<String> _anotherTime = {for (final locale in Words.supportedLocales) lookupWords(locale).quoteOther};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // While it is open the time that is left runs down; afterwards nothing changes any more.
    if (QuoteLook.of(quote, talk, clock.now()) != QuoteLook.open) return _picture(context, ref);
    return Ticking(builder: (context) => _picture(context, ref));
  }

  Widget _picture(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final look = QuoteLook.of(quote, talk, clock.now());
    // In an emergency nothing is shown that books something.
    if (talk.isEmergency || look == QuoteLook.taken) return const SizedBox.shrink();
    return switch (look) {
      QuoteLook.open => NTicket(
        stub: _stub(context),
        pay: _Offer(quote: quote, talk: talk, message: message),
      ),
      QuoteLook.expired when !talk.isClosed => NTicket(
        stub: _stub(context),
        pay: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(words.quoteExpired, style: context.type.strong),
            const SizedBox(height: Space.x3),
            NButton(
              words.quoteAskAgain,
              expand: true,
              icon: NIcons.refresh,
              onPressed: talk.isWaiting
                  ? null
                  : () => ref.read(talkProvider.notifier).say(words.sayPriceAgain, input: InputMode.button),
            ),
          ],
        ),
      ),
      _ => _Struck(quote),
    };
  }

  Widget _stub(BuildContext context) => _Stub(
    title: switch (quote.purpose) {
      QuotePurpose.reschedule when quote.bookingCode != null => context.words.quoteMoveTitle(quote.bookingCode!),
      _ => null,
    },
    service: quote.service,
    place: context.wayOf(quote.place, quote.destination),
    kind: quote.kind,
    from: quote.windowStart,
    to: quote.windowEnd,
    promise: quote.promiseMin,
  );
}

/// The upper half of a ticket: what, where, when.
class _Stub extends StatelessWidget {
  const new({
    required this.service,
    required this.place,
    required this.kind,
    required this.from,
    required this.to,
    this.promise,
    this.title,
    this.head,
  });

  final ServiceRef service;
  final String place;
  final BookingKind kind;
  final DateTime from;
  final DateTime to;

  /// Minutes until somebody is there, for an urgent visit.
  final int? promise;
  final String? title;
  final Widget? head;

  @override
  Widget build(BuildContext context) {
    final urgent = kind == BookingKind.urgent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (head case final head?) ...[head, const SizedBox(height: Space.x3)],
        if (title case final title?) ...[
          Text(title, style: context.type.strong.copyWith(color: context.colors.seaDeep)),
          const SizedBox(height: Space.x2),
        ],
        NTicketWhat(
          icon: service.icon,
          service: context.local(service.name),
          place: place,
          day: urgent ? null : context.format.day(from),
          window: urgent
              ? context.words.withinTime(
                  context.format.wait(Duration(minutes: promise ?? to.difference(from).inMinutes.clamp(1, 240))),
                )
              : context.format.window(from, to),
        ),
      ],
    );
  }
}

/// Below the tear of an offer: the price, how long it is held, the answers.
class _Offer extends ConsumerStatefulWidget {
  const new({required this.quote, required this.talk, required this.message});

  final Quote quote;
  final Talk talk;
  final Message message;

  @override
  ConsumerState<_Offer> createState() => _OfferState();
}

class _OfferState extends ConsumerState<_Offer> {
  static const _hurry = Duration(minutes: 2);

  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final type = context.type;
    final colors = context.colors;
    final Quote(:id, :lines, :totalFils, :oldTotalFils, :expiresAt, :purpose, :vatFils) = widget.quote;
    final soft = type.small.copyWith(color: colors.inkSoft);
    final left = expiresAt.difference(clock.now());
    final talk = widget.talk;
    final isSaid = talk.unsent.any((it) => it.request.kind == MessageKind.confirm && it.failure == null);
    final isTaken = isSaid || (talk.isWaiting && talk.messages.lastOrNull?.kind == MessageKind.confirm);
    final canAnswer = !talk.isWaiting && talk.writing == null;
    final notifier = ref.read(talkProvider.notifier);
    // The agent has its own words for the yes ("Yes, send them"), as long as they are in the language of the page.
    final own = widget.message.language == context.language
        ? widget.message.suggestions.where((it) => it.kind == SuggestionKind.confirm).firstOrNull?.label
        : null;
    final yes = own ?? (purpose == QuotePurpose.reschedule ? words.quoteMoveYes : words.quoteYes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _isOpen,
          hint: words.priceDetails,
          child: Pressable(
            radius: Radii.field,
            tooltip: words.priceDetails,
            onPressed: () => setState(() => _isOpen = !_isOpen),
            builder: (context, state) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Space.x2,
                  children: [
                    Text(context.format.money(totalFils), style: type.price),
                    Text(words.withVat, style: type.body.copyWith(color: colors.inkSoft)),
                    if (oldTotalFils case final old? when old != totalFils)
                      Text(
                        context.format.money(old),
                        style: type.body.copyWith(color: colors.inkSoft, decoration: TextDecoration.lineThrough),
                      ),
                    NIcon(_isOpen ? NIcons.up : NIcons.down, size: 18, color: colors.inkSoft),
                  ],
                ),
                const SizedBox(height: Space.x1),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: Space.x3,
                  children: [
                    if (!_isOpen)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [for (final line in context.linesInWords(lines)) Text(line, style: soft)],
                      ),
                    Text(
                      left < _hurry
                          ? words.quoteSecondsLeft(context.format.countdown(left.isNegative ? Duration.zero : left))
                          : words.quoteHeld(context.format.time(expiresAt)),
                      style: left < _hurry
                          ? soft.copyWith(color: colors.ink, fontWeight: FontWeight.w700).tabular
                          : soft,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_isOpen) ...[
          const SizedBox(height: Space.x2),
          PriceLines(lines: lines, totalFils: totalFils, vatFils: vatFils),
        ],
        const SizedBox(height: 15),
        NTicketButtons(
          first: NButton.sun(
            yes,
            expand: true,
            busy: isTaken,
            onPressed: canAnswer ? () => notifier.confirm(id, words: yes) : null,
          ),
          second: NButton.mist(
            words.quoteOther,
            onPressed: canAnswer ? () => notifier.say(words.quoteOther, input: InputMode.button) : null,
          ),
        ),
      ],
    );
  }
}

/// An offer that does not count any more: one line, struck through.
class _Struck extends StatelessWidget {
  const new(this.quote);

  final Quote quote;

  @override
  Widget build(BuildContext context) {
    final urgent = quote.kind == BookingKind.urgent;
    final text = urgent
        ? context.two(context.local(quote.service.name), context.format.money(quote.totalFils))
        : context.two(
            context.format.dayShort(quote.windowStart),
            context.format.window(quote.windowStart, quote.windowEnd),
          );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        label: context.two(context.words.quoteReplaced, text),
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: Space.x2),
          decoration: ShapeDecoration(color: context.colors.sunken, shape: const StadiumBorder()),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              NIcon(urgent ? quote.service.icon : NIcons.calendar, size: 17, color: context.colors.inkSoft),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  text,
                  style: context.type.small.copyWith(
                    color: context.colors.inkSoft,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The visit that has been booked, with who comes and the way to its page.
class BookedCard extends ConsumerWidget {
  const new(this.visit, {super.key});

  final BookingBrief visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final type = context.type;
    final urgent = visit.kind == BookingKind.urgent;
    final price = Text(context.format.money(visit.totalFils), style: type.heading.copyWith(fontSize: 21));
    return NTicket(
      stub: _Stub(
        head: Row(
          children: [
            if (visit.state == BookingState.cancelled) NBadge(words.stateCancelled) else NBadge.good(words.booked),
            const Spacer(),
            Ltr(visit.code, style: type.small.copyWith(color: context.colors.inkSoft)),
          ],
        ),
        service: visit.service,
        place: context.wayOf(visit.place, visit.destination),
        kind: visit.kind,
        from: visit.windowStart,
        to: visit.windowEnd,
      ),
      pay: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (visit.unit case final unit?)
            NRow(
              padding: EdgeInsets.zero,
              leading: NAvatar(NAvatar.initialsOf(context.local(unit.name))),
              title: context.local(unit.name),
              subtitle: context.local(unit.vehicle),
              trailing: price,
            )
          else
            Row(
              children: [
                Expanded(
                  child: Text(words.whoLater, style: type.small.copyWith(color: context.colors.inkSoft)),
                ),
                const SizedBox(width: Space.x3),
                price,
              ],
            ),
          const SizedBox(height: 15),
          NTicketButtons(
            first: NButton(
              urgent ? words.follow : words.seeBooking,
              expand: true,
              onPressed: () => context.open(Paths.booking(visit.id)),
            ),
            second: urgent
                ? null
                : NButton.mist(
                    words.calendar,
                    icon: NIcons.calendar,
                    onPressed: () => unawaited(_toCalendar(context, ref)),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _toCalendar(BuildContext context, WidgetRef ref) async {
    try {
      final detail = await ref.read(apiProvider).getBooking(id: visit.id);
      if (context.mounted) await toCalendar(context, detail.booking);
    } on Failure catch (failure) {
      if (context.mounted) showNToast(context, context.explain(failure));
    }
  }
}

/// What Nida has seen on a photo, as something to agree to.
class FindingAnswers extends ConsumerWidget {
  const new(this.finding, {required this.talk, super.key});

  final Finding finding;
  final Talk talk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final notifier = ref.read(talkProvider.notifier);
    void Function()? say(String text) => talk.isWaiting ? null : () => notifier.say(text, input: InputMode.button);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (finding.confidence == FindingConfidence.low) ...[
          Text(words.findingUnsure, style: context.type.small.copyWith(color: context.colors.inkSoft)),
          const SizedBox(height: Space.x2),
        ],
        NChips(
          children: [
            if (finding.service case final service?)
              NChip(context.local(service.name), icon: service.icon, onPressed: say(context.local(service.name))),
            NChip(words.sayNotThis, onPressed: say(words.sayNotThis)),
          ],
        ),
      ],
    );
  }
}

/// People may be in danger: what to do now, and the numbers that help.
class EmergencyCard extends ConsumerWidget {
  const new(this.emergency, {super.key});

  final Emergency emergency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final call = ref.read(callProvider);
    final (kind, icon) = switch (emergency.kind) {
      EmergencyKind.fire => (words.dangerFire, NIcons.fire),
      EmergencyKind.gas => (words.dangerGas, NIcons.gas),
      EmergencyKind.medical => (words.dangerMedical, NIcons.medical),
      EmergencyKind.crime => (words.dangerCrime, NIcons.police),
      EmergencyKind.other => (words.outcomeEmergency, NIcons.warning),
    };
    return DangerCard(
      kind: kind,
      icon: icon,
      advice: context.local(emergency.advice),
      calls: [
        for (final it in emergency.numbers)
          (
            label: switch (it.kind) {
              EmergencyNumberKind.police => words.callPolice(context.format.digits(it.number)),
              EmergencyNumberKind.ambulance => words.callAmbulance(context.format.digits(it.number)),
              EmergencyNumberKind.civilDefence => words.callCivilDefence(context.format.digits(it.number)),
              EmergencyNumberKind.other => '${context.local(it.name)} ${context.format.digits(it.number)}',
            },
            onPressed: () => unawaited(call(it.number)),
          ),
      ],
    );
  }
}

/// Who is there now: a quiet line in the middle of the conversation.
class HandoverLine extends StatelessWidget {
  const new(this.handover, {super.key});

  final Handover handover;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final name = handover.name == null ? null : context.firstName(handover.name!);
    final text = switch (handover.state) {
      HandoverState.asked => words.handoverAsked,
      HandoverState.joined when name != null => words.handoverJoined(name),
      HandoverState.joined => words.handoverAsked,
      HandoverState.left => words.handoverLeft,
      HandoverState.other => null,
    };
    if (text == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          const Expanded(child: NLine()),
          Flexible(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x3),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: context.type.small.copyWith(color: context.colors.inkSoft),
              ),
            ),
          ),
          const Expanded(child: NLine()),
        ],
      ),
    );
  }
}
