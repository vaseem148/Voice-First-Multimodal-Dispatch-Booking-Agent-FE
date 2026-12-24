import 'dart:js_interop';

import 'package:web/web.dart';

/// Asks before the page of the browser is closed or loaded again, because something would be lost. The words are those of the browser.
void askBeforeLeaving({required bool ask}) => window.onbeforeunload = ask ? _stay : null;

final JSFunction _stay = ((BeforeUnloadEvent event) {
  event.preventDefault();
}).toJS;
