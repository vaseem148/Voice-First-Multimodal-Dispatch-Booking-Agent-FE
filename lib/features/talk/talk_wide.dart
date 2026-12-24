import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/customer_frame.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/in_order.dart';
import 'package:nida_app/features/parts/unit_sign.dart';
import 'package:nida_app/features/talk/compose.dart';
import 'package:nida_app/features/talk/end.dart';
import 'package:nida_app/features/talk/home_panel.dart';
import 'package:nida_app/features/talk/messages.dart';
import 'package:nida_app/features/talk/stage.dart';
import 'package:nida_app/features/talk/talk_phone.dart';
import 'package:nida_app/features/talk/understood.dart';
import 'package:nida_app/features/talk/words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/moving_van.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/bookings.dart';
import 'package:nida_app/state/places.dart';
import 'package:nida_app/state/talk.dart';

/// The conversation in a wide window: what is said now stands large over the sea, the voice in the middle of the free map, and a panel at the end holds what was
/// written, or on the home page the visits.
class WideTalk extends ConsumerWidget {
  const new({required this.state, required this.voice, required this.hands, super.key});

  final AsyncValue<Talk> state;
  final VoiceView voice;
  final TalkHands hands;

  static const VoiceSize _button = VoiceSize.wide;
  static const double _start = 40;
  static const double _top = CustomerFrame.wideBarHeight + Space.x6;
  static const double _note = 380;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final talk = state.value;
    final isHome = talk == null || !talk.hasBegun;
    // In a narrow window the greeting covers the map, and the trip would lie below it.
    final trip = isHome && MediaQuery.sizeOf(context).width >= Breakpoints.board ? ref.watch(tripProvider) : null;
    final place = talk?.conversation.understood.place;
    final labels = ref.watch(mapLabelsProvider);
    // The keyboard and a screen reader find first what is said, then the voice, then the panel.
    return PartsInOrder(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final panel = Sizes.panelIn(size.width);
          final free = size.width - panel - Space.x8;
          final middle = Offset(context.isArabic ? size.width - free / 2 : free / 2, size.height * .68);
          // Built here and not in the map, which builds again with every step of its way.
          final things = [
            // No name of a place below the bar, which floats over the map.
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: CustomerFrame.wideBarHeight,
              child: IgnorePointer(child: KeepFree(child: SizedBox.expand())),
            ),
            Positioned(
              left: middle.dx - _button.diameter / 2,
              top: middle.dy - _button.diameter / 2,
              child: InOrder(
                2,
                child: KeepFree(
                  round: true,
                  margin: _button.waves,
                  child: VoiceButton(
                    phase: voice.phase,
                    size: _button,
                    label: voice.label,
                    level: voice.level,
                    person: voice.person,
                    onPressed: hands.onVoice,
                  ),
                ),
              ),
            ),
            if (voice.note == null)
              Positioned(
                left: middle.dx - 160,
                width: 320,
                top: (middle.dy + _button.reach + 8).clamp(0, size.height - 48),
                child: Center(
                  child: KeepFree(child: ExcludeSemantics(child: NChip(voice.caption))),
                ),
              )
            else
              // A whole sentence needs more room, and grows upwards.
              Positioned(
                left: middle.dx - _note / 2,
                width: _note,
                bottom: Space.x3,
                child: Center(heightFactor: 1, child: KeepFree(child: VoiceNote(voice))),
              ),
            PositionedDirectional(
              start: _start,
              top: _top,
              width: free - 60,
              height: (middle.dy - _button.diameter / 2 - Space.x5 - _top).clamp(96, double.infinity),
              child: InOrder(
                1,
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: KeepFree(
                    child: _Now(state: state, voice: voice, hands: hands),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: Space.x4,
              top: Space.x4,
              bottom: Space.x4,
              width: panel,
              child: InOrder(
                3,
                child: KeepFree(
                  child: _Panel(talk: talk, voice: voice, hands: hands),
                ),
              ),
            ),
            const PositionedDirectional(start: Space.x4, bottom: Space.x3, child: MapSource()),
          ];
          return Coast(
            camera: CoastCamera(
              place == null ? const LatLng(25.028, 55.236) : LatLng(place.lat, place.lng),
              zoom: place == null ? 11.75 : 12.35,
              focus: Offset(middle.dx / size.width, middle.dy / size.height),
            ),
            labels: labels,
            children: (context, view) => [
              if (trip != null)
                Positioned.fill(
                  child: _TripOnMap(trip, view: view.call, isShown: !voice.isListening),
                ),
              ...things,
            ],
          );
        },
      ),
    );
  }
}

