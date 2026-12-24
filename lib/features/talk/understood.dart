import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/features/talk/words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/state/talk.dart';

/// One thing that Nida knows, or that she has asked for.
typedef _Fact = ({Slot slot, NIconData icon, String label, bool isKnown});

/// What Nida has understood so far as pills, in the order what, where, when. What she has asked for and does not know yet is dashed. A tap corrects it.
class UnderstoodPills extends StatelessWidget {
  const new(this.talk, {required this.onCorrect, super.key});

  final Talk talk;

  /// Somebody wants to change one of them: which, and the word that stands on it.
  final void Function(Slot slot, String label) onCorrect;

  /// Only while a wish is open. After a booking Nida knows nothing of a next one, and nobody has begun it.
  static bool isNeeded(Talk talk) => _known(talk.conversation.understood);

  static bool _known(Understood it) =>
      it.service != null || it.place != null || it.destination != null || it.when != null;

  /// What Nida has asked for last: the first thing that is missing, as soon as she has answered something.
  static Slot? _asked(Talk talk) {
    final missing = talk.conversation.understood.missing.firstOrNull;
    final hasAsked = talk.messages.lastOrNull?.author == Author.agent && talk.messages.length > 1;
    return hasAsked && missing != Slot.confirmation && missing != Slot.other ? missing : null;
  }

  @override
  Widget build(BuildContext context) {
    final it = talk.conversation.understood;
    final asked = _asked(talk);
    final facts = <_Fact>[
      if (it.service case final service?)
        (slot: Slot.service, icon: service.icon, label: context.local(service.name), isKnown: true),
      if (it.place case final place?)
        (slot: Slot.place, icon: NIcons.pin, label: context.placeName(place), isKnown: true),
      if (it.destination case final place?)
        (slot: Slot.destination, icon: NIcons.navigate, label: context.placeName(place), isKnown: true),
      if (it.when case final time?) (slot: Slot.when, icon: NIcons.clock, label: context.whenOf(time), isKnown: true),
    ];
    if (asked != null && facts.every((fact) => fact.slot != asked)) {
      final icon = switch (asked) {
        Slot.service => NIcons.wrench,
        Slot.place => NIcons.pin,
        Slot.destination => NIcons.navigate,
        _ => NIcons.clock,
      };
      facts
        ..add((slot: asked, icon: icon, label: context.missingWord(asked), isKnown: false))
        ..sort((a, b) => a.slot.index - b.slot.index);
    }
    return NChips(
      children: [
        for (final fact in facts)
          NChip(
            fact.label,
            icon: fact.icon,
            empty: !fact.isKnown,
            onPressed: talk.isClosed ? null : () => onCorrect(fact.slot, fact.isKnown ? fact.label : ''),
          ),
      ],
    );
  }
}

/// The same as the ticket that it is going to be, in the written conversation of a wide window.
class DraftTicket extends StatelessWidget {
  const new(this.talk, {super.key});

  final Talk talk;

  static bool isNeeded(Talk talk) => talk.conversation.understood.service != null;

  @override
  Widget build(BuildContext context) {
    final it = talk.conversation.understood;
    final service = it.service!;
    final (:day, :hours) = it.when == null ? (day: null, hours: null) : context.dayAndHoursOf(it.when!);
    return NTicket.draft(
      stub: NTicketWhat(
        icon: service.icon,
        service: context.local(service.name),
        place: it.place == null ? null : context.wayOf(it.place!, it.destination),
        day: day,
        window: hours,
      ),
    );
  }
}
