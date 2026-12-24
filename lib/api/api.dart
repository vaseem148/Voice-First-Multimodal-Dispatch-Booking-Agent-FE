import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/client.dart';
import 'package:nida_app/api/models.g.dart';
import 'package:nida_app/api/operations.g.dart';
import 'package:nida_app/api/reach.dart';
import 'package:nida_app/api/tokens.dart';

export 'package:nida_app/api/model.dart' show Json, Listed, Uint8List, Versioned;
export 'package:nida_app/api/models.g.dart';
export 'package:nida_app/api/operations.g.dart';
export 'package:nida_app/api/problem.dart';
export 'package:nida_app/api/reach.dart';
export 'package:nida_app/api/tokens.dart' show Tokens;

/// The server, for everything that a provider wants from it. Tests put their own in its place.
final apiProvider = Provider<Api>((ref) => Api(ref.watch(apiClientProvider)!));

/// The way to the server. Null in tests that have an [apiProvider] of their own.
final apiClientProvider = Provider<ApiClient?>(
  (ref) => ApiClient(tokens: ref.watch(tokensProvider), reach: ref.watch(reachProvider)),
);

/// Gets a new key for the session; throws when there is none any more.
final renewProvider = Provider<Future<SignedIn> Function()>((ref) => ref.watch(apiClientProvider)!.renew);

final tokensProvider = Provider<Tokens>((ref) => Tokens());

/// Whether the server answers. It tells its listeners when that changes.
final reachProvider = Provider<Reach>((ref) {
  final reach = Reach();
  ref.onDispose(reach.dispose);
  return reach;
});
