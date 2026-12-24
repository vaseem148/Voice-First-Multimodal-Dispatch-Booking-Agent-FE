import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/board_map.dart';
import 'package:nida_app/features/desk/lists/list_parts.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_lists.dart';
import 'package:nida_app/state/merge.dart';
import 'package:nida_app/state/places.dart';

/// Every booking that there ever was, with everything that one can look for in the address.
class BookingsPage extends ConsumerWidget {
  const new({super.key});

  static const _keys = ['state', 'day', 'category', 'area', 'by', 'q', 'sort', 'page'];

  static BookingQuery queryOf(Uri address) {
    final ask = address.queryParameters;
    final state = BookingState.read(ask['state']);
    final category = Category.read(ask['category']);
    return (
      state: state == BookingState.other ? null : state,
      days: Days.values.asNameMap()[ask['day']],
      category: category == Category.other ? null : category,
      area: ask['area'],
      unit: ask['by'],
      text: ask['q'] ?? '',
      sort: switch (ask['sort']) {
        'oldest' => ListBookingsSort.windowAsc,
        'due' => ListBookingsSort.dueAsc,
        _ => null,
      },
      page: int.tryParse(ask['page'] ?? '') ?? 1,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    final address = context.deskAddress;
    final query = queryOf(address);
    final list = ref.watch(deskBookingsProvider(query));
    final units = ref.watch(boardProvider.select((now) => now.board?.units.values.toList())) ?? const <Unit>[];
    final areas = ref.watch(placesProvider).value?.areas ?? const <Area>[];
    final open = spotOf(address);
    final filtered = ['state', 'day', 'category', 'area', 'by'].any(address.queryParameters.containsKey);

    // Another filter begins at the first page again.
    void ask(String key, String? value) => context.ask({key: value, 'page': null});
    void clear() => context.ask({for (final key in _keys) key: null});

    return DeskSheet(
      title: words.navJobs,
      subtitle: list.value == null ? null : words.total(format.number(list.value!.total)),
      under: ListFilters(
        search: ListSearch(
          text: query.text,
          label: words.searchBookings,
          onChanged: (text) => context.askQuietly({'q': text, 'page': null}),
        ),
        onClear: filtered ? clear : null,
        filters: [
          FilterMenu<BookingState>(
            label: words.columnState,
            value: query.state,
            choices: BookingState.values.where((state) => state != BookingState.other).toList(),
            nameOf: context.jobState,
            onChanged: (state) => ask('state', state?.code),
          ),
          FilterMenu<Days>(
            label: words.columnWhen,
            value: query.days,
            choices: Days.values,
            nameOf: (days) => switch (days) {
              Days.today => words.today,
              Days.tomorrow => words.tomorrow,
              Days.yesterday => words.yesterday,
              Days.last => words.lastDays(7, format.number(7)),
              Days.next => words.nextDays(7, format.number(7)),
            },
            onChanged: (days) => ask('day', days?.name),
          ),
          FilterMenu<Category>(
            label: words.columnService,
            value: query.category,
            choices: Category.values.where((category) => category != Category.other).toList(),
            nameOf: context.categoryOf,
            onChanged: (category) => ask('category', category?.code),
          ),
          if (areas.isNotEmpty)
            FilterMenu<Area>(
              label: words.columnPlace,
              value: areas.where((area) => area.id == query.area).firstOrNull,
              choices: [...areas]..sort((a, b) => context.local(a.name).compareTo(context.local(b.name))),
              nameOf: (area) => context.local(area.name),
              onChanged: (area) => ask('area', area?.id),
            ),
          if (units.isNotEmpty)
            FilterMenu<Unit>(
              label: words.columnUnit,
              value: units.where((unit) => unit.id == query.unit).firstOrNull,
              choices: [...units]..sort((a, b) => a.code.compareTo(b.code)),
              nameOf: (unit) => '\u2066${unit.code}\u2069 ${context.local(unit.name)}',
              onChanged: (unit) => ask('by', unit?.id),
            ),
          NMenu(
            title: words.sortedBy,
            items: [
              for (final (key, name) in [
                (null, words.sortNewest),
                ('oldest', words.sortOldest),
                ('due', words.sortDue),
              ])
                NMenuItem(
                  name,
                  icon: address.queryParameters['sort'] == key ? NIcons.check : null,
                  onPressed: () => ask('sort', key),
                ),
            ],
            builder: (context, open) => NChip(
              switch (query.sort) {
                ListBookingsSort.windowAsc => words.sortOldest,
                ListBookingsSort.dueAsc => words.sortDue,
                _ => words.sortNewest,
              },
              icon: NIcons.sort,
              flat: true,
              onPressed: open,
            ),
          ),
        ],
      ),
      child: Loaded<BookingPage>(
        value: list,
        again: () => ref.invalidate(deskBookingsProvider(query)),
        bones: const ListBones(),
        builder: (context, page, {required fresh}) => page.items.isEmpty
            ? ListEmpty(text: query.text, filtered: filtered, empty: words.bookingsNone, onClear: clear)
            : AnimatedOpacity(
                opacity: fresh ? 1 : .55,
                duration: Motion.quick,
                child: Column(
                  children: [
                    _Rows(page.items, open: open),
                    Pager(
                      page: page.page,
                      total: page.total,
                      rows: page.limit,
                      onPage: (page) => context.ask({'page': page == 1 ? null : '$page'}),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Rows extends ConsumerWidget {
  const new(this.jobs, {required this.open});

  final List<BookingBrief> jobs;
  final Spot? open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    // What still runs is on the board, and there it changes by itself.
    final live = ref.watch(boardProvider.select((now) => now.board?.jobs)) ?? const <String, BookingBrief>{};
    final rows = [for (final job in jobs) newer(live[job.id], job)];
    final small = context.type.small;

    String when(BookingBrief job) => '${format.dayShort(job.windowStart)} ${format.time24(job.windowStart)}';
    void show(BookingBrief job) => context.openSpot((kind: SpotKind.job, id: job.id));

    return ListRows<BookingBrief>(
      label: words.navJobs,
      rows: rows,
      onOpen: show,
      isOpen: (job) => open?.id == job.id,
      columns: (width) => [
        NColumn(words.columnNumber, width: 96, cell: (_, job) => Ltr(job.code, style: context.type.strong)),
        NColumn(words.columnState, width: 128, cell: (context, job) => StateBadge(job.state)),
        NColumn(words.columnService, flex: 3, cell: (context, job) => _Cut(context.local(job.service.name))),
        NColumn(words.columnPlace, flex: 3, cell: (context, job) => _Cut(context.placeOf(job.place), soft: true)),
        if (width > 860)
          NColumn(words.columnCustomer, flex: 2, cell: (context, job) => _Cut(context.local(job.customerName))),
        NColumn(words.columnWhen, width: 122, cell: (context, job) => Text(when(job), style: small.tabular)),
        NColumn(
          words.columnUnit,
          width: 78,
          cell: (context, job) => job.unit == null
              ? Text('–', style: small)
              : Ltr(job.unit!.code, style: small.copyWith(fontWeight: FontWeight.w600)),
        ),
        if (width > 980)
          NColumn(
            words.columnPrice,
            width: 86,
            figures: true,
            cell: (context, job) => Text(format.money(job.totalFils), style: small.tabular),
          ),
        if (width > 1100) NColumn(words.columnRisk, width: 96, cell: (context, job) => _Promise(job)),
      ],
      row: (context, job) => _PhoneRow(job, when: when(job), onOpen: () => show(job)),
    );
  }
}

/// The state of a job in one colour for "well", one for "not" and none for everything that still runs.
class StateBadge extends StatelessWidget {
  const new(this.state, {super.key});

  final BookingState state;

  @override
  Widget build(BuildContext context) => NBadge(
    context.jobState(state),
    look: switch (state) {
      BookingState.done => BadgeLook.good,
      BookingState.notDone || BookingState.cancelled => BadgeLook.bad,
      BookingState.confirmed => BadgeLook.warn,
      _ => BadgeLook.plain,
    },
  );
}

class _Cut extends StatelessWidget {
  const new(this.text, {this.soft = false});

  final String text;
  final bool soft;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.type.small.copyWith(
      fontSize: 14.5,
      fontWeight: soft ? null : FontWeight.w600,
      color: soft ? context.colors.inkSoft : context.colors.ink,
    ),
  );
}

class _Promise extends StatelessWidget {
  const new(this.job);

  final BookingBrief job;

  @override
  Widget build(BuildContext context) => switch (job.risk == null ? null : job.promise) {
    PromiseLook.late => NBadge.bad(context.words.riskLate),
    PromiseLook.risk => NBadge.warn(context.words.riskAtRisk, icon: NIcons.timer),
    PromiseLook.ok => Text(context.words.riskOnTime, style: context.type.small.copyWith(color: context.colors.inkSoft)),
    null => const SizedBox.shrink(),
  };
}

class _PhoneRow extends StatelessWidget {
  const new(this.job, {required this.when, required this.onOpen});

  final BookingBrief job;
  final String when;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final soft = type.small.copyWith(color: context.colors.inkSoft);
    return Pressable(
      onPressed: onOpen,
      link: true,
      radius: 18,
      touch: 0,
      builder: (context, state) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(context.local(job.service.name), style: type.strong)),
                const SizedBox(width: Space.x2),
                StateBadge(job.state),
              ],
            ),
            const SizedBox(height: 2),
            Text(context.words.placeAndName(context.placeOf(job.place), context.local(job.customerName)), style: soft),
            Text(
              [
                '\u2066${job.code}\u2069',
                when,
                if (job.unit case final unit?) '\u2066${unit.code}\u2069',
                context.format.money(job.totalFils),
              ].join('  '),
              style: soft.tabular,
            ),
          ],
        ),
      ),
    );
  }
}
