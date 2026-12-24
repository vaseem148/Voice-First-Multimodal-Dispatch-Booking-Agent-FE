import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/map/ways.dart';

/// Where a van was when the server looked at it.
@immutable
final class VanSpot {
  const new(this.place, {required this.heading, required this.at});

  final LatLng place;

  /// Degrees, clockwise from the north.
  final double heading;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is VanSpot && other.place == place && other.heading == heading && other.at == at;

  @override
  int get hashCode => Object.hash(place, heading, at);
}

/// Moves a van evenly from one position of the server to the next. They come every two seconds, and so long takes the move; one that comes early or late starts from
/// where the van is on the screen. More than [_jump] metres are no drive but another unit or a trip that was sped up: the van stands there at once. When nothing
/// comes any more it stands where it was seen last.
class MovingVan extends StatefulWidget {
  const new({required this.spot, required this.builder, super.key});

  final VanSpot spot;
  final Widget Function(BuildContext context, LatLng place, double heading) builder;

  static const double _jump = 1500;

  @override
  State<MovingVan> createState() => _MovingVanState();
}

class _MovingVanState extends State<MovingVan> with SingleTickerProviderStateMixin {
  late final _drive = AnimationController(vsync: this, duration: Motion.drive, value: 1);
  late LatLng _from = widget.spot.place;
  late double _bearing = widget.spot.heading;

  LatLng get _place => placeBetween(_from, widget.spot.place, _drive.value);

  /// The nose turns in the first third of the move: a van does not drive sideways.
  double get _heading => bearingBetween(_bearing, widget.spot.heading, (_drive.value * 3).clamp(0, 1));

  @override
  void didUpdateWidget(MovingVan old) {
    super.didUpdateWidget(old);
    if (old.spot == widget.spot) return;
    final share = _drive.value;
    _from = placeBetween(_from, old.spot.place, share);
    _bearing = bearingBetween(_bearing, old.spot.heading, (share * 3).clamp(0, 1));
    if (context.isStill || metresBetween(_from, widget.spot.place) > MovingVan._jump) {
      _drive.value = 1;
    } else {
      _drive.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _drive.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: _drive, builder: (context, _) => widget.builder(context, _place, _heading));
}
