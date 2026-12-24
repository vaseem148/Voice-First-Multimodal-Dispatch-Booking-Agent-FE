import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/media/photo_sheet.dart';
import 'package:nida_app/features/media/place_picker.dart';
import 'package:nida_app/features/talk/stage.dart';
import 'package:nida_app/features/talk/talk_phone.dart';
import 'package:nida_app/features/talk/talk_wide.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/state/opening.dart';
import 'package:nida_app/state/talk.dart';
import 'package:nida_app/state/voice.dart';

/// The conversation in which somebody has chosen to write on a phone. The choice stays as long as this conversation.
final NotifierProvider<WritingChoice, String?> writingProvider = NotifierProvider(WritingChoice.new);

class WritingChoice extends Notifier<String?> {
  @override
  String? build() => null;

  void write(String id) {
    if (state != id) state = id;
  }

  void speak() => state = null;
}

/// Home and conversation of a customer: say what is wrong, get a price, say yes.
class TalkPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<TalkPage> createState() => _TalkPageState();
}

class _TalkPageState extends ConsumerState<TalkPage> with WidgetsBindingObserver {
  /// How long the button shows that something was booked.
  static const _rejoicing = Duration(seconds: 2);

  /// So many pixels in a second are a swipe and not a finger that trembles.
  static const _swipe = 300.0;

  final _words = TextEditingController();
  final _field = FocusNode();
  final _scroll = ScrollController();
  Language? _language;
  Opening? _opening;
  Timer? _booked;

  /// The sheet for photos or for a place is open.
  bool _isAsking = false;

  /// What a tap on a pill has begun to write.
  String _begun = '';

  /// What somebody has tapped before there was a conversation. It happens as soon as there is one.
  VoidCallback? _tapped;

  /// What stands in the field was spoken into a recording. Whoever speaks is answered aloud, also when they have corrected it.
  bool _isNoted = false;

  late final TalkHands _hands = TalkHands(
    words: _words,
    field: _field,
    scroll: _scroll,
    onSend: _send,
    onVoice: () => _soon(_voice),
    onWrite: () => _soon(_write),
    onCorrect: _correct,
    onSuggestion: _answer,
    onBegin: () => unawaited(_notifier.begin()),
    onTryAgain: () => unawaited(_notifier.tryAgainToOpen()),
    onPhoto: () => _soon(_photo),
    onPlace: () => _soon(_place),
  );

  TalkState get _notifier => ref.read(talkProvider.notifier);
  VoiceState get _speech => ref.read(voiceProvider.notifier);

