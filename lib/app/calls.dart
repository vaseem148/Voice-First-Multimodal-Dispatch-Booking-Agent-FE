import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the telephone of the device with a number already in it. On a computer that is whatever calls numbers there.
final callProvider = Provider<Future<void> Function(String number)>(
  (ref) =>
      (number) => launchUrl(Uri(scheme: 'tel', path: number)),
);
