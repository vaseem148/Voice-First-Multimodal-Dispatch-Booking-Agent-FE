import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/figures/plots.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/desk_figures.dart';

/// Is the promise kept, and does Nida help? Five questions with one sentence and one picture each, on the ground of the page.
class FiguresPage extends ConsumerWidget {
  const new({super.key});

  static const _periods = [7, 30, 90];

  /// With fewer cases a number says little.
  static const few = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    final asked = int.tryParse(context.deskAddress.queryParameters['days'] ?? '');
    final days = _periods.contains(asked) ? asked! : 30;
    final figures = ref.watch(figuresProvider(days));
    final period = figures.value?.period;
    return DeskSheet(
      title: words.navFigures,
      subtitle: period == null
          ? words.lastDays(days, format.number(days))
          : words.figuresFromTo(_day(format, period.from), _day(format, period.to)),
      actions: [
        NTabs<int>(
          tabs: [for (final it in _periods) NTab(it, words.days(it, format.number(it)))],
          value: days,
          flat: true,
          onChanged: (it) => context.ask({'days': it == 30 ? null : '$it'}),
        ),
      ],
      child: Loaded<Kpis>(
        value: figures,
        again: () => ref.invalidate(figuresProvider(days)),
        bones: const _Bones(),
        builder: (context, kpis, {required fresh}) =>
            AnimatedOpacity(opacity: fresh ? 1 : .55, duration: Motion.quick, child: _Questions(kpis)),
      ),
    );
  }

  static String _day(Format format, DateTime date) => format.dayOfMonth(date);
}

class _Questions extends StatelessWidget {
  const new(this.kpis);

  final Kpis kpis;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Beside each other where every picture still has room for a month.
      final two = constraints.maxWidth >= 860;
      final (promise, estimates) = (_Promise(kpis, wide: two), _Estimates(kpis));
      final (alone, accept, services) = (_Alone(kpis), _Accept(kpis), _Services(kpis));
      if (!two) return Column(children: [promise, estimates, accept, alone, services]);
      Widget pair(Widget first, Widget second) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 72),
          Expanded(child: second),
        ],
      );
      return Column(children: [promise, pair(estimates, services), pair(alone, accept)]);
    },
  );
}

/// One line of the table that says the same as a picture.
typedef _Line = List<String>;

/// A question with its answer: the picture, or the same as a table.
class _Question extends StatefulWidget {
  const new({required this.title, required this.heads, required this.lines, required this.child, this.lead});

  final String title;

