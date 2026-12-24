import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What somebody has written already: it is still there on the other card and after a change of the language. The password is never kept.
class EntryDraft {
  String name = '';
  String phone = '';
  String email = '';
}

/// Lives as long as one of the two cards is on the screen, so the next person at this computer does not find it.
final Provider<EntryDraft> entryDraftProvider = Provider.autoDispose<EntryDraft>((ref) => EntryDraft());
