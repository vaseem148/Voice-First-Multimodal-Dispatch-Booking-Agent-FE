import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/talk.dart';

/// Where somebody writes instead of speaking: always there in a wide window, on a phone in the place of the voice when it is wanted.
class TalkField extends ConsumerStatefulWidget {
  const new({
    required this.controller,
    required this.focusNode,
    required this.onSend,
    this.onPhoto,
    this.onPlace,
    this.isRaised = false,
    super.key,
  });

  /// They belong to the page, because pills write into the field as well.
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSend;
  final VoidCallback? onPhoto;
  final VoidCallback? onPlace;

  /// On the map: with a surface and a shadow of its own.
  final bool isRaised;

  /// As much as the server takes.
  static const _longest = 1000;

  /// Above and below the words. One line is as high as a button.
  static const _around = 11.0;

  @override
  ConsumerState<TalkField> createState() => _TalkFieldState();
}

class _TalkFieldState extends ConsumerState<TalkField> {
  void _send({bool byButton = false}) {
    final text = widget.controller.text.trim();
    // Before there is a conversation the words stay where they are.
    if (text.isEmpty || ref.read(talkProvider).value == null) return;
    widget.onSend(text);
    widget.controller.clear();
    // The next sentence can follow at once.
    if (byButton && SemanticsBinding.instance.semanticsEnabled) {
      // For a screen reader the button has the focus now, and a browser gives it back only to a field that did not have it before.
      widget.focusNode.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.focusNode.requestFocus();
      });
    } else {
      widget.focusNode.requestFocus();
    }
  }

  /// In a wide window Enter sends and Shift with Enter begins a new line. A keyboard on the glass has a button for it.
  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.enter) return KeyEventResult.ignored;
    if (HardwareKeyboard.instance.isShiftPressed || widget.controller.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    _send();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final type = context.type;
    final isThere = ref.watch(talkProvider.select((talk) => talk.value != null));
    return ValueListenableBuilder(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final isEmpty = value.text.trim().isEmpty;
        // On a narrow phone the words need the room of the two buttons.
        final showsMore = isEmpty || context.isWide;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: Space.x1),
          decoration: BoxDecoration(
            color: widget.isRaised ? colors.sheet : colors.sunken,
            borderRadius: BorderRadius.circular(Radii.card),
            boxShadow: widget.isRaised ? colors.low : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(width: 14),
              Expanded(
                child: Focus(
                  onKeyEvent: _key,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: TalkField._around),
                    child: TextField(
                      controller: widget.controller,
                      focusNode: widget.focusNode,
                      minLines: 1,
                      maxLines: 4,
                      style: type.body,
                      cursorColor: colors.sun,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      inputFormatters: [LengthLimitingTextInputFormatter(TalkField._longest)],
                      decoration: InputDecoration.collapsed(
                        hintText: null,
                        hint: NHint(
                          context.isWide ? words.writeInstead : words.writeHere,
                          style: type.body.copyWith(color: colors.inkSoft),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              NBesideLine(
                style: type.body,
                around: TalkField._around,
                children: [
                  if (showsMore) ...[
                    if (widget.onPhoto case final onPhoto?)
                      NRound(NIcons.camera, label: words.photo, onPressed: onPhoto),
                    if (widget.onPlace case final onPlace?) NRound(NIcons.pin, label: words.place, onPressed: onPlace),
                  ],
                  TextFieldTapRegion(
                    child: NRound(
                      NIcons.send,
                      label: words.send,
                      look: RoundLook.ink,
                      onPressed: isEmpty || !isThere ? null : () => _send(byButton: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
