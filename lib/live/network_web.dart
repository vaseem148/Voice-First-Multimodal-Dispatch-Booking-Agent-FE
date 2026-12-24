import 'dart:js_interop';

import 'package:web/web.dart';

/// Tells when the browser loses its network and gets it back. Calling the result ends it.
void Function() listenToNetwork(void Function({required bool online}) told) {
  final online = ((Event _) => told(online: true)).toJS;
  final offline = ((Event _) => told(online: false)).toJS;
  window
    ..addEventListener('online', online)
    ..addEventListener('offline', offline);
  return () => window
    ..removeEventListener('online', online)
    ..removeEventListener('offline', offline);
}