/// What is said at this moment, by whoever says it, and below it what can be tapped or corrected.
class _Now extends StatelessWidget {
  const new({required this.state, required this.voice, required this.hands});

  final AsyncValue<Talk> state;
  final VoiceView voice;
  final TalkHands hands;

  @override
  Widget build(BuildContext context) => switch (state) {
    AsyncValue(value: final talk?) => _talk(context, talk),
    AsyncError(error: final Failure failure) => FailureView(failure, onTryAgain: hands.onTryAgain),
    _ => const SentenceBones(),
  };

  Widget _talk(BuildContext context, Talk talk) {
    final (:text, :language, :name, :spoken) = _said(context, talk);
    final below = voice.about != null
        ? AboutChip(voice.about!)
        : !talk.hasBegun && !voice.isListening && talk.suggestions.isNotEmpty
        ? SuggestionChips(talk.suggestions, onPressed: hands.onSuggestion)
        : talk.isGathering && UnderstoodPills.isNeeded(talk)
        ? UnderstoodPills(talk, onCorrect: hands.onCorrect)
        : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (name != null) ...[
          Text(name, style: context.type.strong.copyWith(color: context.colors.inkSoft)),
          const SizedBox(height: Space.x1),
        ],
        Flexible(
          child: _SayInRoom(
            text,
            spoken: spoken,
            isHeard: voice.isListening,
            isHint: voice.hint != null,
            locale: context.localeOf(language),
          ),
        ),
        if (below != null) ...[const SizedBox(height: Space.x5), below],
      ],
    );
  }

  ({String text, Language language, String? name, int? spoken}) _said(BuildContext context, Talk talk) {
    final page = context.isArabic ? Language.ar : Language.en;
    if (voice.heard case final heard?) return (text: voice.hint ?? heard, language: page, name: null, spoken: null);
    if (talk.writing case final writing?) {
      return (text: writing.text, language: writing.language, name: null, spoken: voice.spokenOf(writing.seq));
    }
    // Until the answer begins, the words of the customer stand there.
    if (talk.unsent.lastOrNull case final unsent?) {
      return (text: unsent.words, language: page, name: null, spoken: null);
    }
    final last = talk.messages.lastOrNull;
    if (last != null && last.author == Author.customer) {
      return (text: last.text, language: last.language, name: null, spoken: null);
    }
    final answer = talk.answer;
    if (answer == null) return (text: '', language: page, name: null, spoken: null);
    final besides = besidesAdvice(answer);
    final text = besides.isEmpty ? answer.text : besides;
    return (
      text: text,
      language: answer.language,
      name: answer.author == Author.dispatcher && answer.authorName != null ? context.local(answer.authorName!) : null,
      // Where a part of it stands on a card, the places of the words are others.
      spoken: text == answer.text ? voice.spokenOf(answer.seq) : null,
    );
  }
}

/// The large sentence, as large as its room allows: a short one in the size of the voice, a long one smaller instead of over the button.
class _SayInRoom extends StatelessWidget {
  const new(this.text, {this.spoken, this.isHeard = false, this.isHint = false, this.locale});

  final String text;

  /// How many characters Nida has said aloud.
  final int? spoken;

  /// The customer is saying it right now.
  final bool isHeard;

