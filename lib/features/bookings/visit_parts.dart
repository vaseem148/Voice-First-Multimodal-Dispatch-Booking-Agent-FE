import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/cancel_sheet.dart';
import 'package:nida_app/features/bookings/note_sheet.dart';
import 'package:nida_app/features/bookings/to_calendar.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/media/server_photo.dart';
import 'package:nida_app/features/parts/calling.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/opening.dart';

/// Who comes: name, vehicle, plate, and the call while there is something to talk about.
class DriverCard extends StatelessWidget {
  const new(this.booking, {super.key});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final unit = booking.unit;
    if (unit == null) return const SizedBox();
    final type = context.type;
    final name = context.local(unit.name);
    final phone = booking.unitPhone;
    return NCard.sunken(
      child: Row(
        children: [
          NAvatar(NAvatar.initialsOf(name), size: 46),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.x3,
              runSpacing: Space.x1,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: type.strong),
                    Text(context.local(unit.vehicle), style: type.small.copyWith(color: context.colors.inkSoft)),
                  ],
                ),
                NPlate(unit.plate),
              ],
            ),
          ),
          if (phone != null && !booking.state.isOver) ...[
            const SizedBox(width: Space.x3),
            CallButton(name: context.firstName(unit.name), phone: phone),
          ],
        ],
      ),
    );
  }
}

/// What is done, where, and what it costs.
class VisitFoot extends StatelessWidget {
  const new(this.booking, {super.key});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final soft = type.small.copyWith(color: context.colors.inkSoft);
    final note = booking.addressNote;
    final destination = booking.destination;
    return Row(
      children: [
        NPic(booking.service.icon, size: 44),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.local(booking.service.name), style: type.strong),
              Text(
                [
                  context.placeName(booking.place),
                  if (destination != null) context.placeName(destination),
                  if (note != null && note.isNotEmpty) note,
                ].join(' · '),
                style: soft,
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.x3),
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(context.format.money(booking.totalFils), style: type.heading.tabular),
              Text(context.words.withVat, style: soft),
            ],
          ),
        ),
      ],
    );
  }
}

/// The buttons of a visit. The server says which ones are possible.
class VisitButtons extends ConsumerWidget {
  const new(this.visit, {super.key});

  final Visit visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final booking = visit.booking;
    final can = booking.can;
    void talk(Opening opening) {
      ref.read(openingProvider.notifier).leave(opening);
      context.open(Paths.talk);
    }

    if (booking.state.isOver) {
      return booking.state == BookingState.notDone
          ? NButton.sun(
              words.talkToNida,
              icon: NIcons.mic,
              expand: true,
              onPressed: () => talk(Listens(words.sayQuestion(booking.code))),
            )
          : NButton.sun(words.bookAgain, expand: true, onPressed: () => talk(Says(words.sayBookAgain(booking.code))));
    }
    final move = NButton.mist(
      words.changeTime,
      icon: NIcons.clock,
      expand: true,
      onPressed: () => talk(Says(words.sayMove(booking.code))),
    );
    final note = NButton.mist(
      words.addNote,
      icon: NIcons.edit,
      expand: true,
      onPressed: () async {
        if (await askForNote(context, booking.id) && context.mounted) {
          showNToast(context, words.noteSaved, icon: NIcons.check);
        }
      },
    );
    final calendar = NButton.line(words.calendar, icon: NIcons.calendar, onPressed: () => toCalendar(context, booking));
    final cancel = NButton.line(
      words.cancel,
      danger: true,
      onPressed: () async {
        if (await askToCancel(context, booking.id) && context.mounted) {
          showNToast(context, words.cancelDone, icon: NIcons.check);
        }
      },
    );
    final planned = booking.kind == BookingKind.scheduled && booking.state.isAhead;
    final fee = can.cancelFeeFils;
    final unit = booking.unit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: Space.x2,
      children: [
        // The wide button of each line is the one that is wanted more often.
        if (can.reschedule) NTicketButtons(first: move, second: planned ? calendar : null),
        if (can.edit && can.cancel)
          NTicketButtons(first: note, second: cancel)
        else if (can.edit)
          note
        else if (can.cancel)
          Align(child: cancel),
        if (can.cancel && fee > 0)
          Text(
            booking.state.isUnderWay && unit != null
                ? words.cancelFee(context.firstName(unit.name), context.format.money(fee))
                : words.cancelLate(context.format.money(fee)),
            textAlign: TextAlign.center,
            style: context.type.small.copyWith(color: context.colors.inkSoft),
          ),
      ],
    );
  }
}

/// What was done, with the pictures of the technician.
class ProofPart extends StatelessWidget {
  const new(this.booking, {super.key});

  final Booking booking;

  static bool isFor(Booking booking) => _photos(booking).isNotEmpty || (booking.proofNote ?? '').isNotEmpty;

  static List<Photo> _photos(Booking booking) => [
    for (final photo in booking.photos)
      if (photo.purpose == PhotoPurpose.proof) photo,
  ];

  @override
  Widget build(BuildContext context) {
    final photos = _photos(booking);
    final note = booking.proofNote ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(header: true, child: Text(context.words.proofTitle, style: context.type.strong)),
        if (note.isNotEmpty) ...[const SizedBox(height: Space.x1), Text(note, style: context.type.body)],
        if (photos.isNotEmpty) ...[const SizedBox(height: Space.x3), PhotoRow(photos)],
      ],
    );
  }
}

/// "Demo: drive faster". A trip takes twenty minutes, and nobody who only looks at the app waits for that.
class SpeedUp extends ConsumerStatefulWidget {
  const new(this.id, {super.key});

  final String id;

  @override
  ConsumerState<SpeedUp> createState() => _SpeedUpState();
}

class _SpeedUpState extends ConsumerState<SpeedUp> {
  bool _busy = false;

  Future<void> _faster() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(bookingProvider(widget.id).notifier).speedUp();
    } on Failure catch (failure) {
      if (mounted) showNToast(context, context.explain(failure), icon: NIcons.warning);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      NChip(context.words.speedUp, icon: NIcons.hurry, onPressed: _busy ? null : _faster);
}
