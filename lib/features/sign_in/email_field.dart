import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';

final _form = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// What is wrong with an e-mail address, or null.
String? emailProblem(Words words, String text) {
  final email = text.trim();
  if (email.isEmpty) return words.fieldMissing;
  return _form.hasMatch(email) ? null : words.fieldEmailFormat;
}

/// An e-mail address, from left to right in both languages.
class EmailField extends StatelessWidget {
  const new({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.autofillHints,
    this.error,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final List<String> autofillHints;
  final String? error;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => NField(
    label: context.words.fieldEmail,
    controller: controller,
    focusNode: focusNode,
    error: error,
    autofocus: autofocus,
    leftToRight: true,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    autofillHints: autofillHints,
    inputFormatters: [LengthLimitingTextInputFormatter(254)],
    onChanged: onChanged,
  );
}
