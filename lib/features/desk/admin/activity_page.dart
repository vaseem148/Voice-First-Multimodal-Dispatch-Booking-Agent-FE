import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/lists/list_parts.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/desk_admin.dart';

/// Who has done what, in sentences, day by day. A row opens what exactly it was.
class ActivityListPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final ask = context.deskAddress.queryParameters;
    final action = ActivityAction.read(ask['action']);
    final query = (action: action == ActivityAction.other ? null : action, page: int.tryParse(ask['page'] ?? '') ?? 1);
    final activity = ref.watch(activityProvider(query));
    void clear() => context.ask({'action': null, 'page': null});
    return DeskSheet(
      title: words.navActivity,
      subtitle: activity.value == null ? null : words.total(context.format.number(activity.value!.total)),
      under: ListFilters(
        search: null,
        onClear: query.action == null ? null : clear,
        filters: [
          FilterMenu<ActivityAction>(
            label: words.activityKind,
            value: query.action,
            choices: ActivityAction.values.where((it) => it != ActivityAction.other).toList(),
            nameOf: (it) => _kindOf(words, it),
            onChanged: (it) => context.ask({'action': it?.code, 'page': null}),
          ),
        ],
      ),
      child: Loaded<ActivityPage>(
        value: activity,
        again: () => ref.invalidate(activityProvider(query)),
        bones: const ListBones(),
        builder: (context, page, {required fresh}) => page.items.isEmpty
            ? ListEmpty(text: '', filtered: query.action != null, empty: words.activityNone, onClear: clear)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Days(page.items),
                  Pager(
                    page: page.page,
                    total: page.total,
                    rows: page.limit,
                    onPage: (page) => context.ask({'page': page == 1 ? null : '$page'}),
                  ),
                ],
              ),
      ),
    );
  }
}

String _kindOf(Words words, ActivityAction action) => switch (action) {
  ActivityAction.userCreated => words.actUserCreated,
  ActivityAction.userRoleChanged => words.actRoleChanged,
  ActivityAction.userDisabled => words.actUserDisabled,
  ActivityAction.userEnabled => words.actUserEnabled,
  ActivityAction.serviceChanged => words.actServiceChanged,
  ActivityAction.unitOff => words.actUnitOff,
  ActivityAction.unitOn => words.actUnitOn,
  ActivityAction.unitAssigned => words.actUnitAssigned,
  ActivityAction.planApplied => words.actPlanApplied,
  ActivityAction.bookingCancelled => words.actBookingCancelled,
  ActivityAction.stepForTechnician => words.actStep,
  ActivityAction.conversationTaken => words.actTakeOver,
  ActivityAction.conversationReturned => words.actHandBack,
  ActivityAction.emergencyCleared => words.actClearEmergency,
  ActivityAction.other => '',
};

NIconData _iconOf(ActivityAction action) => switch (action) {
  ActivityAction.userCreated => NIcons.user,
  ActivityAction.userRoleChanged => NIcons.users,
  ActivityAction.userDisabled || ActivityAction.userEnabled => NIcons.power,
  ActivityAction.serviceChanged => NIcons.price,
  ActivityAction.unitOff || ActivityAction.unitOn => NIcons.van,
  ActivityAction.unitAssigned => NIcons.swap,
  ActivityAction.planApplied => NIcons.route,
  ActivityAction.bookingCancelled => NIcons.close,
  ActivityAction.stepForTechnician => NIcons.check,
  ActivityAction.conversationTaken => NIcons.takeover,
  ActivityAction.conversationReturned => NIcons.handBack,
  ActivityAction.emergencyCleared => NIcons.shield,
  ActivityAction.other => NIcons.info,
};

/// The entries of one page under the days on which they were made.
class _Days extends StatelessWidget {
  const new(this.entries);

  final List<ActivityEntry> entries;

