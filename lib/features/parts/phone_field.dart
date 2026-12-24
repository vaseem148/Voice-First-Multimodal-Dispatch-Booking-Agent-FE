import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/phone_number.dart';
import 'package:nida_app/l10n/words.dart';

/// A phone number, from left to right in both languages. The country stands in front until somebody writes another one.
class PhoneField extends StatelessWidget {
  const new({
    required this.controller,
    this.focusNode,
    this.error,
    this.enabled = true,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  /// What the server says when the form is not right, and what stands there as an example.
  static const example = '+971 50 123 4567';

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? error;
  final bool enabled;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, _) => NField(
      label: context.words.fieldPhone,
      controller: controller,
      focusNode: focusNode,
      error: error,
      enabled: enabled,
      prefix: hasCountry(value.text) ? null : '+971',
      leftToRight: true,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.telephoneNumber],
      inputFormatters: [LengthLimitingTextInputFormatter(24)],
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    ),
  );
}
