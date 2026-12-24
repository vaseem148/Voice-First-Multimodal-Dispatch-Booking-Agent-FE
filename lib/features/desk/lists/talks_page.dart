import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/board_map.dart';
import 'package:nida_app/features/desk/board/talks.dart';
import 'package:nida_app/features/desk/lists/list_parts.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_lists.dart';
import 'package:nida_app/state/merge.dart';

/// Every conversation with Nida: who, how it went, and who answered.
class TalksPage extends ConsumerWidget {
  const new({super.key});

  static const _filters = ['status', 'handler', 'outcome'];

  static TalkQuery queryOf(Uri address) {
    final ask = address.queryParameters;
    final status = ConversationStatus.read(ask['status']);
    final handler = ConversationHandler.read(ask['handler']);
    final outcome = ConversationOutcome.read(ask['outcome']);
    return (
      status: status == ConversationStatus.other ? null : status,
      handler: handler == ConversationHandler.other ? null : handler,
      outcome: outcome == ConversationOutcome.other ? null : outcome,
      text: ask['q'] ?? '',
      page: int.tryParse(ask['page'] ?? '') ?? 1,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    final address = context.deskAddress;
    final query = queryOf(address);
    final list = ref.watch(deskTalksProvider(query));
    final open = spotOf(address);
    final filtered = _filters.any(address.queryParameters.containsKey);
    void ask(String key, String? value) => context.ask({key: value, 'page': null});
    void clear() => context.ask({for (final key in _filters) key: null, 'q': null, 'page': null});

    return DeskSheet(
      title: words.navTalks,
      subtitle: list.value == null ? null : words.total(format.number(list.value!.total)),
      actions: [
        NButton.mist(
          words.navSimulator,
          icon: NIcons.device,
          size: ButtonSize.small,
          onPressed: () => context.open(Paths.deskSimulator),
        ),
      ],
      under: ListFilters(
        search: ListSearch(
          text: query.text,
          label: words.searchTalks,
          onChanged: (text) => context.askQuietly({'q': text, 'page': null}),
        ),
        onClear: filtered ? clear : null,
        filters: [
          FilterMenu<ConversationStatus>(
            label: words.columnState,
            value: query.status,
            choices: const [ConversationStatus.open, ConversationStatus.closed],
            nameOf: (status) => status == ConversationStatus.open ? words.talkOpen : words.talkClosed,
            onChanged: (status) => ask('status', status?.code),
          ),
          FilterMenu<ConversationHandler>(
            label: words.whoAnswers,
            value: query.handler,
            choices: const [ConversationHandler.agent, ConversationHandler.dispatcher],
            nameOf: (handler) => handler == ConversationHandler.agent ? words.appName : words.aPerson,
            onChanged: (handler) => ask('handler', handler?.code),
          ),
          FilterMenu<ConversationOutcome>(
            label: words.columnOutcome,
            value: query.outcome,
            choices: ConversationOutcome.values.where((it) => it != ConversationOutcome.other).toList(),
            nameOf: context.outcomeOf,
            onChanged: (outcome) => ask('outcome', outcome?.code),
          ),
        ],
      ),
      child: Loaded<ConversationPage>(
        value: list,
        again: () => ref.invalidate(deskTalksProvider(query)),
        bones: const ListBones(),
        builder: (context, page, {required fresh}) => page.items.isEmpty
            ? ListEmpty(text: query.text, filtered: filtered, empty: words.talksEmpty, onClear: clear)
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
  const new(this.talks, {required this.open});

  final List<Conversation> talks;
  final Spot? open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    final live = ref.watch(boardProvider.select((now) => now.board?.talks)) ?? const <String, Conversation>{};
    final rows = [for (final talk in talks) newer(live[talk.id], talk)];
    final me = ref.watch(sessionProvider)?.id;
    final small = context.type.small;
    void show(Conversation talk) => context.openSpot((kind: SpotKind.talk, id: talk.id));

    Widget outcome(BuildContext context, Conversation talk) {
      if (talk.outcome case final outcome? when talk.status == ConversationStatus.closed) {
        return NBadge(
          context.outcomeOf(outcome),
          look: switch (outcome) {
            ConversationOutcome.booked || ConversationOutcome.rescheduled => BadgeLook.good,
            ConversationOutcome.emergency => BadgeLook.bad,
            _ => BadgeLook.plain,
          },
        );
      }
      final (label, look, icon) = goingOn(context, talk, me: me);
      return NBadge(label, look: look, icon: icon);
    }

    /// What was agreed, or where the talk stands: the summary, before there is one the last words.
    Widget about(BuildContext context, Conversation talk) {
      final last = talk.lastMessage;
      final said = talk.summary != null
          ? (text: context.local(talk.summary!), locale: null)
          : last == null
          ? null
          : context.saying(text: last.text, altText: last.altText, language: last.language);
      return Text(
        said?.text ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        locale: said?.locale,
        style: small.copyWith(color: context.colors.inkSoft),
      );
    }

    return ListRows<Conversation>(
      label: words.navTalks,
      rows: rows,
      onOpen: show,
      isOpen: (talk) => open?.id == talk.id,
      columns: (width) => [
        NColumn(
          words.columnCustomer,
          flex: 2,
          cell: (context, talk) => Text(
            context.local(talk.customer.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.strong,
          ),
        ),
        NColumn(words.columnLanguage, width: 78, cell: (context, talk) => LanguageMark(talk.language)),
        NColumn(
          words.columnChannel,
          width: 88,
          cell: (context, talk) => Text(
            talk.channel == ConversationChannel.whatsapp ? words.channelWhatsapp : words.channelApp,
            style: small,
          ),
        ),
        NColumn(
          words.columnStarted,
          width: 122,
          cell: (context, talk) =>
              Text('${format.dayShort(talk.startedAt)} ${format.time24(talk.startedAt)}', style: small.tabular),
        ),
        NColumn(words.columnOutcome, width: 176, cell: outcome),
        if (width > 1000)
          NColumn(
            words.conversation,
            width: 132,
            cell: (context, talk) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: VoicePrint(strokes: talk.strokes, label: ''),
            ),
          ),
        if (width > 860) NColumn(words.columnSummary, flex: 4, cell: about),
      ],
      row: (context, talk) => Pressable(
        onPressed: () => show(talk),
        link: true,
        radius: 18,
        touch: 0,
        builder: (context, state) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The outcome goes below the name where both have no room beside each other.
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Space.x2,
                  runSpacing: Space.x1,
                  children: [
                    Wrap(
                      spacing: Space.x2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(context.local(talk.customer.name), style: context.type.strong),
                        if (talk.language != context.language) LanguageMark(talk.language),
                      ],
                    ),
                    outcome(context, talk),
                  ],
                ),
              ),
              const SizedBox(height: Space.x1),
              about(context, talk),
              Text(
                '${format.dayShort(talk.startedAt)} ${format.time24(talk.startedAt)}',
                style: small.copyWith(color: context.colors.inkSoft).tabular,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
