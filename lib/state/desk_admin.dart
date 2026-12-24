import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/desk_lists.dart';

/// Every service of the company, also those that nobody can book now.
final FutureProvider<List<Service>> allServicesProvider = FutureProvider.autoDispose(
  (ref) async => (await ref.watch(apiProvider).listServices()).items,
);

typedef PeopleQuery = ({Role? role, String text, int page});

final FutureProviderFamily<UserPage, PeopleQuery> peopleProvider = FutureProvider.autoDispose.family(
  (ref, query) => ref
      .watch(apiProvider)
      .listUsers(role: query.role, q: query.text.isEmpty ? null : query.text, page: query.page, limit: pageRows),
);

typedef ActivityQuery = ({ActivityAction? action, int page});

final FutureProviderFamily<ActivityPage, ActivityQuery> activityProvider = FutureProvider.autoDispose.family(
  (ref, query) => ref.watch(apiProvider).listActivity(action: query.action, page: query.page, limit: pageRows),
);
