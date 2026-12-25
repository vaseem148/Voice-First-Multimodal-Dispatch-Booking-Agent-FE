import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/mistakes.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/mouth.dart';
import 'package:nida_app/speech/sentences.dart';
import 'package:nida_app/state/talk.dart';

/// What the microphone does.
enum Microphone {
  closed,

  /// The device opens it. It may have to ask first.
  opening,
  open,

  /// The customer has finished, and the last words may still get better.
  closing,

  /// Closed already, and what was recorded is being written down.
  reading,
}

/// The voice at this moment: what was heard so far, and how far Nida has come with what she says.
@immutable
final class Voice {
  const new({
    this.microphone = Microphone.closed,
    this.isRecording = false,
    this.heard = '',
    this.about,
    this.secondsLeft,
    this.tellsLevel = false,
    this.deaf,
    this.heardNothing = false,
    this.hasMovedOn = false,
    this.noted,
    this.saying,
  });

  final Microphone microphone;

  /// Nobody knows the words before the end: what is said is recorded, and written down after a tap.
  final bool isRecording;

  /// Everything that was understood since the microphone was opened.
  final String heard;

  /// What it is about, when a button has said that already: a service, a booking.
  final String? about;

  /// Only shortly before the longest time is over.
  final int? secondsLeft;

  /// Whether the device tells how loud it is.
  final bool tellsLevel;

  /// Why nobody can be heard here.
  final Deaf? deaf;

  /// It was quiet the last time.
  final bool heardNothing;

  /// The customer has written or tapped since: nobody has to be told any more why the voice does not work.
  final bool hasMovedOn;

  /// What was written down from a recording. Nobody has seen these words while they were spoken, so they are read before they are sent.
  final String? noted;

  /// The message that Nida reads aloud, and how many characters of it she has said. Null for the characters when the device does not tell.
  final ({int seq, int? said})? saying;

  bool get isListening => microphone == Microphone.open || microphone == Microphone.closing;
  bool get isSpeaking => saying != null;

  Voice _with({
    Microphone? microphone,
    bool? isRecording,
    String? heard,
    int? secondsLeft,
    bool? tellsLevel,
    Deaf? Function()? deaf,
    ({int seq, int? said})? Function()? saying,
  }) => Voice(
    microphone: microphone ?? this.microphone,
    isRecording: isRecording ?? this.isRecording,
    heard: heard ?? this.heard,
    about: about,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    tellsLevel: tellsLevel ?? this.tellsLevel,
    deaf: deaf == null ? this.deaf : deaf(),
    heardNothing: heardNothing,
    hasMovedOn: hasMovedOn,
    noted: noted,
    saying: saying == null ? this.saying : saying(),
  );

  @override
  bool operator ==(Object other) =>
      other is Voice &&
      other.microphone == microphone &&
      other.isRecording == isRecording &&
      other.heard == heard &&
      other.about == about &&
      other.secondsLeft == secondsLeft &&
      other.tellsLevel == tellsLevel &&
      other.deaf == deaf &&
      other.heardNothing == heardNothing &&
      other.hasMovedOn == hasMovedOn &&
      other.noted == noted &&
      other.saying == saying;

  @override
  int get hashCode => Object.hash(
    microphone,
    isRecording,
    heard,
    about,
    secondsLeft,
    tellsLevel,
    deaf,
    heardNothing,
    hasMovedOn,
    noted,
    saying,
  );
}

/// The voice belongs to the page of the conversation: when nobody looks at it, nobody listens and nobody speaks.
final NotifierProvider<VoiceState, Voice> voiceProvider = NotifierProvider.autoDispose(VoiceState.new);

/// The only place that decides who may be heard. Either somebody listens or somebody speaks, never both: otherwise Nida would hear herself.
class VoiceState extends Notifier<Voice> {
  /// After so long without a new word somebody has finished.
  static const _pause = Duration(milliseconds: 2200);

  /// So long somebody may think before the first word.
  static const _quiet = Duration(seconds: 8);

  /// iPhones stop by themselves after a minute, so everywhere it is a minute, and the last seconds are counted.
  static const _untilCount = Duration(seconds: 50);
  static const _counted = 10;

