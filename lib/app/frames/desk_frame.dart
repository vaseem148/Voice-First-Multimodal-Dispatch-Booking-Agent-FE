import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/frames/desk_alarm.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/in_order.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';

typedef _DeskLink = ({String label, NIconData icon, String path});

/// What stands around the pages of the staff: a rail at the start in wide windows, a bar at the bottom edge on phones. On the board the rail floats over the map; the page
/// keeps [railSpace] free for it.
class DeskFrame extends ConsumerWidget {
  const new({required this.path, required this.child, super.key});

  final String path;
  final Widget child;

  /// How much room the rail takes at the start edge, with its margins.
  static const double railSpace = 14 + Sizes.rail + 14;
  static const double tabsHeight = 74;

  /// Where a page begins that is not the board: how far from the rail or from the edge of a phone, how far from above, and with which title.
  static double sideOf(BuildContext context) => context.isWide ? 34 : Space.phone;
  static double topOf(BuildContext context) => context.isWide ? 30 : 18;
  static TextStyle titleOf(BuildContext context) => context.type.hero.copyWith(fontSize: context.isWide ? 30 : 27);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final admin = ref.watch(sessionProvider)?.role == Role.admin;
    final pages = <_DeskLink>[
      (label: words.navBoard, icon: NIcons.map, path: Paths.desk),
      (label: words.navPlan, icon: NIcons.route, path: Paths.deskPlan),
      (label: words.navTalks, icon: NIcons.chats, path: Paths.deskConversations),
      (label: words.navJobs, icon: NIcons.calendar, path: Paths.deskBookings),
      (label: words.navUnits, icon: NIcons.van, path: Paths.deskUnits),
      (label: words.navFigures, icon: NIcons.chart, path: Paths.deskFigures),
      if (admin) ...[
        (label: words.navPrices, icon: NIcons.price, path: Paths.deskServices),
        (label: words.navPeople, icon: NIcons.users, path: Paths.deskPeople),
        (label: words.navActivity, icon: NIcons.history, path: Paths.deskActivity),
      ],
    ];
    final board = path == Paths.desk;
    // On these pages the map is the ground, and the rail floats over it.
    final onMap = context.isWide && (board || path == Paths.deskPlan);
    final child = DeskAlarm(bar: !board, start: onMap ? railSpace : 14, child: this.child);
    if (context.isWide) {
      return Scaffold(
        backgroundColor: context.colors.land,
        body: PartsInOrder(
          child: Stack(
            fit: StackFit.expand,
            children: [
              InOrder(
                2,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: onMap ? 0 : railSpace),
                  child: child,
                ),
              ),
              PositionedDirectional(
                start: 14,
                top: 14,
                bottom: 14,
                width: Sizes.rail,
                child: InOrder(
                  1,
                  child: _Rail(pages: pages, path: path),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return NToastLift(
      height: tabsHeight,
      child: Scaffold(
        backgroundColor: context.colors.land,
        body: child,
        bottomNavigationBar: _Tabs(pages: pages, path: path),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const new({required this.pages, required this.path});

  final List<_DeskLink> pages;
  final String path;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.sheet,
        borderRadius: BorderRadius.circular(Radii.card),
        boxShadow: colors.high,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.x3),
        child: Column(
          children: [
            const HomeMark(path: Paths.desk, size: 38, word: false),
            const SizedBox(height: Space.x2),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final page in pages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.x1),
                        child: _RailLink(page, here: page.path == path),
                      ),
                  ],
                ),
              ),
            ),
            const _Colleagues(),
            const LookButton(look: RoundLook.flat),
            DeskMenu(
              pages: [(label: context.words.navSimulator, icon: NIcons.device, path: Paths.deskSimulator)],
              builder: (context, open) => AccountButton(onPressed: open, raised: false),
            ),
          ],
        ),
      ),
    );
  }
}

/// The menu of the staff: with the tone that an emergency makes.
class DeskMenu extends ConsumerWidget {
  const new({required this.builder, this.pages = const [], super.key});

  final Widget Function(BuildContext context, VoidCallback open) builder;
  final List<({String label, NIconData icon, String path})> pages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(soundProvider);
    return FrameMenu(
      pages: pages,
      extra: [
        NMenuItem(
          on ? context.words.alertToneOff : context.words.alertToneOn,
          icon: on ? NIcons.soundOff : NIcons.bell,
          onPressed: ref.read(soundProvider.notifier).toggle,
        ),
      ],
      builder: builder,
    );
  }
}

