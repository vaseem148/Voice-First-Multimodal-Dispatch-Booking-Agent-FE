import 'package:flutter_map/flutter_map.dart' hide Marker;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/media/locator.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/gliding.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/state/known_places.dart';
import 'package:nida_app/state/places.dart';

/// Lets somebody show a place: the sign stands still in the middle, and the map moves below it. Null when somebody goes back.
Future<PinRequest?> askForPlace(BuildContext context, {required String title, LatLng? start}) {
  final wide = context.isWide;
  return showGeneralDialog<PinRequest>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.words.close,
    barrierColor: context.colors.ink.withValues(alpha: .45),
    transitionDuration: context.isStill ? Duration.zero : Motion.move,
    pageBuilder: (context, _, _) {
      final page = Material(
        type: MaterialType.transparency,
        child: _PlacePage(title: title, start: start),
      );
      if (!wide) return page;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.x6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860, maxHeight: 680),
            child: ClipRRect(borderRadius: BorderRadius.circular(Radii.sheet), child: page),
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: Offset(0, wide ? .02 : .06),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Motion.moveCurve)),
        child: child,
      ),
    ),
  );
}

class _PlacePage extends ConsumerStatefulWidget {
  const new({required this.title, required this.start});

  final String title;
  final LatLng? start;

  @override
  ConsumerState<_PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends ConsumerState<_PlacePage> with TickerProviderStateMixin {
  /// The middle of the city, when nothing better is known.
  static const LatLng _city = LatLng(25.16, 55.24);

  final _map = MapController();
  late final _glide = MapGlide(vsync: this, map: _map);
  final _text = TextEditingController();
  final _field = FocusNode();
  late final ValueNotifier<LatLng> _at = ValueNotifier(widget.start ?? _city);

  /// Has anybody chosen anything yet? The middle of the city is no place to send a van to.
  late bool _chosen = widget.start != null;
  bool _asking = false;
  bool _unknown = false;
  Here? _here;

  @override
  void dispose() {
    _glide.dispose();
    _map.dispose();
    _text.dispose();
    _field.dispose();
    _at.dispose();
    super.dispose();
  }

  void _moved(MapCamera camera, {required bool byHand}) {
    if (byHand) _glide.stop();
    // The map reports its first look while it is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _at.value = camera.center;
      if (byHand && !_chosen) setState(() => _chosen = true);
    });
  }

  void _go(LatLng place, {double zoom = 16}) {
    _glide.to((center: place, zoom: zoom), still: context.isStill);
    setState(() => _chosen = true);
  }

  void _found(KnownPlace place) {
    _text.clear();
    _field.unfocus();
    _go(place.at, zoom: place.isLandmark ? 16.5 : 14.5);
  }

  Future<void> _whereIAm() async {
    if (_asking) return;
    setState(() {
      _asking = true;
      _unknown = false;
    });
    final here = await ref.read(locatorProvider).here();
    if (!mounted) return;
    setState(() {
      _asking = false;
      _unknown = here == null;
      _here = here;
    });
    if (here != null) _go(here.place);
  }

  void _send() {
    final at = _at.value;
    final here = _here;
    // As soon as the map was moved away, it is no measurement any more.
    final measured = here != null && const Distance().as(LengthUnit.Meter, here.place, at) < 15;
    Navigator.of(context)
        .pop(PinRequest(lat: at.latitude, lng: at.longitude, accuracyM: measured ? here.accuracyM : null));
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final places = ref.watch(placesProvider).value;
    const sign = PlaceMarker.home();
    final safe = MediaQuery.paddingOf(context) + MediaQuery.viewInsetsOf(context);
    final wide = context.isWide;
    return Semantics(
      namesRoute: true,
      label: widget.title,
      explicitChildNodes: true,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: [
            NidaMap(
              center: _at.value,
              zoom: widget.start == null ? 11.5 : 15.5,
              controller: _map,
              labels: ref.watch(mapLabelsProvider),
              // On a phone the card takes the whole width below, so the source stands under the field.
              attribution: EdgeInsets.fromLTRB(
                Space.x4,
                0,
                Space.x4,
                wide ? Space.x3 : constraints.maxHeight - safe.top - Sizes.round - 46,
              ),
              onMoved: _moved,
            ),
            IgnorePointer(
              child: Center(
                child: SizedBox.fromSize(
                  size: sign.size,
                  child: const ExcludeSemantics(child: sign),
                ),
              ),
            ),
            Positioned(
              left: Space.x4,
              right: Space.x4,
              top: safe.top + Space.x3,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Space.x2,
                children: [
                  NRound(
                    NIcons.arrowBack,
                    label: words.back,
                    look: RoundLook.sheet,
                    small: false,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: _Search(places: places, text: _text, focus: _field, onFound: _found),
                  ),
                ],
              ),
            ),
            Positioned(
              left: Space.x4,
              right: Space.x4,
              bottom: safe.bottom + Space.x4,
              child: Align(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Space.x3,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: NButton(
                          words.placeHere,
                          icon: NIcons.target,
                          busy: _asking,
                          size: ButtonSize.small,
                          onPressed: _whereIAm,
                        ),
                      ),
                      NCard(
                        child: ValueListenableBuilder(
                          valueListenable: _at,
                          builder: (context, at, _) => _Answer(
                            title: widget.title,
                            at: at,
                            places: places,
                            chosen: _chosen,
                            hint: _unknown ? words.placeHereDenied : null,
                            onSend: _send,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What lies below the sign, and the button that sends it.
class _Answer extends StatelessWidget {
  const new({
    required this.title,
    required this.at,
    required this.places,
    required this.chosen,
    required this.hint,
    required this.onSend,
  });

  final String title;
  final LatLng at;
  final Places? places;
  final bool chosen;
  final String? hint;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final type = context.type;
    final colors = context.colors;
    final area = places?.areaAt(at);
    final landmark = area == null ? null : places?.landmarkAt(at);
    // Without the list of places the server decides.
    final outside = places != null && area == null;
    final name = landmark == null ? area?.name : landmark.name;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            !chosen
                ? title
                : outside
                ? words.placeOutside
                : name == null
                ? title
                : context.local(name),
            style: type.title,
          ),
        ),
        const SizedBox(height: Space.x1),
        Text(
          hint ?? (chosen && landmark != null && area != null ? context.local(area.name) : words.placeMoveMap),
          style: type.body.copyWith(color: hint == null ? colors.inkSoft : colors.warn),
        ),
        const SizedBox(height: Space.x4),
        NButton.sun(words.placeSend, icon: NIcons.send, expand: true, onPressed: chosen && !outside ? onSend : null),
      ],
    );
  }
}

/// The field for communities and landmarks, with what was found below it.
class _Search extends StatelessWidget {
  const new({required this.places, required this.text, required this.focus, required this.onFound});

  final Places? places;
  final TextEditingController text;
  final FocusNode focus;
  final ValueChanged<KnownPlace> onFound;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListenableBuilder(
      listenable: text,
      builder: (context, _) {
        final found = places?.search(text.text) ?? const <KnownPlace>[];
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.sheet,
            borderRadius: BorderRadius.circular(Radii.card),
            boxShadow: colors.low,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Sizes.round),
                child: Row(
                  children: [
                    const SizedBox(width: Space.x4),
                    NIcon(NIcons.search, size: 20, color: colors.inkSoft),
                    const SizedBox(width: Space.x3),
                    Expanded(
                      child: Semantics(
                        label: context.words.placeSearch,
                        child: TextField(
                          controller: text,
                          focusNode: focus,
                          style: context.type.body.copyWith(fontSize: 16),
                          cursorWidth: 2.5,
                          cursorRadius: const Radius.circular(2),
                          textInputAction: TextInputAction.search,
                          maxLength: 60,
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            counterText: '',
                            hintText: context.words.placeSearch,
                            hintMaxLines: 1,
                            hintStyle: context.type.body.copyWith(fontSize: 16, color: colors.inkSoft),
                          ),
                          // Enter takes the first one.
                          onSubmitted: (typed) => switch (places?.search(typed).firstOrNull) {
                            final first? => onFound(first),
                            null => focus.requestFocus(),
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.x4),
                  ],
                ),
              ),
              if (found.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.x2, 0, Space.x2, Space.x2),
                  child: Column(
                    children: [
                      for (final place in found)
                        NRow(
                          title: context.local(place.name),
                          subtitle: place.isLandmark ? context.local(place.area.name) : null,
                          leading: NIcon(place.isLandmark ? NIcons.building : NIcons.pin, size: 22),
                          padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 10),
                          onPressed: () => onFound(place),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
