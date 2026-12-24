/// Cuts what Nida says into sentences, so that she can begin to speak while the rest is still being written.
abstract final class Sentences {
  /// Something that ends a sentence, with whatever closes behind it, and the space after it.
  static final _end = RegExp(r'[.!?؟…]+["”’»)\]]*(\s+|$)|\n+');

  /// Words that end with a point in the middle of a sentence, and single letters.
  static final _shortened = RegExp(
    r'(^|[\s(])(dr|mr|mrs|ms|st|no|approx|vs|etc|[a-z]|[ap]\.m)\.\s*$',
    caseSensitive: false,
  );

  /// The sentences of [text] one after the other. Nothing is lost: together they are the text again. While it is still being written ([isWhole] is false) the last
  /// one is left out, because nobody knows yet how it goes on: "5." may become "5.30".
  static List<String> split(String text, {bool isWhole = true}) {
    final sentences = <String>[];
    var from = 0;
    for (final end in _end.allMatches(text)) {
      final isLast = end.end == text.length;
      if (!isWhole && isLast && (end.group(1) ?? '\n').isEmpty) break;
      if (!isLast && _shortened.hasMatch(text.substring(from, end.end))) continue;
      sentences.add(text.substring(from, end.end));
      from = end.end;
    }
    if (isWhole && from < text.length) sentences.add(text.substring(from));
    return sentences;
  }
}