  /// The answer in one sentence.
  final String? lead;
  final List<String> heads;
  final List<_Line> Function() lines;
  final Widget child;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  bool _table = false;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    void turn() => setState(() => _table = !_table);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: Space.x6, bottom: 22),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, child: Text(widget.title, style: context.type.heading)),
                    if (widget.lead case final lead?)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Text(lead, style: context.type.small.copyWith(fontSize: 15, color: colors.inkSoft)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Space.x3),
              if (context.isWide)
                NButton.bare(
                  _table ? words.showAsChart : words.showAsTable,
                  icon: _table ? NIcons.chart : NIcons.table,
                  size: ButtonSize.small,
                  onPressed: turn,
                )
              else
                NRound(
                  _table ? NIcons.chart : NIcons.table,
                  label: _table ? words.showAsChart : words.showAsTable,
                  look: RoundLook.sunken,
                  onPressed: turn,
                ),
            ],
          ),
          const SizedBox(height: Space.x3),
          if (_table) _Table(label: widget.title, heads: widget.heads, lines: widget.lines()) else widget.child,
        ],
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const new({required this.label, required this.heads, required this.lines});

  final String label;
  final List<String> heads;
  final List<_Line> lines;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.sheet,
      borderRadius: BorderRadius.circular(Radii.bubble),
      boxShadow: context.colors.low,
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 340),
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.symmetric(horizontal: Space.x1, vertical: Space.x2),
        child: NTable<_Line>(
          label: label,
          rows: lines,
          columns: [
            for (final (i, head) in heads.indexed)
              NColumn(
                head,
                figures: i > 0,
                cell: (context, line) => Text(
                  line[i],
                  style: i == 0 ? context.type.small : context.type.small.copyWith(fontWeight: FontWeight.w600).tabular,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

List<DateTime> _daysOf(Figure figure) => [for (final it in figure.series) it.day];
List<double?> _valuesOf(Figure figure) => [for (final it in figure.series) it.value];

/// "Tuesday 15 December": the server names a day, not a moment, so noon in Dubai is safely inside of it.
String _full(BuildContext context, DateTime day) => context.format.dayFull(day.add(const Duration(hours: 8)));

List<_Line> _perDay(BuildContext context, Figure figure, String Function(double value) write) => [
  for (final it in figure.series) [_full(context, it.day), if (it.value case final value?) write(value) else '–'],
];

/// "2,604 cases", or "only 7 cases" when that is few.
String _casesOf(BuildContext context, int cases) {
  final text = context.words.figuresCases(cases, context.format.number(cases));
  return cases < FiguresPage.few ? context.words.figuresFewCases(text) : text;
}

/// A large number with what it says beside it, or below it where there is no room.
class _Number extends StatelessWidget {
  const new(this.figure, this.text, {this.unit, this.soft = false});

  final String figure;
  final String? unit;
  final String text;
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final style = context.type.hero.copyWith(fontSize: 38, height: 1.1, color: soft ? context.colors.inkSoft : null);
    return MergeSemantics(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 10,
        children: [
          Text.rich(
            TextSpan(
              text: figure,
              children: [if (unit case final unit?) TextSpan(text: ' $unit', style: const TextStyle(fontSize: 22))],
            ),
            style: style.tabular,
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(text, style: context.type.small.copyWith(fontSize: 15, color: context.colors.inkSoft)),
          ),
        ],
      ),
    );
  }
}

/// The difference to the time before in words, better with an arrow up. Nothing when there is no time before.
class _Change extends StatelessWidget {
  const new(this.figure);

  final Figure figure;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final (value, before) = (figure.value, figure.previous);
    if (value == null || before == null) return const SizedBox.shrink();
    final points = (value - before).round();
    final style = context.type.small.copyWith(fontWeight: FontWeight.w700, fontSize: 15);
    if (points == 0) return Text(words.figuresSame, textAlign: TextAlign.center, style: style);
    final better = points > 0;
    final by = words.figuresPoints(points.abs(), context.format.number(points.abs()));
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        NIcon(
          better ? NIcons.trendUp : NIcons.trendDown,
          size: 20,
          color: better ? context.colors.good : context.colors.bad,
        ),
        const SizedBox(width: Space.x2),
        Flexible(child: Text(better ? words.figuresBetter(by) : words.figuresWorse(by), style: style)),
      ],
    );
  }
}

class _Promise extends StatelessWidget {
  const new(this.kpis, {required this.wide});

