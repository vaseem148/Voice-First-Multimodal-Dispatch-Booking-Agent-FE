import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';

/// What somebody typed as a number, with the digits and the comma of either language.
String plainNumber(String text) => text
    .trim()
    .replaceAllMapped(RegExp('[٠-٩]'), (match) => '${match[0]!.codeUnitAt(0) - 0x660}')
    .replaceAll('٫', '.')
    .replaceAll(RegExp('[,٬ ]'), '');

/// Dirhams as somebody types them, in fils. Null when it is not an amount.
int? filsOf(String text) {
  final match = RegExp(r'^(\d{1,6})(?:\.(\d{1,2}))?$').firstMatch(plainNumber(text));
  if (match == null) return null;
  return int.parse(match[1]!) * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
}

/// A line of a form: what it is, and a switch.
class SwitchLine extends StatelessWidget {
  const new(this.text, {required this.value, required this.onChanged, super.key});

  final String text;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: [
        Expanded(child: Text(text, style: context.type.strong)),
        const SizedBox(width: Space.x3),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );
}
