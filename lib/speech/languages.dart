import 'package:nida_app/api/api.dart';

/// The ways of speaking a language, the best one first: people in Dubai hear British English and the Arabic of the Gulf.
List<String> tagsOf(Language language) => switch (language) {
  Language.ar => const ['ar-AE', 'ar-SA', 'ar'],
  _ => const ['en-GB', 'en-US', 'en'],
};

/// The best of those that a device knows, spelled as the device spells it: "en-GB", "en_GB". Null when it does not know the language at all.
String? bestOf(Iterable<String> known, Language language) {
  for (final tag in tagsOf(language)) {
    for (final it in known) {
      final plain = it.replaceAll('_', '-').toLowerCase();
      if (plain == tag.toLowerCase() || (tag.length == 2 && plain.startsWith('$tag-'))) return it;
    }
  }
  return null;
}
