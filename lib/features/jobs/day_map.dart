import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/unit_sign.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/map/sight.dart';
import 'package:nida_app/state/places.dart';

/// Where the own unit is, and the places of the jobs that are still to come.
class DayMap extends ConsumerWidget {
  const new({
    required this.unit,
    this.places = const [],
    this.room = EdgeInsets.zero,
    this.attribution = const EdgeInsets.all(12),
    super.key,
  });

  final Unit unit;
  final List<Place> places;

  /// What panels cover at each edge.
  final EdgeInsets room;
  final EdgeInsets attribution;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) {
      final own = LatLng(unit.lat, unit.lng);
      final points = [for (final place in places) LatLng(place.lat, place.lng)];
      final sight = sightOf(
        [own, ...points],
        size: constraints.biggest,
        room: room + const EdgeInsets.all(70),
        nearest: 12.2,
      );
      return Semantics(
        container: true,
        image: true,
        label: context.two(context.words.navMyDay, unit.code),
        child: ExcludeSemantics(
          child: NidaMap(
            // It is built once for what is on it; another day begins with another map.
            key: ValueKey((own, points.length)),
            center: sight.center,
            zoom: sight.zoom,
            labels: ref.watch(mapLabelsProvider),
            attribution: attribution,
            layers: [_Marks(own: own, points: points, sign: signOf(unit.kind))],
          ),
        ),
      );
    },
  );
}

class _Marks extends StatelessWidget {
  const new({required this.own, required this.points, required this.sign});

  final LatLng own;
  final List<LatLng> points;
  final UnitSign sign;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    const home = PlaceMarker.home();
    return Stack(
      children: [
        for (final point in points) OnMap(at: camera.latLngToScreenOffset(point), size: home.size, child: home),
        OnMap(
          at: camera.latLngToScreenOffset(own),
          size: UnitMarker.sizeOf(24),
          child: UnitMarker(look: UnitLook.free, kind: sign, radius: 24, halo: true),
        ),
      ],
    );
  }
}
