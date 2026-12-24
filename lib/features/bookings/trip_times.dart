import 'package:flutter/foundation.dart';

/// The times of a trip for somebody who waits: how long it still takes, and how much of the way is done.
@immutable
final class TripTimes {
  const new({required this.now, required this.eta, this.departed});

  final DateTime now;
  final DateTime eta;

  /// Null before the unit has left: then nothing of the way is done.
  final DateTime? departed;

  /// Minutes until the arrival, rounded up. While a van drives it is never less than one: it is there when somebody says so, not when the time is over.
  int get minutes {
    final minutes = (eta.difference(now).inSeconds / 60).ceil();
    return minutes < 1 ? 1 : minutes;
  }

  /// The time since the departure as a share of the whole time; 0.97 at most until the arrival is reported.
  double get share {
    final departed = this.departed;
    if (departed == null) return 0;
    final whole = eta.difference(departed).inSeconds;
    final gone = now.difference(departed).inSeconds;
    if (whole <= 0) return _almost;
    return (gone / whole).clamp(0, _almost);
  }

  static const _almost = .97;
}
