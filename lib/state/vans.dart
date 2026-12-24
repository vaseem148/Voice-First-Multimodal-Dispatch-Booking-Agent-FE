import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:nida_app/api/api.dart';

/// Where a unit is right now, and when it arrives if it drives.
typedef VanPlace = ({LatLng at, double heading, DateTime? etaAt});

/// Where all units are. The server tells every 2 seconds who has moved; between two positions a van moves evenly. This is kept apart from the rest
/// of the board, so that fifty vans on their way make the map paint again and not every list.
class Vans extends ChangeNotifier {
  final Map<String, _Van> _vans = {};

  /// How long the way from one position to the next takes on the screen.
  static const move = Duration(seconds: 2);

  /// Further than this nobody drives in two seconds: another place, not a way.
  static const _jump = 1500.0;

  static const _distance = Distance();

  /// A unit as the board or an event describes it.
  void put(Iterable<Unit> units) {
    final now = clock.now();
    for (final unit in units) {
      _set(unit.id, LatLng(unit.lat, unit.lng), unit.heading, unit.etaAt, now);
    }
    notifyListeners();
  }

  /// The units that have moved.
  void hear(UnitMoves moves) {
    final now = clock.now();
    for (final it in moves.items) {
      if (_vans.containsKey(it.id)) _set(it.id, LatLng(it.lat, it.lng), it.heading, it.etaAt, now);
    }
    notifyListeners();
  }

  /// Forgets everybody who is not on the board any more.
  void keep(Set<String> ids) => _vans.removeWhere((id, _) => !ids.contains(id));

  void _set(String id, LatLng to, int heading, DateTime? etaAt, DateTime now) {
    final known = _vans[id];
    var from = known?.at(now) ?? to;
    if (from != to && _distance(from, to) > _jump) from = to;
    _vans[id] = _Van(from: from, to: to, since: now, heading: heading.toDouble(), etaAt: etaAt);
  }

  VanPlace? of(String id, DateTime now) => switch (_vans[id]) {
    null => null,
    final van => (at: van.at(now), heading: van.heading, etaAt: van.etaAt),
  };

  /// Whether somebody is still between two positions.
  bool moving(DateTime now) => _vans.values.any((van) => van.from != van.to && now.difference(van.since) < move);
}

@immutable
final class _Van {
  const new({required this.from, required this.to, required this.since, required this.heading, required this.etaAt});

  final LatLng from;
  final LatLng to;
  final DateTime since;
  final double heading;
  final DateTime? etaAt;

  LatLng at(DateTime now) {
    final share = now.difference(since).inMilliseconds / Vans.move.inMilliseconds;
    if (share >= 1 || from == to) return to;
    final part = share < 0 ? 0.0 : share;
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * part,
      from.longitude + (to.longitude - from.longitude) * part,
    );
  }
}
