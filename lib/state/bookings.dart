import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/state/booking.dart';
import 'package:nida_app/state/merge.dart';

/// All bookings of a customer: what is still to come, and what is over, a page at a time.
@immutable
final class Visits {
  new({required List<BookingBrief> open, required List<BookingBrief> over, required this.overInAll})
    : open = [...open]..sort(_soonest),
      over = [...over]..sort((a, b) => b.windowStart.compareTo(a.windowStart));

  /// The soonest first; what is under way stands before everything else.
  final List<BookingBrief> open;

  /// The newest first, as far as they are loaded.
  final List<BookingBrief> over;

  /// How many are over in all.
  final int overInAll;

  bool get hasMore => over.length < overInAll;
  bool get isEmpty => open.isEmpty && over.isEmpty;

  /// Somebody is coming now, or is there: an urgent visit counts from the yes on, any other one from the departure.
  List<BookingBrief> get now => [
    for (final visit in open)
      if (_isNow(visit)) visit,
  ];
  List<BookingBrief> get later => [
    for (final visit in open)
      if (!_isNow(visit)) visit,
  ];

  static bool _isNow(BookingBrief visit) => visit.state.isUnderWay || visit.kind == BookingKind.urgent;

  static int _soonest(BookingBrief a, BookingBrief b) {
    final (first, second) = (_isNow(a) ? 0 : 1, _isNow(b) ? 0 : 1);
    return first != second ? first - second : a.dueAt.compareTo(b.dueAt);
  }
}

final AsyncNotifierProvider<BookingsState, Visits> bookingsProvider = AsyncNotifierProvider.autoDispose(
  BookingsState.new,
);

/// The visit that a customer waits for right now, for the home page and the point on the calendar.
final Provider<BookingBrief?> tripProvider = Provider.autoDispose(
  (ref) => ref.watch(bookingsProvider).value?.now.firstOrNull,
);

/// Keeps the lists up to date with the topic `user:<id>`: every booking that changes comes as a whole.
class BookingsState extends AsyncNotifier<Visits> {
  static const List<BookingState> _open = [
    BookingState.confirmed,
    BookingState.assigned,
    BookingState.accepted,
    BookingState.enRoute,
    BookingState.arrived,
    BookingState.working,
  ];
  static const List<BookingState> _over = [BookingState.done, BookingState.notDone, BookingState.cancelled];
  static const _page = 20;

  /// What was heard while the lists were on their way: they may be older than that.
  final List<BookingBrief> _meanwhile = [];
  int _pages = 1;
  Future<void>? _loadingMore;

  Api get _api => ref.read(apiProvider);

  @override
  Future<Visits> build() {
    final me = ref.watch(sessionProvider.select((me) => me?.id));
    if (me == null) return Future.syncValue(Visits(open: const [], over: const [], overInAll: 0));
    _meanwhile.clear();
    _pages = 1;
    final following = ref.watch(liveProvider).follow(Topic('user:$me', ask: _ask, event: _event));
    ref.onDispose(following.close);
    return _load();
  }

  Future<Visits>? _loading;
  Future<Visits> _load() => _loading ??= _read().whenComplete(() => _loading = null);

  Future<Visits> _read() async {
    final open = _api.listBookings(state: _open, sort: ListBookingsSort.windowAsc, limit: 100);
    // Everything that has been opened with "Show more" is read again, in one piece.
    final over = _api.listBookings(
      state: _over,
      sort: ListBookingsSort.windowDesc,
      limit: (_page * _pages).clamp(1, 100),
    );
    final [first, second] = await Future.wait([open, over]);
    final known = state.value;
    final all = [...known?.open ?? const <BookingBrief>[], ...known?.over ?? const <BookingBrief>[]];
    // A visit that ends between the two answers stands in both of them.
    final once = [...first.items, ...second.items].fold(<BookingBrief>[], (list, visit) => list.merged(visit));
    final loaded = _meanwhile.fold(once.over(all), (list, visit) => list.merged(visit));
    _meanwhile.clear();
    return _sorted(
      loaded,
      overInAll: second.total,
      // Pages beyond the hundredth are not read again; what is known of them stays.
      kept: [
        for (final visit in known?.over ?? const <BookingBrief>[])
          if (second.items.length < second.total) visit,
      ],
    );
  }

  static Visits _sorted(List<BookingBrief> loaded, {required int overInAll, List<BookingBrief> kept = const []}) {
    final all = kept.fold(loaded, (list, visit) => list.withId(visit.id) == null ? [...list, visit] : list);
    return Visits(
      open: [
        for (final visit in all)
          if (!visit.state.isOver) visit,
      ],
      over: [
        for (final visit in all)
          if (visit.state.isOver) visit,
      ],
      overInAll: overInAll,
    );
  }

  Future<void> _ask() async {
    try {
      final visits = await _load();
      if (ref.mounted) state = AsyncData(visits);
    } on Failure catch (failure, trace) {
      if (ref.mounted && !state.hasValue) state = AsyncError(failure, trace);
    }
  }

  void _event(String event, Json payload) {
    if (event != 'booking') return;
    final fresh = BookingBrief.fromJson(payload);
    if (_loading != null) _meanwhile.add(fresh);
    final visits = state.value;
    if (visits == null) return;
    final known = visits.open.withId(fresh.id) ?? visits.over.withId(fresh.id);
    final visit = newer(known, fresh);
    // It has just ended: one more is over.
    final ended = visit.state.isOver && !(known?.state.isOver ?? false);
    state = AsyncData(
      _sorted([...visits.open, ...visits.over].merged(visit), overInAll: visits.overInAll + (ended ? 1 : 0)),
    );
  }

  /// Twenty more of what is over. A second tap while they are on their way changes nothing. Throws when they cannot be loaded.
  Future<void> more() => _loadingMore ??= _more().whenComplete(() => _loadingMore = null);

  Future<void> _more() async {
    final visits = state.value;
    if (visits == null || !visits.hasMore) return;
    final page = visits.over.length ~/ _page + 1;
    final next = await _api.listBookings(state: _over, sort: ListBookingsSort.windowDesc, page: page, limit: _page);
    final now = state.value;
    if (!ref.mounted || now == null) return;
    _pages = page;
    state = AsyncData(
      _sorted([
        ...now.open,
        ...now.over,
        for (final it in next.items)
          if (now.over.withId(it.id) == null) it,
      ], overInAll: next.total),
    );
  }

  void again() => ref.invalidateSelf();
}
