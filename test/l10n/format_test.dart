import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/l10n/format.dart';
import 'package:nida_app/l10n/gen/words_ar.dart';
import 'package:nida_app/l10n/gen/words_en.dart';

void main() {
  final en = Format(WordsEn());
  final ar = Format(WordsAr());

  // Thursday 24 December, 6 pm in Dubai.
  final six = DateTime.utc(2026, 12, 24, 14);

  /// Runs [body] while the clock stands at Wednesday 23 December, 5:48 pm in Dubai.
  void at(void Function() body, [DateTime? now]) =>
      withClock(Clock.fixed(now ?? DateTime.utc(2026, 12, 23, 13, 48)), body);

  test('times are those of Dubai, with twelve hours for customers and twenty-four for the staff', () {
    expect(en.time(six.add(const Duration(minutes: 10))), '6:10 pm');
    expect(ar.time(six.add(const Duration(minutes: 10))), '٦:١٠ م');
    expect(en.timeShort(six), '6:00');
    expect(en.time24(six), '18:00');
    expect(ar.time24(six), '١٨:٠٠');
    expect(en.time(DateTime.utc(2026, 12, 23, 20)), '12:00 am');
    expect(en.time(DateTime.utc(2026, 12, 24, 8, 5)), '12:05 pm');
  });

  test('a window names the part of the day once when it can', () {
    expect(en.window(six, six.add(const Duration(hours: 2))), '6 to 8 pm');
    expect(ar.window(six, six.add(const Duration(hours: 2))), '٦ – ٨ مساءً');
    expect(en.window(DateTime.utc(2026, 12, 24, 7), DateTime.utc(2026, 12, 24, 9)), '11 am to 1 pm');
    expect(ar.window(DateTime.utc(2026, 12, 24, 7), DateTime.utc(2026, 12, 24, 9)), '١١ صباحاً – ١ مساءً');
    expect(
      en.between(six.add(const Duration(minutes: 10)), six.add(const Duration(minutes: 13))),
      'between 6:10 and 6:13 pm',
    );
    expect(
      ar.between(six.add(const Duration(minutes: 10)), six.add(const Duration(minutes: 13))),
      'بين ٦:١٠ و٦:١٣ مساءً',
    );
    expect(en.window24(six, six.add(const Duration(hours: 2))), '18:00 to 20:00');
  });

  test('days are counted in Dubai, not in UTC and not on the device', () {
    at(() {
      expect(en.day(DateTime.utc(2026, 12, 23, 19, 59)), 'Today');
      expect(en.day(DateTime.utc(2026, 12, 23, 20)), 'Tomorrow');
      expect(en.day(DateTime.utc(2026, 12, 22, 19, 59)), 'Yesterday');
      expect(en.day(six, inSentence: true), 'tomorrow');
      expect(ar.day(six), 'بكرة');
      expect(en.day(DateTime.utc(2026, 12, 29, 6)), 'Tuesday 29 December');
      expect(en.dayShort(DateTime.utc(2026, 12, 29, 6)), 'Tue 29 Dec');
      expect(ar.dayShort(DateTime.utc(2026, 12, 29, 6)), 'الثلاثاء ٢٩ ديسمبر');
      expect(en.dayFull(six), 'Thursday 24 December');
      expect(en.dayOfMonth(DateTime.utc(2026, 12, 2, 6)), '2 December');
      expect(ar.dayParts(six), (day: '٢٤', month: 'ديسمبر'));
      expect(en.date(DateTime.utc(2026, 12, 24)), 'Tomorrow');
    });
    // One in the morning in Dubai is still the day before in London.
    at(() => expect(en.day(six), 'Today'), DateTime.utc(2026, 12, 23, 21));
  });

  test('a new year does not confuse the count of days', () {
    at(() => expect(en.day(DateTime.utc(2027, 1, 1, 6)), 'Tomorrow'), DateTime.utc(2026, 12, 31, 6));
  });

  test('money is written in dirhams, with fils only when there are some', () {
    expect(en.money(22800), 'AED 228');
    expect(ar.money(22800), '٢٢٨ درهم');
    expect(en.money(1086), 'AED 10.86');
    expect(en.money(1005), 'AED 10.05');
    expect(ar.money(1086), '١٠٫٨٦ درهم');
    expect(en.money(123456700), 'AED 1,234,567');
    expect(en.money(-5000), 'AED \u221250');
    expect(en.moneyInSentence(22800), '228 dirhams');
    expect(en.moneyInSentence(100), '1 dirham');
    expect(en.moneyInSentence(1086), '10.86 dirhams');
  });

  test('Arabic counts dirhams as its grammar wants', () {
    expect(ar.moneyInSentence(100), 'درهم واحد');
    expect(ar.moneyInSentence(200), 'درهمان');
    expect(ar.moneyInSentence(700), '٧ دراهم');
    expect(ar.moneyInSentence(5000), '٥٠ درهماً');
    expect(ar.moneyInSentence(22800), '٢٢٨ درهماً');
    expect(ar.moneyInSentence(10000), '١٠٠ درهم');
  });

  test('numbers have the marks of their language', () {
    expect(en.number(1234.5, decimals: 1), '1,234.5');
    expect(ar.number(1234.5, decimals: 1), '١٬٢٣٤٫٥');
    expect(en.number(12, decimals: 1), '12');
    expect(en.number(-3), '\u22123');
    expect(en.number(-.2), '0');
    expect(en.percent(88.5, decimals: 1), '88.5%');
    expect(ar.percent(88.5, decimals: 1), '٨٨٫٥٪');
    expect(en.digits('ND-730452'), 'ND-730452');
  });

  test('lengths of time are rounded to what one would say', () {
    expect(en.duration(const Duration(minutes: 6, seconds: 20)), '6 minutes');
    expect(en.duration(const Duration(seconds: 50)), '1 minute');
    expect(en.duration(const Duration(minutes: 59, seconds: 40)), '1 hour');
    expect(en.duration(const Duration(minutes: 80)), '1 h 20 min');
    expect(ar.duration(const Duration(minutes: 2)), 'دقيقتان');
    expect(ar.duration(const Duration(minutes: 6)), '٦ دقائق');
    expect(ar.duration(const Duration(minutes: 14)), '١٤ دقيقة');
    expect(en.wait(const Duration(seconds: 40)), '40 seconds');
    expect(en.countdown(const Duration(seconds: 102)), '1:42');
    expect(ar.countdown(const Duration(seconds: 102)), '١:٤٢');
    expect(en.countdown(const Duration(seconds: -3)), '0:00');
  });

  test('how long ago something was', () {
    at(() {
      final now = clock.now();
      expect(en.ago(now.subtract(const Duration(seconds: 2))), 'just now');
      expect(en.ago(now.subtract(const Duration(seconds: 20))), '20 seconds ago');
      expect(en.ago(now.subtract(const Duration(minutes: 5))), '5 minutes ago');
      expect(en.ago(now.subtract(const Duration(days: 3))), 'Sun 20 Dec');
    });
  });

  test('distances are as exact as somebody needs them', () {
    expect(en.distance(340), '350 m');
    expect(en.distance(949), '950 m');
    expect(en.distance(1000), '1 km');
    expect(en.distance(1840), '1.8 km');
    expect(en.distance(9960), '10 km');
    expect(ar.distance(1840), '١٫٨ كم');
  });
}
