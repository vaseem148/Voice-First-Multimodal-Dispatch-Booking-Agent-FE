import 'package:material_ui/material_ui.dart';
import 'package:nida_app/l10n/format.dart';
import 'package:nida_app/l10n/gen/words.dart';

export 'package:nida_app/l10n/format.dart';
export 'package:nida_app/l10n/gen/words.dart';

extension NidaWords on BuildContext {
  /// Every word on the screen. Numbers, times and money go in already written by [format].
  Words get words => Words.of(this);

  /// Numbers, money, days and times in the language of the page.
  Format get format => Format.of(this);
}
