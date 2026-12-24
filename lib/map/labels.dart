import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/map/base_map.dart';

/// The name of a community on the map, in both languages as the server sends them.
@immutable
final class MapLabel {
  const new(this.place, {required this.en, required this.ar, this.water = false, this.offset = Offset.zero});

  final LatLng place;
  final String en;
  final String ar;

  /// Stands on the sea, so its halo has the colour of the sea.
  final bool water;
  final Offset offset;
}

/// The names of the communities, with a halo of the ground, so that they can be read on roads. A name is left out when it would touch one that comes before it
/// in the list, or anything in a [KeepFree]. `Coast` and `NidaMap` have this layer already.
class MapLabels extends LeafRenderObjectWidget {
  const new(this.labels, {required this.view, super.key});

  final List<MapLabel> labels;
  final MapView view;

  _Look _look(BuildContext context) => (
    style: context.type.tiny.copyWith(color: context.colors.mapLabel, fontSize: 12),
    colors: context.colors,
    arabic: context.isArabic,
  );

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLabels(labels, view, _look(context), _RoomScope.maybeOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderLabels).wear(labels, view, _look(context), _RoomScope.maybeOf(context));
}

typedef _Look = ({TextStyle style, NidaColors colors, bool arabic});

class _RenderLabels extends RenderBox {
  new(this._labels, this._view, this._look, this._room);

  List<MapLabel> _labels;
  MapView _view;
  _Look _look;
  _Room? _room;

  /// Every name is laid out once, not again for each picture of a moving map.
  final _texts = <MapLabel, ({TextPainter halo, TextPainter text})>{};

  void wear(List<MapLabel> labels, MapView view, _Look look, _Room? room) {
    if (room != _room) {
      _room?.removeListener(markNeedsPaint);
      _room = room;
      if (attached) room?.addListener(markNeedsPaint);
    }
    if (look != _look) _forget();
    if (listEquals(labels, _labels) && view == _view && look == _look) return;
    _labels = labels;
    _view = view;
    _look = look;
    markNeedsPaint();
  }

  void _forget() {
    for (final (:halo, :text) in _texts.values) {
      halo.dispose();
      text.dispose();
    }
    _texts.clear();
  }

  ({TextPainter halo, TextPainter text}) _write(MapLabel label) {
    final (:style, :colors, :arabic) = _look;
    TextPainter painter(TextStyle style) => TextPainter(
      text: TextSpan(text: arabic ? label.ar : label.en, style: style),
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    return (
      halo: painter(
        style.copyWith(
          foreground: Paint()
            ..color = label.water ? colors.sea : colors.mapLand
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeJoin = StrokeJoin.round,
        ),
      ),
      text: painter(style),
    );
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _room?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _room?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  /// Names change without the map below them, and the other way round.
  @override
  bool get isRepaintBoundary => true;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    final things = _room?.thingsOn(this) ?? const [];
    final taken = <Rect>[];
    for (final label in _labels) {
      final at = _view(label.place) + label.offset;
      if (!(Offset.zero & size).contains(at)) continue;
      final (:halo, :text) = _texts[label] ??= _write(label);
      final box = Rect.fromCenter(center: at, width: text.width, height: text.height);
      final wide = box.inflate(8);
      if (taken.any(wide.overlaps) || things.any((thing) => _touch(thing, wide))) continue;
      taken.add(box);
      halo.paint(context.canvas, offset + box.topLeft);
      text.paint(context.canvas, offset + box.topLeft);
    }
  }

  static bool _touch(_Thing thing, Rect name) {
    final (:box, :round) = thing;
    if (!round) return box.overlaps(name);
    final middle = box.center;
    final nearest = Offset(middle.dx.clamp(name.left, name.right), middle.dy.clamp(name.top, name.bottom));
    return (middle - nearest).distance < box.shortestSide / 2;
  }
}

/// No name of the map is written below [child]: a sentence, the voice button, a panel, a place. Around a map without names, or without a map, it does nothing.
///
/// Things that move all the time, like the units on the board, are better left out of it: names that come and go are worse than one that is covered for a moment.
class KeepFree extends SingleChildRenderObjectWidget {
  const new({required Widget super.child, this.margin = 0, this.round = false, super.key});

  /// More room than the child has itself, for example for the waves of the voice button, which are painted outside of it.
  final double margin;

  /// A circle instead of a rectangle.
  final bool round;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderKeepFree(_RoomScope.maybeOf(context), margin: margin, round: round);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderKeepFree).wear(_RoomScope.maybeOf(context), margin: margin, round: round);
}

class _RenderKeepFree extends RenderProxyBox {
  new(this._room, {required this._margin, required this._round});

  _Room? _room;
  double _margin;
  bool _round;

  void wear(_Room? room, {required double margin, required bool round}) {
    if (room == _room && margin == _margin && round == _round) return;
    if (attached) _room?.remove(this);
    _room = room;
    _margin = margin;
    _round = round;
    if (attached) _room?.add(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _room?.add(this);
  }

  @override
  void detach() {
    _room?.remove(this);
    super.detach();
  }

  @override
  void performLayout() {
    final before = hasSize ? size : null;
    super.performLayout();
    if (size != before) _room?.changed();
  }

  _Thing on(RenderBox map) =>
      (box: MatrixUtils.transformRect(getTransformTo(map), (Offset.zero & size).inflate(_margin)), round: _round);
}

typedef _Thing = ({Rect box, bool round});

/// What stands on one map and wants no name below it. It tells the names when something comes, goes or grows; where the things are, they ask when they are
/// painted, because by then everything has its place.
class _Room extends ChangeNotifier {
  final _things = <_RenderKeepFree>{};

  void add(_RenderKeepFree thing) {
    _things.add(thing);
    notifyListeners();
  }

  void remove(_RenderKeepFree thing) {
    _things.remove(thing);
    notifyListeners();
  }

  void changed() => notifyListeners();

  List<_Thing> thingsOn(RenderBox map) => [
    for (final thing in _things)
      if (thing.hasSize) thing.on(map),
  ];
}

/// Goes around a map and everything that stands on it, so that its [MapLabels] know what is in a [KeepFree]. `Coast` and `NidaMap` have one.
class LabelRoom extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<LabelRoom> createState() => _LabelRoomState();
}

class _LabelRoomState extends State<LabelRoom> {
  final _room = _Room();

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _RoomScope(room: _room, child: widget.child);
}

class _RoomScope extends InheritedWidget {
  const new({required this.room, required super.child});

  final _Room room;

  static _Room? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_RoomScope>()?.room;

  @override
  bool updateShouldNotify(_RoomScope old) => room != old.room;
}
