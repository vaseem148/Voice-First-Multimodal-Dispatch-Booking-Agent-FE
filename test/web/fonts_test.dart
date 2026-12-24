import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _asked = RegExp(
  r"NotoFont\(\s*'(Noto Color Emoji \d+|Noto Sans(?: Bengali| Devanagari| Malayalam| Tamil)?)',\s*'([^']+)'",
);

void main() {
  // The names contain versions, and another Flutter asks for other ones.
  test('emoji and other scripts are there under the names that the web engine asks for', () {
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final engine = File('$flutter/bin/cache/flutter_web_sdk/lib/ui/src/engine/font_fallback_data.dart');
    if (!engine.existsSync()) return markTestSkipped('Flutter for the web is not installed here');
    final fonts = _asked.allMatches(engine.readAsStringSync()).toList();
    expect(fonts, hasLength(greaterThanOrEqualTo(6)));
    for (final font in fonts) {
      expect(File('web/fonts/${font[2]}').existsSync(), isTrue, reason: '${font[1]}: run tool/assets/web_fonts.py');
    }
  });
}
