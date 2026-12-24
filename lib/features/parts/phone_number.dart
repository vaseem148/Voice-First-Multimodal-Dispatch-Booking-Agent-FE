/// A phone number as somebody types it, in the form that the server knows: "050 123 4567", "+971 50 123 4567" and "00971501234567" are the same one. Without a
/// country it is one of the Emirates. Null when it cannot be a number.
String? phoneOf(String text) {
  final typed = text
      .replaceAllMapped(RegExp('[٠-٩]'), (match) => '${match[0]!.codeUnitAt(0) - 0x660}')
      .replaceAll(RegExp(r'[\s().\u200E\u200F\u2066-\u2069-]'), '');
  final digits = switch (typed) {
    _ when typed.startsWith('+') => typed.substring(1),
    _ when typed.startsWith('00') => typed.substring(2),
    _ when typed.startsWith('0') => '971${typed.substring(1)}',
    _ when typed.startsWith('971') && typed.length > 10 => typed,
    _ => '971$typed',
  };
  return RegExp(r'^[1-9][0-9]{7,14}$').hasMatch(digits) ? '+$digits' : null;
}

/// Whether [text] says its country itself, so that nothing has to stand in front of it.
bool hasCountry(String text) => text.trimLeft().startsWith(RegExp(r'\+|00'));

/// The part of [phone] that people here know by heart: "+971501234567" is "50 123 4567". A number of another country stays whole.
String shortPhone(String phone) {
  final match = RegExp(r'^\+971(\d{1,2})(\d{3})(\d{4})$').firstMatch(phone);
  return match == null ? phone : '${match[1]} ${match[2]} ${match[3]}';
}
