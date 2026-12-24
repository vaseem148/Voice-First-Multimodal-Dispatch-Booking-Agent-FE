import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/merge.dart';

/// Something that a dispatcher has written and that the server does not have yet, or did not take.
@immutable
final class Unsent {
  const new({required this.clientId, required this.text, required this.language, this.failure});

  final String clientId;
  final String text;
  final Language language;

  /// Why it was not taken. Null while it is on its way.
  final Failure? failure;
}

/// A conversation as the staff reads it: with the tools that the agent has called.
@immutable
final class DeskTalk {
  const new({
    this.conversation,
    this.messages = const [],
    this.tools = const [],
    this.unsent = const [],
    this.writing,
    this.hasMore = false,
    this.failure,
  });

  /// Null until it was loaded.
  final Conversation? conversation;

  /// In the order of their numbers, without a gap.
  final List<Message> messages;
  final List<ToolCall> tools;
  final List<Unsent> unsent;

  /// What the agent is writing at this moment.
  final Writing? writing;

  /// There are older messages.
  final bool hasMore;
  final Failure? failure;

  int get lastSeq => messages.isEmpty ? 0 : messages.last.seq;

  /// Since when the colleague who answers now has the conversation.
  DateTime? get takenAt =>
      messages.where((message) => message.card?.handover?.state == HandoverState.joined).lastOrNull?.createdAt;

  DeskTalk _with({
    Conversation? conversation,
    List<Message>? messages,
    List<ToolCall>? tools,
    List<Unsent>? unsent,
    Writing? Function()? writing,
    bool? hasMore,
    Failure? failure,
  }) => DeskTalk(
    conversation: conversation ?? this.conversation,
    messages: messages ?? this.messages,
    tools: tools ?? this.tools,
    unsent: unsent ?? this.unsent,
    writing: writing == null ? this.writing : writing(),
    hasMore: hasMore ?? this.hasMore,
    failure: failure,
  );
}

final NotifierProviderFamily<DeskTalkState, DeskTalk, String> deskTalkProvider = NotifierProvider.autoDispose.family(
  DeskTalkState.new,
);

class DeskTalkState extends Notifier<DeskTalk> {
  new(this.id);

  final String id;
  late Following _following;
  bool _loading = false;
  bool _askedAgain = false;

  @override
  DeskTalk build() {
    _loading = false;
    _following = ref
        .watch(liveProvider)
        .follow(
          Topic(
            'conversation:$id',
            // After every join everything is read again, with the tool calls: the answer to the join does not have them.
            ask: load,
            event: _hear,
            // Without a live connection: somebody who answers wants to hear soon what the customer says.
            pace: () => Duration(seconds: state.conversation?.handler == ConversationHandler.dispatcher ? 2 : 10),
          ),
        );
    ref.onDispose(_following.close);
    return const DeskTalk();
  }

  void _hear(String event, Json payload) {
    switch (event) {
      case 'message':
        _add(Message.fromJson(payload));
      case 'writing':
        final writing = Writing.fromJson(payload);
        // A late one, whose message is there already, says nothing new.
        if (writing.seq == state.lastSeq + 1) state = state._with(writing: () => writing);
      case 'conversation':
        _talk(Conversation.fromJson(payload));
      case 'tool_call':
        _tool(ToolCall.fromJson(payload));
    }
  }

  void _add(Message message) {
    final unsent = [
      for (final it in state.unsent)
        if (it.clientId != message.clientId) it,
    ];
    if (message.seq > state.lastSeq + 1 && state.conversation != null) {
      // Something in between is missing.
      state = state._with(unsent: unsent);
      unawaited(load());
      return;
    }
    state = state._with(
      messages: message.seq <= state.lastSeq ? state.messages : [...state.messages, message],
      unsent: unsent,
      writing: () => null,
    );
  }

  void _talk(Conversation conversation) {
    state = state._with(conversation: newer(state.conversation, conversation));
    if (conversation.lastSeq > state.lastSeq) unawaited(load());
  }

  void _tool(ToolCall call) {
    if (state.tools.any((known) => known.id == call.id)) return;
    state = state._with(tools: [...state.tools, call]);
  }

  Future<void> load() async {
    if (_loading) {
      _askedAgain = true;
      return;
    }
    _loading = true;
    try {
      do {
        _askedAgain = false;
        final loaded = await ref.read(apiProvider).getConversation(id: id);
        if (!ref.mounted) return;
        state = _joined(loaded);
      } while (_askedAgain);
    } on Failure catch (failure) {
      if (ref.mounted) state = state._with(failure: failure);
    } finally {
      _loading = false;
    }
  }

