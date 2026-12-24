import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/features/jobs/way_there.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The real store on preferences that live in the memory: they refuse what they were not told, as those of a device do.
void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  test('the device keeps everything that has a name, until the next start', () async {
    final store = await DeviceStore.open();
    expect(store.remembers, isTrue);
    for (final it in Kept.values) {
      expect(store.read(it), isNull);
      store.write(it, 'the ${it.name}');
      expect(store.read(it), 'the ${it.name}');
    }
    await pumpEventQueue();
    final next = await DeviceStore.open();
    for (final it in Kept.values) {
      expect(next.read(it), 'the ${it.name}');
      next.write(it, null);
      expect(next.read(it), isNull);
    }
  });

  test('every choice can be read and made on a device', () async {
    ProviderContainer open(Store store) {
      final app = ProviderContainer(overrides: [storeProvider.overrideWithValue(store)]);
      addTearDown(app.dispose);
      return app;
    }

    final app = open(await DeviceStore.open());
    expect(app.read(lookProvider), Look.device);
    expect(app.read(soundProvider), isTrue);
    expect(app.read(handsFreeProvider), isFalse);
    expect(app.read(paceProvider), Pace.normal);
    expect(app.read(mapsAppProvider), isNull);
    app.read(lookProvider.notifier).choose(Look.evening);
    app.read(soundProvider.notifier).toggle();
    app.read(handsFreeProvider.notifier).toggle();
    app.read(paceProvider.notifier).choose(Pace.fast);
    app.read(mapsAppProvider.notifier).choose(MapsApp.waze);
    await pumpEventQueue();

    final next = open(await DeviceStore.open());
    expect(next.read(lookProvider), Look.evening);
    expect(next.read(soundProvider), isFalse);
    expect(next.read(handsFreeProvider), isTrue);
    expect(next.read(paceProvider), Pace.fast);
    expect(next.read(mapsAppProvider), MapsApp.waze);
  });
}
