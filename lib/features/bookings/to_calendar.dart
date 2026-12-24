import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/features/bookings/calendar_file.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/saving.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:url_launcher/url_launcher.dart';

/// Puts a visit into the calendar of the customer: as a file in a browser, as a link in an app.
Future<void> toCalendar(BuildContext context, Booking booking) async {
  final title = context.two(context.local(booking.service.name), context.words.appName);
  // A place without a landmark has only one name.
  final place = {?booking.addressNote, context.placeName(booking.place), context.local(booking.place.area)}.join(', ');
  final file = calendarFile(booking: booking, title: title, place: place, text: booking.code, now: clock.now());
  if (saveFile('${booking.code}.ics', utf8.encode(file), type: 'text/calendar')) return;
  await launchUrl(
    calendarLink(booking: booking, title: title, place: place, text: booking.code),
    mode: LaunchMode.externalApplication,
  );
}
