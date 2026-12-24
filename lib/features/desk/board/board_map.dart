import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/map/places.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/vans.dart';

enum SpotKind { unit, job, talk }

/// Something on the board that can be opened.
typedef Spot = ({SpotKind kind, String id});

/// The city with all units, the jobs that wait for one, and everybody who is talking now. All of it is painted in one layer: fifty vans that move are
/// one picture, and nothing around them is built again.
class BoardMap extends StatefulWidget {
  const new({
    required this.board,
    required this.vans,
    required this.free,
    required this.onOpen,
    this.open,
    this.hidden = const {},
    this.pale = false,
    this.attribution = 4,
    super.key,
  });

  /// Null until it is loaded: the map is there at once.
  final DeskBoard? board;
  final Vans vans;

  /// How much of each side lies below panels.
  final EdgeInsets free;
  final Spot? open;
  final ValueChanged<Spot> onOpen;

  /// Units that somebody does not want to see now.
  final Set<UnitActivity> hidden;

  /// Nobody has told for a while where the units are.
  final bool pale;

  /// How far from the lower edge the source of the map is named.
  final double attribution;

  @override
  State<BoardMap> createState() => _BoardMapState();
}

class _BoardMapState extends State<BoardMap> with SingleTickerProviderStateMixin {
  final _controller = MapController();
  late final _glide = AnimationController(vsync: this, duration: Motion.glide);

  /// The part of the city in which almost everything happens.
  static final _city = LatLngBounds(const LatLng(24.985, 55.115), const LatLng(25.285, 55.43));

  @override
  void didUpdateWidget(BoardMap old) {
    super.didUpdateWidget(old);
    if (widget.open == old.open || widget.open == null) return;
    // After this frame: the panel that opens takes a part of the map away.
    WidgetsBinding.instance.addPostFrameCallback((_) => _show(widget.open));
  }

  @override
  void dispose() {
    _glide.dispose();
    _controller.dispose();
    super.dispose();
  }

  LatLng? _placeOf(Spot spot) {
    final board = widget.board;
    switch (spot.kind) {
      case SpotKind.unit:
        return widget.vans.of(spot.id, clock.now())?.at;
      case SpotKind.job:
        final place = board?.jobs[spot.id]?.place;
        return place == null ? null : LatLng(place.lat, place.lng);
      case SpotKind.talk:
        final place = board?.talks[spot.id]?.understood.place;
        return place == null ? null : LatLng(place.lat, place.lng);
    }
  }