  /// What was loaded, together with older messages that somebody has asked for and with what came meanwhile.
  DeskTalk _joined(ConversationDetail loaded) {
    final first = loaded.messages.firstOrNull?.seq ?? 0;
    final older = state.messages.where((message) => message.seq < first).toList();
    final gap = older.isNotEmpty && older.last.seq + 1 < first;
    final messages = [if (!gap) ...older, ...loaded.messages];
    for (final message in state.messages) {
      if (messages.isNotEmpty && message.seq == messages.last.seq + 1) messages.add(message);
    }
    final sent = {for (final message in messages) ?message.clientId};
    final writing = state.writing;
    return DeskTalk(
      conversation: newer(state.conversation, loaded.conversation),
      messages: messages,
      tools: loaded.toolCalls,
      unsent: [
        for (final it in state.unsent)
          if (!sent.contains(it.clientId)) it,
      ],
      writing: writing != null && writing.seq > (messages.lastOrNull?.seq ?? 0) ? writing : null,
      hasMore: older.isEmpty || gap ? loaded.hasMore : state.hasMore,
    );
  }

  /// The messages before the first one that is known.
  Future<void> earlier() async {
    final first = state.messages.firstOrNull?.seq;
    if (first == null || !state.hasMore) return;
    final list = await ref.read(apiProvider).listMessages(id: id, beforeSeq: first, limit: 100);
    if (!ref.mounted || state.messages.first.seq != first) return;
    state = state._with(messages: [...list.messages, ...state.messages], hasMore: list.hasMore);
  }

  /// Says something as a person. It stands on the screen at once; when it does not arrive it stays there, with the reason.
  Future<void> send(String text, Language language) =>
      _send(Unsent(clientId: _newId(), text: text, language: language));

  Future<void> sendAgain(Unsent it) => _send(Unsent(clientId: it.clientId, text: it.text, language: it.language));

  void forget(Unsent it) => _replace(it.clientId, null);

  Future<void> _send(Unsent it) async {
    _replace(it.clientId, it);
    try {
      final message = await ref
          .read(apiProvider)
          .sendMessage(
            id: id,
            body: SendMessageRequest(
              clientId: it.clientId,
              kind: MessageKind.text,
              text: it.text,
              language: it.language,
            ),
          );
      if (ref.mounted) _add(message);
      _following.hurry();
    } on Failure catch (failure) {
      if (!ref.mounted) return;
      _replace(it.clientId, Unsent(clientId: it.clientId, text: it.text, language: it.language, failure: failure));
      // Somebody else may have it by now: then the page has to say so.
      if (failure is Refused) unawaited(load());
    }
  }

  void _replace(String clientId, Unsent? it) => state = state._with(
    unsent: [
      for (final known in state.unsent)
        if (known.clientId != clientId) known,
      ?it,
    ],
  );

  /// The agent pauses, and the dispatcher answers. With [force] also when a colleague has it.
  Future<void> takeOver({bool force = false}) => _change(
    (api) => api.takeOver(
      id: id,
      body: TakeOverRequest(force: force),
    ),
  );

  /// The agent goes on. Only she reads the note.
  Future<void> handBack(String note) => _change(
    (api) => api.handBack(
      id: id,
      body: HandBackRequest(note: note.isEmpty ? null : note),
    ),
  );

  Future<void> everybodyIsSafe() => _change((api) => api.clearEmergency(id: id));

  Future<void> end() => _change((api) => api.closeConversation(id: id));

  Future<void> _change(Future<Conversation> Function(Api api) ask) async {
    final Conversation talk;
    try {
      talk = await ask(ref.read(apiProvider));
    } on Refused {
      if (ref.mounted) unawaited(load());
      rethrow;
    }
    if (!ref.mounted) return;
    _talk(talk);
    ref.read(boardProvider.notifier).talked(talk);
    _following.hurry();
  }
}

/// A UUID of version 4: with it the server recognises a message that is sent twice.
String _newId() {
  final random = Random.secure();
  final bytes = [for (var i = 0; i < 16; i++) random.nextInt(256)];
  bytes[6] = bytes[6] & 0x0F | 0x40;
  bytes[8] = bytes[8] & 0x3F | 0x80;
  final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')].join();
  return [
    for (final (from, to) in const [(0, 8), (8, 12), (12, 16), (16, 20), (20, 32)]) hex.substring(from, to),
  ].join('-');
}
