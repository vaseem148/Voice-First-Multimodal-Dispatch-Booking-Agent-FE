import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/customer_frame.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/talk/messages.dart';
import 'package:nida_app/features/talk/stage.dart';
import 'package:nida_app/features/talk/trip_strip.dart';
import 'package:nida_app/features/talk/whole_or_not.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/state/bookings.dart';
import 'package:nida_app/state/talk.dart';

/// The conversation on a phone. From the bottom to the top: the voice on the map, the ticket or the pills, what is said now, and above it what was said before.
class PhoneTalk extends StatelessWidget {
  const new({required this.state, required this.voice, required this.hands, required this.isWriting, super.key});

  final AsyncValue<Talk> state;
  final VoiceView voice;
  final TalkHands hands;
  final bool isWriting;

  /// Below this height the large button would leave no room for the conversation, for example when a phone lies on its side.
  static const double _low = 520;

  /// Up to this height the stage is smaller, so that a ticket fits above it.
  static const double _tight = 740;

  /// The card of an emergency has to be seen as a whole, whatever else has to give way.
  static const double _lowInDanger = 760;

  static const double _aboveStage = 10;

  /// With less room above the voice than this the suggestions stand in one row that scrolls.
  static const double _short = 380;
  static const double _fading = 28;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final talk = state.value;
      final land = context.colors.land;
      final inset = MediaQuery.viewPaddingOf(context);
      final top = inset.top + CustomerFrame.barHeight;
      final isHome = talk == null || !talk.hasBegun;
      final isLow = isWriting || size.height < _low || (talk?.isEmergency ?? false) && size.height < _lowInDanger;
      final isTight = size.height < _tight;
      final voiceAt =
          size.height - inset.bottom - PhoneStage.heightOf(isTight: isTight) + PhoneStage.voiceAt(isTight: isTight);
      final place = talk?.conversation.understood.place;
      final room = size.height - inset.bottom - PhoneStage.heightOf(isTight: isTight) - _aboveStage - top;
      // The rings of somebody who speaks reach over the stage, and the words end above them.
      final gap = voice.isListening && !isLow
          ? VoiceSize.phone.reach - PhoneStage.voiceAt(isTight: isTight) - Space.x3
          : _aboveStage;
      return ColoredBox(
        color: land,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Coast(
              camera: CoastCamera(
                place == null ? const LatLng(25.092, 55.2) : LatLng(place.lat, place.lng),
                zoom: place == null ? 10.6 : 11.2,
                focus: Offset(.5, (voiceAt / size.height).clamp(.3, .9)),
              ),
            ),
            // The conversation stands on calm ground; the map comes out below it.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [land, land.withValues(alpha: 0)],
                    stops: isHome ? const [.26, .6] : const [.46, .74],
                  ),
                ),
              ),
            ),
            Column(
              // The stage first: whatever stands above it lies over its waves and not below them.
              verticalDirection: VerticalDirection.up,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: inset.bottom),
                  child: talk?.isClosed ?? false
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(Space.phone, Space.x4, Space.phone, Space.x6),
                          child: TalkEnded(onBegin: hands.onBegin),
                        )
                      : PhoneStage(voice: voice, hands: hands, isLow: isLow, isTight: isTight),
                ),
                if (voice.note != null && talk != null && !talk.isClosed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Space.phone, 0, Space.phone, Space.x2),
                    child: Center(heightFactor: 1, child: VoiceNote(voice)),
                  ),
                SizedBox(height: gap),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      switch (state) {
                        AsyncValue(value: final talk?) when talk.hasBegun => TalkList(
                          talk,
                          isPhone: true,
                          scroll: hands.scroll,
                          voice: voice,
                          onCorrect: hands.onCorrect,
                          onSuggestion: hands.onSuggestion,
                          padding: EdgeInsets.fromLTRB(Space.phone, top + Space.x4, Space.phone, 0),
                        ),
                        AsyncValue(value: final talk?) => _Home(
                          top: top,
                          child: _Greeting(talk, voice: voice, hands: hands, isTight: isTight, isShort: room < _short),
                        ),
                        AsyncError(error: final Failure failure) => _Home(
                          top: top,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: Space.phone),
                            child: FailureView(failure, onTryAgain: hands.onTryAgain),
                          ),
                        ),
                        _ => _Home(
                          top: top,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: Space.phone),
                            child: SentenceBones(),
                          ),
                        ),
                      },
                      // What was said before fades out below the bar.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: top + _fading,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [land, land, land.withValues(alpha: 0)],
                                stops: [0, top / (top + _fading), 1],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Before anybody has said anything: the visit that matters most at the top, when there is room for it, and the greeting right above the voice.
class _Home extends ConsumerWidget {
  const new({required this.top, required this.child});

  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(bookingsProvider).value;
    final trip = visits?.now.firstOrNull;
    final next = trip ?? visits?.later.firstOrNull;
    return LayoutBuilder(
      builder: (context, room) => SingleChildScrollView(
        reverse: true,
        padding: EdgeInsets.only(top: top),
        child: WholeOrNot(
          height: (room.maxHeight - top).clamp(0, double.infinity),
          gap: Space.x5,
          above: next == null
              ? null
              : Padding(
                  padding: const EdgeInsets.fromLTRB(Space.phone, Space.x3, Space.phone, 0),
                  child: TripStrip(next, isNow: trip != null),
                ),
          child: child,
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const new(this.talk, {required this.voice, required this.hands, required this.isTight, required this.isShort});

  final Talk talk;
  final VoiceView voice;
  final TalkHands hands;

  /// On a small phone the greeting is smaller, so that the visit that is on its way can be seen above it.
  final bool isTight;
  final bool isShort;

  @override
  Widget build(BuildContext context) {
    final greeting = talk.answer;
    final type = context.type;
    const side = EdgeInsets.symmetric(horizontal: Space.phone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (greeting != null)
          Padding(
            padding: side,
            // While the customer speaks, their own words are the large ones.
            child: Semantics(
              header: true,
              child: NSay(
                greeting.text,
                style: voice.isListening
                    ? type.strong.copyWith(color: context.colors.inkSoft)
                    : isTight
                    ? type.say
                    : type.hero,
                locale: context.localeOf(greeting.language),
              ),
            ),
          ),
        if (voice.isListening) ...[
          const SizedBox(height: Space.x3),
          Padding(padding: side, child: HeardWords(voice)),
        ] else if (talk.suggestions.isNotEmpty) ...[
          SizedBox(height: isTight ? Space.x3 : Space.x4),
          if (isShort)
            SuggestionRow(talk.suggestions, onPressed: hands.onSuggestion, side: Space.phone)
          else
            Padding(
              padding: side,
              child: SuggestionChips(talk.suggestions, onPressed: hands.onSuggestion),
            ),
        ],
      ],
    );
  }
}

/// The sentence while it is not there yet.
class SentenceBones extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => NLate(
    child: NBones(
      label: context.words.loading,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FractionallySizedBox(widthFactor: .86, child: NBone(height: 30, radius: 12)),
          SizedBox(height: Space.x3),
          FractionallySizedBox(widthFactor: .56, child: NBone(height: 30, radius: 12)),
        ],
      ),
    ),
  );
}
