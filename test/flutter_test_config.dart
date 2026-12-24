import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/map/base_map.dart';

/// Before every file of tests: the real typeface, so that words have their real width, and the drawing of the map.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await (FontLoader('Alan Sans')..addFont(rootBundle.load('assets/fonts/AlanSans.ttf'))).load();
  await BaseMap.load();
  await testMain();
}
