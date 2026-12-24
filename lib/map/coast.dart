import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/map/base_map.dart';
import 'package:nida_app/map/labels.dart';

/// Which place lies where, and how near it is.
@immutable
final class CoastCamera {
  const new(this.place, {required this.zoom, this.focus = const Offset(.5, .5)});

  final LatLng place;
  final double zoom;

  /// The point of the window in which [place] lies, as a share of its width and height.
  final Offset focus;

  @override
  bool operator ==(Object other) =>
      other is CoastCamera && place == other.place && zoom == other.zoom && focus == other.focus;

  @override
  int get hashCode => Object.hash(place, zoom, focus);
}

/// The coast as scenery: behind the conversation, the welcome page and the sign-in. It cannot be dragged; when [camera] changes it glides
/// there. [children] get the view, so that they can stand on their places while it moves; what is in a [KeepFree] has no name below it. For a map to use,
/// see `NidaMap`.
class Coast extends StatefulWidget {
  const new({required this.camera, this.labels = const [], this.children, super.key});

  final CoastCamera camera;
  final List<MapLabel> labels;

  /// Things on the map, usually [Positioned] or `OnMap`.
  final List<Widget> Function(BuildContext context, MapView view)? children;

  @override
  State<Coast> createState() => _CoastState();
}

class _CoastState extends State<Coast> with SingleTickerProviderStateMixin {
  late final _glide = AnimationController(vsync: this, duration: Motion.glide, value: 1);
  late CoastCamera _from = widget.camera;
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
  void didUpdateWidget(Coast old) {
    super.didUpdateWidget(old);
    if (old.camera == widget.camera) return;
    _from = _between(_from, old.camera, _curved);
    if (context.isStill) {
      _glide.value = 1;
    } else {
      _glide.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _glide.dispose();
    super.dispose();
  }

  double get _curved => Motion.glideCurve.transform(_glide.value);

  /// On the way from one camera to the next. Places are mixed as pixels of one zoom, so that the way is straight on the screen.
  static CoastCamera _between(CoastCamera a, CoastCamera b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    final place = Offset.lerp(worldPixels(a.place, 12), worldPixels(b.place, 12), t)!;
    return CoastCamera(placeAt(place, 12), zoom: mix(a.zoom, b.zoom, t), focus: Offset.lerp(a.focus, b.focus, t)!);
  }

  @override
  Widget build(BuildContext context) => LabelRoom(
    child: LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: _glide,
        builder: (context, _) {
          final camera = _between(_from, widget.camera, _curved);
          final view = MapView.at(camera.place, zoom: camera.zoom, size: constraints.biggest, focus: camera.focus);
          return Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: BaseMapPainter(map: _map, colors: context.colors, view: view),
                ),
              ),
              if (widget.labels.isNotEmpty) MapLabels(widget.labels, view: view),
              ...?widget.children?.call(context, view),
            ],
          );
        },
      ),
    ),
  );
}

/// Paints the drawing; before it is loaded only the land, so that nothing flashes.
class BaseMapPainter extends CustomPainter {
  const new({required this.map, required this.colors, required this.view});

  final BaseMap? map;
  final NidaColors colors;
  final MapView view;

  @override
  void paint(Canvas canvas, Size size) {
    if (map case final map?) {
      map.paint(canvas, colors, view);
    } else {
      canvas.drawRect(Offset.zero & size, Paint()..color = colors.mapLand);
    }
  }

  @override
  bool shouldRepaint(BaseMapPainter old) => map != old.map || colors != old.colors || view != old.view;
}

/// Puts [child] on the map with its centre at [at]. No name is written below it.
class OnMap extends StatelessWidget {
  const new({required this.at, required this.size, required this.child, super.key});

  final Offset at;
  final Size size;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: at.dx - size.width / 2,
    top: at.dy - size.height / 2,
    width: size.width,
    height: size.height,
    child: KeepFree(round: true, child: child),
  );
}
