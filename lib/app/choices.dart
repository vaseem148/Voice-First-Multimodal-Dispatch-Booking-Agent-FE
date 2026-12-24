import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/store.dart';

/// The colours of the morning or of the evening, or whatever the device prefers.
enum Look {
  device(ThemeMode.system),
  morning(ThemeMode.light),
  evening(ThemeMode.dark);

  new(this.mode);

  final ThemeMode mode;
}

final lookProvider = NotifierProvider<LookChoice, Look>(LookChoice.new);

class LookChoice extends Notifier<Look> {
  @override
  Look build() => Look.values.asNameMap()[ref.watch(storeProvider).read(Kept.look)] ?? Look.device;

  /// `web/index.html` reads the same key, so that the page has its colours before the app starts.
  void choose(Look look) {
    state = look;
    ref.read(storeProvider).write(Kept.look, look == Look.device ? null : look.name);
  }
}

final soundProvider = NotifierProvider<SoundChoice, bool>(SoundChoice.new);

/// Whether Nida answers aloud.
class SoundChoice extends Notifier<bool> {
  @override
  bool build() => ref.watch(storeProvider).read(Kept.sound) != 'off';

  void toggle() {
    state = !state;
    ref.read(storeProvider).write(Kept.sound, state ? null : 'off');
  }
}

final handsFreeProvider = NotifierProvider<HandsFreeChoice, bool>(HandsFreeChoice.new);

/// Whether the microphone opens by itself after a question of Nida. Only for those who have asked for it.
class HandsFreeChoice extends Notifier<bool> {
  @override
  bool build() => ref.watch(storeProvider).read(Kept.handsFree) == 'on';

  void toggle() {
    state = !state;
    ref.read(storeProvider).write(Kept.handsFree, state ? 'on' : null);
  }
}

/// How fast Nida speaks.
enum Pace {
  slow(.85),
  normal(1),
  fast(1.2);

  new(this.speed);

  final double speed;
}

final paceProvider = NotifierProvider<PaceChoice, Pace>(PaceChoice.new);

class PaceChoice extends Notifier<Pace> {
  @override
  Pace build() => Pace.values.asNameMap()[ref.watch(storeProvider).read(Kept.pace)] ?? Pace.normal;

  void choose(Pace pace) {
    state = pace;
    ref.read(storeProvider).write(Kept.pace, pace == Pace.normal ? null : pace.name);
  }
}
