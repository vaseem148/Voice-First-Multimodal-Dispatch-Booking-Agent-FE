import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/merge.dart';
import 'package:uuid/uuid.dart';

/// Whether somebody has said it aloud. A recording counts as well, also when a word of it was corrected.
extension Aloud on InputMode {
  bool get isSpoken => this == InputMode.voice || this == InputMode.voiceNote;
}

/// Something that the customer has said and that the server has not stored yet.
@immutable
final class Unsent {
  const new(this.request, {required this.words, required this.at, this.failure, this.isStored = false});

  final SendMessageRequest request;

  /// What stands in the bubble. For a button these are the words on it; the server finds its own.
  final String words;
  final DateTime at;

  /// Why it was not sent. Null while it is on its way.
  final Failure? failure;

  /// The server has it, but messages in front of it are still missing here.
  final bool isStored;

  String get id => request.clientId;
  bool get isOnItsWay => failure == null && !isStored;

  Unsent _failed(Failure failure) => Unsent(request, words: words, at: at, failure: failure);
  Unsent _again() => isStored ? this : Unsent(request, words: words, at: at);
  Unsent _stored() => Unsent(request, words: words, at: at, isStored: true);
}

/// One conversation of a customer as the page shows it.
@immutable
final class Talk {
  const new({
    required this.conversation,
    required this.messages,
    this.hasOlder = false,
    this.unsent = const [],
    this.writing,
    this.gaveUp = false,
  });

  final Conversation conversation;

  /// In the order of their numbers and without a gap.
  final List<Message> messages;

  /// The conversation began before the first of [messages].
  final bool hasOlder;
  final List<Unsent> unsent;

  /// What Nida is writing at this moment.
  final Writing? writing;

  /// Nothing has come for so long that nobody waits any more.
  final bool gaveUp;

  String get id => conversation.id;
  int get lastSeq => messages.lastOrNull?.seq ?? 0;
  bool get isClosed => conversation.status == ConversationStatus.closed;
  bool get isEmergency => conversation.safety.state == SafetyState.emergency;

  /// A person of the company answers instead of Nida.
  bool get hasPerson => conversation.handler == ConversationHandler.dispatcher;

  /// The customer has said something. Before that the page is the home page.
  bool get hasBegun => hasOlder || unsent.isNotEmpty || messages.any((it) => it.author == Author.customer);

  /// The customer has said something, and the answer has not begun yet.
  bool get isWaiting =>
      !isClosed &&
      !gaveUp &&
      writing == null &&
      (unsent.any((it) => it.isOnItsWay) ||
          conversation.agentState == AgentState.thinking ||
          (!hasPerson && messages.lastOrNull?.author == Author.customer));

  /// The last thing that was said to the customer; lines about who is there do not count.
  Message? get answer => messages.where((it) => it.author == Author.agent || it.author == Author.dispatcher).lastOrNull;

  /// What the customer has said, when nobody has answered it yet.
  (MessageKind, String)? get _lastOfCustomer => switch ((unsent.lastOrNull, messages.lastOrNull)) {
    (final unsent?, _) => (unsent.request.kind, unsent.words),
    (_, final message?) when message.author == Author.customer => (message.kind, message.text),
    _ => null,
  };

  /// The last price that was named.
  Quote? get lastQuote => messages.map((it) => it.card?.quote).nonNulls.lastOrNull;

  /// The last answer ends with a question.
  bool get asks => _question.hasMatch(answer?.text ?? '');
  static final _question = RegExp(r'[?؟]\s*$');

  /// Nida still collects what she has to know. With a price or a booking on the table there is nothing to collect, in an emergency nothing is booked, and a person
  /// asks in their own way.
  bool get isGathering {
    if (isClosed || isEmergency || hasPerson) return false;
    final card = answer?.card;
    return card?.booking == null && card?.finding == null && (card?.quote == null || unsent.isNotEmpty);
  }

  /// What can be tapped instead of saying it: only what belongs to the last message.
  List<Suggestion> get suggestions =>
      isClosed || unsent.isNotEmpty || writing != null ? const [] : messages.lastOrNull?.suggestions ?? const [];

  Talk _with({
    Conversation? conversation,
    List<Message>? messages,
    bool? hasOlder,
    List<Unsent>? unsent,
    Writing? Function()? writing,
    bool? gaveUp,
  }) => Talk(
    conversation: conversation ?? this.conversation,
    messages: messages ?? this.messages,
    hasOlder: hasOlder ?? this.hasOlder,
    unsent: unsent ?? this.unsent,
    writing: writing == null ? this.writing : writing(),
    gaveUp: gaveUp ?? this.gaveUp,
  );
}

