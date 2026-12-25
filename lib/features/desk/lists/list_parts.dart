import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/l10n/words.dart';

/// Searches while somebody is typing, a moment after the last letter.
class ListSearch extends StatefulWidget {
  const new({required this.text, required this.label, required this.onChanged, super.key});

  /// What the address says.
  final String text;
  final String label;
  final ValueChanged<String> onChanged;

  @override
  State<ListSearch> createState() => _ListSearchState();
}

class _ListSearchState extends State<ListSearch> {
  static const _pause = Duration(milliseconds: 300);

  late final _controller = TextEditingController(text: widget.text);
  Timer? _timer;

  /// The last text that was looked for from here. When the address says something else, somebody went back or cleared it.
  late String _asked = widget.text;

  @override
  void didUpdateWidget(ListSearch old) {
    super.didUpdateWidget(old);
    if (widget.text == _asked) return;
    _asked = widget.text;
    _controller.text = widget.text;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _typed(String _) {
    _timer?.cancel();
    _timer = Timer(_pause, _ask);
    setState(() {});
  }

  void _ask() {
    _timer?.cancel();
    final text = _controller.text.trim();
    if (text == _asked) return;
    _asked = text;
    widget.onChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.type.body.copyWith(fontSize: 16);
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
      decoration: BoxDecoration(color: colors.sheet, borderRadius: BorderRadius.circular(22), boxShadow: colors.low),
      child: Row(
        children: [
          NIcon(NIcons.search, size: 20, color: colors.inkSoft),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              label: widget.label,
              child: TextField(
                controller: _controller,
                onChanged: _typed,
                onSubmitted: (_) => _ask(),
                textInputAction: TextInputAction.search,
                style: style,
                cursorWidth: 2.5,
                cursorRadius: const Radius.circular(2),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  // For screen readers the field has this name already, also when there is something in it.
                  hint: ExcludeSemantics(
                    child: NHint(widget.label, style: style.copyWith(color: colors.inkSoft)),
                  ),
                ),
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            NRound(
              NIcons.close,
              label: context.words.remove,
              onPressed: () {
                _controller.clear();
                _ask();
                setState(() {});
              },
            ),
        ],
      ),
    );
  }
}

/// One thing to filter by: a chip that says what is chosen and opens the choices.
class FilterMenu<T extends Object> extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.choices,
    required this.nameOf,
    required this.onChanged,
    super.key,
  });

  final String label;

  /// Null: everything.
  final T? value;
  final List<T> choices;
  final String Function(T choice) nameOf;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => NMenu(
    title: label,
    items: [
      NMenuItem(context.words.all, icon: value == null ? NIcons.check : null, onPressed: () => onChanged(null)),
      for (final choice in choices)
        NMenuItem(nameOf(choice), icon: choice == value ? NIcons.check : null, onPressed: () => onChanged(choice)),
    ],
    builder: (context, open) => Semantics(
      label: value == null ? null : label,
      child: NChip(
        value == null ? label : nameOf(value!),
        icon: NIcons.down,
        flat: value == null,
        selected: value != null,
        onPressed: open,
      ),
    ),
  );
}

/// The filters of a list: the search first, then the chips, then the way to be rid of them all.
class ListFilters extends StatelessWidget {
  const new({required this.search, required this.filters, required this.onClear, super.key});

  final Widget? search;
  final List<Widget> filters;

  /// Null while nothing is filtered.
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final chips = Wrap(
      spacing: Space.x2,
      runSpacing: Space.x2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...filters,
        if (onClear case final onClear?)
          NButton.bare(context.words.clearFilters, size: ButtonSize.small, onPressed: onClear),
      ],
    );
    final search = this.search;
    if (search == null) return Align(alignment: AlignmentDirectional.centerStart, child: chips);
    if (!context.isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          search,
          const SizedBox(height: Space.x3),
          chips,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 320, child: search),
        const SizedBox(width: Space.x3),
        Expanded(child: chips),
      ],
    );
  }
}

/// The rows of a list: a table in wide windows, one below the other on a phone.
class ListRows<T> extends StatelessWidget {
  const new({
    required this.label,
    required this.rows,
    required this.columns,
    required this.row,
    required this.onOpen,
    required this.isOpen,
    super.key,
  });

  final String label;
  final List<T> rows;

  /// The columns for a table of this width.
  final List<NColumn<T>> Function(double width) columns;

  /// The same thing on a phone.
  final Widget Function(BuildContext context, T item) row;
  final ValueChanged<T> onOpen;
  final bool Function(T item) isOpen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
      return Container(
        padding: EdgeInsets.symmetric(horizontal: Space.x2, vertical: width < 720 ? 2 : Space.x2),
        decoration: BoxDecoration(
          color: context.colors.sheet,
          borderRadius: BorderRadius.circular(Radii.card),
          boxShadow: context.colors.low,
        ),
        child: width < 720
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, item) in rows.indexed) ...[
                    if (i > 0) const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: NLine()),
                    row(context, item),
                  ],
                ],
              )
            : NTable<T>(columns: columns(width), rows: rows, label: label, onOpen: onOpen, isOpen: isOpen),
      );
    },
  );
}

/// The way through the pages of a list.
class Pager extends StatelessWidget {
  const new({required this.page, required this.total, required this.rows, required this.onPage, super.key});

  final int page;
  final int total;

  /// How many rows a page has.
  final int rows;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final pages = (total / rows).ceil();
    if (pages < 2) return const SizedBox(height: Space.x2);
    return Padding(
      padding: const EdgeInsets.only(top: Space.x4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          NRound(NIcons.back, label: words.pagePrevious, onPressed: page > 1 ? () => onPage(page - 1) : null),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.x4),
            child: Text(
              words.pageOf(format.number(page), format.number(pages)),
              style: context.type.strong.copyWith(fontWeight: FontWeight.w600).tabular,
            ),
          ),
          NRound(NIcons.forward, label: words.pageNext, onPressed: page < pages ? () => onPage(page + 1) : null),
        ],
      ),
    );
  }
}

/// A list while it is loaded for the first time.
class ListBones extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => DeskColumn(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      child: Column(
        children: [
          for (var i = 0; i < 9; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  const NBone(width: 74),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 3 + i % 3,
                    child: const Align(alignment: AlignmentDirectional.centerStart, child: NBone(width: 170)),
                  ),
                  if (context.isWide) ...[
                    const Expanded(
                      flex: 3,
                      child: Align(alignment: AlignmentDirectional.centerStart, child: NBone(width: 120)),
                    ),
                    const Expanded(
                      flex: 2,
                      child: Align(alignment: AlignmentDirectional.centerStart, child: NBone(width: 90)),
                    ),
                  ],
                  const NBone(width: 54),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// Nothing was found, or there is nothing yet.
class ListEmpty extends StatelessWidget {
  const new({required this.text, required this.filtered, required this.empty, required this.onClear, super.key});

  /// What was searched for.
  final String text;
  final bool filtered;

  /// What it says when nothing is filtered.
  final String empty;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x10),
      child: NEmpty(
        title: text.isNotEmpty
            ? words.nothingMatches(text)
            : filtered
            ? words.boardAllWell
            : empty,
        icon: NIcons.search,
        action: filtered || text.isNotEmpty ? NButton.mist(words.clearFilters, onPressed: onClear) : null,
      ),
    );
  }
}
