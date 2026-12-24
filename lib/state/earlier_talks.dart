import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/state/talk.dart';

/// The conversations of a customer, the newest first, as far as they have been asked for.
@immutable
final class EarlierTalks {
  const new({required this.items, required this.inAll, required this.page});

  final List<Conversation> items;
  final int inAll;

  /// The last page that is in [items].
  final int page;

  bool get hasMore => items.length < inAll;
}

final AsyncNotifierProvider<EarlierTalksState, EarlierTalks> earlierTalksProvider = AsyncNotifierProvider.autoDispose(
  EarlierTalksState.new,
);

class EarlierTalksState extends AsyncNotifier<EarlierTalks> {
  static const _limit = 20;

  Future<void>? _loading;

  Future<ConversationPage> _ask(int page) => ref.read(apiProvider).listConversations(page: page, limit: _limit);

  @override
  Future<EarlierTalks> build() async {
    ref.watch(sessionProvider.select((me) => me?.id));
    final first = await _ask(1);
    return EarlierTalks(items: first.items, inAll: first.total, page: 1);
  }

  /// Twenty more. A second tap while they are on their way changes nothing. Throws when they cannot be loaded.
  Future<void> more() => _loading ??= _more().whenComplete(() => _loading = null);

  Future<void> _more() async {
    final now = state.value;
    if (now == null || !now.hasMore) return;
    final next = await _ask(now.page + 1);
    if (!ref.mounted) return;
    // A conversation that has begun meanwhile pushes the others to the next page: then one of them comes twice.
    final known = {for (final it in now.items) it.id};
    state = AsyncData(
      EarlierTalks(
        items: [
          ...now.items,
          for (final it in next.items)
            if (!known.contains(it.id)) it,
        ],
        // An empty page is the end, whatever the count says.
        inAll: next.items.isEmpty ? now.items.length : next.total,
        page: now.page + 1,
      ),
    );
  }
}

/// One conversation from the first word to the last, to be read.
final FutureProviderFamily<Talk, String> earlierTalkProvider = FutureProvider.autoDispose.family((ref, id) async {
  final api = ref.watch(apiProvider);
  final detail = await api.getConversation(id: id);
  final messages = [...detail.messages];
  var hasMore = detail.hasMore;
  while (hasMore && messages.isNotEmpty) {
    final older = await api.listMessages(id: id, beforeSeq: messages.first.seq, limit: 100);
    messages.insertAll(0, older.messages);
    hasMore = older.hasMore && older.messages.isNotEmpty;
  }
  return _asItWas(detail.conversation, messages);
});

/// Nothing in it can be answered any more, also when it is still open: that belongs to the page where one talks.
Talk _asItWas(Conversation conversation, List<Message> messages) {
  final last = messages.lastOrNull;
  return Talk(
    conversation: Conversation.fromJson({
      ...conversation.toJson(),
      'status': ConversationStatus.closed.code,
      'open_quote_id': null,
    }),
    messages: [
      if (last?.card?.finding == null)
        ...messages
      else ...[
        ...messages.take(messages.length - 1),
        Message.fromJson({...last!.toJson(), 'card': null}),
      ],
    ],
  );
}
