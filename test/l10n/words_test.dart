import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/font.dart';

final _arabicLetter = RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFE]');
final _latinWord = RegExp('[A-Za-z]{2,}');
final _placeholder = RegExp(r'(?<![a-z])\{([A-Za-z]\w*)(?=[},])');

Map<String, Object?> _read(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync()) as Map<String, Object?>;

Map<String, String> _words(Map<String, Object?> file) => {
  for (final MapEntry(:key, :value) in file.entries)
    if (!key.startsWith('@')) key: value! as String,
};

void main() {
  final english = _words(_read('en'));
  final arabic = _words(_read('ar'));

  test('both languages have the same words', () {
    expect(arabic.keys.toSet().difference(english.keys.toSet()), isEmpty);
    expect(english.keys.toSet().difference(arabic.keys.toSet()), isEmpty);
    expect(english.values.where((word) => word.trim().isEmpty), isEmpty);
    expect(arabic.values.where((word) => word.trim().isEmpty), isEmpty);
  });

  test('both languages use the same placeholders', () {
    Set<String> names(String text) => _placeholder.allMatches(text).map((match) => match[1]!).toSet();
    for (final MapEntry(:key, :value) in english.entries) {
      // An Arabic "one" and "two" are words, not digits: the number itself may be missing there, but never something else.
      expect(names(arabic[key]!), names(value), reason: key);
    }
  });

  test('there is no Arabic in the English words, except the name of the other language', () {
    final found = english.entries.where((entry) => _arabicLetter.hasMatch(entry.value)).map((entry) => entry.key);
    expect(found, ['otherLanguage']);
  });

  test('there are no Latin words in the Arabic ones, except names and codes', () {
    const allowed = {
      'English',
      'Chrome',
      'Google',
      'Apple',
      'Waze',
      'Claude',
      'OpenStreetMap',
      'contributors',
      'WhatsApp',
      'Safari',
      'ND',
      'AED',
      'JPEG',
      'PNG',
      'WebP',
      'plural',
    };
    const branches = {'zero', 'one', 'two', 'few', 'many', 'other', 'select'};
    for (final MapEntry(:key, :value) in arabic.entries) {
      final text = value
          .replaceAll('name@example.com', '')
          .replaceAll(RegExp(r'\{[A-Za-z]\w*\}'), '')
          .replaceAll(RegExp(r'\{[A-Za-z]\w*, *(plural|select),'), '');
      final words = _latinWord.allMatches(text).map((match) => match[0]!).toSet()
        ..removeAll(allowed)
        ..removeAll(branches);
      expect(words, isEmpty, reason: '$key: $value');
    }
  });

  test('no word shouts, none says "OK", none has an exclamation mark', () {
    for (final MapEntry(:key, :value) in {
      ...english,
      ...arabic.map((key, value) => MapEntry('$key (ar)', value)),
    }.entries) {
      expect(value, isNot(contains('!')), reason: key);
      expect(value, isNot(matches(RegExp(r'\bOK\b'))), reason: key);
    }
  });

  test('the typeface can write every character, so that nothing is ever fetched for it', () async {
    final known = charactersOf(await rootBundle.load('assets/fonts/AlanSans.ttf'));
    final used = {
      ...english.values.join().runes,
      ...arabic.values.join().runes,
      ...File('lib/l10n/format.dart').readAsStringSync().runes,
      // Marks that text needs to hold together in two directions, and the space that keeps a number and its unit on one line.
      0x061C, 0x200B, 0x200C, 0x200D, 0x200E, 0x200F, 0x2060, 0x2066, 0x2067, 0x2068, 0x2069, 0x00A0, 0x202F, 0xFEFF,
    }..remove(0x0A);
    expect(used.difference(known).map((code) => 'U+${code.toRadixString(16).padLeft(4, '0')}'), isEmpty);
  });
}
