import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/router.dart';

import '../support/examples.dart';

final _layla = Me.fromJson(personOf(Role.customer));

void main() {
  group('localPath', () {
    test('goes there and back', () {
      expect(localPath('/', arabic: true), '/ar');
      expect(localPath('/talk', arabic: true), '/ar/talk');
      expect(localPath('/ar', arabic: false), '/');
      expect(localPath('/ar/desk?job=12', arabic: false), '/desk?job=12');
      expect(localPath('/desk?job=12&q=a%20b', arabic: true), '/ar/desk?job=12&q=a%20b');
      expect(localPath('/ar/talk', arabic: true), '/ar/talk');
    });

    test('only a whole part of the path is a language', () {
      expect(isArabicPath('/ar'), isTrue);
      expect(isArabicPath('/ar/talk'), isTrue);
      expect(isArabicPath('/area'), isFalse);
      expect(plainPath('/area'), '/area');
    });
  });

  group('guard, without a session', () {
    String? go(String address) => guard(Uri.parse(address), null);

    test('lets everybody see the open pages', () {
      for (final path in ['/', '/ar', '/sign-in', '/ar/sign-in', '/register', '/gallery', '/ar/gallery']) {
        expect(go(path), isNull, reason: path);
      }
    });

    test('asks for a sign-in and remembers the way back', () {
      expect(go('/bookings/42'), '/sign-in?next=%2Fbookings%2F42');
      expect(go('/ar/bookings/42'), '/ar/sign-in?next=%2Fbookings%2F42');
      expect(go('/desk?job=7'), '/sign-in?next=%2Fdesk%3Fjob%3D7');
    });

    test('says that a page does not exist instead of asking for a sign-in', () {
      expect(go('/nothing'), isNull);
      expect(go('/ar/nothing'), isNull);
    });
  });

  group('guard, with a session', () {
    String? go(String address) => guard(Uri.parse(address), _layla);

    test('begins on the page of the role', () {
      expect(go('/'), '/talk');
      expect(go('/ar'), '/ar/talk');
      expect(go('/sign-in'), '/talk');
      expect(go('/talk'), isNull);
    });

    test('goes back to where somebody was', () {
      expect(go('/sign-in?next=%2Fbookings%2F42'), '/bookings/42');
      expect(go('/ar/sign-in?next=%2Fbookings%2F42'), '/ar/bookings/42');
    });

    test('never follows a link out of the app, and never into a circle', () {
      for (final next in ['https://example.com', '//example.com', 'example.com', '/sign-in', '/', '']) {
        expect(go('/sign-in?next=${Uri.encodeQueryComponent(next)}'), '/talk', reason: next);
      }
    });
  });
}
