import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/board_map.dart';
import 'package:nida_app/features/desk/board/unit_panel.dart';
import 'package:nida_app/features/desk/lists/list_parts.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';

/// All units, live: they are on the board anyway, so nothing is asked for here.
class UnitsPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final address = context.deskAddress;
    final ask = address.queryParameters;
    final kind = UnitKind.read(ask['kind']);
    final skill = Skill.read(ask['skill']);
    final activity = UnitActivity.read(ask['activity']);
    final text = (ask['q'] ?? '').trim();
    final needle = text.toLowerCase();
    final now = ref.watch(boardProvider);
    final all = now.board?.units.values;
    final open = spotOf(address);
    final filtered = ['kind', 'skill', 'activity'].any(ask.containsKey);
    void clear() => context.ask({'kind': null, 'skill': null, 'activity': null, 'q': null});

    final units = all
        ?.where(
          (unit) =>
              (kind == UnitKind.other || unit.kind == kind) &&
              (skill == Skill.other || unit.skills.contains(skill)) &&
              (activity == UnitActivity.other || unit.activity == activity) &&
              (needle.isEmpty ||
                  [
                    unit.code,
                    unit.name.en,
                    unit.name.ar,
                    unit.plate,
                    unit.phone ?? '',
                  ].any((it) => it.toLowerCase().contains(needle))),
        )
        .toList();
    units?.sort((a, b) => a.code.compareTo(b.code));

    return DeskSheet(
      title: words.navUnits,
      subtitle: units == null ? null : words.total(context.format.number(units.length)),
      under: ListFilters(
        search: ListSearch(text: text, label: words.searchUnits, onChanged: (text) => context.askQuietly({'q': text})),
        onClear: filtered ? clear : null,
        filters: [
          FilterMenu<UnitActivity>(
            label: words.columnActivity,
            value: activity == UnitActivity.other ? null : activity,
            choices: UnitActivity.values.where((it) => it != UnitActivity.other).toList(),
            nameOf: context.activityOf,
            onChanged: (it) => context.ask({'activity': it?.code}),
          ),
          FilterMenu<UnitKind>(
            label: words.columnKind,
            value: kind == UnitKind.other ? null : kind,
            choices: UnitKind.values.where((it) => it != UnitKind.other).toList(),
            nameOf: context.unitKindOf,
            onChanged: (it) => context.ask({'kind': it?.code}),
          ),
          FilterMenu<Skill>(
            label: words.columnSkills,
            value: skill == Skill.other ? null : skill,
            choices: Skill.values.where((it) => it != Skill.other).toList(),
            nameOf: context.skillOf,
            onChanged: (it) => context.ask({'skill': it?.code}),
          ),
        ],
      ),
      child: units == null
          ? now.failure != null
                ? PageFailure(now.failure!, again: ref.read(boardProvider.notifier).load)
                : NBones(label: words.loading, child: const ListBones())
          : units.isEmpty
          ? ListEmpty(text: text, filtered: filtered, empty: words.boardAllWell, onClear: clear)
          : _Rows(units, open: open),
    );
  }
}

class _Rows extends StatelessWidget {
  const new(this.units, {required this.open});

  final List<Unit> units;
  final Spot? open;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final small = context.type.small;
    void show(Unit unit) => context.openSpot((kind: SpotKind.unit, id: unit.id));
    // Most units are off at any time: that is said quietly.
    Widget doing(Unit unit) => unit.activity == UnitActivity.off
        ? Text(context.activityOf(unit.activity), style: small.copyWith(color: context.colors.inkSoft))
        : NBadge(context.activityOf(unit.activity));
    String shift(Unit unit) =>
        unit.shiftStart == null || unit.shiftEnd == null ? '–' : format.window24(unit.shiftStart!, unit.shiftEnd!);

    return ListRows<Unit>(
      label: words.navUnits,
      rows: units,
      onOpen: show,
      isOpen: (unit) => open?.id == unit.id,
      columns: (width) => [
        NColumn(words.columnNumber, width: 84, cell: (context, unit) => Ltr(unit.code, style: context.type.strong)),
        NColumn(words.columnName, flex: 2, cell: (context, unit) => Text(context.local(unit.name), style: small)),
        if (width > 860)
          NColumn(
            words.columnKind,
            flex: 2,
            cell: (context, unit) =>
                Text(context.unitKindOf(unit.kind), style: small.copyWith(color: context.colors.inkSoft)),
          ),
        NColumn(
          words.columnSkills,
          flex: 3,
          cell: (context, unit) => Text(
            unit.skills.map(context.skillOf).join(context.comma),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: small.copyWith(color: context.colors.inkSoft),
          ),
        ),
        NColumn(words.columnActivity, width: 108, cell: (context, unit) => doing(unit)),
        NColumn(
          words.columnJobsToday,
          width: 84,
          figures: true,
          cell: (context, unit) => Text(format.number(unit.jobsToday), style: small.tabular),
        ),
        if (width > 980)
          NColumn(words.columnShift, width: 124, cell: (context, unit) => Text(shift(unit), style: small.tabular)),
        NColumn(words.onDuty, width: 72, cell: (context, unit) => DutySwitch(unit)),
      ],
      row: (context, unit) => NRow(
        leading: NPic(iconOfUnit(unit.kind), size: 44),
        title: '\u2066${unit.code}\u2069 ${context.local(unit.name)}',
        subtitle:
            '${unit.skills.map(context.skillOf).join(context.comma)}\n'
            '${words.jobsCount(unit.jobsToday, format.number(unit.jobsToday))}, ${shift(unit)}',
        trailing: doing(unit),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: Space.x3),
        onPressed: () => show(unit),
      ),
    );
  }
}

/// Works, or does not. Switching it off asks why and until when.
class DutySwitch extends ConsumerStatefulWidget {
  const new(this.unit, {super.key});

  final Unit unit;

  @override
  ConsumerState<DutySwitch> createState() => _DutySwitchState();
}

class _DutySwitchState extends ConsumerState<DutySwitch> with Doing {
  Future<void> _turn(bool on) async {
    final unit = widget.unit;
    final body = on ? const SetDutyRequest(offUntil: null) : await askOffDuty(context);
    if (body == null) return;
    DutyChange? change;
    await act('duty', () async => change = await ref.read(apiProvider).setDuty(id: unit.id, body: body));
    if (!mounted) return;
    final words = context.words;
    final format = context.format;
    if (change case final change?) {
      ref.read(boardProvider.notifier).unitChanged(change.unit);
      if (change.withoutUnit.isNotEmpty) {
        showNToast(context, words.jobsWithoutUnit(change.withoutUnit.length, format.number(change.withoutUnit.length)));
      } else if (change.moved > 0) {
        showNToast(context, words.jobsMoved(change.moved, format.number(change.moved)));
      }
    } else if (failure case final failure?) {
      showNToast(context, context.explain(failure), icon: NIcons.warning);
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${widget.unit.code}, ${context.words.onDuty}',
    child: Switch(value: widget.unit.duty == UnitDuty.on, onChanged: doing == null ? _turn : null),
  );
}
