import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/l10n/gen/words.dart';

/// Writes numbers, money, days and times as the page speaks: English with Latin digits, Arabic with Arabic-Indic ones.
///
/// Instants come from the server in UTC. Days and times are those of Dubai (UTC+4 all year), whatever the device says. Customers read times in the
/// twelve-hour form, as Nida speaks; the staff reads 24 hours.
@immutable
final class Format {
  const new(this.words);

  factory of(BuildContext context) => Format(Words.of(context));

  final Words words;

  bool get arabic => words.localeName.startsWith('ar');

  static const dubaiOffset = Duration(hours: 4);

  /// An instant as the clock on the wall in Dubai shows it. The result only carries its fields: compare instants, never these.
  static DateTime dubai(DateTime instant) {
    final wall = instant.toUtc().add(dubaiOffset);
    return DateTime.utc(wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second);
  }

  /// Now, in Dubai.
  static DateTime now() => dubai(clock.now());

  // Numbers

  /// Puts the digits of the page into [text]. Never for codes, plates, phone numbers and e-mail addresses.
  String digits(String text) {
    if (!arabic) return text;
    final result = StringBuffer();
    for (final unit in text.codeUnits) {
      result.writeCharCode(unit >= 0x30 && unit <= 0x39 ? unit - 0x30 + 0x660 : unit);
    }
    return result.toString();
  }