  final Kpis kpis;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final figure = kpis.deadlineMetPercent;
    final value = figure.value;
    final few = figure.cases < FiguresPage.few;
    final before = figure.previous;
    final visits = {for (final it in kpis.bookings.series) it.day: it.value?.toInt() ?? 0};
    final bowl = Column(
      children: [
        const SizedBox(height: Space.x1),
        Semantics(
          label: value == null ? null : '${format.percent(value.round())} ${words.figuresOfVisits}',
          excludeSemantics: true,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: ShareBowl(
                  share: value == null ? null : value / 100,
                  figure: value == null ? '–' : format.percent(value.round()),
                  soft: few,
                ),
              ),
              const SizedBox(height: Space.x2),
              Text(words.figuresOfVisits, textAlign: TextAlign.center, style: context.type.strong),
            ],
          ),
        ),
        const SizedBox(height: Space.x2),
        _Change(figure),
        const SizedBox(height: Space.x1),
        Text(_casesOf(context, figure.cases), style: context.type.small.copyWith(color: context.colors.inkSoft)),
      ],
    );
    final chart = LinePlot(
      label:
          '${words.figuresPromise} ${value == null ? words.figuresNothingYet : words.figuresPromiseText(format.percent(value.round()))}',
      days: _daysOf(figure),
      values: _valuesOf(figure),
      height: wide ? 232 : 190,
      most: 100,
      before: before,
      beforeText: before == null ? null : words.figuresBeforeValue(format.percent(before.round())),
      write: format.percent,
      told: (i, value) {
        final day = figure.series[i].day;
        final count = visits[day] ?? 0;
        return (
          figure: words.figuresInTime(format.percent(value, decimals: 1)),
          about:
              '${_full(context, day)}${context.isArabic ? '،' : ','} ${words.figuresVisits(count, format.number(count))}',
        );
      },
    );
    return _Question(
      title: words.figuresPromise,
      heads: [words.columnDay, words.columnShare],
      lines: () => _perDay(context, figure, (value) => format.percent(value, decimals: 1)),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(width: 330, child: bowl),
                const SizedBox(width: Space.x14),
                Expanded(child: chart),
              ],
            )
          : Column(
              children: [
                bowl,
                const SizedBox(height: Space.x5),
                chart,
              ],
            ),
    );
  }
}

class _Estimates extends StatelessWidget {
  const new(this.kpis);

  final Kpis kpis;

  /// "3 to 5 min late"; the first and the last bin have no end.
  static String _range(BuildContext context, HistogramBin bin) {
    final words = context.words;
    String number(int value) => context.format.number(value.abs());
    final (from, to) = (bin.fromMin, bin.toMin);
    if (from == null) return words.figuresMore(words.figuresMinutesEarly(number(to!)));
    if (to == null) return words.figuresMore(words.figuresMinutesLate(number(from)));
    if (from < 0 && to > 0) return words.figuresOnTime;
    return from < 0
        ? words.figuresMinutesEarly(words.figuresFromTo(number(to), number(from)))
        : words.figuresMinutesLate(words.figuresFromTo(number(from), number(to)));
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final bins = kpis.etaErrors;
    final trips = bins.fold(0, (sum, bin) => sum + bin.trips);
    final (median, within) = (kpis.etaErrorMedian.value, kpis.etaWithin5Percent.value);
    final right = bins.indexWhere((bin) => (bin.fromMin ?? -99) < 0 && (bin.toMin ?? 99) > 0);
    final first = bins.firstOrNull?.toMin;
    final last = bins.lastOrNull?.fromMin;
    // Half of all are not further away than the median of the distances. The server tells the median with its sign, so a minute is the least that is said.
    final half = median == null ? null : _half(bins, trips);
    return _Question(
      title: words.figuresEta,
      lead: half == null || within == null
          ? words.figuresNothingYet
          : words.figuresEtaText(
              words.minutes(half, format.number(half)),
              format.percent(within.round()),
              format.number(5),
            ),
      heads: [words.columnDifference, words.columnCases],
      lines: () => [
        for (final bin in bins) [_range(context, bin), format.number(bin.trips)],
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Histogram(
            label: words.figuresEta,
            bins: [for (final bin in bins) bin.trips],
            right: right < 0 ? bins.length ~/ 2 : right,
            rightText: words.figuresOnTime,
            first: first == null ? '' : words.figuresMinutesEarly(format.number(first.abs())),
            last: last == null ? '' : words.figuresMinutesLate(format.number(last)),
            told: (i) => (
              figure: words.figuresCases(bins[i].trips, format.number(bins[i].trips)),
              about: _range(context, bins[i]),
            ),
          ),
          Text(_casesOf(context, trips), style: context.type.small.copyWith(color: context.colors.inkSoft)),
        ],
      ),
    );
  }

  /// Within how many minutes of the estimate half of the vans arrive, counted from the bins: they are two minutes wide around zero.
  static int _half(List<HistogramBin> bins, int trips) {
    for (var minutes = 1; minutes <= 30; minutes += 2) {
      final inside = bins
          .where((bin) => (bin.fromMin ?? -99) >= -minutes && (bin.toMin ?? 99) <= minutes)
          .fold(0, (sum, bin) => sum + bin.trips);
      if (inside * 2 >= trips) return minutes;
    }
    return 30;
  }
}

