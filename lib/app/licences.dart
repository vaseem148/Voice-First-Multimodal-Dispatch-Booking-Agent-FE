import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds what is not a Dart package to the page of the licences: typeface, icons and the data of the map.
void registerLicences() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Alan Sans (typeface)',
  ], await rootBundle.loadString('assets/licences/alan-sans.txt'));
  if (kIsWeb) {
    yield LicenseEntryWithLineBreaks(const [
      'Noto (emoji and other scripts)',
    ], await rootBundle.loadString('assets/licences/noto.txt'));
  }
  yield LicenseEntryWithLineBreaks(const [
    'Phosphor Icons',
  ], await rootBundle.loadString('assets/licences/phosphor.txt'));
  yield const LicenseEntryWithLineBreaks(
    ['OpenStreetMap (map data)'],
    'The map of Dubai is made from data of OpenStreetMap, © OpenStreetMap contributors, available under the Open Database License (ODbL) 1.0: '
    'https://www.openstreetmap.org/copyright\n\n'
    'The database of roads, coast and parks that ships with this app (assets/map/dubai.bin) is offered under the same licence.',
  );
});
