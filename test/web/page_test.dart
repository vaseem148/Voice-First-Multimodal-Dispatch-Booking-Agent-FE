import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// `web/index.html` is never compiled, so nobody else notices when something in it is wrong.
void main() {
  final page = File('web/index.html').readAsStringSync();

  test('it is English and holds no scripts of its own, which the host would not run', () {
    expect(page, contains('<html lang="en">'));
    expect(page, isNot(matches(RegExp('[\u0600-\u06FF]'))));
    for (final script in RegExp('<script([^>]*)>(.*?)</script>', dotAll: true).allMatches(page)) {
      expect(script[1], contains('src='));
      expect(script[2], isEmpty);
    }
    expect(page, isNot(contains(RegExp(r'\son[a-z]+="'))));
  });

  test('every file that it names is there', () {
    final names = RegExp('(?:href|src|content)="([a-z][^":]*[.][a-z0-9]+)"').allMatches(page).map((match) => match[1]!);
    expect(names, contains('preview.png'));
    for (final name in names) {
      final file = name.startsWith('assets/') ? name.substring('assets/'.length) : 'web/$name';
      expect(File(file).existsSync(), isTrue, reason: name);
    }
  });

  test('the preview picture has the size that the page says', () {
    final head = ByteData.sublistView(File('web/preview.png').readAsBytesSync(), 16, 24);
    expect(page, contains('<meta property="og:image:width" content="${head.getUint32(0)}">'));
    expect(page, contains('<meta property="og:image:height" content="${head.getUint32(4)}">'));
  });

  test('the elements for screen readers are counted from the left on Arabic pages as well', () {
    expect(page, contains('flutter-view { direction: ltr; }'));
  });

  test('the page may read the files that somebody has chosen in it, and nothing of strangers', () {
    final host = File('vercel.json').readAsStringSync();
    final allowed = RegExp('connect-src ([^;]+);').firstMatch(host)![1]!.split(' ');
    // A browser hands out a chosen photo as a blob, and the page reads it like something from a network.
    expect(allowed, containsAll(["'self'", 'blob:']));
    expect(allowed.where((it) => it.contains('*') || it == 'https:'), isEmpty);
  });

  test('the host sends the page for every address of the app, and files for files', () {
    final host = jsonDecode(File('vercel.json').readAsStringSync()) as Map<String, dynamic>;
    final rewrites = (host['rewrites'] as List<dynamic>).cast<Map<String, dynamic>>();
    final all = RegExp('^${rewrites.last['source']}\$');
    for (final address in ['/', '/ar', '/talk', '/ar/desk/plan', '/bookings/0199-42']) {
      expect(address, matches(all));
    }
    for (final file in [
      '/api/config',
      '/main.dart.wasm',
      '/assets/FontManifest.json',
      '/fonts/a/b.woff2',
      '/start.js',
    ]) {
      expect(file, isNot(matches(all)));
    }
  });
}
