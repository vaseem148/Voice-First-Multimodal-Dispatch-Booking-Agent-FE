import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/features/media/photo_sheet.dart';
import 'package:nida_app/features/media/photo_source.dart';
import 'package:nida_app/features/media/place_picker.dart';
import 'package:nida_app/l10n/words.dart';

import '../support/fake_api.dart';
import '../support/fake_media.dart';
import '../support/pump.dart';
import '../support/shoot.dart';
import '../support/stories.dart';

void main() {
  for (final (name, glance) in <(String, Glance)>[
    ('phone', (arabic: false, dark: false, size: phone, text: 1)),
    ('phone-ar', (arabic: true, dark: true, size: phone, text: 1)),
    ('wide', (arabic: false, dark: false, size: wide, text: 1)),
  ]) {
    testWidgets('photos and places, $name', skip: lookFolder == null, (tester) async {
      final photos = FakePhotos(hasCamera: glance.size == phone)
        ..album = [
          for (final file in Directory('$lookFolder/../photos').listSync().whereType<File>()) file.readAsBytesSync(),
        ];
      final server = FakeApi()..answer('listPlaces', dubaiPlaces());
      await tester.open(
        glance.arabic ? '/ar/services' : '/services',
        role: Role.customer,
        server: server,
        glance: glance,
        overrides: [photoSourceProvider.overrideWithValue(photos)],
      );
      final page = tester.element(find.byType(Overlay).last);
      final words = page.words;
      unawaited(askForPlace(page, title: words.placeTitle, start: const LatLng(25.1181, 55.2005)));
      await tester.settle();
      await tester.shoot('place-$name');
      await tester.enterText(find.byType(EditableText), glance.arabic ? 'بر' : 'ma');
      await tester.settle();
      await tester.shoot('place-search-$name');
      Navigator.of(page, rootNavigator: true).pop();
      await tester.settle();
      unawaited(askForPhotos(page, conversationId: '1'));
      await tester.settle();
      await tester.shoot('photos-empty-$name');
      final hold = server.hold('uploadPhoto');
      await tester.tap(find.text(photos.hasCamera ? words.photoChoose : words.photoDrop));
      await tester.settle();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.settle();
      await tester.shoot('photos-$name');
      hold.completeError(StateError('over'));
      await tester.settle();
    });
  }
}
