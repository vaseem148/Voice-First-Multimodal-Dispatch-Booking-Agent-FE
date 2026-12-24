import 'dart:convert';

import 'package:nida_app/api/api.dart';

/// A visit as a file that every calendar understands (iCalendar, RFC 5545).
String calendarFile({
  required Booking booking,
  required String title,
  required String place,
  required String text,
  required DateTime now,
}) {
  String instant(DateTime at) =>
      '${at.toUtc().toIso8601String().replaceAll(RegExp('[-:]'), '').split('.').first.replaceAll('Z', '')}Z';
  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Nida//Visits//EN',
    'BEGIN:VEVENT',
    // The same visit again, moved to another time, takes the place of the old entry.
    'UID:${booking.id}@nida',
    'SEQUENCE:${booking.version}',
    'DTSTAMP:${instant(now)}',
    'DTSTART:${instant(booking.windowStart)}',
    'DTEND:${instant(booking.windowEnd)}',
    'SUMMARY:${_escaped(title)}',
    'LOCATION:${_escaped(place)}',
    'GEO:${booking.place.lat};${booking.place.lng}',
    'DESCRIPTION:${_escaped(text)}',
    'END:VEVENT',
    'END:VCALENDAR',
    '',
  ].map(_folded).join('\r\n');
}

String _escaped(String text) =>
    text.replaceAll(r'\', r'\\').replaceAll(';', r'\;').replaceAll(',', r'\,').replaceAll(RegExp(r'\r?\n'), r'\n');

/// No line may be longer than 75 bytes; the rest goes on in the next one, after a space. A letter is never cut in two.
String _folded(String line) {
  final out = StringBuffer();
  var used = 0;
  for (final letter in line.runes.map(String.fromCharCode)) {
    final size = utf8.encode(letter).length;
    if (used + size > 74) {
      out.write('\r\n ');
      used = 1;
    }
    out.write(letter);
    used += size;
  }
  return out.toString();
}

/// The same visit as an entry of Google Calendar, for phones, where an app cannot hand over a file without asking for more rights.
Uri calendarLink({required Booking booking, required String title, required String place, required String text}) {
  String instant(DateTime at) =>
      '${at.toUtc().toIso8601String().replaceAll(RegExp('[-:]'), '').split('.').first.replaceAll('Z', '')}Z';
  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': title,
    'dates': '${instant(booking.windowStart)}/${instant(booking.windowEnd)}',
    'location': place,
    'details': text,
  });
}
