import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/mistakes.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/live/live.dart';

import 'examples.dart';
import 'fake_api.dart';
import 'fake_live.dart';

/// The state of the app without any page, signed in as [role].
ProviderContainer states({
  required FakeApi server,
  required FakeLive live,
  Role role = Role.customer,
  Store? store,
  List<Override> overrides = const [],
}) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    observers: const [MistakeObserver()],
    overrides: [
      storeProvider.overrideWithValue(store ?? MemoryStore()),
      apiProvider.overrideWithValue(Api(server)),
      apiClientProvider.overrideWithValue(null),
      sessionProvider.overrideWithValue(Me.fromJson(Examples.of('Me', {'role': role.code}))),
      liveProvider.overrideWithValue(live),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Lets everything arrive that is on its way inside of the test.
Future<void> arrive() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
