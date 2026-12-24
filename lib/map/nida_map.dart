import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/base_map.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/labels.dart';
import 'package:url_launcher/url_launcher.dart';

/// A map to use: the page of a trip, the board, choosing a place. Up to zoom 14 it is our own drawing; from there the streets of OpenStreetMap fade in, coloured
/// to match. When they cannot be loaded the drawing stays, without an error.
///
/// The layers are those of `flutter_map`, except its attribution widgets: [MapSource] says the same in the look of Nida. A marker in a [KeepFree] has no name
/// below it.
class NidaMap extends StatelessWidget {
  const new({
    required this.center,
    this.zoom = 12.5,
    this.controller,
    this.labels = const [],
    this.layers = const [],
    this.fit,
    this.streets = true,
    this.interactive = true,
    this.attribution = const EdgeInsets.all(Space.x3),
    this.onTap,
    this.onMoved,
    super.key,
  });

  final LatLng center;
  final double zoom;
  final MapController? controller;
  final List<MapLabel> labels;

  /// Markers, ways and whatever else lies on the ground.
  final List<Widget> layers;

  /// Shows these places at the start, instead of [center] and [zoom].
  final CameraFit? fit;

  /// Street tiles need the network; tests switch them off.
  final bool streets;
  final bool interactive;

  /// Where the source is named: always visible, never below a panel.
  final EdgeInsets attribution;
  final ValueChanged<LatLng>? onTap;
  final void Function(MapCamera camera, {required bool byHand})? onMoved;

  static final bounds = LatLngBounds(const LatLng(24.55, 54.75), const LatLng(25.55, 55.85));

  @override
  Widget build(BuildContext context) => LabelRoom(
    child: FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        initialCameraFit: fit,
        minZoom: 10,
        maxZoom: 18,
        backgroundColor: context.colors.mapLand,
        cameraConstraint: CameraConstraint.containCenter(bounds: bounds),
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
          // Whoever comes with the keyboard begins with the page and not with its ground.
          keyboardOptions: interactive ? const KeyboardOptions(autofocus: false) : const KeyboardOptions.disabled(),
        ),
        onTap: onTap == null ? null : (_, place) => onTap!(place),
        onPositionChanged: onMoved == null ? null : (camera, byHand) => onMoved!(camera, byHand: byHand),
      ),
      children: [
        const BaseMapLayer(),
        if (streets) const StreetLayer(),
        LabelLayer(labels),
        ...layers,
        Padding(padding: attribution, child: const MapSource()),
      ],
    ),
  );
}

/// Our drawing as a layer of `flutter_map`.
class BaseMapLayer extends StatefulWidget {
  const new({super.key});

  @override
  State<BaseMapLayer> createState() => _BaseMapLayerState();
}

class _BaseMapLayerState extends State<BaseMapLayer> {
  BaseMap? _map = BaseMap.ready;

  @override
  void initState() {
    super.initState();
    if (_map == null) {
      BaseMap.load().then((map) {
        if (mounted) setState(() => _map = map);
      }).ignore();
    }
  }

  @override
  Widget build(BuildContext context) => MobileLayerTransformer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: BaseMapPainter(map: _map, colors: context.colors, view: MapCamera.of(context).view),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

/// The names of the communities, in the language of the page.
class LabelLayer extends StatelessWidget {
  const new(this.labels, {super.key});

  final List<MapLabel> labels;

  @override
  Widget build(BuildContext context) =>
      MobileLayerTransformer(child: MapLabels(labels, view: MapCamera.of(context).view));
}

extension on MapCamera {
  MapView get view => MapView(size: size, zoom: zoom, origin: pixelOrigin);
}

/// The streets of OpenStreetMap from zoom 14 on. The rules of their servers: this address and no other, the source named on the map, a name of our own on phones
/// (browsers send the page as referrer), and nothing loaded that nobody looks at.
class StreetLayer extends StatelessWidget {
  const new({super.key});

  static const double from = 14;

  @override
  Widget build(BuildContext context) {
    if (MapCamera.of(context).zoom < from) return const SizedBox.shrink();
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'dev.nida.app',
      minZoom: from,
      panBuffer: 0,
      tileDisplay: context.isStill
          ? const TileDisplay.instantaneous()
          : const TileDisplay.fadeIn(duration: Duration(milliseconds: 300)),
      errorTileCallback: (_, _, _) {},
      tileBuilder: (context, tile, _) =>
          ColorFiltered(colorFilter: context.colors.isDark ? _evening : _morning, child: tile),
    );
  }

  /// A little less colour and a warmer white, so that the streets belong to the drawing.
  static const _morning = ColorFilter.matrix([
    .86, .10, .02, 0, 6, //
    .04, .90, .02, 0, 3,
    .04, .10, .80, 0, 8,
    0, 0, 0, 1, 0,
  ]);

  /// Light becomes dark and dark becomes light, on the indigo of the evening.
  static const _evening = ColorFilter.matrix([
    -.24, -.48, -.10, 0, 232, //
    -.24, -.50, -.10, 0, 240,
    -.26, -.52, -.14, 0, 316,
    0, 0, 0, 1, 0,
  ]);
}

/// Names the source of the map data, as its licence asks: always visible, from left to right in both languages, and a link.
class MapSource extends StatelessWidget {
  const new({super.key});

  static final Uri _address = Uri.parse('https://www.openstreetmap.org/copyright');

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.bottomStart,
    child: Semantics(
      link: true,
      label: context.words.mapSource,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => launchUrl(_address, mode: LaunchMode.externalApplication).ignore(),
          child: KeepFree(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: context.colors.land.withValues(alpha: .8),
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: Text(
                context.words.mapSource,
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.noScaling,
                style: context.type.tiny.copyWith(
                  fontSize: 10.5,
                  height: 1.4,
                  fontWeight: FontWeight.w400,
                  color: context.colors.inkSoft,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