  /// Not what they say, but what they can do.
  final bool isHint;
  final Locale? locale;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final type = context.type;
      final sizes = [type.voice, type.hero, type.say];
      final style = sizes.firstWhere((style) => _fits(context, style, room), orElse: () => sizes.last);
      return SingleChildScrollView(
        // The newest words count while somebody speaks.
        reverse: isHeard,
        child: NSay(
          text,
          spoken: spoken,
          caret: isHeard && !isHint,
          locale: locale,
          style: isHint ? style.copyWith(color: context.colors.inkSoft) : style,
        ),
      );
    },
  );

  bool _fits(BuildContext context, TextStyle style, BoxConstraints room) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style, locale: locale),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: room.maxWidth);
    final height = painter.height;
    painter.dispose();
    return height <= room.maxHeight;
  }
}

/// Everything that is written: the conversation, or on the home page the visits, and always the field.
class _Panel extends StatelessWidget {
  const new({required this.talk, required this.voice, required this.hands});

  final Talk? talk;
  final VoiceView voice;
  final TalkHands hands;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final talk = this.talk;
    final radius = BorderRadius.circular(Radii.sheet);
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.sheet, borderRadius: radius, boxShadow: colors.high),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: context.isStill ? Duration.zero : Motion.move,
                // Of a recording there is nothing to read before it is sent, so the visits stay where they are.
                child: talk != null && (talk.hasBegun || voice.isListening && voice.hint == null)
                    ? _Written(key: ValueKey(talk.id), talk: talk, voice: voice, hands: hands)
                    : const HomePanel(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: talk?.isClosed ?? false
                  ? TalkEnded(onBegin: hands.onBegin)
                  : TalkField(
                      controller: hands.words,
                      focusNode: hands.field,
                      onSend: hands.onSend,
                      onPhoto: hands.onPhoto,
                      onPlace: hands.onPlace,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Written extends ConsumerWidget {
  const new({required this.talk, required this.voice, required this.hands, super.key});

  final Talk talk;
  final VoiceView voice;
  final TalkHands hands;

  static const double _side = 22;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final colors = context.colors;
    final person = talk.hasPerson ? talk.conversation.dispatcher : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(_side, 14, 14, 8),
          child: Row(
            children: [
              if (person != null) ...[
                NAvatar(NAvatar.initialsOf(context.local(person.name)), size: Sizes.roundSmall),
                const SizedBox(width: Space.x3),
              ],
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    person == null ? words.conversation : words.personAnswers(context.local(person.name)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.heading,
                  ),
                ),
              ),
              const SoundButton(),
              if (!talk.isClosed)
                NRound(NIcons.close, label: words.conversationEnd, onPressed: () => endConversation(context, ref)),
            ],
          ),
        ),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              TalkList(
                talk,
                isPhone: false,
                voice: voice,
                scroll: hands.scroll,
                onCorrect: hands.onCorrect,
                onSuggestion: hands.onSuggestion,
                padding: const EdgeInsets.fromLTRB(_side, Space.x2, _side, 18),
              ),
              // What was said before fades out below the head.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: Space.x5,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [colors.sheet, colors.sheet.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The visit that is under way, small on the big map: the place is the letter itself.
class _TripOnMap extends ConsumerWidget {
  const new(this.trip, {required this.view, required this.isShown});

  final BookingBrief trip;
  final Offset Function(LatLng place) view;

  /// It gives way while somebody speaks, and is still there when they say nothing.
  final bool isShown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visit = ref.watch(bookingProvider(trip.id)).value;
    final van = visit?.van;
    if (visit == null || van == null || !isShown) return const SizedBox.shrink();
    final place = view(visit.place);
    return ExcludeSemantics(
      child: MovingVan(
        spot: van,
        builder: (context, at, heading) => Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: WayPainter.small(
                  points: [
                    view(at),
                    if (visit.legs.length < 2) place else for (final point in visit.legs.skip(1)) view(point),
                  ],
                  color: context.colors.ink,
                  ground: context.colors.mapLand,
                ),
              ),
            ),
            OnMap(at: place, size: const Size.square(34), child: const NMark(size: 34)),
            OnMap(
              at: view(at),
              size: UnitMarker.sizeOf(15),
              child: UnitMarker(
                look: UnitLook.driving,
                kind: signOf(visit.booking.unit?.kind),
                heading: heading,
                radius: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
