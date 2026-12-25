import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/desk_frame.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/board_map.dart';
import 'package:nida_app/features/desk/board/promises.dart';
import 'package:nida_app/features/desk/board/talks.dart';
import 'package:nida_app/features/desk/board/today.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/features/parts/in_order.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/board.dart';

/// What is burning, who can go, who is on the phone: the city with everything that happens in it.
class BoardPage extends ConsumerStatefulWidget {
  const new({super.key});

  /// From this width on both columns stand beside the map; below it there is one with two tabs.
  static const double bothColumns = 1240;

  @override
  ConsumerState<BoardPage> createState() => _BoardPageState();
}

class _BoardPageState extends ConsumerState<BoardPage> {
  /// So long after the live connection is lost the places of the units are not believed any more.
  static const _stale = Duration(seconds: 10);

  final Set<UnitActivity> _hidden = {UnitActivity.off};
  late final ValueNotifier<bool> _pale = ValueNotifier(false);
  Timer? _paling;
  late final Live _live = ref.read(liveProvider);

  @override
  void initState() {
    super.initState();
    _live.status.addListener(_watch);
    _watch();
  }

  @override
  void dispose() {
    _live.status.removeListener(_watch);
    _paling?.cancel();
    _pale.dispose();
    super.dispose();
  }

  void _watch() {
    if (_live.status.value != LiveStatus.lost) {
      _paling?.cancel();
      _paling = null;
      _pale.value = false;
    } else {
      _paling ??= Timer(_stale, () => _pale.value = true);
    }
  }

  void _toggle(UnitActivity activity) => setState(() {
    if (!_hidden.remove(activity)) _hidden.add(activity);
  });

  @override
  Widget build(BuildContext context) {
    final address = context.deskAddress;
    final open = spotOf(address);
    final filter = PromiseFilter.values.asNameMap()[address.queryParameters['filter']] ?? PromiseFilter.all;
    final talks = address.queryParameters['show'] == 'talks';
    final wide = context.isWide;
    return DeskTitle(
      context.words.navBoard,
      child: wide ? _wide(open, filter, talks: talks) : _phone(open, filter, address.queryParameters['show']),
    );
  }

  Widget _map({required DeskBoard? board, required EdgeInsets free, Spot? open, double attribution = 4}) =>
      ValueListenableBuilder(
        valueListenable: _pale,
        builder: (context, pale, _) => BoardMap(
          board: board,
          vans: ref.read(boardProvider.notifier).vans,
          free: free,
          open: open,
          hidden: _hidden,
          pale: pale,
          attribution: attribution,
          onOpen: context.openSpot,
        ),
      );

  Widget _promises(DeskBoard? board, PromiseFilter filter, Spot? open, {double bottom = 0}) => Promises(
    jobs: board?.jobs.values,
    filter: filter,
    onFilter: (filter) => context.ask({'filter': filter == PromiseFilter.all ? null : filter.name}),
    onOpen: (job) => context.openSpot((kind: SpotKind.job, id: job.id)),
    openId: open?.kind == SpotKind.job ? open!.id : null,
    bottom: bottom,
  );

  Widget _talks(DeskBoard? board, Spot? open, {bool legend = true}) => TalkingNow(
    board: board,
    legend: legend,
    onOpen: (talk) => context.openSpot((kind: SpotKind.talk, id: talk.id)),
    openId: open?.kind == SpotKind.talk ? open!.id : null,
  );

