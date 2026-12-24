import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Hands a file over to the browser. False where there is no browser.
bool saveFile(String name, Uint8List bytes, {required String type}) {
  final file = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: type));
  final address = web.URL.createObjectURL(file);
  final link = web.HTMLAnchorElement()
    ..href = address
    ..download = name;
  web.document.body!.append(link);
  link
    ..click()
    ..remove();
  // The browser has taken the file by the time the click returns.
  web.URL.revokeObjectURL(address);
  return true;
}
