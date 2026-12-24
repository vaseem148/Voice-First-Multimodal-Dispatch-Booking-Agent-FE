import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/steady_list.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';

/// Which promises somebody wants to see. The names stand in the address.
enum PromiseFilter {
  all,
  risk,
  unassigned;

  bool lets(BookingBrief job) => switch (this) {
    all => true,
    risk => job.promise != PromiseLook.ok,
    unassigned => job.unit == null,
  };

  /// The jobs that it lets through, the one with the least time in hand first. A job without a unit has none at all.
  List<BookingBrief> of(Iterable<BookingBrief> jobs) => jobs.where(lets).toList()
    ..sort((a, b) {
      final byRisk = _weight(b).compareTo(_weight(a));
      if (byRisk != 0) return byRisk;
      final bySlack = (a.risk?.slackMin ?? _nothing).compareTo(b.risk?.slackMin ?? _nothing);
      return bySlack != 0 ? bySlack : a.dueAt.compareTo(b.dueAt);
    });

  static const _nothing = -100000;

  static int _weight(BookingBrief job) => switch (job.promise) {
    PromiseLook.late => 2,
    PromiseLook.risk => 1,
    PromiseLook.ok => job.there ? -1 : 0,
  };
}

/// What was promised to whom, and how much time is left for it.
class Promises extends StatelessWidget {
  const new({
    required this.jobs,
    required this.filter,
    required this.onFilter,
    required this.onOpen,
    this.openId,
    this.bottom = 0,
    super.key,
  });

  /// Null while they are loading.
  final Iterable<BookingBrief>? jobs;
  final PromiseFilter filter;
  final ValueChanged<PromiseFilter> onFilter;
  final ValueChanged<BookingBrief> onOpen;
  final String? openId;

  /// Free room below the last row.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final jobs = this.jobs;
    int count(PromiseFilter filter) => jobs?.where(filter.lets).length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColumnHead(title: words.navPromises, count: jobs?.length),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, Space.x2),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: NTabs(
              flat: true,
              dense: true,
              value: filter,
              onChanged: onFilter,
              tabs: [
                NTab(PromiseFilter.all, words.all),
                NTab(
                  PromiseFilter.risk,
                  words.riskAtRisk,
                  count: jobs == null ? null : format.number(count(PromiseFilter.risk)),
                ),
                NTab(
                  PromiseFilter.unassigned,
                  words.withoutUnit,
                  count: jobs == null ? null : format.number(count(PromiseFilter.unassigned)),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: jobs == null
              ? const _PromiseBones()
              : SteadyList(
                  items: filter.of(jobs),
                  about: filter,
                  padding: EdgeInsets.only(bottom: bottom + Space.x2),
                  empty: NEmpty(
                    title: filter == PromiseFilter.all ? words.boardEmpty : words.boardAllWell,
                    text: filter == PromiseFilter.all ? words.boardEmptyText : words.boardAllWellText,
                    icon: filter == PromiseFilter.all ? NIcons.calendar : NIcons.check,
                  ),
                  builder: (context, job, index) => PromiseRow(
                    job,
                    // The first one that is late asks for something, so its buttons are there at once.
                    asks: index == 0 && job.promise == PromiseLook.late,
                    selected: job.id == openId,
                    onOpen: () => onOpen(job),
                  ),
                ),
        ),
      ],
    );
  }
}

/// The title of a column of the board, with how many things are in it.
class ColumnHead extends StatelessWidget {
  const new({required this.title, this.count, this.trailing, super.key});