/// How many dispatchers look at the board now, when there is more than one.
class _Colleagues extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final here = ref.watch(boardProvider.select((now) => now.board?.online.dispatchers ?? 0));
    if (here < 2) return const SizedBox.shrink();
    final number = context.format.number(here);
    final colors = context.colors;
    return Tooltip(
      message: context.words.colleaguesHere(here, number),
      child: Padding(
        padding: const EdgeInsets.only(top: Space.x2, bottom: Space.x1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            NIcon(NIcons.users, size: 18, color: colors.inkSoft),
            const SizedBox(width: 5),
            Text(
              number,
              style: context.type.small.copyWith(fontWeight: FontWeight.w600, color: colors.inkSoft).tabular,
            ),
          ],
        ),
      ),
    );
  }
}

class _RailLink extends StatelessWidget {
  const new(this.page, {required this.here});

  final _DeskLink page;
  final bool here;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: () => context.open(page.path),
    link: true,
    selected: here,
    radius: 18,
    builder: (context, state) {
      final colors = context.colors;
      return AnimatedContainer(
        duration: Motion.quick,
        width: 68,
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: here ? colors.ink : colors.ink.withValues(alpha: state.hovered ? .06 : 0),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NIcon(
              page.icon,
              color: here ? colors.onInk : colors.inkSoft,
              tint: here ? colors.onInk.withValues(alpha: .26) : null,
            ),
            const SizedBox(height: 3),
            Text(
              page.label,
              maxLines: 1,
              // The rail does not grow with the text; the pages do.
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.1),
              style: context.type.tiny.copyWith(
                fontSize: context.isArabic ? 11 : 11.5,
                height: 1.25,
                color: here ? colors.onInk : colors.inkSoft,
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// On phones: map, promises, talks and everything else. The first three are the board, seen from three sides.
class _Tabs extends ConsumerWidget {
  const new({required this.pages, required this.path});

  final List<_DeskLink> pages;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final colors = context.colors;
    // Who is late and who needs a person: these numbers ask for somebody.
    final (late, need) = ref.watch(
      boardProvider.select((now) {
        final board = now.board;
        if (board == null) return (0, 0);
        return (
          board.jobs.values.where((job) => job.risk?.level == RiskLevel.late).length,
          board.talks.values
              .where(
                (talk) =>
                    talk.handler != ConversationHandler.dispatcher &&
                    (talk.needsHuman || talk.safety.state == SafetyState.emergency),
              )
              .length,
        );
      }),
    );
    final show = path == Paths.desk ? (context.location.queryParameters['show'] ?? '') : null;
    final first = [
      (label: words.navMap, icon: NIcons.map, show: '', count: 0),
      (label: words.navPromises, icon: NIcons.timer, show: 'promises', count: late),
      (label: words.navTalks, icon: NIcons.chats, show: 'talks', count: need),
    ];
    // The board is there already; the full lists of its three sides are behind "more".
    final others = pages.where((page) => page.path != Paths.desk).toList();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.card)),
        boxShadow: colors.high,
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: DeskFrame.tabsHeight,
          child: Row(
            children: [
              for (final tab in first)
                Expanded(
                  child: _TabLink(
                    icon: tab.icon,
                    label: tab.label,
                    here: show == tab.show,
                    count: tab.count,
                    onPressed: () => context.open(tab.show.isEmpty ? Paths.desk : '${Paths.desk}?show=${tab.show}'),
                  ),
                ),
              Expanded(
                child: DeskMenu(
                  pages: [...others, (label: words.navSimulator, icon: NIcons.device, path: Paths.deskSimulator)],
                  builder: (context, open) => _TabLink(
                    icon: NIcons.menu,
                    label: words.more,
                    here: others.any((page) => page.path == path) || path == Paths.deskSimulator,
                    onPressed: open,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabLink extends StatelessWidget {
  const new({required this.icon, required this.label, required this.here, required this.onPressed, this.count = 0});

  final NIconData icon;
  final String label;
  final bool here;
  final VoidCallback onPressed;

  /// So many things behind it ask for somebody.
  final int count;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    selected: here,
    label: count == 0 ? label : '$label, ${context.format.number(count)}',
    radius: 18,
    builder: (context, state) {
      final colors = context.colors;
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: Motion.quick,
                width: 60,
                height: 34,
                alignment: Alignment.center,
                decoration: ShapeDecoration(shape: const StadiumBorder(), color: here ? colors.ink : null),
                child: NIcon(
                  icon,
                  color: here ? colors.onInk : colors.inkSoft,
                  tint: here ? colors.onInk.withValues(alpha: .26) : null,
                ),
              ),
              if (count > 0)
                PositionedDirectional(
                  top: -2,
                  end: 4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: ShapeDecoration(shape: const StadiumBorder(), color: colors.badField),
                    child: Text(
                      context.format.number(count),
                      textScaler: TextScaler.noScaling,
                      style: context.type.tiny.copyWith(fontSize: 11.5, height: 1.1, color: colors.onBad).tabular,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
            style: context.type.tiny.copyWith(fontSize: 12, height: 1.25, color: here ? colors.ink : colors.inkSoft),
          ),
        ],
      );
    },
  );
}
