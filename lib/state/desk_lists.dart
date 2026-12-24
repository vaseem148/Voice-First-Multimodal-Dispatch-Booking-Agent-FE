import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/l10n/format.dart';

/// How many rows stand on a page of a list.
const pageRows = 25;

/// Days to look at, seen from today. The names stand in the address.
enum Days {
  today(0, 0),
  tomorrow(1, 1),
  yesterday(-1, -1),
  last(-6, 0),
  next(0, 6);

  new(this.from, this.to);

  final int from;
  final int to;

  static DateTime day(int fromToday) {
    final now = Format.now();
    return DateTime.utc(now.year, now.month, now.day + fromToday);
  }
}

/// What somebody looks for among the bookings: everything that can stand in the address of the list.
typedef BookingQuery = ({
  BookingState? state,
  Days? days,
  Category? category,
  String? area,
  String? unit,
  String text,
  ListBookingsSort? sort,
  int page,
});

final FutureProviderFamily<BookingPage, BookingQuery> deskBookingsProvider = FutureProvider.autoDispose.family(
  (ref, query) => ref
      .watch(apiProvider)
      .listBookings(
        state: query.state == null ? null : [query.state!],
        from: query.days == null ? null : Days.day(query.days!.from),
        to: query.days == null ? null : Days.day(query.days!.to),
        category: query.category,
        areaId: query.area,
        unitId: query.unit,
        q: query.text.isEmpty ? null : query.text,
        sort: query.sort,
        page: query.page,
        limit: pageRows,
      ),
);

typedef TalkQuery = ({
  ConversationStatus? status,
  ConversationHandler? handler,
  ConversationOutcome? outcome,
  String text,
  int page,
});

final FutureProviderFamily<ConversationPage, TalkQuery> deskTalksProvider = FutureProvider.autoDispose.family(
  (ref, query) => ref
      .watch(apiProvider)
      .listConversations(
        status: query.status,
        handler: query.handler,
        outcome: query.outcome,
        q: query.text.isEmpty ? null : query.text,
        page: query.page,
        limit: pageRows,
      ),
);
