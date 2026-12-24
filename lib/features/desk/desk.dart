import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/pages/nobody_page.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/admin/activity_page.dart';
import 'package:nida_app/features/desk/admin/people_page.dart';
import 'package:nida_app/features/desk/admin/prices_page.dart';
import 'package:nida_app/features/desk/board/board_page.dart';
import 'package:nida_app/features/desk/figures/figures_page.dart';
import 'package:nida_app/features/desk/lists/bookings_page.dart';
import 'package:nida_app/features/desk/lists/talks_page.dart';
import 'package:nida_app/features/desk/lists/units_page.dart';
import 'package:nida_app/features/desk/plan/plan_page.dart';
import 'package:nida_app/features/desk/simulator_page.dart';
import 'package:nida_app/features/desk/spot_panel.dart';

/// The pages of dispatchers and administrators. The router loads this library when the first of them is opened: nothing else may import it.
class DeskPage extends StatelessWidget {
  const new(this.path, {super.key});

  final String path;

  @override
  Widget build(BuildContext context) {
    if (path == Paths.desk) return const BoardPage();
    final page = switch (path) {
      Paths.deskPlan => const PlanPage(),
      Paths.deskConversations => const TalksPage(),
      Paths.deskBookings => const BookingsPage(),
      Paths.deskUnits => const UnitsPage(),
      Paths.deskFigures => const FiguresPage(),
      Paths.deskServices => const PricesPage(),
      Paths.deskPeople => const PeoplePage(),
      Paths.deskActivity => const ActivityListPage(),
      Paths.deskSimulator => const SimulatorPage(),
      _ => const NobodyPage(),
    };
    return _WithPanel(child: page);
  }
}

/// A list with the panel of the row that was opened: beside it in wide windows, instead of it on a phone.
class _WithPanel extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final open = spotOf(context.deskAddress);
    if (open != null && !context.isWide) return SpotPanel(open);
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (open != null)
          PositionedDirectional(end: 14, top: 14, bottom: 14, width: SpotPanel.width, child: SpotPanel(open)),
      ],
    );
  }
}
