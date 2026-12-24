import 'package:web/web.dart';

/// Tells the page of the browser its language and direction, for screen readers, translators and search engines.
void setDocumentLanguage({required bool arabic}) {
  final page = document.documentElement;
  if (page == null) return;
  page
    ..setAttribute('lang', arabic ? 'ar' : 'en')
    ..setAttribute('dir', arabic ? 'rtl' : 'ltr');
}