  /// How long the last words may still get better.
  static const _lastWords = Duration(milliseconds: 600);

  /// How long it may take to write down a recording.
  static const _untilWritten = Duration(seconds: 30);

  /// Somebody may have to find the question of the browser first. One that never answers cannot listen.
  static const _untilOpen = Duration(seconds: 15);

  /// Hands free: from the last word of a question to the open microphone, and how often nobody may answer.
  static const _breath = Duration(milliseconds: 400);
  static const _silences = 2;

  /// A voice that has not told its first word by then never will.
  static const _untilWord = Duration(milliseconds: 1500);

  /// How loud it is, from 0 to 1. It changes many times in a second, so it is not a part of the state.
  final level = ValueNotifier<double>(0);

  late Ear _ear;
  late Mouth _mouth;

  Language _language = Language.en;
  StreamSubscription<Heard>? _hearing;
  Timer? _patience;
  Timer? _limit;
  bool _isByItself = false;
  int _unanswered = 0;

  /// The last time was a recording. Such a microphone never opens by itself, because it does not close by itself either.
  bool _isRecorder = false;

  /// The conversation that this is about, and what the customer has said in it since.
  String? _talk;
  final Set<String> _seen = {};

  /// The customer has spoken and not written: then the answer is spoken as well.
  bool _isAloud = false;

  /// Everything up to this message has been said, or will not be said any more.
  int _upTo = 0;

  /// The message that is being said, and which part of it was given to the voice already.
  int? _seq;
  String _given = '';
  bool _isHeard = false;
  StreamSubscription<int>? _sentence;
  Timer? _untold;
  bool _tellsNothing = false;
  Timer? _soon;

  @override
  Voice build() {
    _ear = ref.read(earProvider);
    _mouth = ref.watch(mouthProvider);
    ref
      // Whether the server writes down recordings is known a moment after the page. Whoever speaks by then is not interrupted; the next time counts.
      ..listen(earProvider, (_, ear) {
        if (state.microphone == Microphone.closed) state = state._with(deaf: () => ear.isDeaf);
      })
      ..listen(talkProvider, (_, now) => _changed(now.value))
      ..listen(soundProvider, (_, isOn) {
        if (!isOn) hush();
      })
      ..onDispose(() {
        _letGo();
        _stopSaying();
        level.dispose();
      });
    // What stands there already is not read aloud, for example after the page was loaded again.
    if (ref.read(talkProvider).value case final talk?) {
      _begin(talk);
      _seen.addAll([for (final it in talk.unsent) it.id]);
    }
    return Voice(deaf: _ear.isDeaf);
  }

  // Listening.

  /// Opens the microphone, after a tap. [about] is what a button has said already, for example the name of a service.
  /// False: here nobody can be heard, and that was known before.
  bool listen(Language language, {String? about}) {
    _language = language;
    if (ref.read(earProvider).isDeaf != null) return false;
    _open(about: about);
    return true;
  }

  void _open({String? about, bool byItself = false}) {
    if (state.microphone != Microphone.closed) return;
    final talk = ref.read(talkProvider).value;
    if (talk == null || talk.isClosed) return;
    _mouth.wake();
    hush();
    _ear = ref.read(earProvider);
    _isByItself = byItself;
    level.value = 0;
    state = Voice(microphone: Microphone.opening, about: about);
    _limit = Timer(_untilOpen, () => _close(kIsWeb ? Deaf.browser : Deaf.device));
    _hearing = _ear.listen(_language).listen(_hear, onDone: _close);
  }

  void _hear(Heard heard) {
    switch (heard) {
      case HeardReady(:final isRecording):
        _isOpen(isRecording: isRecording);
      case HeardWords(:final words):
        if (state.microphone == Microphone.opening) _isOpen();
        final now = words.trim();
        if (now.isEmpty || now == state.heard) return;
        state = state._with(heard: now);
        if (state.microphone == Microphone.open) _wait(_pause);
      case HeardLevel(level: final now):
        level.value = now;
        if (!state.tellsLevel) state = state._with(tellsLevel: true);
      case HeardEnd(:final why):
        _close(why);
    }
  }