  /// 1,234.5 or ١٬٢٣٤٫٥, with at most [decimals] places and none that are zero.
  String number(num value, {int decimals = 0}) {
    final parts = value.abs().toStringAsFixed(decimals).split('.');
    final whole = parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => arabic ? '٬' : ',');
    final rest = parts.length > 1 ? parts.last.replaceFirst(RegExp(r'0+$'), '') : '';
    final sign = value < 0 && (parts.first != '0' || rest.isNotEmpty) ? '\u2212' : '';
    return digits('$sign$whole${rest.isEmpty ? '' : '${arabic ? '٫' : '.'}$rest'}');
  }

  /// 88.5% or ٨٨٫٥٪.
  String percent(num value, {int decimals = 0}) => '${number(value, decimals: decimals)}${arabic ? '٪' : '%'}';

  // Money, in fils

  /// The amount alone: 228, or 10.86 when there are fils.
  String amount(int fils) {
    if (fils % 100 == 0) return number(fils ~/ 100);
    final rest = (fils.abs() % 100).toString().padLeft(2, '0');
    final sign = fils < 0 ? '\u2212' : '';
    return '$sign${number(fils.abs() ~/ 100)}${arabic ? '٫' : '.'}${digits(rest)}';
  }

  /// AED 228, ٢٢٨ درهم. For tickets, tables and buttons.
  String money(int fils) => words.money(amount(fils));

  /// 228 dirhams, ٢٢٨ درهماً. For sentences.
  String moneyInSentence(int fils) =>
      fils % 100 == 0 ? words.moneyInSentence(fils ~/ 100, amount(fils)) : words.moneyInSentence(100, amount(fils));

  // Times

  /// 6:10 pm, ٦:١٠ م.
  String time(DateTime instant) => _twelve(dubai(instant));

  /// 6 pm; ٦ مساءً. With minutes only when there are some.
  String hour(DateTime instant) => _long(dubai(instant));

  /// 6:10, for places where the part of the day is clear and there is no room.
  String timeShort(DateTime instant) {
    final wall = dubai(instant);
    return digits('${_hour(wall)}:${_two(wall.minute)}');
  }

  /// 18:10, for the staff.
  String time24(DateTime instant) {
    final wall = dubai(instant);
    return digits('${_two(wall.hour)}:${_two(wall.minute)}');
  }

  /// 6 to 8 pm, 11 am to 1 pm, 6:10 to 6:13 pm; ٦ – ٨ مساءً.
  String window(DateTime from, DateTime to) {
    final (a, b) = (dubai(from), dubai(to));
    final same = (a.hour < 12) == (b.hour < 12);
    return words.timeRange(same ? _bare(a) : _long(a), _long(b));
  }

  /// between 6:10 and 6:13 pm; بين ٦:١٠ و٦:١٣ مساءً.
  String between(DateTime from, DateTime to) {
    final (a, b) = (dubai(from), dubai(to));
    final same = (a.hour < 12) == (b.hour < 12);
    return words.between(same ? _bare(a) : _long(a), _long(b));
  }

  /// 18:00 to 20:00, for the staff.
  String window24(DateTime from, DateTime to) => words.timeRange(time24(from), time24(to));

  static int _hour(DateTime wall) => wall.hour % 12 == 0 ? 12 : wall.hour % 12;
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// 6, or 6:10.
  String _bare(DateTime wall) => digits(wall.minute == 0 ? '${_hour(wall)}' : '${_hour(wall)}:${_two(wall.minute)}');

  /// 6 pm, ٦ مساءً.
  String _long(DateTime wall) =>
      '${_bare(wall)} ${wall.hour < 12 ? (arabic ? 'صباحاً' : 'am') : (arabic ? 'مساءً' : 'pm')}';

  String _twelve(DateTime wall) =>
      '${digits('${_hour(wall)}:${_two(wall.minute)}')} ${wall.hour < 12 ? (arabic ? 'ص' : 'am') : (arabic ? 'م' : 'pm')}';

  // Days

  /// Today, Tomorrow, else Thursday 24 December. [inSentence] writes "today" small.
  String day(DateTime instant, {bool inSentence = false}) => _day(dubai(instant), long: true, inSentence: inSentence);

  /// Today, Tomorrow, else Thu 24 Dec. Arabic has no short names, so the month is left as it is.
  String dayShort(DateTime instant) => _day(dubai(instant), long: false, inSentence: false);

  /// The same for a plain date of the server ("2026-12-24"), which means a day in Dubai.
  String date(DateTime date, {bool long = true, bool inSentence = false}) =>
      _day(DateTime.utc(date.year, date.month, date.day), long: long, inSentence: inSentence);

  /// Always with its name and number, for a page that is about one day: Tuesday 22 December.
  String dayFull(DateTime instant) => _named(dubai(instant), long: true);

  /// 24 December, without the day of the week.
  String dayOfMonth(DateTime instant) {
    final wall = dubai(instant);
    return '${digits('${wall.day}')} ${_months[wall.month - 1]}';
  }

  /// 24 Dec, below an axis. Arabic has no short names, so the month is left as it is.
  String dayAxis(DateTime date) {
    final month = _months[date.month - 1];
    return '${digits('${date.day}')} ${arabic ? month : month.substring(0, 3)}';
  }

  /// The number of the day and the name of the month, for the dial of a visit on another day.
  ({String day, String month}) dayParts(DateTime instant) {
    final wall = dubai(instant);
    return (day: digits('${wall.day}'), month: _months[wall.month - 1]);
  }

  String _day(DateTime wall, {required bool long, required bool inSentence}) {
    final today = now();
    final distance = DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    return switch (distance) {
      -1 => inSentence ? words.yesterdayInSentence : words.yesterday,
      0 => inSentence ? words.todayInSentence : words.today,
      1 => inSentence ? words.tomorrowInSentence : words.tomorrow,
      _ => _named(wall, long: long),
    };
  }

  String _named(DateTime wall, {required bool long}) {
    final weekday = _weekdays[wall.weekday - 1];
    final month = _months[wall.month - 1];
    final short = !long && !arabic;
    return '${short ? weekday.substring(0, 3) : weekday} ${digits('${wall.day}')} ${short ? month.substring(0, 3) : month}';
  }

  List<String> get _weekdays => arabic
      ? const ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد']
      : const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  /// The months as the Gulf writes them.
  List<String> get _months => arabic
      ? const [
          'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', //
          'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
        ]
      : const [
          'January', 'February', 'March', 'April', 'May', 'June', //
          'July', 'August', 'September', 'October', 'November', 'December',
        ];

  // Lengths of time and of ways

  /// 6 minutes, 1 h 20 min, 3 hours.
  String duration(Duration time) {
    final minutes = (time.inSeconds / 60).round();
    if (minutes < 60) return words.minutes(minutes, number(minutes));
    final (hours, rest) = (minutes ~/ 60, minutes % 60);
    if (rest == 0) return words.hours(hours, number(hours));
    return words.hoursAndMinutes(number(hours), number(rest));
  }

  /// 40 seconds below a minute, else as [duration].
  String wait(Duration time) =>
      time.inSeconds < 60 ? words.seconds(time.inSeconds, number(time.inSeconds)) : duration(time);

  /// 1:42, for a time that runs.
  String countdown(Duration time) {
    final seconds = time.isNegative ? 0 : time.inSeconds;
    return digits('${seconds ~/ 60}:${_two(seconds % 60)}');
  }

  /// 20 seconds ago, 5 minutes ago; a day and more back it is the day.
  String ago(DateTime instant) {
    final time = clock.now().difference(instant);
    if (time.inSeconds < 5) return words.justNow;
    if (time.inHours < 24) return words.ago(wait(time));
    return dayShort(instant);
  }

  /// 350 m, 1.8 km, 14 km.
  String distance(num metres) {
    if (metres < 950) return words.metres(number((metres / 50).round() * 50));
    final km = metres / 1000;
    return words.kilometres(number(km, decimals: km < 9.95 ? 1 : 0));
  }
}
