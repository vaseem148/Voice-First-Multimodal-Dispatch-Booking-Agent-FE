import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

/// Whether the server can be reached, as the requests of the app have found out. The frames say it at the top of the page.
final class Reach extends ChangeNotifier {
  /// A server that costs nothing sleeps when nobody needs it. After this time without a first answer it is probably waking up.
  static const patience = Duration(seconds: 4);

  Timer? _waiting;
  bool _waking = false;
  bool _lost = false;
  DateTime? _last;

  /// Nobody has answered yet since the app was opened.
  bool get isFirst => _last == null;

  /// The first answer is taking so long that the page says why.
  bool get isWaking => _waking;

  /// The last request had no answer. What is on the screen is from [last].
  bool get isLost => _lost;

  /// When the server answered for the last time.
  DateTime? get last => _last;

  void asked() {
    if (!isFirst || _waking || _waiting != null) return;
    _waiting = Timer(patience, () {
      _waking = true;
      notifyListeners();
    });
  }

  void answered() {
    _last = clock.now();
    _stop();
    if (!_waking && !_lost) return;
    _waking = _lost = false;
    notifyListeners();
  }

  void failed() {
    _stop();
    if (_lost && !_waking) return;
    _waking = false;
    _lost = true;
    notifyListeners();
  }

  void _stop() {
    _waiting?.cancel();
    _waiting = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