  void _isOpen({bool isRecording = false}) {
    // It can come twice: a browser says that it listens, finds nobody who writes down what it hears, and records instead.
    if (state.microphone != Microphone.opening && !isRecording) return;
    _patience?.cancel();
    _limit?.cancel();
    _isRecorder = isRecording;
    state = state._with(microphone: Microphone.open, isRecording: isRecording);
    // A recording ends with a tap: nobody knows whether these were words.
    if (!isRecording) _wait(_quiet);
    _limit = Timer(_untilCount, () => _count(_counted));
  }

  void _wait(Duration patience) {
    _patience?.cancel();
    _patience = Timer(patience, _close);
  }

  void _count(int seconds) {
    if (seconds == 0) return state.isRecording ? finish() : _close();
    state = state._with(secondsLeft: seconds);
    _limit = Timer(const Duration(seconds: 1), () => _count(seconds - 1));
  }

  /// The customer has finished. What was said is sent as soon as the last words are there; a second tap does not wait for them.
  void finish() {
    switch (state.microphone) {
      case Microphone.open when state.isRecording:
        _limit?.cancel();
        state = Voice(microphone: Microphone.reading, about: state.about);
        _patience = Timer(_untilWritten, () => _close(Deaf.writing));
        _ear.finish();
      case Microphone.open:
        state = state._with(microphone: Microphone.closing);
        _wait(_lastWords);
        _ear.finish();
      case Microphone.closing:
        _close();
      case Microphone.closed || Microphone.opening || Microphone.reading:
        break;
    }
  }

  /// Throws away what was said.
  void cancel() {
    if (state.microphone == Microphone.closed) return;
    _letGo();
    state = const Voice();
    _goOn();
  }

  void _close([Deaf? why]) {
    if (state.microphone == Microphone.closed) return;
    final Voice(:heard, :about, :microphone) = state;
    _letGo();
    if (heard.isNotEmpty && microphone == Microphone.reading) {
      state = Voice(noted: about == null ? _asSentence(heard) : '$about: $heard');
      _goOn();
    } else if (heard.isNotEmpty) {
      _unanswered = 0;
      state = const Voice();
      ref
          .read(talkProvider.notifier)
          .say(about == null ? _asSentence(heard) : '$about: $heard', input: InputMode.voice);
    } else if (why != null) {
      state = Voice(deaf: why);
    } else {
      if (_isByItself) _unanswered++;
      state = const Voice(heardNothing: true);
      _goOn();
    }
  }

  void _letGo() {
    _patience?.cancel();
    _limit?.cancel();
    unawaited(_hearing?.cancel());
    _hearing = null;
  }

  /// Most devices begin with a small letter.
  static String _asSentence(String words) => words[0].toUpperCase() + words.substring(1);

  // Speaking.

  /// Nida is quiet at once, and does not come back to what she was saying.
  void hush() {
    _stopSaying();
    final talk = ref.read(talkProvider).value;
    if (talk != null) _upTo = math.max(talk.lastSeq, talk.writing?.seq ?? 0);
    if (state.isSpeaking) state = state._with(saying: () => null);
  }

  /// Nobody looks at the page any more, or something else is said now. What is being written down already still arrives.
  void rest() {
    hush();
    if (state.microphone != Microphone.reading) cancel();
  }

  void _stopSaying() {
    _soon?.cancel();
    _untold?.cancel();
    unawaited(_sentence?.cancel());
    _sentence = null;
    _seq = null;
    _given = '';
    _isHeard = false;
  }

  void _begin(Talk talk) {
    _talk = talk.id;
    _isAloud = false;
    _unanswered = 0;
    _upTo = talk.lastSeq;
    _seen.clear();
  }

  void _changed(Talk? talk) {
    if (talk == null || talk.isClosed) {
      hush();
      cancel();
    }
    if (talk == null) return;
    // What was said in another conversation has no answer in this one, unless it was carried over.
    if (talk.id != _talk) _begin(talk);
    final own = talk.unsent.where((it) => _seen.add(it.id)).lastOrNull;
    if (own != null) {
      _isAloud = switch (own.request.input) {
        InputMode.voice || InputMode.voiceNote => true,
        InputMode.typed => false,
        // A tap on a button says nothing about how somebody likes to talk.
        _ => _isAloud,
      };
      rest();
      if (state.microphone == Microphone.closed) state = Voice(deaf: state.deaf, hasMovedOn: state.deaf != null);
    }
    if (!_isAloud || !ref.read(soundProvider)) _upTo = math.max(_upTo, talk.lastSeq);
    _goOn();
  }

