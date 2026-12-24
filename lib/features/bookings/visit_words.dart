import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';

/// What the page of a visit says: a title with a line below it on a phone, and the same as one sentence over the map of a wide window.
typedef VisitSentence = ({String title, String? line, String whole});

/// "AED 228" or "1 h 30 min": it moves to the next line as a whole or not at all.
String inOnePiece(String text) => text.replaceAll(' ', '\u00a0');

extension VisitWords on BuildContext {
  /// "Bilal": the first name of somebody, as one speaks of them.
  String firstName(LocalText name) => local(name).trim().split(RegExp(r'\s+')).first;

  /// "Battery jump-start, Mall of the Emirates".
  String two(String first, String second) => words.two(first, second);

  /// The landmark when there is one, else the community.
  String placeName(Place place) => local(place.label ?? place.area);

  VisitSentence sentenceOf(Visit visit) {
    final booking = visit.booking;
    final name = booking.unit == null ? null : firstName(booking.unit!.name);
    VisitSentence one(String text, [String? line]) => (title: text, line: line, whole: text);
    switch (booking.state) {
      case BookingState.done:
        return one(words.trackDone);
      case BookingState.notDone:
        return one(words.trackNotDone, reasonOf(booking.endReason));
      case BookingState.cancelled:
        return one(
          words.trackCancelled,
          booking.cancelFeeFils > 0 ? words.feeOf(format.money(booking.cancelFeeFils)) : reasonOf(booking.endReason),
        );
      case BookingState.arrived when name != null:
        return one(words.trackHere(name));
      case BookingState.working when name != null:
        return one(words.trackWorking(name, inOnePiece(format.duration(Duration(minutes: booking.durationMin)))));
      case BookingState.enRoute when name != null:
        final track = visit.track;
        final (from, to) = (track?.etaFrom, track?.etaTo);
        if (from == null || to == null) return one(words.trackOnTheWay(name));
        final window = format.between(from, to);
        return (
          title: words.trackOnTheWay(name),
          line: words.trackArrival(window),
          whole: words.trackOnTheWayArrival(name, window),
        );
      case BookingState.assigned || BookingState.accepted when name != null:
        if (booking.kind == BookingKind.urgent) return one(words.trackLeaving(name));
        return one(
          words.trackPlanned(
            name,
            format.day(booking.windowStart, inSentence: true),
            format.window(booking.windowStart, booking.windowEnd),
          ),
        );
      case _:
        return one(words.trackLooking);
    }
  }

  /// Why a visit has ended without being done; null when nobody has said it.
  String? reasonOf(EndReason? reason) => switch (reason) {
    null => null,
    EndReason.customerChangedMind => words.reasonChangedMind,
    EndReason.customerFoundOther => words.reasonFoundOther,
    EndReason.customerAbsent => words.reasonAbsent,
    EndReason.noAccess => words.reasonNoAccess,
    EndReason.needsParts => words.reasonParts,
    EndReason.unsafe => words.reasonUnsafe,
    EndReason.noCapacity => words.reasonNoCapacity,
    EndReason.duplicate => words.reasonDuplicate,
    EndReason.stale => words.reasonStale,
    EndReason.other => words.reasonOther,
  };

  /// One line of a price: "Distance, 14 km".
  String lineOf(PriceLine line) => switch (line.code) {
    PriceLineCode.work => words.lineWork,
    PriceLineCode.callOut => words.lineCallOut,
    PriceLineCode.distance => words.lineDistance(words.kilometres(format.number(line.quantity ?? 0))),
    PriceLineCode.afterHours => words.lineAfterHours,
    PriceLineCode.urgency => words.lineUrgency(format.percent(line.quantity ?? 0)),
    PriceLineCode.other => words.reasonOther,
  };

  /// "Thursday 24 December, 6 to 8 pm".
  String windowOf(DateTime from, DateTime to) => two(format.day(from), format.window(from, to));
}
