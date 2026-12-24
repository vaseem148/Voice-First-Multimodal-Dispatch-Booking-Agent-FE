import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/media/locator.dart';
import 'package:nida_app/features/media/photo_sheet.dart';
import 'package:nida_app/features/media/photo_source.dart';
import 'package:nida_app/features/media/place_picker.dart';
import 'package:nida_app/map/nida_map.dart';

import '../support/fake_api.dart';
import '../support/fake_media.dart';
import '../support/pump.dart';
import '../support/stories.dart';

void main() {
  late FakeLocator locator;
  late FakePhotos photos;
  late FakeApi server;
  setUp(() {
    locator = FakeLocator();
    photos = FakePhotos();
    server = FakeApi()..answer('listPlaces', dubaiPlaces());
  });

  Future<BuildContext> page(
    WidgetTester tester, {
    Glance glance = (arabic: false, dark: false, size: phone, text: 1),
  }) async {
    await tester.open(
      glance.arabic ? '/ar/services' : '/services',
      role: Role.customer,
      server: server,
      glance: glance,
      overrides: [locatorProvider.overrideWithValue(locator), photoSourceProvider.overrideWithValue(photos)],
    );
    return tester.element(find.byType(Overlay).last);
  }

  NButton button(WidgetTester tester, String label) =>
      tester.widget(find.byWidgetPredicate((widget) => widget is NButton && widget.label == label));

  group('a place', () {
    for (final glance in glances) {
      testWidgets('fits: ${nameOf(glance)}', (tester) async {
        final context = await page(tester, glance: glance);
        unawaited(askForPlace(context, title: 'Where?', start: const LatLng(25.118, 55.2004)));
        await tester.settle();
        expect(tester.takeException(), isNull);
        expect(find.byType(NidaMap), findsOneWidget);
      });
    }

    testWidgets('the middle of the city cannot be sent before anybody has chosen something', (tester) async {
      final context = await page(tester);
      unawaited(askForPlace(context, title: 'Where should we come?'));
      await tester.settle();
      expect(button(tester, 'Send this place').onPressed, isNull);
    });

    testWidgets('a community is found by its name, enter takes the first, and that is what is sent', (tester) async {
      final context = await page(tester);
      PinRequest? pin;
      unawaited(askForPlace(context, title: 'Where should we come?').then((it) => pin = it));
      await tester.settle();
      await tester.enterText(find.byType(EditableText), 'barsha');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.settle();
      expect(tester.readable, contains('Barsha Heights'));
      await tester.tap(find.text('Send this place'));
      await tester.settle();
      expect(pin?.lat, closeTo(25.097, .002));
      expect(pin?.accuracyM, isNull, reason: 'nothing was measured');
    });

    testWidgets('where I am: with how exact it is, until the map is moved', (tester) async {
      locator.at = const LatLng(25.1181, 55.2005);
      final context = await page(tester);
      PinRequest? pin;
      unawaited(askForPlace(context, title: 'Where should we come?').then((it) => pin = it));
      await tester.settle();
      await tester.tap(find.text('Where I am'));
      await tester.settle();
      await tester.tap(find.text('Send this place'));
      await tester.settle();
      expect(pin?.lat, closeTo(25.1181, .0002));
      expect(pin?.lng, closeTo(55.2005, .0002));
      expect(pin?.accuracyM, 12);

      unawaited(askForPlace(context, title: 'Where should we come?').then((it) => pin = it));
      await tester.settle();
      await tester.tap(find.text('Where I am'));
      await tester.settle();
      await tester.drag(find.byType(NidaMap), const Offset(120, 60));
      await tester.settle();
      await tester.tap(find.text('Send this place'));
      await tester.settle();
      expect(pin?.accuracyM, isNull);
    });

    testWidgets('who does not tell where they are moves the map instead', (tester) async {
      final context = await page(tester);
      unawaited(askForPlace(context, title: 'Where should we come?'));
      await tester.settle();
      await tester.tap(find.text('Where I am'));
      await tester.settle();
      expect(tester.readable, contains('Nida may not see where you are. Move the map instead.'));
    });

    testWidgets('outside of Dubai nothing can be sent', (tester) async {
      final context = await page(tester);
      unawaited(askForPlace(context, title: 'Where?', start: const LatLng(24.60, 54.85)));
      await tester.settle();
      expect(tester.readable, contains('We do not drive there yet'));
      expect(button(tester, 'Send this place').onPressed, isNull);
    });
  });

  group('photos', () {
    testWidgets('chosen, sent to the conversation, and handed back for the message', (tester) async {
      final context = await page(tester);
      List<Photo>? back;
      unawaited(askForPhotos(context, conversationId: 'talk-1').then((it) => back = it));
      await tester.settle();
      expect(button(tester, 'Send the photo').onPressed, isNull);
      await tester.tap(find.text('Take a photo'));
      await tester.settle();
      final upload = server.sent('uploadPhoto').single;
      expect(upload.query, {'purpose': 'problem', 'conversation_id': 'talk-1'});
      expect(upload.contentType, 'image/png');
      await tester.tap(find.text('Send the photo'));
      await tester.settle();
      expect(back, hasLength(1));
    });

    testWidgets('without the camera there is still the album', (tester) async {
      photos.refused = true;
      final context = await page(tester);
      unawaited(askForPhotos(context, conversationId: 'talk-1'));
      await tester.settle();
      await tester.tap(find.text('Take a photo'));
      await tester.settle();
      expect(tester.readable, contains('Nida may not use the camera. Choose a photo instead.'));
      await tester.tap(find.text('Choose a photo'));
      await tester.settle();
      expect(server.sent('uploadPhoto'), hasLength(1));
    });

    testWidgets('files fall onto the window, and one can be taken back', (tester) async {
      photos = FakePhotos(hasCamera: false);
      final context = await page(tester, glance: (arabic: false, dark: false, size: wide, text: 1));
      unawaited(askForPhotos(context, conversationId: 'talk-1'));
      await tester.settle();
      photos.drops.add([FakePhotos.picture, FakePhotos.broken]);
      await tester.settle();
      expect(tester.readable, contains('This picture cannot be read. Take a new one.'));
      expect(button(tester, 'Send 2 photos').onPressed, isNull);
      await tester.tap(named('Remove photo 2'));
      await tester.settle();
      expect(button(tester, 'Send the photo').onPressed, isNotNull);
    });
  });
}
