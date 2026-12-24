import 'package:flutter/widgets.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/features/bookings/visit_words.dart';

import 'package:nida_app/l10n/words.dart';

/// A time as the ticket shows it: the day and, next to it, the hours.
typedef DayAndHours = ({String? day, String? hours});

extension TalkWords on BuildContext {
  /// "Tomorrow after 6 pm", for one pill.
  String whenOf(When when) {
    if (when.kind == BookingKind.urgent) return words.now;
    if ((when.windowStart, when.windowEnd) case (final from?, final to?)) {
      return two(format.dayShort(from), format.window(from, to));
    }
    final day = _dayOf(when);
    final (from, to) = _hoursOf(when);
    return switch ((day, from, to)) {
      (final day?, final from?, final to?) => two(day, format.window(from, to)),
      (final day?, final from?, null) => words.whenAfter(day, format.hour(from)),
      (final day?, null, final to?) => words.whenBefore(day, format.hour(to)),
      (final day?, null, null) => day,
      (null, final from?, final to?) => format.window(from, to),
      (null, final from?, null) => words.afterTime(format.hour(from)),
      (null, null, final to?) => words.beforeTime(format.hour(to)),
      (null, null, null) => words.missingWhen,
    };
  }

  /// The same in two parts, for the ticket.
  DayAndHours dayAndHoursOf(When when) {
    if (when.kind == BookingKind.urgent) return (day: null, hours: words.now);
    if ((when.windowStart, when.windowEnd) case (final from?, final to?)) {
      return (day: format.day(from), hours: format.window(from, to));
    }
    final (from, to) = _hoursOf(when);
    return (
      day: when.day == null ? null : format.date(when.day!),
      hours: switch ((from, to)) {
        (final from?, final to?) => format.window(from, to),
        (final from?, null) => words.afterTime(format.hour(from)),
        (null, final to?) => words.beforeTime(format.hour(to)),
        (null, null) => null,
      },
    );
  }

  String? _dayOf(When when) => when.day == null ? null : format.date(when.day!, long: false);

  /// Minutes of a day in Dubai as instants, on whatever day it is: only the hours are read.
  static (DateTime?, DateTime?) _hoursOf(When when) {
    final day = when.day ?? DateTime.utc(2026);
    DateTime? at(int? minutes) =>
        minutes == null ? null : DateTime.utc(day.year, day.month, day.day, 0, minutes).subtract(Format.dubaiOffset);
    return (at(when.fromMin), at(when.toMin));
  }

  /// "Mall of the Emirates", or for a tow "From Al Barsha to Al Quoz".
  String wayOf(Place place, Place? destination) =>
      destination == null ? placeName(place) : words.routeFromTo(placeName(place), placeName(destination));

  /// What a price is made of in a few words: the work and the call-out in one line, whatever is added in a line of its own.
  List<String> linesInWords(List<PriceLine> lines) {
    int? of(PriceLineCode code) => lines.where((line) => line.code == code).firstOrNull?.amountFils;
    final (work, callOut) = (of(PriceLineCode.work), of(PriceLineCode.callOut));
    final both = work != null && callOut != null;
    return [
      if (both) words.linesWorkCallOut(format.amount(work), format.amount(callOut)),
      for (final line in lines)
        if (!both || (line.code != PriceLineCode.work && line.code != PriceLineCode.callOut))
          '${lineOf(line)}: ${format.amount(line.amountFils)}',
    ];
  }

  String missingWord(Slot slot) => switch (slot) {
    Slot.service => words.missingService,
    Slot.place => words.missingPlace,
    Slot.destination => words.missingDestination,
    Slot.when || Slot.confirmation || Slot.other => words.missingWhen,
  };
}

/// The card of an emergency says the advice already. This is what the message says besides.
String besidesAdvice(Message message) {
  final advice = message.card?.emergency?.advice;
  if (advice == null) return message.text;
  return message.text.replaceFirst(advice.en, '').replaceFirst(advice.ar, '').trim();
}

/// The picture on a button that sends words: what kind of trouble it is, or what it opens.
NIconData? iconOfSuggestion(Suggestion suggestion) => switch (suggestion.kind) {
  SuggestionKind.pin => NIcons.pin,
  SuggestionKind.photo => NIcons.camera,
  SuggestionKind.safe => NIcons.shield,
  SuggestionKind.confirm => NIcons.check,
  SuggestionKind.decline || SuggestionKind.other => null,
  SuggestionKind.text => _troubles.entries.where((it) => it.key.hasMatch(suggestion.label)).firstOrNull?.value,
};

final Map<RegExp, NIconData> _troubles = {
  RegExp(r'\bAC\b|مكيف'): NIcons.ac,
  RegExp(r'\b(water|leaking)\b|تسريب|ماي', caseSensitive: false): NIcons.plumbing,
  RegExp(r'\btyre\b|بنشر', caseSensitive: false): NIcons.tyre,
  RegExp(r'\btow\b|سطحة', caseSensitive: false): NIcons.tow,
  RegExp(r'\bbattery\b|بطارية', caseSensitive: false): NIcons.battery,
  RegExp(r'\b(light|power|socket)\b|كهرب', caseSensitive: false): NIcons.electrical,
  RegExp(r'\blocked out\b|المفتاح', caseSensitive: false): NIcons.lockout,
};
