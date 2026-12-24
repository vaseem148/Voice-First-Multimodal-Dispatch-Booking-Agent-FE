import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/chips.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/gliding.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/moving_van.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/map/places.dart';
import 'package:nida_app/map/sight.dart';

/// The map of one trip: the place, the van that moves towards it and the steps that are left. It keeps both in view, and goes nearer as they come together, until
/// somebody moves it by hand; then a chip brings it back.
class TripMap extends StatefulWidget {
  const new({
    required this.place,
    required this.label,
    this.van,
    this.legs = const [],
    this.sign = UnitSign.van,
    this.arrived = false,
    this.room = EdgeInsets.zero,
    this.labels = dubaiLabels,
    this.attribution = const EdgeInsets.all(Space.x3),
    this.streets = true,
    super.key,
  });

  final LatLng place;
  final VanSpot? van;

  /// The way that is left, from the van to the place.
  final List<LatLng> legs;
  final UnitSign sign;

  /// The unit is there: the place is green.
  final bool arrived;

  /// What panels, sheets and sentences cover at each edge.
  final EdgeInsets room;
  final List<MapLabel> labels;
  final EdgeInsets attribution;
  final bool streets;

  /// The whole map in one sentence. For screen readers it is nothing else: everything on it also stands next to it.
  final String label;

  @override
  State<TripMap> createState() => _TripMapState();
}

class _TripMapState extends State<TripMap> with SingleTickerProviderStateMixin {
  final _map = MapController();
  late final _glide = MapGlide(vsync: this, map: _map);

  /// Room for the marks themselves: a place with its waves reaches 66 pixels to the side.
  static const _marks = 62.0;

  Size _size = Size.zero;
  Sight? _first;
  bool _byHand = false;

  Sight get _wanted {
    final TripMap(:place, :van, :legs, :room) = widget;
    return sightOf(
      [place, if (van != null) van.place, if (legs.length == 3) _bend(legs)],
      size: _size,
      room: room + const EdgeInsets.all(_marks),
      nearest: van == null ? 14.4 : 15.2,
    );
  }

  /// The way is drawn as a curve: it goes half as far out as its corner.
  static LatLng _bend(List<LatLng> legs) => LatLng(
    (legs[0].latitude + 2 * legs[1].latitude + legs[2].latitude) / 4,
    (legs[0].longitude + 2 * legs[1].longitude + legs[2].longitude) / 4,
  );

  @override
  void didUpdateWidget(TripMap old) {
    super.didUpdateWidget(old);
    if (old.van != widget.van || old.place != widget.place || old.room != widget.room) _followLater();
  }

  void _followLater() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && !_byHand && !_glide.isMoving) _follow();
  });

  /// Looks at the trip again when the van has left the view or is much nearer by now. A map that crept along with every position would never rest.
  void _follow({bool always = false}) {
    // Changed before it was shown for the first time: it will begin at the right place.
    if (_first == null) return;
    final now = _glide.now;
    final wanted = _wanted;
    final free = widget.room.deflateRect(Offset.zero & _size).deflate(28);
    bool inView(LatLng? place) => place == null || free.contains(pointAt(place, now, _size));
    final fits = inView(widget.van?.place) && inView(widget.place) && (wanted.zoom - now.zoom).abs() < .7;
    if (fits && !always) return;
    _glide.to(wanted, still: context.isStill);
  }

  void _moved(MapCamera camera, {required bool byHand}) {
    if (!byHand || _byHand) return;
    _glide.stop();
    // Called while the map is being built, too.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _byHand = true);
    });
  }

  @override
  void dispose() {
    _glide.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (_size != constraints.biggest) {
        final known = _size != Size.zero;
        _size = constraints.biggest;
        if (known) _followLater();
      }
      final first = _first ??= _wanted;
      return Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            container: true,
            image: true,
            label: widget.label,
            child: ExcludeSemantics(
              child: NidaMap(
                center: first.center,
                zoom: first.zoom,
                controller: _map,
                labels: widget.labels,
                attribution: widget.attribution,
                streets: widget.streets,
                onMoved: _moved,
                layers: [
                  TripLayer(
                    place: widget.place,
                    van: widget.van,
                    legs: widget.legs,
                    sign: widget.sign,
                    arrived: widget.arrived,
                  ),
                ],
              ),
            ),
          ),
          if (_byHand)
            Padding(
              padding: widget.room + const EdgeInsets.only(bottom: Space.x10),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: NChip(
                  context.words.showWay,
                  icon: NIcons.target,
                  onPressed: () {
                    setState(() => _byHand = false);
                    _follow(always: true);
                  },
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Place, van and way as a layer of a [NidaMap].
class TripLayer extends StatelessWidget {
  const new({
    required this.place,
    this.van,
    this.legs = const [],
    this.sign = UnitSign.van,
    this.arrived = false,
    super.key,
  });

  final LatLng place;
  final VanSpot? van;
  final List<LatLng> legs;
  final UnitSign sign;
  final bool arrived;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final colors = context.colors;
    final home = PlaceMarker.home(arrived: arrived);
    final here = OnMap(at: camera.latLngToScreenOffset(place), size: home.size, child: home);
    if (van case final van?) {
      return MovingVan(
        spot: van,
        builder: (context, at, heading) => Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: WayPainter(
                  points: [
                    for (final point in [at, ...legs.skip(1)]) camera.latLngToScreenOffset(point),
                  ],
                  color: colors.ink,
                  ground: colors.mapLand,
                ),
              ),
            ),
            here,
            OnMap(
              at: camera.latLngToScreenOffset(at),
              size: UnitMarker.sizeOf(24),
              child: UnitMarker(look: UnitLook.driving, kind: sign, heading: heading, radius: 24, halo: true),
            ),
          ],
        ),
      );
    }
    return Stack(children: [here]);
  }
}
