import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/nida_map.dart';

/// Where a unit begins its day.
typedef Start = ({LatLng at, UnitSign sign});

/// The jobs that a plan gives to somebody else, each with steps from where its new unit begins the day.
class PlanMap extends StatefulWidget {
  const new({
    required this.plan,
    required this.starts,
    required this.labels,
    required this.free,
    this.marked,
    this.attribution = 4,
    super.key,
  });

  final Plan? plan;

  /// By the id of the unit.
  final Map<String, Start> starts;
  final List<MapLabel> labels;

  /// How much of each side lies below panels.
  final EdgeInsets free;

  /// The job that somebody is looking at in the list.
  final String? marked;
  final double attribution;

  @override
  State<PlanMap> createState() => _PlanMapState();
}

class _PlanMapState extends State<PlanMap> {
  final _controller = MapController();

  /// The part of the city in which almost everything happens.
  static final _city = LatLngBounds(const LatLng(24.985, 55.115), const LatLng(25.285, 55.43));

  @override
  void didUpdateWidget(PlanMap old) {
    super.didUpdateWidget(old);
    final plan = widget.plan;
    if (plan == null || plan.fingerprint == old.plan?.fingerprint || plan.changes.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.fitCamera(_all(plan));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  CameraFit _all(Plan plan) => CameraFit.coordinates(
    coordinates: [
      for (final change in plan.changes) ...[
        LatLng(change.booking.place.lat, change.booking.place.lng),
        ?widget.starts[change.toUnit.id]?.at,
      ],
    ],
    padding: widget.free + const EdgeInsets.all(36),
    maxZoom: 13,
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.words.planMap,
    container: true,
    child: NidaMap(
      center: _city.center,
      controller: _controller,
      fit: switch (widget.plan) {
        final plan? when plan.changes.isNotEmpty => _all(plan),
        _ => CameraFit.bounds(bounds: _city, padding: widget.free, minZoom: 10, maxZoom: 13),
      },
      labels: widget.labels,
      attribution: EdgeInsets.only(
        left: widget.free.left + Space.x2,
        right: widget.free.right + Space.x2,
        bottom: widget.attribution,
      ),
      layers: [if (widget.plan case final plan?) _Changes(plan: plan, starts: widget.starts, marked: widget.marked)],
    ),
  );
}

class _Changes extends StatelessWidget {
  const new({required this.plan, required this.starts, required this.marked});

  final Plan plan;
  final Map<String, Start> starts;
  final String? marked;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _ChangesPainter(
          plan: plan,
          starts: starts,
          marked: marked,
          camera: MapCamera.of(context),
          colors: context.colors,
          rtl: context.isArabic,
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _ChangesPainter extends CustomPainter {
  const new({
    required this.plan,
    required this.starts,
    required this.marked,
    required this.camera,
    required this.colors,
    required this.rtl,
  });

  final Plan plan;
  final Map<String, Start> starts;
  final String? marked;
  final MapCamera camera;
  final NidaColors colors;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    Offset on(double lat, double lng) => camera.latLngToScreenOffset(LatLng(lat, lng));
    final one = plan.changes.where((change) => change.booking.id == marked).firstOrNull;

    void way(PlanChange change, Color color) {
      final start = starts[change.toUnit.id];
      if (start == null) return;
      WayPainter.small(
        points: [camera.latLngToScreenOffset(start.at), on(change.booking.place.lat, change.booking.place.lng)],
        color: color,
        ground: colors.mapLand,
      ).paint(canvas, size);
    }

    // The way of the job that somebody looks at stands out, the others step back.
    for (final change in plan.changes) {
      if (change != one) way(change, colors.ink.withValues(alpha: one == null ? .5 : .16));
    }
    if (one != null) way(one, colors.seaDeep);

    for (final job in plan.withoutUnit) {
      paintPlace(canvas, on(job.place.lat, job.place.lng), colors: colors, risk: PromiseLook.late);
    }
    for (final change in plan.changes) {
      paintPlace(
        canvas,
        on(change.booking.place.lat, change.booking.place.lng),
        colors: colors,
        risk: change == one ? PromiseLook.risk : PromiseLook.ok,
      );
    }
    // Many units begin at the same hub: one sign is enough for all of them.
    final seen = <LatLng>{};
    for (final change in [?one, ...plan.changes]) {
      final start = starts[change.toUnit.id];
      if (start == null || !seen.add(start.at)) continue;
      paintUnit(
        canvas,
        camera.latLngToScreenOffset(start.at),
        colors: colors,
        look: UnitLook.free,
        kind: start.sign,
        halo: change == one,
        rtl: rtl,
      );
    }
  }

  @override
  bool shouldRepaint(_ChangesPainter old) =>
      plan != old.plan ||
      starts != old.starts ||
      marked != old.marked ||
      camera != old.camera ||
      colors != old.colors ||
      rtl != old.rtl;
}
