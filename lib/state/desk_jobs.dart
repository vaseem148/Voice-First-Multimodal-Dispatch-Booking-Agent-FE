import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/l10n/format.dart';
import 'package:nida_app/state/board.dart';

/// A booking with its history. Read again as soon as the board hears that something about it is new.
final FutureProviderFamily<BookingDetail, String> deskBookingProvider = FutureProvider.autoDispose.family((ref, id) {
  ref.watch(boardProvider.select((now) => now.board?.jobs[id]?.version));
  return ref.watch(apiProvider).getBooking(id: id);
});

/// Who could go to a booking, the best one first. A unit that becomes free changes the list as well.
final FutureProviderFamily<List<Candidate>, String> candidatesProvider = FutureProvider.autoDispose.family((
  ref,
  id,
) async {
  ref.watch(boardProvider.select((now) => now.board?.jobs[id]?.version));
  return (await ref.watch(apiProvider).listCandidates(id: id)).items;
});

/// What a unit does today, from the first job to the last one. It changes with every job that the unit gets, finishes or loses.
final FutureProviderFamily<List<BookingBrief>, String> unitDayProvider = FutureProvider.autoDispose.family((
  ref,
  id,
) async {
  ref.watch(
    boardProvider.select((now) {
      final unit = now.board?.units[id];
      return (unit?.bookingId, unit?.jobsToday, unit?.activity);
    }),
  );
  final today = Format.now();
  final day = DateTime.utc(today.year, today.month, today.day);
  final page = await ref
      .watch(apiProvider)
      .listBookings(unitId: id, from: day, to: day, sort: ListBookingsSort.windowAsc, limit: 50);
  return page.items.where((job) => job.state != BookingState.cancelled).toList();
});
