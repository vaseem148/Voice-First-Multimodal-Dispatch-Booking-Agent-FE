import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';

/// What customers can book, in the order of the company. Read again every time the page opens: prices change.
final FutureProvider<List<Service>> servicesProvider = FutureProvider.autoDispose(
  (ref) async => (await ref.watch(apiProvider).listServices(active: true)).items,
);
