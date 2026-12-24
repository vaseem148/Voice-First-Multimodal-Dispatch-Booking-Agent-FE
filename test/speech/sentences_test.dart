import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/languages.dart';
import 'package:nida_app/speech/mouth.dart';
import 'package:nida_app/speech/sentences.dart';

void main() {
  group('sentences', () {
    for (final (text, parts) in [
      ('', <String>[]),
      ('Booked.', ['Booked.']),
      ('Booked. Omar comes today.', ['Booked. ', 'Omar comes today.']),
      ('Where are you? I can send somebody!', ['Where are you? ', 'I can send somebody!']),
      (
        'That is 228.50 dirhams at 5.30 pm. Shall I book it?',
        ['That is 228.50 dirhams at 5.30 pm. ', 'Shall I book it?'],
      ),
      ('Dr. Haddad is at St. Regis. Is that right?', ['Dr. Haddad is at St. Regis. ', 'Is that right?']),
      ('He comes at 6 p.m. today. Good?', ['He comes at 6 p.m. today. ', 'Good?']),
      ('Wait… I look.', ['Wait… ', 'I look.']),
      ('Really?! Yes.', ['Really?! ', 'Yes.']),
      ('He said "I am here." Then he left.', ['He said "I am here." ', 'Then he left.']),
      ('First line\nSecond line', ['First line\n', 'Second line']),
      ('أين أنت؟ أرسل فنياً الآن.', ['أين أنت؟ ', 'أرسل فنياً الآن.']),
      ('No end', ['No end']),
    ]) {
      test('"${text.replaceAll('\n', r'\n')}"', () {
        expect(Sentences.split(text), parts);
        expect(Sentences.split(text).join(), text);
      });
    }

    test('of a text that is still written the last one waits', () {
      expect(Sentences.split('It costs 228.', isWhole: false), isEmpty);
      expect(Sentences.split('It costs 228. ', isWhole: false), ['It costs 228. ']);
      expect(Sentences.split('It costs 228.50 dirhams. Shall', isWhole: false), ['It costs 228.50 dirhams. ']);
    });
  });

  group('what was heard', () {
    test('comes in parts', () {
      expect(joinHeard(['My AC is not cooling', ' can someone come', '']), 'My AC is not cooling can someone come');
    });

    test('a part that begins with the words before takes their place', () {
      expect(joinHeard(['my', 'my AC', 'my AC is leaking']), 'my AC is leaking');
      expect(joinHeard(['My AC is leaking', 'my ac']), 'My AC is leaking');
    });
  });

  group('the way of speaking', () {
    test('is the one of Dubai, when the device has it', () {
      expect(bestOf(['de-DE', 'en-US', 'en-GB'], Language.en), 'en-GB');
      expect(bestOf(['de_DE', 'en_US', 'en_AU'], Language.en), 'en_US');
      expect(bestOf(['en-IN'], Language.en), 'en-IN');
      expect(bestOf(['ar_SA', 'ar_AE'], Language.ar), 'ar_AE');
      expect(bestOf(['ar-EG'], Language.ar), 'ar-EG');
    });

    test('is nothing for a language that is not there', () {
      expect(bestOf(['en-GB', 'de-DE'], Language.ar), isNull);
      expect(bestOf(const [], Language.en), isNull);
    });
  });

  test('a word ends where the next space is', () {
    expect(endOfWord('Omar comes today', 5), 10);
    expect(endOfWord('Omar comes today', 11), 16);
    expect(endOfWord('Omar', 9), 4);
  });
}