  @override
  Widget build(BuildContext context) {
    final format = context.format;
    final days = <String, List<ActivityEntry>>{};
    for (final entry in entries) {
      (days[format.day(entry.at)] ??= []).add(entry);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: day, value: entries) in days.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x1, Space.x4, Space.x1, Space.x2),
            child: Semantics(header: true, child: Text(day, style: context.type.heading)),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.sheet,
              borderRadius: BorderRadius.circular(Radii.card),
              boxShadow: context.colors.low,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x2),
              child: Column(
                children: [
                  for (final (i, entry) in entries.indexed) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: context.colors.line, indent: 18, endIndent: 18),
                    _Entry(entry, key: ValueKey(entry.id)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Entry extends StatefulWidget {
  const new(this.entry, {super.key});

  final ActivityEntry entry;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final colors = context.colors;
    final type = context.type;
    final details = [..._detailsOf(context, entry)];
    final link = _linkOf(context, entry);
    final more = details.isNotEmpty || link != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: more ? _open : null,
          child: Pressable(
            onPressed: more ? () => setState(() => _open = !_open) : null,
            radius: 14,
            builder: (context, state) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              child: Row(
                children: [
                  NIcon(_iconOf(entry.action), size: 22),
                  const SizedBox(width: Space.x3),
                  Expanded(child: Text(_sentence(context, entry), style: type.body)),
                  const SizedBox(width: Space.x3),
                  Text(context.format.time24(entry.at), style: type.small.copyWith(color: colors.inkSoft).tabular),
                  if (more) ...[
                    const SizedBox(width: Space.x2),
                    AnimatedRotation(
                      turns: _open ? .5 : 0,
                      duration: context.isStill ? Duration.zero : Motion.quick,
                      child: NIcon(NIcons.down, size: 18, color: colors.inkSoft),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(52, 0, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in details)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(line, style: type.small.copyWith(color: colors.inkSoft)),
                  ),
                if (link case (final label, final address))
                  Padding(
                    padding: const EdgeInsets.only(top: Space.x2),
                    child: NButton.mist(label, size: ButtonSize.small, onPressed: () => context.open(address)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _sentence(BuildContext context, ActivityEntry entry) {
  final words = context.words;
  final actor = entry.actor;
  final name = actor == null ? words.formerColleague : context.local(actor.name);
  // Codes keep their direction in an Arabic sentence. The name of a person has the direction of the page.
  final told = context.local(entry.subject);
  final subject = switch (entry.action) {
    ActivityAction.planApplied => switch (DateTime.tryParse('${told}T00:00:00Z')) {
      final day? => context.format.date(day, inSentence: true),
      null => told,
    },
    ActivityAction.unitOff ||
    ActivityAction.unitOn ||
    ActivityAction.unitAssigned ||
    ActivityAction.bookingCancelled ||
    ActivityAction.stepForTechnician => '\u2066$told\u2069',
    _ => told,
  };
  return switch (entry.action) {
    ActivityAction.userCreated => words.didUserCreated(name, subject),
    ActivityAction.userRoleChanged => words.didRoleChanged(name, subject),
    ActivityAction.userDisabled => words.didUserDisabled(name, subject),
    ActivityAction.userEnabled => words.didUserEnabled(name, subject),
    ActivityAction.serviceChanged => words.didServiceChanged(name, subject),
    ActivityAction.unitOff => words.didUnitOff(name, subject),
    ActivityAction.unitOn => words.didUnitOn(name, subject),
    ActivityAction.unitAssigned => words.didUnitAssigned(name, subject),
    ActivityAction.planApplied => words.didPlanApplied(name, subject),
    ActivityAction.bookingCancelled => words.didBookingCancelled(name, subject),
    ActivityAction.stepForTechnician => words.didStep(name, subject),
    ActivityAction.conversationTaken => words.didTakeOver(name, subject),
    ActivityAction.conversationReturned => words.didHandBack(name, subject),
    ActivityAction.emergencyCleared => words.didClearEmergency(name, subject),
    ActivityAction.other => '$name: $subject',
  };
}

/// What exactly it was, one line for each thing. What this version does not know is left out.
Iterable<String> _detailsOf(BuildContext context, ActivityEntry entry) sync* {
  final words = context.words;
  final format = context.format;
  final details = entry.details;
  int? number(String key) => details[key] is num ? (details[key]! as num).round() : null;
  String? text(String key) => details[key] is String && '${details[key]}'.isNotEmpty ? details[key]! as String : null;
  String role(String key) => context.roleOf(Role.read(text(key)));
  String code(String it) => '\u2066$it\u2069';

  switch (entry.action) {
    case ActivityAction.userCreated:
      yield role('role');
    case ActivityAction.userRoleChanged:
      yield words.beforeAndNow(role('from'), role('to'));
    case ActivityAction.serviceChanged:
      final (before, after) = (details['before'], details['after']);
      if (before is! Map || after is! Map) return;
      String minutes(Object? it) => format.duration(Duration(minutes: (it! as num).round()));
      for (final (key, write) in <(String, String Function(Object? it))>[
        ('price_fils', (it) => format.money((it! as num).round())),
        ('duration_min', minutes),
        ('active', (it) => it == true ? words.serviceActive : words.serviceNotActive),
      ]) {
        if (before[key] != after[key] && before[key] != null && after[key] != null) {
          yield words.beforeAndNow(write(before[key]), write(after[key]));
        }
      }
    case ActivityAction.unitOff:
      if (text('reason') case final reason?) yield reason;
      if (DateTime.tryParse(text('until') ?? '') case final until?) {
        yield '${words.until} ${format.dayShort(until)} ${format.time24(until)}';
      }
      if (number('moved') case final moved? when moved > 0) yield words.jobsMoved(moved, format.number(moved));
      if (number('without_unit') case final left? when left > 0) {
        yield words.planWithoutUnit(left, format.number(left));
      }
    case ActivityAction.unitAssigned:
      final (from, to) = (text('from_unit'), text('unit'));
      if (to != null) yield from == null ? code(to) : words.beforeAndNow(code(from), code(to));
    case ActivityAction.planApplied:
      if (number('moved') case final moved? when moved > 0) yield words.jobsMoved(moved, format.number(moved));
      if (number('saved_min') case final saved? when saved > 0) {
        yield words.planSaves(format.duration(Duration(minutes: saved)));
      }
    case ActivityAction.bookingCancelled:
      yield context.reasonOf(EndReason.read(text('reason')));
      if (number('fee_fils') case final fee?) yield format.money(fee);
      if (text('note') case final note?) yield note;
    case ActivityAction.stepForTechnician:
      final step = switch (JobStep.read(text('step'))) {
        JobStep.accept => words.stateAccepted,
        JobStep.decline => words.stepDeclined,
        JobStep.depart => words.stateOnTheWay,
        JobStep.arrive => words.stateArrived,
        JobStep.start => words.stateWorking,
        JobStep.finish => words.stateDone,
        JobStep.fail => words.stateNotDone,
        JobStep.release => words.stepReleased,
        JobStep.other => null,
      };
      if (step != null) yield step;
      if (text('note') case final note?) yield note;
    case ActivityAction.userDisabled ||
        ActivityAction.userEnabled ||
        ActivityAction.unitOn ||
        ActivityAction.conversationTaken ||
        ActivityAction.conversationReturned ||
        ActivityAction.emergencyCleared ||
        ActivityAction.other:
      return;
  }
}

/// Where the thing itself can be seen.
(String, String)? _linkOf(BuildContext context, ActivityEntry entry) {
  final words = context.words;
  final subject = Uri.encodeQueryComponent(entry.subject.en);
  return switch (entry.action) {
    ActivityAction.conversationTaken || ActivityAction.conversationReturned || ActivityAction.emergencyCleared =>
      entry.details['conversation_id'] is String
          ? (words.openConversation, '${Paths.deskConversations}?talk=${entry.details['conversation_id']}')
          : null,
    ActivityAction.unitAssigned ||
    ActivityAction.bookingCancelled ||
    ActivityAction.stepForTechnician => (words.openBooking, '${Paths.deskBookings}?q=$subject'),
    _ => null,
  };
}