  /// Glides to what was opened, into the middle of what the panels leave free.
  void _show(Spot? spot) {
    if (!mounted || spot == null) return;
    final at = _placeOf(spot);
    if (at == null) return;
    final from = _controller.camera;
    final zoom = math.max(from.zoom, 12.4);
    final to = CameraFit.coordinates(coordinates: [at], padding: widget.free, maxZoom: zoom, minZoom: zoom).fit(from);
    if (context.isStill) {
      _controller.move(to.center, to.zoom);
      return;
    }
    final way = CurvedAnimation(parent: _glide, curve: Motion.glideCurve);
    void step() {
      final t = way.value;
      _controller.move(
        LatLng(
          from.center.latitude + (to.center.latitude - from.center.latitude) * t,
          from.center.longitude + (to.center.longitude - from.center.longitude) * t,
        ),
        from.zoom + (to.zoom - from.zoom) * t,
      );
    }

    way.addListener(step);
    unawaited(
      _glide.forward(from: 0).orCancel.catchError((_) {}).whenComplete(() {
        way
          ..removeListener(step)
          ..dispose();
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.words.boardMap(
      context.format.number(
        (widget.board?.units.values ?? const []).where((u) => u.activity != UnitActivity.off).length,
      ),
    ),
    container: true,
    child: Listener(
      // A hand on the map stops the gliding.
      onPointerDown: (_) => _glide.stop(),
      onPointerSignal: (_) => _glide.stop(),
      child: NidaMap(
        center: _city.center,
        controller: _controller,
        fit: CameraFit.bounds(bounds: _city, padding: widget.free, minZoom: 10, maxZoom: 13),
        labels: dubaiLabels,
        attribution: EdgeInsets.only(
          left: widget.free.left + Space.x2,
          right: widget.free.right + Space.x2,
          bottom: widget.attribution,
        ),
        layers: [
          BoardLayer(
            board: widget.board,
            vans: widget.vans,
            open: widget.open,
            hidden: widget.hidden,
            pale: widget.pale,
            free: widget.free,
            onOpen: widget.onOpen,
          ),
        ],
      ),
    ),
  );
}

/// The layer itself: paints, says what is below the pointer, and opens it.
class BoardLayer extends StatefulWidget {
  const new({
    required this.board,
    required this.vans,
    required this.onOpen,
    this.open,
    this.hidden = const {},
    this.pale = false,
    this.free = EdgeInsets.zero,
    super.key,
  });

  final DeskBoard? board;
  final Vans vans;
  final Spot? open;
  final Set<UnitActivity> hidden;
  final bool pale;
  final EdgeInsets free;
  final ValueChanged<Spot> onOpen;

  @override
  State<BoardLayer> createState() => _BoardLayerState();
}

class _BoardLayerState extends State<BoardLayer> with SingleTickerProviderStateMixin {
  /// Counts the pictures of a move: whoever listens paints again.
  final ValueNotifier<int> _picture = ValueNotifier(0);
  late final Ticker _ticker = createTicker(_tick);
  Spot? _pointed;
  ({Offset at, DateTime when})? _down;

  @override
  void initState() {
    super.initState();
    widget.vans.addListener(_moved);
  }

  @override
  void didUpdateWidget(BoardLayer old) {
    super.didUpdateWidget(old);
    if (old.vans == widget.vans) return;
    old.vans.removeListener(_moved);
    widget.vans.addListener(_moved);
  }

  @override
  void dispose() {
    widget.vans.removeListener(_moved);
    _ticker.dispose();
    _picture.dispose();
    super.dispose();
  }

  void _moved() {
    _picture.value++;
    if (!context.isStill && !_ticker.isActive && widget.vans.moving(clock.now())) _ticker.start();
  }

  void _tick(Duration _) {
    _picture.value++;
    if (!widget.vans.moving(clock.now())) _ticker.stop();
  }

  /// Without movement everything stands where it will be.
  DateTime get _now => context.isStill ? clock.now().add(Vans.move) : clock.now();

  /// What lies at a point of the screen, the nearest when there are several.
  Spot? _at(Offset point, MapCamera camera) {
    const reach = 22.0;
    Spot? best;
    var nearest = reach;
    for (final (spot, at) in _things(camera)) {
      final distance = (at - point).distance;
      if (distance < nearest) {
        nearest = distance;
        best = spot;
      }
    }
    return best;
  }

  Iterable<(Spot, Offset)> _things(MapCamera camera) sync* {
    final board = widget.board;
    if (board == null) return;
    final now = _now;
    for (final job in board.jobs.values.where(waits)) {
      yield ((kind: SpotKind.job, id: job.id), camera.latLngToScreenOffset(LatLng(job.place.lat, job.place.lng)));
    }
    for (final unit in board.units.values) {
      final van = widget.vans.of(unit.id, now);
      if (van == null || widget.hidden.contains(unit.activity)) continue;
      yield ((kind: SpotKind.unit, id: unit.id), camera.latLngToScreenOffset(van.at));
    }
    for (final (talk, place) in calls(board)) {
      yield ((kind: SpotKind.talk, id: talk.id), camera.latLngToScreenOffset(LatLng(place.lat, place.lng)));
    }
  }

  /// Jobs whose unit has not arrived: afterwards the unit itself says it.
  static bool waits(BookingBrief job) => switch (job.state) {
    BookingState.confirmed || BookingState.assigned || BookingState.accepted || BookingState.enRoute => true,
    _ => false,
  };

  /// People who are talking now, and of whom one knows where they are.
  static Iterable<(Conversation, Place)> calls(DeskBoard board) sync* {
    for (final talk in board.talks.values) {
      final place = talk.understood.place;
      if (place != null && talk.booking == null) yield (talk, place);
    }
  }

  void _point(Spot? spot) {
    if (spot != _pointed) setState(() => _pointed = spot);
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final board = widget.board;
    final marked = _pointed ?? widget.open;
    // A finger that stays and does not wander opens what is below it. It does not take part in the gestures of the map, so nothing has to wait for them.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _down = (at: event.localPosition, when: clock.now()),
      onPointerUp: (event) {
        final down = _down;
        if (down == null || (event.localPosition - down.at).distance > 8) return;
        if (clock.now().difference(down.when) > const Duration(milliseconds: 600)) return;
        final spot = _at(event.localPosition, camera);
        if (spot != null) widget.onOpen(spot);
      },
      child: MouseRegion(
        opaque: false,
        hitTestBehavior: HitTestBehavior.translucent,
        cursor: _pointed == null ? MouseCursor.defer : SystemMouseCursors.click,
        onHover: (event) => _point(_at(event.localPosition, camera)),
        onExit: (_) => _point(null),
        child: board == null
            ? const SizedBox.expand()
            : Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _BoardPainter(
                        board: board,
                        vans: widget.vans,
                        camera: camera,
                        colors: context.colors,
                        hidden: widget.hidden,
                        marked: marked,
                        pale: widget.pale,
                        rtl: context.isArabic,
                        now: () => _now,
                        picture: _picture,
                      ),
                    ),
                  ),
                  // Names of the map keep away from the jobs that matter.
                  for (final job in board.jobs.values)
                    if (waits(job) && job.promise != PromiseLook.ok)
                      Positioned.fromRect(
                        rect: Rect.fromCircle(
                          center: camera.latLngToScreenOffset(LatLng(job.place.lat, job.place.lng)),
                          radius: 19,
                        ),
                        child: const IgnorePointer(child: KeepFree(round: true, child: SizedBox.expand())),
                      ),
                  if (marked != null)
                    ValueListenableBuilder(
                      valueListenable: _picture,
                      builder: (context, _, child) {
                        final at = _things(camera).where((thing) => thing.$1 == marked).firstOrNull?.$2;
                        if (at == null) return const SizedBox.shrink();
                        return CustomSingleChildLayout(
                          delegate: _TipPlace(at, widget.free),
                          child: IgnorePointer(child: child),
                        );
                      },
                      child: _Tip(board: board, vans: widget.vans, spot: marked),
                    ),
                ],
              ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  new({
    required this.board,
    required this.vans,
    required this.camera,
    required this.colors,
    required this.hidden,
    required this.marked,
    required this.pale,
    required this.rtl,
    required this.now,
    required Listenable picture,
  }) : super(repaint: picture);

  final DeskBoard board;
  final Vans vans;
  final MapCamera camera;
  final NidaColors colors;
  final Set<UnitActivity> hidden;
  final Spot? marked;
  final bool pale;
  final bool rtl;
  final DateTime Function() now;

  Offset _on(Place place) => camera.latLngToScreenOffset(LatLng(place.lat, place.lng));

  @override
  void paint(Canvas canvas, Size size) {
    final time = now();
    final seen = (Offset.zero & size).inflate(40);
    if (pale) canvas.saveLayer(null, Paint()..color = const Color(0xFF000000).withValues(alpha: .45));

    _way(canvas, size, time);
    final jobs = board.jobs.values.where(_BoardLayerState.waits).toList();
    void job(BookingBrief job) {
      final at = _on(job.place);
      if (seen.contains(at)) paintPlace(canvas, at, colors: colors, risk: job.promise);
    }

    jobs.where((it) => it.promise == PromiseLook.ok).forEach(job);
    for (final unit in board.units.values) {
      if (hidden.contains(unit.activity)) continue;
      final van = vans.of(unit.id, time);
      if (van == null) continue;
      final at = camera.latLngToScreenOffset(van.at);
      if (!seen.contains(at)) continue;
      final chosen = marked?.kind == SpotKind.unit && marked?.id == unit.id;
      paintUnit(
        canvas,
        at,
        colors: colors,
        look: unit.look,
        kind: unit.sign,
        heading: van.heading,
        radius: camera.zoom < 11 ? 9.2 : 11.5,
        halo: chosen,
        rtl: rtl,
      );
    }
    jobs.where((it) => it.promise == PromiseLook.risk).forEach(job);
    jobs.where((it) => it.promise == PromiseLook.late).forEach(job);
    for (final (_, place) in _BoardLayerState.calls(board)) {
      final at = _on(place);
      if (seen.contains(at)) paintPlace(canvas, at, colors: colors);
    }
    if (pale) canvas.restore();
  }

  /// Where the chosen unit is heading, or from where somebody comes to the chosen job.
  void _way(Canvas canvas, Size size, DateTime time) {
    final job = switch (marked) {
      (kind: SpotKind.job, :final id) => board.jobs[id],
      (kind: SpotKind.unit, :final id) => board.jobs[board.units[id]?.bookingId],
      _ => null,
    };
    final unit = job?.unit;
    if (job == null || unit == null || job.state != BookingState.enRoute) return;
    final van = vans.of(unit.id, time);
    if (van == null) return;
    WayPainter.small(
      points: [camera.latLngToScreenOffset(van.at), _on(job.place)],
      color: colors.ink,
      ground: colors.mapLand,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      board != old.board ||
      camera != old.camera ||
      colors != old.colors ||
      hidden != old.hidden ||
      marked != old.marked ||
      pale != old.pale ||
      rtl != old.rtl;
}

/// Next to its marker, on the side where there is room.
class _TipPlace extends SingleChildLayoutDelegate {
  const new(this.at, this.free);

  final Offset at;
  final EdgeInsets free;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => BoxConstraints.loose(const Size(260, 200));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final right = at.dx + 24;
    final x = right + child.width > size.width - free.right - 8 ? at.dx - 24 - child.width : right;
    final below = at.dy + 14;
    final y = below + child.height > size.height - free.bottom - 8 ? at.dy - 14 - child.height : below;
    return Offset(math.max(x, 8), math.max(y, 8));
  }

  @override
  bool shouldRelayout(_TipPlace old) => at != old.at || free != old.free;
}

/// Who that is, and what comes next.
class _Tip extends StatelessWidget {
  const new({required this.board, required this.vans, required this.spot});

  final DeskBoard board;
  final Vans vans;
  final Spot spot;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final (code, name, text) = switch (spot.kind) {
      SpotKind.unit => _unit(context),
      SpotKind.job => _job(context),
      SpotKind.talk => _talk(context),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.colors.sheet,
        borderRadius: BorderRadius.circular(18),
        boxShadow: context.colors.high,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                if (code != null)
                  TextSpan(
                    text: '\u2066$code\u2069 ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                TextSpan(text: name),
              ],
            ),
            style: type.body.copyWith(fontSize: 14.5, height: 1.35),
          ),
          if (text != null) Text(text, style: type.small.copyWith(color: context.colors.inkSoft)),
        ],
      ),
    );
  }

  (String?, String, String?) _unit(BuildContext context) {
    final unit = board.units[spot.id];
    if (unit == null) return (null, '', null);
    final job = board.jobs[unit.bookingId];
    final eta = vans.of(unit.id, clock.now())?.etaAt ?? job?.etaAt;
    final place = job == null ? null : context.placeOf(job.place);
    final text = switch (unit.activity) {
      UnitActivity.driving when eta != null && place != null => context.words.tipDriving(
        context.format.duration(_ahead(eta)),
        place,
      ),
      UnitActivity.atCustomer ||
      UnitActivity.offered when place != null => '${context.activityOf(unit.activity)}, $place',
      _ => context.activityOf(unit.activity),
    };
    return (unit.code, context.local(unit.name), text);
  }

  static Duration _ahead(DateTime eta) {
    final left = eta.difference(clock.now());
    return left < const Duration(minutes: 1) ? const Duration(minutes: 1) : left;
  }

  (String?, String, String?) _job(BuildContext context) {
    final job = board.jobs[spot.id];
    if (job == null) return (null, '', null);
    final unit = job.unit?.code;
    return (
      null,
      context.local(job.service.name),
      '${context.placeOf(job.place)}, ${unit == null ? context.words.riskNoUnit : '\u2066$unit\u2069'}',
    );
  }

  (String?, String, String?) _talk(BuildContext context) {
    final talk = board.talks[spot.id];
    if (talk == null) return (null, '', null);
    final last = talk.lastMessage;
    return (
      null,
      context.local(talk.customer.name),
      last == null ? null : context.saying(text: last.text, altText: last.altText, language: last.language).text,
    );
  }
}
