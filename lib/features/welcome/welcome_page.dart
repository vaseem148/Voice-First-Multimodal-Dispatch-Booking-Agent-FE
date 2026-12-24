import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/welcome/doors.dart';
import 'package:nida_app/features/welcome/film.dart';
import 'package:nida_app/features/welcome/wide_coast.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/map/places.dart';

/// The first page: the whole coast, one sentence, the voice, and one tap into each of the three experiences.
class WelcomePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Title(
    title: context.words.appTitle,
    color: context.colors.land,
    child: Scaffold(
      backgroundColor: context.colors.land,
      body: FilmTheatre(builder: (context, film, play) => context.isWide ? _Wide(film, play) : _Phone(film, play)),
    ),
  );
}

/// Where the van of the film drives: along the roads of the picture, from the south-east into Business Bay.
const _wideWay = [LatLng(25.1105, 55.3805), LatLng(25.1475, 55.3185), LatLng(25.1835, 55.2725)];
const _wideVans = [LatLng(25.205, 55.38), LatLng(25.118, 55.2), LatLng(25.045, 55.38), LatLng(25.03, 55.15)];
const _phoneWay = [LatLng(25.075, 55.345), LatLng(25.118, 55.325), LatLng(25.15, 55.272)];
const _phoneVans = [LatLng(25.022, 55.33), LatLng(25.045, 55.085)];

class _Wide extends StatelessWidget {
  const new(this.film, this.play);

  final Film film;
  final VoidCallback play;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    const button = VoiceSize.wide;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final free = size.width - Sizes.panel - Space.x8;
        final voice = voiceSpot(context, size);
        return Coast(
          camera: wideCoast(context, size),
          labels: dubaiLabels,
          children: (context, view) => [
            ...filmVans(context, view, film, way: _wideWay, others: _wideVans),
            Positioned(
              left: voice.dx - button.diameter / 2,
              top: voice.dy - button.diameter / 2,
              child: KeepFree(
                round: true,
                margin: button.waves,
                child: VoiceButton(phase: film.phase, size: button, label: words.voiceIdle, onPressed: play),
              ),
            ),
            Positioned(
              left: voice.dx - 130,
              width: 260,
              top: (voice.dy + button.reach + 8).clamp(0, size.height - 48),
              child: ExcludeSemantics(
                child: Center(child: KeepFree(child: NChip(words.voiceIdle))),
              ),
            ),
            PositionedDirectional(
              start: 40,
              top: 28,
              end: Sizes.panel + Space.x10,
              child: KeepFree(
                child: Row(
                  children: [
                    NMark(size: 34, word: words.appName),
                    const Spacer(),
                    const LookButton(),
                    const SizedBox(width: Space.x1),
                    const LanguageButton(),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              start: 40,
              top: 116,
              width: (free - 60).clamp(280, 620),
              child: KeepFree(child: _Sentence(film)),
            ),
            PositionedDirectional(
              top: Space.x4,
              end: Space.x4,
              width: Sizes.panel,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: size.height - Space.x8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Flexible(child: KeepFree(child: _Panel())),
                    if (film.hasTicket) _Printed(child: KeepFree(child: FilmTicket(film))),
                  ],
                ),
              ),
            ),
            const PositionedDirectional(start: Space.x4, bottom: Space.x3, child: MapSource()),
          ],
        );
      },
    );
  }
}

/// Comes out from below the panel, the way a ticket comes out of its machine.
class _Printed extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_Printed> createState() => _PrintedState();
}

class _PrintedState extends State<_Printed> with SingleTickerProviderStateMixin {
  late final _out = AnimationController(vsync: this, duration: Motion.glide);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.isStill) {
      _out.value = 1;
    } else if (_out.value == 0) {
      _out.forward().ignore();
    }
  }

  @override
  void dispose() {
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: const _OnlyBelow(),
    child: SizeTransition(
      sizeFactor: CurvedAnimation(parent: _out, curve: Motion.glideCurve),
      alignment: Alignment.bottomCenter,
      child: Padding(padding: const EdgeInsets.fromLTRB(0, Space.x3, 0, Space.x8), child: widget.child),
    ),
  );
}

