import 'package:latlong2/latlong.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/map/ways.dart';

/// A community or a landmark that somebody can look for.
typedef KnownPlace = ({LocalText name, Area area, LatLng at, bool isLandmark});

/// What the app can say about a point on the map, by the same rules as the server.
extension KnownPlaces on Places {
  /// So far from the middle of a community a place still belongs to it; further out nobody drives.
  static const double _reach = 6000;

  /// So near to a landmark a place is called after it.
  static const double _beside = 250;

  /// The community of a point, or null where the company does not drive.
  Area? areaAt(LatLng place) {
    final inDubai =
        place.latitude >= 24.55 && place.latitude <= 25.45 && place.longitude >= 54.80 && place.longitude <= 55.75;
    if (!inDubai) return null;
    final (:nearest, :metres) = _nearest(areas, place, (area) => LatLng(area.lat, area.lng));
    return metres <= _reach ? nearest : null;
  }

  /// The landmark right beside a point.
  Landmark? landmarkAt(LatLng place) {
    final (:nearest, :metres) = _nearest(landmarks, place, (it) => LatLng(it.lat, it.lng));
    return metres <= _beside ? nearest : null;
  }

  static ({T? nearest, double metres}) _nearest<T>(List<T> all, LatLng place, LatLng Function(T) at) {
    T? nearest;
    var metres = double.infinity;
    for (final it in all) {
      final far = metresBetween(place, at(it));
      if (far < metres) (nearest, metres) = (it, far);
    }
    return (nearest: nearest, metres: metres);
  }

  /// Communities and landmarks that fit what was typed, in both languages at once. What begins with it comes first.
  List<KnownPlace> search(String text, {int atMost = 6}) {
    final words = _plain(text).split(' ').where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final all = <KnownPlace>[
      for (final area in areas) (name: area.name, area: area, at: LatLng(area.lat, area.lng), isLandmark: false),
      for (final it in landmarks)
        if (areas.where((area) => area.id == it.areaId).firstOrNull case final area?)
          (name: it.name, area: area, at: LatLng(it.lat, it.lng), isLandmark: true),
    ];
    int? rank(KnownPlace place) {
      int? best;
      for (final name in [place.name.en, place.name.ar]) {
        final plain = _plain(name);
        if (!words.every(plain.contains)) continue;
        final starts = plain.startsWith(words.first) ? 0 : 1;
        if (best == null || starts < best) best = starts;
      }
      return best;
    }

    final found = [
      for (final place in all)
        if (rank(place) case final rank?) (place: place, rank: rank),
    ];
    // Stable: with the same rank the order of the server stays, communities before landmarks.
    return [
      for (final wanted in [0, 1])
        for (final it in found)
          if (it.rank == wanted) it.place,
    ].take(atMost).toList();
  }

  /// Small letters, without signs above and below them, and with one shape for letters that are often mixed up in Arabic.
  static String _plain(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp("['’`-]"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
