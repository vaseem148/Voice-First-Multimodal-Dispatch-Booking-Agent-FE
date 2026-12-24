import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/talk.dart';

/// Ends the conversation. While a price is held for the customer it asks first.
Future<void> endConversation(BuildContext context, WidgetRef ref) async {
  final talk = ref.read(talkProvider).value;
  if (talk == null || talk.isClosed) return;
  final words = context.words;
  if (talk.conversation.openQuoteId != null) {
    final service = talk.lastQuote?.service ?? talk.conversation.understood.service;
    final ends = await showNDialog<bool>(
      context,
      title: service == null ? words.conversationEnd : words.conversationEndAsk(context.local(service.name)),
      answers: [
        NAnswer(words.conversationKeep, false, look: ButtonLook.ink),
        NAnswer(words.conversationEnd, true, danger: true),
      ],
    );
    if (ends != true || !context.mounted) return;
  }
  try {
    await ref.read(talkProvider.notifier).end();
  } on Failure catch (failure) {
    if (context.mounted) showNToast(context, context.explain(failure));
  }
}