  final String title;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(title, maxLines: 1, style: context.type.heading.copyWith(fontSize: 17)),
                ),
              ),
              const SizedBox(width: 9),
              if (count case final count?)
                Text(
                  context.format.number(count),
                  style: context.type.small
                      .copyWith(fontWeight: FontWeight.w600, color: context.colors.inkSoft)
                      .tabular,
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// The time in hand until a promise is broken. Without a unit there is none.
class JobGauge extends StatelessWidget {
  const new(this.risk, {this.there = false, super.key});

  final Risk? risk;

  /// The unit has reached the customer: the promise is behind it, there is nothing left to count.
  final bool there;

  @override
  Widget build(BuildContext context) {
    final slack = risk?.slackMin;
    final hours = slack != null && slack >= 100;
    return PromiseGauge(
      minutes: slack ?? 0,
      risk: lookOfRisk(risk),
      figure: slack == null ? '!' : context.format.number(hours ? slack ~/ 60 : slack),
      share: there ? 1 : null,
      sign: there ? NIcons.wrench : null,
      unit: hours ? context.words.hoursShort : context.words.minutesShort,
    );
  }
}

class PromiseRow extends StatelessWidget {
  const new(this.job, {required this.onOpen, this.asks = false, this.selected = false, super.key});

  final BookingBrief job;
  final VoidCallback onOpen;

  /// It has its buttons.
  final bool asks;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final colors = context.colors;
    final type = context.type;
    final look = job.promise;
    final customer = context.local(job.customerName);
    final phone = job.customerPhone;
    final time = job.there ? context.jobState(job.state) : format.time24(job.etaAt ?? job.dueAt);

    final head = Row(
      children: [
        JobGauge(job.risk, there: job.there),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.local(job.service.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.strong.copyWith(fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                  switch (look) {
                    PromiseLook.late => _Mark(words.riskLate, icon: NIcons.warning, color: colors.bad),
                    PromiseLook.risk => NBadge.warn(words.riskAtRisk, icon: NIcons.timer),
                    PromiseLook.ok => Text(time, style: type.body.copyWith(fontWeight: FontWeight.w600).tabular),
                  },
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      words.placeAndName(context.placeOf(job.place), customer),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.small.copyWith(fontSize: 13, color: colors.inkSoft),
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                  if (job.unit case final unit?)
                    Ltr(unit.code, style: type.small.copyWith(fontSize: 13, color: colors.inkSoft).tabular)
                  else
                    Text(words.riskNoUnit, style: type.small.copyWith(fontSize: 13, color: colors.inkSoft)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
    final late = look == PromiseLook.late;
    return ColoredBox(
      color: late ? colors.badMist : colors.sheet.withValues(alpha: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            onPressed: onOpen,
            link: true,
            selected: selected ? true : null,
            radius: 12,
            touch: 0,
            label: _spoken(context, time),
            builder: (context, state) => AnimatedContainer(
              duration: Motion.quick,
              color: colors.ink.withValues(
                alpha: selected
                    ? .07
                    : state.pressed
                    ? .08
                    : state.hovered
                    ? .04
                    : 0,
              ),
              padding: EdgeInsets.fromLTRB(18, 11, 18, asks ? 4 : 11),
              child: head,
            ),
          ),
          if (asks)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(80, 4, 18, 13),
              child: Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  NButton(words.findUnit, size: ButtonSize.small, onPressed: onOpen),
                  if (phone != null)
                    _OnSheet(
                      child: NButton(
                        words.callPerson(customer.split(' ').first),
                        look: ButtonLook.bare,
                        size: ButtonSize.small,
                        icon: NIcons.phone,
                        onPressed: () => callNumber(context, phone),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The row as one sentence for screen readers.
  String _spoken(BuildContext context, String time) {
    final words = context.words;
    final slack = job.risk?.slackMin;
    return [
      switch (job.promise) {
        PromiseLook.late => words.riskLate,
        PromiseLook.risk => words.riskAtRisk,
        PromiseLook.ok => words.riskOnTime,
      },
      context.local(job.service.name),
      context.placeOf(job.place),
      context.local(job.customerName),
      job.unit?.code ?? words.riskNoUnit,
      if (slack != null && slack > 0) words.gaugeLeft(context.format.duration(Duration(minutes: slack))) else time,
    ].join(context.comma);
  }
}

/// A word with its icon and without a surface: on a row that has a colour already.
class _Mark extends StatelessWidget {
  const new(this.text, {required this.icon, required this.color});

  final String text;
  final NIconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      NIcon(icon, size: 14, color: color, tone: IconTone.bold),
      const SizedBox(width: 5),
      Text(
        text,
        style: context.type.tiny.copyWith(fontWeight: FontWeight.w700, color: color),
      ),
    ],
  );
}

/// White below a quiet button, for rows that have a colour.
class _OnSheet extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Center(
          child: Container(
            height: Sizes.buttonSmall,
            decoration: ShapeDecoration(color: context.colors.sheet, shape: const StadiumBorder()),
          ),
        ),
      ),
      child,
    ],
  );
}

class _PromiseBones extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => NBones(
    label: context.words.loading,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      children: [
        for (var i = 0; i < 7; i++)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Row(
              children: [
                NBone.round(42),
                SizedBox(width: Space.x4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [NBone(width: 130), SizedBox(height: 9), NBone(width: 180, height: 11)],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