/// The conversation that a customer has now. Its page opens it in its own language; leaving the page for a moment does not end anything.
final NotifierProvider<TalkState, AsyncValue<Talk>> talkProvider = NotifierProvider.autoDispose(TalkState.new);

class TalkState extends Notifier<AsyncValue<Talk>> {
  /// A look at another page and back does not load everything again.
  static const _afterLeaving = Duration(seconds: 30);

  /// Without a sign of life for so long the conversation is read again, and then nobody waits any more.
  static const _patience = Duration(seconds: 40);

  /// What could not be sent goes out by itself when the network returns, but only what was said just now. An hour later it may not be meant any more.
  static const _stillMeant = Duration(minutes: 2);

  static const _pageOfOlder = 50;

  Language _language = Language.en;
  Following? _following;
  Timer? _patient;

  /// Answers that belong to a conversation from before are thrown away.
  int _round = 0;
  bool _isStarting = false;
  bool _isSending = false;
  bool _isLoadingOlder = false;

  /// Messages that came before the ones in front of them.
  final Map<int, Message> _early = {};

  Api get _api => ref.read(apiProvider);

  @override
  AsyncValue<Talk> build() {
    ref.watch(sessionProvider.select((me) => me?.id));
    final link = ref.keepAlive();
    Timer? leaving;
    ref
      ..onCancel(() => leaving = Timer(_afterLeaving, link.close))
      ..onResume(() => leaving?.cancel())
      ..onDispose(() {
        leaving?.cancel();
        _leave();
      });
    return const AsyncLoading();
  }

  void _leave() {
    _round++;
    _isStarting = false;
    _isSending = false;
    _isLoadingOlder = false;
    _early.clear();
    _patient?.cancel();
    _following?.close();
    _following = null;
  }

  /// Called by the page when it opens, and again when its language changes: goes on with the last conversation, or begins one.
  Future<void> open(Language language) async {
    _language = language;
    final talk = state.value;
    if (talk == null) {
      if (!_isStarting) await _start(resume: true);
    } else {
      await _greetAgain(talk);
    }
  }

  /// Nobody has said anything yet, and the greeting stands there in the other language: it comes again in the language of the page.
  Future<void> _greetAgain(Talk talk) async {
    if (talk.hasBegun || talk.isClosed || talk.conversation.language == _language || _isStarting) return;
    await _start(resume: false);
    // The one without a word in it is of no use to anybody. When this fails it ends by itself.
    unawaited(_api.closeConversation(id: talk.id).then<void>((_) {}, onError: (_) {}));
  }

  Future<void> tryAgainToOpen() => _isStarting ? Future.value() : _start(resume: true);

  /// A new conversation after one that has ended.
  Future<void> begin() => _isStarting ? Future.value() : _start(resume: false);

  /// Ends the conversation; the page is the home page again.
  Future<void> end() async {
    final talk = state.requireValue;
    final round = _round;
    final closed = await _api.closeConversation(id: talk.id);
    if (!ref.mounted || round != _round) return;
    _change((talk) => talk._with(conversation: newer(talk.conversation, closed)));
    await _start(resume: false);
  }

  Future<void> _start({required bool resume, List<Unsent> carried = const []}) async {
    _leave();
    final round = _round;
    _isStarting = true;
    state = const AsyncLoading();
    try {
      final detail = await _conversation(resume: resume);
      if (!ref.mounted || round != _round) return;
      _isStarting = false;
      final talk = Talk(
        conversation: detail.conversation,
        messages: detail.messages,
        hasOlder: detail.hasMore,
        unsent: carried,
      );
      state = AsyncData(talk);
      _following = ref
          .read(liveProvider)
          .follow(
            Topic(
              'conversation:${talk.id}',
              ask: _ask,
              joined: (answer) => _take(MessageList.fromJson(answer)),
              event: _event,
              params: () => {'after_seq': state.value?.lastSeq ?? 0},
              pace: () => state.value?.isWaiting ?? false ? const Duration(seconds: 2) : const Duration(seconds: 10),
            ),
          );
      _beatPatience();
      if (carried.isNotEmpty) unawaited(_send());
      await _greetAgain(talk);
    } on Failure catch (failure, trace) {
      if (!ref.mounted || round != _round) return;
      _isStarting = false;
      state = AsyncError(failure, trace);
    }
  }