  Widget _wide(Spot? open, PromiseFilter filter, {required bool talks}) => LayoutBuilder(
    builder: (context, constraints) {
      final now = ref.watch(boardProvider);
      final board = now.board;
      final both = constraints.maxWidth >= BoardPage.bothColumns;
      const start = DeskFrame.railSpace;
      const edge = 14.0;
      const column = 334.0;
      final end = !both
          ? 0.0
          : open == null
          ? 372.0
          : SpotPanel.width;
      final first = both || open == null ? column : SpotPanel.width;
      final sides = EdgeInsetsDirectional.fromSTEB(
        start + (first + edge),
        106,
        both ? end + 2 * edge : edge,
        84,
      ).resolve(Directionality.of(context));

      if (board == null && now.failure != null) {
        return Stack(
          fit: StackFit.expand,
          children: [
            _map(board: null, free: sides),
            Center(
              child: SizedBox(
                width: 420,
                child: DeskColumn(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.x5),
                    child: FailureView(
                      now.failure!,
                      onTryAgain: () => unawaited(ref.read(boardProvider.notifier).load()),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }

      final panel = open == null ? null : SpotPanel(open);
      return PartsInOrder(
        child: Stack(
          fit: StackFit.expand,
          children: [
            InOrder(
              5,
              child: _map(board: board, free: sides, open: open),
            ),
            PositionedDirectional(
              start: both || open == null ? start : start + first + edge,
              end: both ? end + 2 * edge : edge,
              top: edge,
              child: InOrder(
                1,
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: TodayStrip(
                    today: board?.today,
                    onShow: (filter) => context.ask({
                      'filter': filter == PromiseFilter.all ? null : filter.name,
                      if (!both) 'show': null,
                    }),
                  ),
                ),
              ),
            ),
            if (both) ...[
              PositionedDirectional(
                start: start,
                top: 106,
                bottom: edge,
                width: column,
                child: InOrder(3, child: DeskColumn(child: _promises(board, filter, open))),
              ),
              PositionedDirectional(
                end: edge,
                top: edge,
                bottom: edge,
                width: end,
                child: InOrder(2, child: panel ?? DeskColumn(child: _talks(board, open))),
              ),
            ] else
              PositionedDirectional(
                start: start,
                top: open == null ? 106 : edge,
                bottom: edge,
                width: first,
                child: InOrder(
                  2,
                  child: panel ?? DeskColumn(child: _tabs(board, filter, open, talks: talks)),
                ),
              ),
            PositionedDirectional(
              start: start + first + edge,
              end: both ? end + 2 * edge : edge,
              bottom: 20,
              child: InOrder(
                4,
                child: Center(
                  child: UnitLegend(units: board?.units.values ?? const [], hidden: _hidden, onToggle: _toggle),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  /// One column with both lists behind two tabs. Somebody in danger stands above them, whichever one is open.
  Widget _tabs(DeskBoard? board, PromiseFilter filter, Spot? open, {required bool talks}) {
    final words = context.words;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: NTabs(
                flat: true,
                value: talks,
                onChanged: (talks) => context.ask({'show': talks ? 'talks' : null}),
                tabs: [NTab(false, words.navPromises), NTab(true, words.talkingNow)],
              ),
            ),
          ),
          if (!talks)
            DangerBoxes(
              board?.unanswered ?? const [],
              height: constraints.maxHeight * .5,
              onOpen: (talk) => context.openSpot((kind: SpotKind.talk, id: talk.id)),
            ),
          Expanded(child: talks ? _talks(board, open, legend: false) : _promises(board, filter, open)),
        ],
      ),
    );
  }

  Widget _phone(Spot? open, PromiseFilter filter, String? show) {
    final now = ref.watch(boardProvider);
    final board = now.board;
    if (open != null) return SpotPanel(open);
    if (board == null && now.failure != null) {
      return SafeArea(
        child: FailureView(now.failure!, onTryAgain: () => unawaited(ref.read(boardProvider.notifier).load())),
      );
    }
    if (show == 'promises' || show == 'talks') {
      return ColoredBox(
        color: context.colors.sheet,
        child: SafeArea(bottom: false, child: show == 'talks' ? _talks(board, open) : _promises(board, filter, open)),
      );
    }
    final danger = board?.emergencies.firstOrNull;
    return PartsInOrder(
      child: Stack(
        fit: StackFit.expand,
        children: [
          InOrder(
            3,
            child: _map(
              board: board,
              free: EdgeInsets.fromLTRB(24, 170, 24, danger == null ? 40 : 230),
              attribution: 4,
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            top: 0,
            child: InOrder(
              2,
              child: SafeArea(
                minimum: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DecoratedBox(
                          decoration: ShapeDecoration(
                            color: context.colors.sheet,
                            shape: const StadiumBorder(),
                            shadows: context.colors.low,
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: HomeMark(path: Paths.desk),
                          ),
                        ),
                        // There is no room for a title here. Screen readers look for one.
                        Semantics(
                          container: true,
                          header: true,
                          label: context.words.navBoard,
                          child: const SizedBox.square(dimension: 1),
                        ),
                        const Spacer(),
                        DeskMenu(builder: (context, open) => AccountButton(onPressed: open)),
                      ],
                    ),
                    const SizedBox(height: Space.x3),
                    TodayStrip(
                      today: board?.today,
                      short: true,
                      onShow: (filter) =>
                          context.ask({'show': 'promises', 'filter': filter == PromiseFilter.all ? null : filter.name}),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (danger != null)
            Positioned(
              left: 14,
              right: 14,
              bottom: 26,
              child: InOrder(
                1,
                child: DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: context.colors.high),
                  child: DangerBox(danger, onOpen: () => context.openSpot((kind: SpotKind.talk, id: danger.id))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
