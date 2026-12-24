import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:nida_app/live/network_stub.dart' if (dart.library.js_interop) 'package:nida_app/live/network_web.dart';

enum DeviceSignal {
  /// Somebody looks at the app again, or does not any more.
  visible,
  hidden,

  /// The network came back or went away. Only browsers say so.
  online,
  offline,
}

/// What the device tells about itself, for the live connection.
class DeviceSignals {
  new() {
    _lifecycle = AppLifecycleListener(
      onShow: () => _signals.add(DeviceSignal.visible),
      onHide: () => _signals.add(DeviceSignal.hidden),
    );
    _stop = listenToNetwork(({required online}) => _signals.add(online ? DeviceSignal.online : DeviceSignal.offline));
  }

  final StreamController<DeviceSignal> _signals = StreamController.broadcast(sync: true);
  late final AppLifecycleListener _lifecycle;
  late final void Function() _stop;

  Stream<DeviceSignal> get stream => _signals.stream;

  void dispose() {
    _lifecycle.dispose();
    _stop();
    unawaited(_signals.close());
  }
}
