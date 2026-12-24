import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/merge.dart';
import 'package:nida_app/state/vans.dart';

/// Everything that a dispatcher watches, by its id. The lists are sorted where they are shown.
@immutable
final class DeskBoard {
  const new({
    required this.units,
    required this.jobs,
    required this.talks,
    required this.alerts,
    required this.today,
    required this.online,
  });

  new of(Board board)
    : units = {for (final unit in board.units) unit.id: unit},
      jobs = {for (final job in board.jobs) job.id: job},
      talks = {for (final talk in board.conversations) talk.id: talk},
      alerts = {for (final alert in board.alerts) alert.id: alert},
      today = board.today,
      online = board.online;

  final Map<String, Unit> units;
  final Map<String, BookingBrief> jobs;

  /// The conversations that are open.
  final Map<String, Conversation> talks;
  final Map<String, Alert> alerts;
  final TodayNumbers today;
  final Online online;

  /// The board after something has happened: the events of the topic `board`. What this version of the app does not know changes nothing.
  DeskBoard after(String event, Json payload) => switch (event) {
    'unit' => _with(units: _put(units, Unit.fromJson(payload))),
    'job' => _with(jobs: _put(jobs, BookingBrief.fromJson(payload))),
    'job_gone' => _with(jobs: {...jobs}..remove(Gone.fromJson(payload).id)),
    'conversation' => talk(Conversation.fromJson(payload)),
    'alert' => _alert(Alert.fromJson(payload)),
    'alert_gone' => _with(alerts: {...alerts}..remove(Gone.fromJson(payload).id)),
    'today' => _with(today: TodayNumbers.fromJson(payload)),
    'online' => _with(online: Online.fromJson(payload)),
    _ => this,
  };

  /// A conversation that has ended leaves the board.
  DeskBoard talk(Conversation talk) =>
      _with(talks: talk.status == ConversationStatus.closed ? ({...talks}..remove(talk.id)) : _put(talks, talk));

  DeskBoard _alert(Alert alert) => _with(alerts: {...alerts, alert.id: alert});

  static Map<String, T> _put<T extends Listed>(Map<String, T> known, T fresh) => {
    ...known,
    fresh.id: newer(known[fresh.id], fresh),
  };

  DeskBoard _with({
    Map<String, Unit>? units,
    Map<String, BookingBrief>? jobs,
    Map<String, Conversation>? talks,
    Map<String, Alert>? alerts,
    TodayNumbers? today,
    Online? online,
  }) => DeskBoard(
    units: units ?? this.units,
    jobs: jobs ?? this.jobs,
    talks: talks ?? this.talks,
    alerts: alerts ?? this.alerts,
    today: today ?? this.today,
    online: online ?? this.online,
  );

  /// Conversations in which somebody may be in danger, the longest waiting first.
  List<Conversation> get emergencies => [
    for (final talk in talks.values)
      if (talk.safety.state == SafetyState.emergency) talk,
  ]..sort((a, b) => (a.safety.since ?? a.lastMessageAt).compareTo(b.safety.since ?? b.lastMessageAt));

  /// Emergencies that no colleague has taken over yet: they sound, they stand in the title of the page and above every page of the desk.
  List<Conversation> get unanswered => [
    for (final talk in emergencies)
      if (talk.handler != ConversationHandler.dispatcher) talk,
  ];
}

/// The board, and how fresh it is.
@immutable
final class DeskNow {
  const new({this.board, this.failure, this.heardAt});

  /// Null until it was loaded for the first time.
  final DeskBoard? board;

  /// Why the last try to load it did not work. What was known before stays.
  final Failure? failure;

  /// When the server has told something for the last time.
  final DateTime? heardAt;
}

/// Kept alive by the frame around the pages of the desk: an emergency has to be seen on every one of them.
final NotifierProvider<BoardState, DeskNow> boardProvider = NotifierProvider.autoDispose(BoardState.new);

class BoardState extends Notifier<DeskNow> {
  /// Where the units are. The map listens to it directly.
  Vans get vans => _vans;
  late Vans _vans;

  bool _loading = false;
  bool _askedAgain = false;

  /// What has happened since the present question was asked. The answer may be older than that.
  final List<(String, Json)> _since = [];

  static const _freshen = Duration(minutes: 1);

  @override
  DeskNow build() {
    final vans = _vans = Vans();
    _loading = false;
    _since.clear();
    final following = ref.watch(liveProvider).follow(Topic('board', ask: load, event: _hear));
    // An event can be lost without anybody noticing it; once a minute everything is read again.
    final again = Timer.periodic(_freshen, (_) => unawaited(load()));
    ref
      ..onDispose(following.close)
      ..onDispose(again.cancel)
      ..onDispose(vans.dispose);
    return const DeskNow();
  }

  void _hear(String event, Json payload) {
    if (_loading) _since.add((event, payload));
    if (event == 'units') {
      _vans.hear(UnitMoves.fromJson(payload));
      return;
    }
    if (state.board case final board?) _show(board.after(event, payload));
    if (event == 'unit') _vans.put([Unit.fromJson(payload)]);
  }

  /// Reads the whole board. Asked while it is being read already, it is read once more afterwards: the first answer may be too old.
  Future<void> load() async {
    if (_loading) {
      _askedAgain = true;
      return;
    }
    _loading = true;
    try {
      do {
        _askedAgain = false;
        _since.clear();
        final loaded = await ref.read(apiProvider).getBoard();
        if (!ref.mounted) return;
        _vans
          ..keep({for (final unit in loaded.units) unit.id})
          ..put(loaded.units);
        var board = DeskBoard.of(loaded);
        for (final (event, payload) in _since) {
          event == 'units' ? _vans.hear(UnitMoves.fromJson(payload)) : board = board.after(event, payload);
        }
        _show(board);
      } while (_askedAgain);
    } on Failure catch (failure) {
      if (ref.mounted) state = DeskNow(board: state.board, failure: failure, heardAt: state.heardAt);
    } finally {
      _loading = false;
    }
  }

  void _show(DeskBoard board) => state = DeskNow(board: board, heardAt: clock.now());

  /// The answer to something that a dispatcher has done; it is here before the live connection tells it.
  void talked(Conversation talk) {
    if (state.board case final board?) _show(board.talk(talk));
  }

  void unitChanged(Unit unit) => _hear('unit', unit.toJson());
}
