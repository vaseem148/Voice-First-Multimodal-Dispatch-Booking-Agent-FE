import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';

/// Where the staff writes a message. Enter sends, Shift and Enter begins a new line.
class Writer extends StatelessWidget {
  const new({
    required this.label,
    required this.hint,
    required this.text,
    required this.focus,
    required this.onSend,
    this.direction,
    this.more,
    super.key,
  });

  final String label;
  final String hint;
  final TextEditingController text;
  final FocusNode focus;

  /// Null while it cannot be sent. The words can be written all the same.
  final VoidCallback? onSend;

  /// Of the words, when they are not in the language of the page.
  final TextDirection? direction;

  /// Another button, in front of the one that sends.
  final Widget? more;

  void _send() {
    if (text.text.trim().isNotEmpty) onSend?.call();
  }

  /// Above and below the words.
  static const _around = 14.0;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.enter): _send,
      const SingleActivator(LogicalKeyboardKey.numpadEnter): _send,
    },
    child: Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsetsDirectional.only(start: 18, end: 6),
      decoration: BoxDecoration(color: context.colors.sunken, borderRadius: BorderRadius.circular(25)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Semantics(
              label: label,
              child: TextField(
                controller: text,
                focusNode: focus,
                minLines: 1,
                maxLines: 4,
                maxLength: 1000,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                textDirection: direction,
                onSubmitted: (_) => _send(),
                style: context.type.body.copyWith(fontSize: 16),
                cursorWidth: 2.5,
                cursorRadius: const Radius.circular(2),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(vertical: _around),
                  // A screen reader says it after the name of the field.
                  hint: ExcludeSemantics(
                    excluding: hint == label,
                    child: NHint(
                      hint,
                      style: context.type.body.copyWith(fontSize: 16, color: context.colors.inkSoft),
                      textDirection: Directionality.of(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.x2),
          NBesideLine(
            style: context.type.body.copyWith(fontSize: 16),
            around: _around,
            children: [
              ?more,
              ListenableBuilder(
                listenable: text,
                builder: (context, _) => NRound(
                  NIcons.send,
                  label: context.words.send,
                  look: RoundLook.ink,
                  onPressed: text.text.trim().isEmpty ? null : onSend,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
