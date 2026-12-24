import 'dart:typed_data';

/// The characters that a TrueType font can draw, read from its `cmap` table (formats 4 and 12).
Set<int> charactersOf(ByteData font) {
  final result = <int>{};
  final tables = font.getUint16(4);
  for (var i = 0; i < tables; i++) {
    final entry = 12 + i * 16;
    if (font.getUint32(entry) != 0x636D6170) continue; // "cmap"
    final cmap = font.getUint32(entry + 8);
    final records = font.getUint16(cmap + 2);
    for (var j = 0; j < records; j++) {
      final table = cmap + font.getUint32(cmap + 4 + j * 8 + 4);
      switch (font.getUint16(table)) {
        case 4:
          _segments(font, table, result);
        case 12:
          _groups(font, table, result);
      }
    }
  }
  return result;
}

void _segments(ByteData font, int table, Set<int> result) {
  final doubled = font.getUint16(table + 6);
  final ends = table + 14;
  final starts = ends + doubled + 2;
  final deltas = starts + doubled;
  final offsets = deltas + doubled;
  for (var s = 0; s < doubled; s += 2) {
    final (first, last) = (font.getUint16(starts + s), font.getUint16(ends + s));
    final offset = font.getUint16(offsets + s);
    for (var code = first; code <= last && code != 0xFFFF; code++) {
      var glyph = code;
      if (offset != 0) glyph = font.getUint16(offsets + s + offset + (code - first) * 2);
      if (offset != 0 && glyph == 0) continue;
      if ((glyph + font.getUint16(deltas + s)) & 0xFFFF != 0) result.add(code);
    }
  }
}

void _groups(ByteData font, int table, Set<int> result) {
  final groups = font.getUint32(table + 12);
  for (var g = 0; g < groups; g++) {
    final group = table + 16 + g * 12;
    final (first, last, glyph) = (font.getUint32(group), font.getUint32(group + 4), font.getUint32(group + 8));
    for (var code = first; code <= last; code++) {
      if (glyph + code - first != 0) result.add(code);
    }
  }
}
