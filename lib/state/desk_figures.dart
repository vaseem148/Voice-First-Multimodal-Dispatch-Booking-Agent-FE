import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nida_app/api/api.dart';

/// The figures of the last so many full days: 7, 30 or 90.
final FutureProviderFamily<Kpis, int> figuresProvider = FutureProvider.autoDispose.family(
  (ref, days) => ref.watch(apiProvider).getKpis(days: days),
);
