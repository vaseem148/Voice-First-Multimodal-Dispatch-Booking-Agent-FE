import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

/// With a screen reader every field is a field of the browser as well. When something else is pressed the browser takes the focus away from it, but Flutter
/// is not told: it believes that somebody still writes there, and does not listen any more when they come back to this field. So it is told here.
void followFieldFocus() => web.document.addEventListener(
  'focusout',
  ((web.Event event) {
    if (!SemanticsBinding.instance.semanticsEnabled || !_isField(event.target)) return;
    // By then it is known who has the focus next. Another window of the computer is not our business: Flutter follows that by itself.
    Timer.run(() {
      if (!web.document.hasFocus() || _isField(web.document.activeElement)) return;
      final focus = FocusManager.instance.primaryFocus;
      if (focus?.context?.findAncestorWidgetOfExactType<EditableText>() != null) focus!.unfocus();
    });
  }).toJS,
);

bool _isField(JSAny? target) {
  if (target == null || !target.isA<web.Element>()) return false;
  final name = (target as web.Element).tagName.toUpperCase();
  return name == 'INPUT' || name == 'TEXTAREA';
}