  /// Says the next sentence, when there is one and nobody else is to be heard.
  void _goOn() {
    final talk = ref.read(talkProvider).value;
    if (talk == null || !_isAloud || !ref.read(soundProvider)) return;
    if (_sentence != null || state.microphone != Microphone.closed) return;
    while (true) {
      final next = _next(talk);
      if (next == null) return _said(talk);
      final (:seq, :text, :language, :isWhole) = next;
      if (seq != _seq || !text.startsWith(_given)) {
        // Another message, or the words have changed while they were written: then from the beginning.
        _isHeard = _isHeard && seq == _seq;
        _seq = seq;
        _given = '';
      }
      final from = text.indexOf(_visible, _given.length);
      final sentence = from < 0 ? null : Sentences.split(text.substring(from), isWhole: isWhole).firstOrNull;
      if (sentence == null) {
        if (!isWhole) return;
        _upTo = seq;
      } else {
        // Without the space at the end: a finished message may not have it.
        _given = text.substring(0, from + sentence.length).trimRight();
        if (_hasWords.hasMatch(sentence)) return _say(sentence.trimRight(), from: from, seq: seq, language: language);
      }
    }
  }

  static final _visible = RegExp(r'\S');
  static final _hasWords = RegExp(r'[\p{L}\p{N}]', unicode: true);

  /// The first message after those that were said, or what is being written now.
  ({int seq, String text, Language language, bool isWhole})? _next(Talk talk) {
    for (final it in talk.messages) {
      if (it.seq > _upTo && (it.author == Author.agent || it.author == Author.dispatcher)) {
        return (seq: it.seq, text: it.text, language: it.language, isWhole: true);
      }
    }
    return switch (talk.writing) {
      final writing? when writing.seq > _upTo => (
        seq: writing.seq,
        text: writing.text,
        language: writing.language,
        isWhole: false,
      ),
      _ => null,
    };
  }

  void _say(String sentence, {required int from, required int seq, required Language language}) {
    // Everything that can go wrong comes before the page is told that somebody speaks.
    final Stream<int> sounds;
    try {
      sounds = _mouth.say(sentence, language: language, speed: ref.read(paceProvider).speed);
    } on Object catch (error, trace) {
      reportMistake(error, trace, 'the voice');
      return hush();
    }

    void said(int? at) {
      if (state.saying != (seq: seq, said: at)) state = state._with(saying: () => (seq: seq, said: at));
    }

    void over() {
      _untold?.cancel();
      _sentence = null;
      if (state.saying?.said != null) said(from + sentence.length);
      _goOn();
    }

    final tells = !_tellsNothing && _mouth.tellsWords(language);
    if (tells) {
      said(from);
      _untold = Timer(_untilWord, () {
        _tellsNothing = true;
        said(null);
      });
    }
    _sentence = sounds.listen(
      (at) {
        _isHeard = true;
        if (at > 0) _untold?.cancel();
        said(tells && !_tellsNothing ? from + at : null);
      },
      // A voice that breaks holds nobody up: the sentence stands there.
      onError: (Object error, StackTrace trace) {
        reportMistake(error, trace, 'the voice');
        over();
      },
      onDone: over,
      cancelOnError: true,
    );
  }

  /// There is nothing more to say for now.
  void _said(Talk talk) {
    final (last, wasHeard) = (_seq, _isHeard);
    if (last == null) return;
    _stopSaying();
    if (state.isSpeaking) state = state._with(saying: () => null);
    final isQuestion = talk.asks && talk.answer?.seq == last;
    if (!isQuestion || !wasHeard || !ref.read(handsFreeProvider)) return;
    if (_isRecorder || _unanswered >= _silences) return;
    _soon = Timer(_breath, () => _open(byItself: true));
  }
}