  Future<ConversationDetail> _conversation({required bool resume}) async {
    Future<ConversationDetail> start({required bool resume}) => _api.startConversation(
      body: StartConversationRequest(language: _language, resume: resume),
    );
    try {
      return await start(resume: resume);
    } on Refused catch (failure) {
      // Five are open and none of them has been quiet long enough: the last one goes on.
      if (failure.code != ProblemCode.tooManyOpen || resume) rethrow;
      return await start(resume: true);
    }
  }

  // What the server tells

  void _event(String event, Json payload) {
    switch (event) {
      case 'message':
        _add([Message.fromJson(payload)]);
      case 'writing':
        final writing = Writing.fromJson(payload);
        _change((talk) => writing.seq == talk.lastSeq + 1 ? talk._with(writing: () => writing) : talk);
      case 'conversation':
        final conversation = Conversation.fromJson(payload);
        _change((talk) => talk._with(conversation: newer(talk.conversation, conversation)));
    }
  }

  /// Reads what has happened since the last message that is known.
  Future<void> _ask() async {
    final talk = state.value;
    if (talk == null) return;
    final round = _round;
    try {
      final answer = await _api.listMessages(id: talk.id, afterSeq: talk.lastSeq);
      if (ref.mounted && round == _round) _take(answer);
    } on Failure {
      // The line above the page says that there is no connection; everything that is known stays.
    }
  }

  void _take(MessageList answer) {
    _change((talk) => talk._with(conversation: newer(talk.conversation, answer.conversation)));
    _add(answer.messages);
    if (answer.hasMore && answer.messages.isNotEmpty) unawaited(_ask());
    _sendAgain();
  }

  void _add(List<Message> fresh) {
    var isEarly = false;
    _change((talk) {
      final messages = [...talk.messages];
      for (final message in fresh) {
        _early[message.seq] = message;
      }
      for (var next = _next(messages); next != null; next = _next(messages)) {
        messages.add(next);
      }
      final last = messages.lastOrNull?.seq ?? 0;
      _early.removeWhere((seq, _) => seq <= last);
      isEarly = _early.isNotEmpty;
      final stored = {for (final message in messages) ?message.clientId};
      return talk._with(
        messages: messages,
        unsent: [
          for (final it in talk.unsent)
            if (!stored.contains(it.id)) it,
        ],
        writing: () => (talk.writing?.seq ?? 0) > last ? talk.writing : null,
      );
    });
    if (isEarly) unawaited(_ask());
  }

  Message? _next(List<Message> messages) => _early.remove((messages.lastOrNull?.seq ?? 0) + 1);

  /// Everything that changes the conversation goes through here; each time it is a sign of life.
  void _change(Talk Function(Talk talk) change) {
    final talk = state.value;
    if (talk == null || !ref.mounted) return;
    final changed = change(talk);
    if (identical(changed, talk)) return;
    state = AsyncData(changed.gaveUp ? changed._with(gaveUp: false) : changed);
    _beatPatience();
  }

  void _beatPatience() {
    _patient?.cancel();
    final talk = state.value;
    if (talk == null || !(talk.isWaiting || talk.writing != null)) return;
    _patient = Timer(_patience, () async {
      final round = _round;
      final before = state.value;
      await _ask();
      if (!ref.mounted || round != _round) return;
      final talk = state.value;
      if (talk == null || talk.lastSeq != before?.lastSeq || talk.writing != before?.writing) return;
      _patient?.cancel();
      state = AsyncData(talk._with(writing: () => null, gaveUp: true));
    });
  }

  /// Older messages, when somebody scrolls up to where they begin.
  Future<void> loadOlder() async {
    final talk = state.value;
    if (talk == null || !talk.hasOlder || talk.messages.isEmpty || _isLoadingOlder) return;
    _isLoadingOlder = true;
    final round = _round;
    try {
      final first = talk.messages.first.seq;
      final answer = await _api.listMessages(id: talk.id, beforeSeq: first, limit: _pageOfOlder);
      if (!ref.mounted || round != _round) return;
      _change((talk) => talk._with(messages: [...answer.messages, ...talk.messages], hasOlder: answer.hasMore));
    } on Failure {
      // Scrolling up once more asks again.
    } finally {
      if (round == _round) _isLoadingOlder = false;
    }
  }

  // What the customer says

