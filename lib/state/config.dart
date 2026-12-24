import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';

/// What the app has to know before anybody signs in. While the demo company is still being built it is asked for again.
final configProvider = AsyncNotifierProvider<ConfigState, Config>(ConfigState.new);

class ConfigState extends AsyncNotifier<Config> {
  static const _pause = Duration(seconds: 3);

  Timer? _next;

  @override
  Future<Config> build() async {
    ref.onDispose(() => _next?.cancel());
    return await _load();
  }

  Future<Config> _load() async {
    final config = await ref.read(apiProvider).getConfig();
    if (config.demo && !config.demoReady && ref.mounted) {
      _next?.cancel();
      _next = Timer(_pause, () => unawaited(askAgain()));
    }
    return config;
  }

  /// What is known stays until the new answer is there.
  Future<void> askAgain() async {
    final answer = await AsyncValue.guard(_load);
    if (!ref.mounted) return;
    // While the demo is being built one question without an answer is not worth a word.
    if (answer.hasError && state.hasValue) {
      _next = Timer(_pause, () => unawaited(askAgain()));
    } else {
      state = answer;
    }
  }
}
