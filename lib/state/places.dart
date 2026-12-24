import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/places.dart';

/// The communities, the landmarks and the hubs. They only change with a new version of the server, so they are read once.
final placesProvider = FutureProvider<Places>((ref) => ref.watch(apiProvider).listPlaces());

/// The names for a map to use: first those that everybody looks for, then all communities of the server. They are there at once and become more when the
/// server has answered; a name that would touch another one is left out by the map.
final mapLabelsProvider = Provider<List<MapLabel>>((ref) {
  final places = ref.watch(placesProvider).value;
  if (places == null) return dubaiLabels;
  bool known(Area area) => dubaiLabels.any(
    (label) => (label.place.latitude - area.lat).abs() < .012 && (label.place.longitude - area.lng).abs() < .012,
  );
  return [
    ...dubaiLabels,
    for (final area in places.areas)
      if (!known(area)) MapLabel(LatLng(area.lat, area.lng), en: area.name.en, ar: area.name.ar),
  ];
});
