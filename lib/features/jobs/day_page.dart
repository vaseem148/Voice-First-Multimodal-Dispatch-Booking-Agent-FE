import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/frames/technician_frame.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/jobs/day_map.dart';
import 'package:nida_app/features/jobs/day_panel.dart';
import 'package:nida_app/state/my_day.dart';

/// What a technician has to do: today, and on the days before and after.
class DayPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!context.isWide) return const DayPanel();
    final day = ref.watch(jobsOfDayProvider(ref.watch(chosenDayProvider))).value;
    const start = TechnicianFrame.dayWidth + Space.x4;
    return ColoredBox(
      color: context.colors.mapLand,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (day != null)
            DayMap(
              unit: day.unit,
              places: [
                for (final job in [...day.offers, ...day.open]) job.booking.place,
              ],
              room: const EdgeInsetsDirectional.only(start: start).resolve(Directionality.of(context)),
              attribution: const EdgeInsetsDirectional.fromSTEB(
                start + Space.x4,
                0,
                Space.x4,
                Space.x3,
              ).resolve(Directionality.of(context)),
            ),
          const DaySide(),
        ],
      ),
    );
  }
}

/// The day as the panel of a wide window. The bar of the frame lies over its head.
class DaySide extends StatelessWidget {
  const new({this.selected, super.key});

  final String? selected;

  @override
  Widget build(BuildContext context) => PositionedDirectional(
    start: Space.x4,
    top: Space.x4,
    bottom: Space.x4,
    width: TechnicianFrame.dayWidth,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.sheet,
        borderRadius: BorderRadius.circular(Radii.sheet),
        boxShadow: context.colors.high,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: TechnicianFrame.barHeight),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Radii.sheet)),
          child: DayPanel(selected: selected, isPanel: true),
        ),
      ),
    ),
  );
}