  /// Words that were typed, spoken, or that stand on a button.
  void say(String text, {InputMode input = InputMode.typed}) {
    final words = text.trim();
    if (words.isEmpty) return;
    _queue(words, MessageKind.text, input: input, text: words);
  }

  /// A tap on a suggestion. Those that open the camera or the map are for the page.
  void answer(Suggestion suggestion) {
    final label = suggestion.label;
    switch (suggestion.kind) {
      case SuggestionKind.confirm:
        _queue(label, MessageKind.confirm, quoteId: suggestion.quoteId ?? state.value?.conversation.openQuoteId);
      case SuggestionKind.decline:
        _queue(label, MessageKind.decline, quoteId: suggestion.quoteId ?? state.value?.conversation.openQuoteId);
      case SuggestionKind.safe:
        _queue(label, MessageKind.safe);
      case SuggestionKind.text || SuggestionKind.other:
        say(suggestion.text ?? label, input: InputMode.button);
      case SuggestionKind.pin || SuggestionKind.photo:
        break;
    }
  }

  /// "Yes, book it", with the words of the button.
  void confirm(String quoteId, {required String words}) => _queue(words, MessageKind.confirm, quoteId: quoteId);

  /// A place on the map.
  void sendPlace(PinRequest place, {required String words}) => _queue(words, MessageKind.location, location: place);

  /// Photos that are uploaded already.
  void sendPhotos(List<String> ids, {required String words}) => _queue(words, MessageKind.photo, photoIds: ids);

  void _queue(
    String words,
    MessageKind kind, {
    InputMode input = InputMode.button,
    String? text,
    String? quoteId,
    PinRequest? location,
    List<String>? photoIds,
  }) {
    // The second of two quick taps on the same button means nothing.
    if (input == InputMode.button && state.value?._lastOfCustomer == (kind, words)) return;
    final request = SendMessageRequest(
      clientId: const Uuid().v4(),
      kind: kind,
      text: text,
      input: input,
      language: _language,
      photoIds: photoIds,
      location: location,
      quoteId: quoteId,
    );
    _change(
      (talk) => talk._with(
        unsent: [
          ...talk.unsent,
          Unsent(request, words: words, at: clock.now()),
        ],
      ),
    );
    unawaited(_send());
  }

  /// Sends once more what did not arrive. The number of a message stays the same, so the server stores it once, whatever has happened before.
  void trySending() {
    _change((talk) => talk._with(unsent: [for (final it in talk.unsent) it._again()]));
    unawaited(_send());
  }

  /// Something that was not sent is not meant any more.
  void forget(String id) => _change(
    (talk) => talk._with(
      unsent: [
        for (final it in talk.unsent)
          if (it.id != id || it.failure == null) it,
      ],
    ),
  );

  /// The server can be reached again.
  void _sendAgain() {
    final talk = state.value;
    if (talk == null) return;
    final now = clock.now();
    final again = talk.unsent.where((it) => it.failure is NoAnswer && now.difference(it.at) < _stillMeant);
    if (again.isNotEmpty) trySending();
  }

  /// One after the other, in the order in which they were said.
  Future<void> _send() async {
    if (_isSending) return;
    _isSending = true;
    final round = _round;
    bool isOver() => !ref.mounted || round != _round;
    while (true) {
      final talk = state.value;
      final next = talk?.unsent.where((it) => it.isOnItsWay).firstOrNull;
      if (talk == null || next == null) break;
      _following?.hurry();
      try {
        final stored = await _api.sendMessage(id: talk.id, body: next.request);
        if (isOver()) return;
        _mark((it) => it.id == next.id, (it) => it._stored());
        _add([stored]);
      } on Refused catch (failure) {
        if (isOver()) return;
        final isOverThere =
            failure.code == ProblemCode.conversationClosed || failure.code == ProblemCode.conversationFull;
        if (isOverThere && next.request.kind == MessageKind.text) {
          // Ended meanwhile: what was said is said in a new one.
          return await _start(resume: false, carried: [next]);
        }
        _mark((it) => it.id == next.id, (it) => it._failed(failure));
      } on NoAnswer catch (failure) {
        if (isOver()) return;
        // The later ones wait as well, or the order would not be right any more.
        _mark((it) => it.isOnItsWay, (it) => it._failed(failure));
      }
    }
    _isSending = false;
  }

  void _mark(bool Function(Unsent it) which, Unsent Function(Unsent it) change) => _change(
    (talk) => talk._with(
      unsent: [
        for (final it in talk.unsent)
          if (which(it)) change(it) else it,
      ],
    ),
  );
}
