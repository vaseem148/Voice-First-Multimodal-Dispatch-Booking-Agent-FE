import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/l10n/words.dart';

/// A field with its label above it, always visible. An [error] says what to do, replaces the [help] and is read aloud.
class NField extends StatefulWidget {
  const new({
    required this.label,
    this.controller,
    this.focusNode,
    this.example,
    this.help,
    this.error,
    this.prefix,
    this.trailing,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.secret = false,
    this.leftToRight = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.maxLength,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Shown while the field is empty: an example, never the label.
  final String? example;
  final String? help;
  final String? error;

  /// Something that always stands in front, such as "+971".
  final String? prefix;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// A password, with a button that shows it.
  final bool secret;

  /// Phone numbers, e-mail addresses and codes are typed from left to right in Arabic as well.
  final bool leftToRight;
  final bool enabled;
  final bool autofocus;

  /// More than one makes a field that grows up to this many lines.
  final int maxLines;
  final int? maxLength;

  @override
  State<NField> createState() => _NFieldState();
}

class _NFieldState extends State<NField> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());
  bool _shown = false;
  bool _focused = false;

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final direction = widget.leftToRight || widget.secret ? TextDirection.ltr : Directionality.of(context);
    final wrong = widget.error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: GestureDetector(
            onTap: widget.enabled ? _focus.requestFocus : null,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(widget.label, style: type.strong),
            ),
          ),
        ),
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: AnimatedContainer(
            duration: Motion.quick,
            constraints: const BoxConstraints(minHeight: Sizes.field),
            decoration: BoxDecoration(
              color: widget.enabled ? colors.sheet : colors.sunken,
              borderRadius: BorderRadius.circular(Radii.field),
              border: Border.all(
                color: wrong
                    ? colors.bad
                    : _focused
                    ? colors.seaDeep
                    : colors.lineStrong,
                width: _focused ? 2.5 : 1.5,
              ),
            ),
            padding: EdgeInsets.symmetric(horizontal: _focused ? 13 : 14),
            child: Row(
              // Only a number stays right behind its country. Everything else, such as "Show", stands where the page ends.
              textDirection: widget.prefix == null ? null : direction,
              children: [
                if (widget.prefix case final prefix?) ...[
                  Text(
                    prefix,
                    textDirection: TextDirection.ltr,
                    style: type.body.copyWith(fontSize: 16, color: colors.inkSoft),
                  ),
                  const SizedBox(width: Space.x2),
                ],
                Expanded(
                  child: Semantics(
                    label: widget.label,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      enabled: widget.enabled,
                      autofocus: widget.autofocus,
                      textDirection: direction,
                      textAlign: direction == Directionality.of(context) || widget.prefix != null
                          ? TextAlign.start
                          : TextAlign.end,
                      style: type.body.copyWith(fontSize: 16),
                      cursorWidth: 2.5,
                      cursorRadius: const Radius.circular(2),
                      keyboardType: widget.keyboardType ?? (widget.maxLines > 1 ? TextInputType.multiline : null),
                      textInputAction: widget.textInputAction,
                      autofillHints: widget.autofillHints,
                      inputFormatters: widget.inputFormatters,
                      maxLines: widget.secret ? 1 : widget.maxLines,
                      minLines: widget.maxLines > 1 ? 2 : 1,
                      maxLength: widget.maxLength,
                      obscureText: widget.secret && !_shown,
                      autocorrect: !widget.secret && !widget.leftToRight,
                      enableSuggestions: !widget.secret,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(vertical: 13),
                        hint: switch (widget.example) {
                          null => null,
                          final example => NHint(
                            example,
                            style: type.body.copyWith(fontSize: 16, color: colors.inkFaint),
                            textDirection: direction,
                            maxLines: widget.maxLines,
                          ),
                        },
                      ),
                    ),
                  ),
                ),
                if (widget.secret)
                  // Whoever looks at the password goes on writing it.
                  TextFieldTapRegion(
                    child: _Show(shown: _shown, onPressed: () => setState(() => _shown = !_shown)),
                  )
                else
                  ?widget.trailing,
              ],
            ),
          ),
        ),
        _Below(widget.error ?? widget.help, wrong: wrong),
      ],
    );
  }
}

/// The buttons beside a field of several lines: in the middle of the last one, however large its letters are.
class NBesideLine extends StatelessWidget {
  const new({required this.style, required this.around, required this.children, super.key});

  /// Of the words in the field.
  final TextStyle style;

  /// How far the words are from the upper and the lower edge of the row.
  final double around;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * (style.height ?? 1);
    return SizedBox(
      height: math.max(Sizes.touch, line + 2 * around),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// What an empty field says, a little away from its edge: there stands the cursor, and it would lie on the first letter.
class NHint extends StatelessWidget {
  const new(this.text, {this.style, this.textDirection, this.maxLines = 1, super.key});

  final String text;
  final TextStyle? style;
  final int maxLines;

  /// The one of the field, when it is not the one of the page.
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final page = Directionality.of(context);
    final direction = textDirection ?? page;
    return Padding(
      padding: direction == TextDirection.ltr ? const EdgeInsets.only(left: 4) : const EdgeInsets.only(right: 4),
      child: Text(
        text,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textDirection: direction,
        textAlign: direction == page ? TextAlign.start : TextAlign.end,
        style: style,
      ),
    );
  }
}

/// Help or what is wrong, under the field, which grows softly when something appears here.
class _Below extends StatelessWidget {
  const new(this.text, {required this.wrong});

  final String? text;
  final bool wrong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final child = switch (text) {
      null => const SizedBox(width: double.infinity),
      final text => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Semantics(
          liveRegion: wrong,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (wrong) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: NIcon(NIcons.warning, size: 16, color: colors.bad),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  text,
                  style: context.type.small.copyWith(
                    color: wrong ? colors.bad : colors.inkSoft,
                    fontWeight: wrong ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    };
    // Without movement there is no AnimatedSize at all: one with no duration breaks while it lays itself out.
    if (context.isStill) return child;
    return AnimatedSize(duration: Motion.quick, alignment: AlignmentDirectional.topStart, child: child);
  }
}

class _Show extends StatelessWidget {
  const new({required this.shown, required this.onPressed});

  final bool shown;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: ButtonStyle(
      foregroundColor: WidgetStatePropertyAll(context.colors.ink),
      textStyle: WidgetStatePropertyAll(context.type.strong.copyWith(fontSize: 14)),
      overlayColor: WidgetStatePropertyAll(context.colors.ink.withValues(alpha: .06)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
    ),
    child: Text(shown ? context.words.passwordHide : context.words.passwordShow),
  );
}
