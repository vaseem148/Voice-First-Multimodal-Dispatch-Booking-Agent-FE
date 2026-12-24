import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/models.g.dart';
import 'package:nida_app/design/theme.dart';

/// A name as the server sends it, in both languages.
extension NameInBoth on LocalText {
  String of({required bool arabic}) => arabic ? ar : en;
}

extension LocalNames on BuildContext {
  /// A name of the server in the language of the page.
  String local(LocalText name) => name.of(arabic: isArabic);

  /// The language of the page, as the server calls it.
  Language get language => isArabic ? Language.ar : Language.en;

  /// The language of words that somebody said, when it is not the one of the page; otherwise null.
  Locale? localeOf(Language spoken) =>
      spoken == language || spoken == Language.other ? null : Locale(spoken == Language.ar ? 'ar' : 'en');
}