/// The panel hides what has not come out yet; to the sides and below the shadow has room.
class _OnlyBelow extends CustomClipper<Rect> {
  const new();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-40, 0, size.width + 40, size.height + 40);

  @override
  bool shouldReclip(_OnlyBelow old) => false;
}

class _Sentence extends StatelessWidget {
  const new(this.film);

  final Film film;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final type = context.type;
    final sentence = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: NBalanced.text(words.welcomeTitle, style: type.voice)),
        const SizedBox(height: Space.x4),
        SizedBox(width: 430, child: Text(words.welcomeText, style: type.body.copyWith(fontSize: 17))),
        const SizedBox(height: Space.x8),
        FilmWords(film),
      ],
    );
    if (!context.isArabic) return sentence;
    // In English the words stand on the sea, in Arabic on the city: there the roads fade out below them.
    return Stack(
      children: [
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: 380,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              boxShadow: [BoxShadow(color: context.colors.mapLand, blurRadius: 40, spreadRadius: 8)],
            ),
          ),
        ),
        sentence,
      ],
    );
  }
}

/// As high as what is in it; in a low window it scrolls.
class _Panel extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.sheet,
      borderRadius: BorderRadius.circular(Radii.sheet),
      boxShadow: context.colors.high,
    ),
    child: const SingleChildScrollView(padding: EdgeInsets.fromLTRB(22, 26, 22, 24), child: Doors()),
  );
}

class _Phone extends StatelessWidget {
  const new(this.film, this.play);

  final Film film;
  final VoidCallback play;

  /// The rounded upper edge of the sheet lies on the map, so it belongs to the picture; the sheet goes on below it.
  static const double _edge = Radii.sheet;

  /// From the lower edge of the picture to the middle of the voice button. The picture grows with the words above it, the button stays where it is.
  static const double _voice = 128 + _edge;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final type = context.type;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 452 + _edge),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final height = constraints.maxHeight;
                      final land = context.colors.land;
                      return Coast(
                        camera: CoastCamera(
                          const LatLng(25.092, 55.2),
                          zoom: 10.7,
                          focus: Offset(.5, 1 - _voice / height),
                        ),
                        children: (context, view) => [
                          // The sentence stands on calm ground: the map begins below it.
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [land, land.withValues(alpha: .94), land.withValues(alpha: 0)],
                                    stops: [0, 1 - (_voice + 152) / height, 1 - (_voice + 44) / height],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          ...filmVans(context, view, film, way: _phoneWay, others: _phoneVans),
                        ],
                      );
                    },
                  ),
                ),
                // Below the words: the rings of the voice reach up to them.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: _voice - VoiceSize.phone.diameter / 2,
                  child: Center(
                    child: VoiceButton(phase: film.phase, label: words.voiceIdle, onPressed: play),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Space.phone, Space.x3, Space.phone, _voice + 76),
                    child: _Column(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              NMark(word: words.appName),
                              const Spacer(),
                              const LookButton(look: RoundLook.flat),
                              const LanguageButton(raised: false),
                            ],
                          ),
                          const SizedBox(height: Space.x3),
                          Semantics(header: true, child: NBalanced.text(words.welcomeTitle, style: type.hero)),
                          const SizedBox(height: Space.x2),
                          Text(words.welcomeText, style: type.body.copyWith(color: context.colors.inkSoft)),
                          const SizedBox(height: Space.x3),
                          FilmLine(film),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  // One pixel lies on the sheet below, so that no gap can be seen between them.
                  bottom: -1,
                  height: _edge + 1,
                  child: ClipRect(
                    clipper: const _OnlyAbove(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.colors.sheet,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(_edge)),
                        boxShadow: context.colors.high,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: ColoredBox(
            color: context.colors.sheet,
            child: const SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(Space.x4, 0, Space.x4, 22),
                child: _Column(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Doors(),
                      SizedBox(height: Space.x3),
                      MapSource(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// On a tablet that is held upright the page stays a column in the middle, below and above the voice.
class _Column extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
  );
}

/// The shadow of a sheet falls on the map above it, not on what goes on below it.
class _OnlyAbove extends CustomClipper<Rect> {
  const new();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -80, size.width, size.height);

  @override
  bool shouldReclip(_OnlyAbove old) => false;
}