class _Accept extends StatelessWidget {
  const new(this.kpis);

  final Kpis kpis;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final figure = kpis.assignSeconds;
    final (value, before) = (figure.value, figure.previous);
    final faster = value == null || before == null ? null : (before - value).round();
    String time(num seconds) => format.wait(Duration(seconds: seconds.abs().round()));
    final comma = context.isArabic ? '،' : ',';
    return _Question(
      title: words.figuresAccept,
      heads: [words.columnDay, words.secondsShort],
      lines: () => _perDay(context, figure, format.number),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Number(
            value == null ? '–' : format.number(value.round()),
            [
              words.untilAccepted,
              if (faster == 0) words.figuresSame,
              if (faster != null && faster > 0) words.figuresFaster(time(faster)),
              if (faster != null && faster < 0) words.figuresSlower(time(faster)),
            ].join('$comma '),
            unit: value == null ? null : words.secondsShort,
            soft: figure.cases < FiguresPage.few,
          ),
          const SizedBox(height: Space.x2),
          LinePlot(
            label:
                '${words.figuresAccept} ${value == null ? words.figuresNothingYet : '${time(value)} ${words.untilAccepted}'}',
            days: _daysOf(figure),
            values: _valuesOf(figure),
            height: 232,
            fromZero: true,
            before: before,
            beforeText: before == null
                ? null
                : words.figuresBeforeValue('${format.number(before.round())} ${words.secondsShort}'),
            write: (value) => '${format.number(value)} ${words.secondsShort}',
            told: (i, value) => (figure: time(value), about: _full(context, figure.series[i].day)),
          ),
          Text(_casesOf(context, figure.cases), style: context.type.small.copyWith(color: context.colors.inkSoft)),
        ],
      ),
    );
  }
}

class _Alone extends StatelessWidget {
  const new(this.kpis);

  final Kpis kpis;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final figure = kpis.agentAlonePercent;
    final value = figure.value;
    final before = figure.previous;
    final takeovers = kpis.takeovers;
    final small = context.type.small;
    return _Question(
      title: words.figuresAlone,
      heads: [words.columnDay, words.columnShare, words.figuresTakeovers],
      lines: () => [
        for (final (i, line) in _perDay(context, figure, (value) => format.percent(value, decimals: 1)).indexed)
          [...line, format.number(takeovers.series.elementAtOrNull(i)?.value ?? 0)],
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Number(
            value == null ? '–' : format.percent(value, decimals: 1),
            figure.cases == 0
                ? words.figuresNothingYet
                : words.figuresNoOneElse(figure.cases, format.number(figure.cases)),
            soft: figure.cases < FiguresPage.few,
          ),
          // Without a single conversation there is nothing to draw.
          if (figure.cases > 0) ...[
            const SizedBox(height: Space.x2),
            LinePlot(
              label: words.figuresAlone,
              days: _daysOf(figure),
              values: _valuesOf(figure),
              height: 140,
              most: 100,
              before: before,
              beforeText: before == null ? null : words.figuresBeforeValue(format.percent(before.round())),
              write: format.percent,
              told: (i, value) =>
                  (figure: format.percent(value, decimals: 1), about: _full(context, figure.series[i].day)),
            ),
            const SizedBox(height: Space.x3),
            Text(words.figuresTakeoversDay, style: small.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: Space.x2),
            ColumnPlot(
              label: words.figuresTakeoversDay,
              days: _daysOf(takeovers),
              values: [for (final it in takeovers.series) (it.value ?? 0)],
              told: (i, value) => (figure: format.number(value), about: _full(context, takeovers.series[i].day)),
            ),
            if (figure.cases < FiguresPage.few)
              Text(_casesOf(context, figure.cases), style: small.copyWith(color: context.colors.inkSoft)),
          ],
        ],
      ),
    );
  }
}

