import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/app.dart';
import 'package:nida_app/app/licences.dart';
import 'package:nida_app/app/mistakes.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/app/web/field_focus.dart';
import 'package:nida_app/map/base_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  followFieldFocus();
  registerLicences();
  // The map is on the first page of everybody: it is read while the rest starts.
  unawaited(BaseMap.load());
  runApp(
    ProviderScope(
      // Requests are tried again where that is safe, in `ApiClient`. A provider that has failed says so, and the page has a button.
      retry: (_, _) => null,
      observers: const [MistakeObserver()],
      overrides: [storeProvider.overrideWithValue(await _openStore())],
      child: const NidaApp(),
    ),
  );
}

/// A browser may refuse its storage (private windows, strict settings). Then the choices last until the page is closed.
Future<Store> _openStore() async {
  try {
    return await DeviceStore.open();
  } on Object {
    return MemoryStore();
  }
}