  @override
  void initState() {
    super.initState();
    _field.addListener(_writingBegins);
    _words.addListener(() {
      if (_words.text.isEmpty) _isNoted = false;
    });
    HardwareKeyboard.instance.addHandler(_key);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Nobody listens or speaks behind another window. One that only has not the keyboard can still be heard, for example while the browser asks for the microphone.
    if (state != AppLifecycleState.resumed && state != AppLifecycleState.inactive) _speech.rest();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = context.isArabic ? Language.ar : Language.en;
    if (language == _language) return;
    _language = language;
    // After the frame: nothing changes its state while the page is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _opening ??= ref.read(openingProvider.notifier).take();
      unawaited(_open(language));
    });
  }

  Future<void> _open(Language language) async {
    await _notifier.open(language);
    _catchUp();
  }

  /// Before there is a conversation a tap waits for it, and the last one counts. After a failure it is another try.
  void _soon(VoidCallback act) {
    final talk = ref.read(talkProvider);
    if (talk.value != null) return act();
    setState(() => _tapped = act);
    if (talk is AsyncError) unawaited(_notifier.tryAgainToOpen());
  }

  /// Somebody came from a button on another page that says something, or has tapped already. It counts as soon as there is a conversation, and once.
  void _catchUp() {
    if (!mounted || ref.read(talkProvider).value == null) return;
    final (opening, tapped) = (_opening, _tapped);
    _opening = null;
    if (tapped != null) setState(() => _tapped = null);
    switch (opening) {
      case Says(:final words):
        _notifier.say(words, input: InputMode.button);
      case Listens(:final words):
        if (!_speech.listen(_language!, about: words)) _begin('$words: ');
      case null:
        tapped?.call();
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    WidgetsBinding.instance.removeObserver(this);
    _booked?.cancel();
    _words.dispose();
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed(AsyncValue<Talk>? before, AsyncValue<Talk> now) {
    final (old, talk) = (before?.value, now.value);
    if (now is AsyncError) _tapped = null;
    if (talk == null) return;
    if (_opening != null || _tapped != null) scheduleMicrotask(_catchUp);
    if (old == null || old.id != talk.id) return;
    if (talk.unsent.length > old.unsent.length || talk.isEmergency && !old.isEmergency) _toNewest();
    if (talk.messages.any((it) => it.seq > old.lastSeq && it.card?.booking != null)) _rejoice();
  }

  void _toNewest() {
    if (!_scroll.hasClients || _scroll.offset == 0) return;
    if (context.isStill) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: Motion.move, curve: Motion.moveCurve);
    }
  }

  void _rejoice() {
    if (!context.isWide) unawaited(HapticFeedback.mediumImpact());
    _booked?.cancel();
    setState(() => _booked = Timer(_rejoicing, () => setState(() => _booked = null)));
  }

  /// A tap on the voice, or the space bar.
  void _voice() {
    final talk = ref.read(talkProvider).requireValue;
    if (talk.isClosed) return unawaited(_notifier.begin());
    switch (_phase(talk, ref.read(voiceProvider))) {
      case VoicePhase.listening:
        _speech.finish();
      case VoicePhase.thinking:
        break;
      case _:
        if (!_speech.listen(_language!)) _write();
    }
  }

  void _send(String words) => _notifier.say(words, input: _isNoted ? InputMode.voiceNote : InputMode.typed);

  void _heard(Voice? before, Voice now) {
    if (before == null) return;
    if (now.isListening && !before.isListening) {
      if (!context.isWide) unawaited(HapticFeedback.lightImpact());
      ref.read(writingProvider.notifier).speak();
      _toNewest();
    }
    // Nobody has seen these words yet. They are read before they are sent.
    if (now.noted != null && before.noted == null) {
      _put(now.noted!);
      _isNoted = true;
    }
    // It did not work: the field opens, with what a button has said already.
    if (now.deaf != null && before.microphone != Microphone.closed) {
      before.about == null ? _write() : _begin('${before.about}: ');
    }
  }

  /// Whoever goes to the field while speaking wants to correct what was understood.
  void _writingBegins() {
    if (!_field.hasFocus) return;
    final Voice(:isListening, :heard, :about) = ref.read(voiceProvider);
    if (!isListening) return;
    _speech.cancel();
    if (heard.isNotEmpty) _put(about == null ? heard : '$about: $heard');
  }

  /// The space bar speaks, and Escape throws away what was said.
  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey == LogicalKeyboardKey.escape && ref.read(voiceProvider).microphone != Microphone.closed) {
      _speech.cancel();
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.space && _isFree) {
      _soon(_voice);
      return true;
    }
    return false;
  }

  /// Nothing else waits for the keyboard: no field, no button, no sheet above the page.
  bool get _isFree {
    if (_isAsking) return false;
    final focus = FocusManager.instance.primaryFocus;
    final page = FocusScope.of(context);
    return focus == null || focus == page || page.ancestors.contains(focus);
  }

  void _write() {
    final id = ref.read(talkProvider).value?.id;
    if (id != null && !context.isWide) ref.read(writingProvider.notifier).write(id);
    // On a phone the field is there after the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A sheet above the page keeps the keyboard.
      if (mounted && !_isAsking) _field.requestFocus();
    });
  }

  /// Puts words into the field, behind what was written there already.
  void _put(String words) {
    final text = _words.text.trimRight();
    final whole = text.isEmpty ? words : '$text $words';
    _words.value = TextEditingValue(
      text: whole,
      selection: TextSelection.collapsed(offset: whole.length),
    );
    _write();
  }

  /// Begins a sentence that the customer ends. Another beginning takes the place of this one.
  void _begin(String beginning) {
    if (_words.text == _begun) _words.clear();
    _begun = beginning;
    _put(beginning);
  }

  /// Places are shown on the map. Everything else is easier to say.
  void _correct(Slot slot, String label) => switch (slot) {
    Slot.place || Slot.destination => unawaited(_place(isDestination: slot == Slot.destination)),
    _ => _begin(label.isEmpty ? '' : '${context.words.notThisBut(label)} '),
  };

  void _answer(Suggestion suggestion) => switch (suggestion.kind) {
    SuggestionKind.photo => unawaited(_photo()),
    SuggestionKind.pin => unawaited(_place()),
    _ => _notifier.answer(suggestion),
  };

  Future<void> _photo() => _ask((talk) async {
    final photos = await askForPhotos(context, conversationId: talk.id);
    if (!mounted || photos == null || photos.isEmpty) return;
    _notifier.sendPhotos([for (final photo in photos) photo.id], words: context.words.sentPhoto);
  });

  Future<void> _place({bool isDestination = false}) => _ask((talk) async {
    final words = context.words;
    final known = talk.conversation.understood;
    final toThere = isDestination || known.missing.firstOrNull == Slot.destination;
    final start = toThere ? known.destination : known.place;
    final pin = await askForPlace(
      context,
      title: toThere ? words.placeDestinationTitle : words.placeTitle,
      start: start == null ? null : LatLng(start.lat, start.lng),
    );
    if (mounted && pin != null) _notifier.sendPlace(pin, words: words.sentPlace);
  });

  /// One sheet at a time, however often somebody taps.
  Future<void> _ask(Future<void> Function(Talk talk) ask) async {
    final talk = ref.read(talkProvider).value;
    if (talk == null || talk.isClosed || _isAsking) return;
    _isAsking = true;
    // What was said so far belongs to it: "look at this".
    final Voice(:isListening, :isRecording, :heard) = ref.read(voiceProvider);
    if (isListening) heard.isEmpty && !isRecording ? _speech.cancel() : _speech.finish();
    try {
      await ask(talk);
    } finally {
      _isAsking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(talkProvider, _changed)
      ..listen(voiceProvider, _heard);
    final state = ref.watch(talkProvider);
    final talk = state.value;
    final voice = _view(talk, ref.watch(voiceProvider));
    final page = context.isWide
        ? WideTalk(state: state, voice: voice, hands: _hands)
        : PhoneTalk(
            state: state,
            voice: voice,
            hands: _hands,
            isWriting: talk != null && (voice.isMute || ref.watch(writingProvider) == talk.id),
          );
    if (!voice.isListening) return page;
    return Semantics(
      onDismiss: _speech.cancel,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onVerticalDragEnd: (drag) {
          if (drag.velocity.pixelsPerSecond.dy > _swipe) _speech.cancel();
        },
        child: page,
      ),
    );
  }

  VoicePhase _phase(Talk? talk, Voice voice) {
    if (voice.isListening) return VoicePhase.listening;
    if (_booked != null) return VoicePhase.done;
    if (voice.isSpeaking) return VoicePhase.speaking;
    final isWaiting = _tapped != null || voice.microphone == Microphone.reading || (talk?.isWaiting ?? false);
    if (isWaiting) return VoicePhase.thinking;
    return voice.deaf == null || (talk?.isClosed ?? false) ? VoicePhase.idle : VoicePhase.off;
  }

  VoiceView _view(Talk? talk, Voice voice) {
    final words = context.words;
    final phase = _phase(talk, voice);
    final isMute = ref.watch(earProvider).isDeaf != null;
    final label = switch (phase) {
      VoicePhase.listening => voice.isRecording ? words.voiceRecording : words.voiceListeningHint,
      VoicePhase.speaking => words.voiceSpeaking,
      VoicePhase.thinking => words.voiceThinking,
      VoicePhase.done => words.booked,
      VoicePhase.off => isMute ? words.typeInstead : words.voiceIdle,
      VoicePhase.idle when talk?.isClosed ?? false => words.conversationNew,
      VoicePhase.idle when talk != null && talk.hasBegun && talk.asks => words.voiceAnswer,
      VoicePhase.idle => words.voiceIdle,
    };
    final caption = switch (phase) {
      VoicePhase.listening => switch (voice.secondsLeft) {
        null => words.voiceListening,
        final seconds => words.voiceSecondsLeft(context.format.wait(Duration(seconds: seconds))),
      },
      // The device may be asking whether it may listen.
      VoicePhase.idle when voice.microphone == Microphone.opening => words.voiceThinking,
      VoicePhase.idle when talk != null && talk.isEmergency && !talk.hasPerson => words.handoverAsked,
      _ => label,
    };
    // Before there is a conversation nobody knows yet what the server can do for a browser that cannot listen.
    final note = talk == null || phase != VoicePhase.idle && phase != VoicePhase.off
        ? null
        : voice.heardNothing
        ? words.voiceNothing
        // On a phone it takes room from the conversation, so it is said once.
        : phase == VoicePhase.off && (context.isWide || !voice.hasMovedOn)
        ? switch (voice.deaf!) {
            Deaf.browser => words.voiceNoBrowser,
            Deaf.device => words.voiceNoDevice,
            Deaf.refused => kIsWeb ? words.voiceDenied : words.voiceDeniedDevice,
            Deaf.language => words.voiceNoLanguage,
            Deaf.writing => words.problemSpeech,
          }
        : null;
    return VoiceView(
      phase: phase,
      label: label,
      caption: caption,
      person: talk?.hasPerson ?? false,
      level: voice.tellsLevel ? _speech.level : null,
      heard: voice.isListening ? voice.heard : null,
      hint: voice.isListening && voice.isRecording ? words.voiceRecording : null,
      about: voice.isListening ? voice.about : null,
      saying: voice.saying,
      note: note,
      onSettings: !kIsWeb && voice.deaf == Deaf.refused && note != null ? Geolocator.openAppSettings : null,
      isMute: isMute,
    );
  }
}
