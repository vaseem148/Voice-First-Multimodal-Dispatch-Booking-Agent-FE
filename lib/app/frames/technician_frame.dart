import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/jobs/job_watch.dart';
import 'package:nida_app/l10n/words.dart';

/// What stands around the pages of a technician: made for one hand, the sun and gloves.
///
/// Phone: a bar with the way home and the menu; one job is a map from the upper edge down, and only the way back floats over it. Wide: the day is a panel at the
/// start edge and the job lies beside it on the map. The bar is the head of that panel, so the page leaves [barHeight] free at the top of it.
class TechnicianFrame extends StatelessWidget {
  const new({required this.path, required this.child, super.key});

  final String path;
  final Widget child;

  static const double barHeight = 66;

  /// The panel with the day in a wide window: this wide, [Space.x4] away from the edges.
  static const double dayWidth = 400;

  @override
  Widget build(BuildContext context) {
    final oneJob = path.startsWith('${Paths.jobs}/');
    final Widget body;
    if (context.isWide && (oneJob || path == Paths.jobs)) {
      body = Stack(
        fit: StackFit.expand,
        children: [
          child,
          const PositionedDirectional(
            start: Space.x4,
            top: Space.x4,
            width: dayWidth,
            height: barHeight,
            child: _Bar(),
          ),
        ],
      );
    } else if (oneJob) {
      body = Stack(
        fit: StackFit.expand,
        children: [
          child,
          const SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: Padding(padding: EdgeInsets.all(Space.x3), child: _Back()),
            ),
          ),
        ],
      );
    } else {
      body = Column(
        children: [
          SafeArea(
            bottom: false,
            child: SizedBox(
              height: barHeight,
              child: _Bar(back: path != Paths.jobs && !context.isWide),
            ),
          ),
          Expanded(child: child),
        ],
      );
    }
    return Scaffold(
      backgroundColor: context.colors.land,
      body: JobWatch(path: path, child: body),
    );
  }
}

class _Bar extends StatelessWidget {
  const new({this.back = false});

  /// The way back stands where the logo stands on the first page.
  final bool back;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: Space.phone, end: Space.x3),
    child: Row(
      children: [
        if (back) const _Back() else HomeMark(path: Paths.jobs, size: context.isWide ? 30 : 27),
        const SizedBox(width: Space.x2),
        const Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FittedBox(fit: BoxFit.scaleDown, child: DutyBadge()),
          ),
        ),
        const LookButton(look: RoundLook.flat),
        FrameMenu(builder: (context, open) => AccountButton(onPressed: open, raised: false)),
      ],
    ),
  );
}

class _Back extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => NRound(
    NIcons.arrowBack,
    label: context.words.back,
    look: RoundLook.sheet,
    onPressed: () => context.canPop() ? context.pop() : context.open(Paths.jobs),
  );
}