class _Services extends StatelessWidget {
  const new(this.kpis);

  final Kpis kpis;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final bookings = kpis.bookings;
    final sorted = [...kpis.categories]..sort((a, b) => b.bookings.compareTo(a.bookings));
    final total = bookings.value?.toInt() ?? 0;
    final visits = words.figuresVisits(total, format.number(total));
    final most = sorted.firstOrNull;
    String share(CategoryFigures it) =>
        it.deadlineMetPercent == null ? '–' : words.figuresInTime(format.percent(it.deadlineMetPercent!.round()));
    return _Question(
      title: words.figuresServices,
      lead: total == 0 || most == null
          ? words.figuresNothingYet
          : words.figuresMostFor(visits, context.categoryOf(most.category)),
      heads: [words.columnService, words.columnCases, words.riskOnTime],
      lines: () => [
        for (final it in sorted)
          [
            context.categoryOf(it.category),
            format.number(it.bookings),
            if (it.deadlineMetPercent case final share?) format.percent(share, decimals: 1) else '–',
          ],
      ],
      child: total == 0
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final it in sorted) _ServiceBar(it, share: it.bookings / (most?.bookings ?? 1), about: share(it)),
                const SizedBox(height: Space.x3),
                Text(words.figuresVisitsDay, style: context.type.small.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: Space.x2),
                ColumnPlot(
                  label: words.figuresVisitsDay,
                  days: _daysOf(bookings),
                  values: [for (final it in bookings.series) (it.value ?? 0)],
                  told: (i, value) => (
                    figure: words.figuresVisits(value.round(), format.number(value)),
                    about: _full(context, bookings.series[i].day),
                  ),
                ),
              ],
            ),
    );
  }
}

/// What people call for: the bar, the number behind it and how much of it was on time.
class _ServiceBar extends StatelessWidget {
  const new(this.it, {required this.share, required this.about});

  final CategoryFigures it;

  /// Of the longest bar.
  final double share;
  final String about;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final name = Row(
      children: [
        NIcon(iconOfCategory(it.category)),
        const SizedBox(width: 9),
        Expanded(child: Text(context.categoryOf(it.category), style: type.strong.copyWith(fontSize: 14.5))),
      ],
    );
    final number = Text(context.format.number(it.bookings), style: type.strong.copyWith(fontSize: 14.5).tabular);
    final soft = Text(about, style: type.small.copyWith(fontSize: 13.5, color: colors.inkSoft));
    Widget bar(double width) => Container(
      width: width,
      height: 20,
      decoration: BoxDecoration(
        color: colors.seaDeep,
        borderRadius: const BorderRadiusDirectional.horizontal(end: Radius.circular(4)),
      ),
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(1);
            final beside = 118.0 * scale + 12;
            final behind = 150.0 * scale;
            final room = constraints.maxWidth - beside - behind;
            if (room < 90) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: name),
                      number,
                      const SizedBox(width: 9),
                      soft,
                    ],
                  ),
                  const SizedBox(height: 6),
                  bar(constraints.maxWidth * share),
                ],
              );
            }
            return Row(
              children: [
                SizedBox(width: beside, child: name),
                bar(room * share),
                const SizedBox(width: 9),
                number,
                const SizedBox(width: 9),
                Flexible(child: soft),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Bones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(height: Space.x6),
      NBone(width: 240, height: 22),
      SizedBox(height: Space.x5),
      NBone(height: 210, radius: Radii.card),
      SizedBox(height: Space.x8),
      NBone(width: 200, height: 22),
      SizedBox(height: Space.x5),
      NBone(height: 210, radius: Radii.card),
    ],
  );
}
