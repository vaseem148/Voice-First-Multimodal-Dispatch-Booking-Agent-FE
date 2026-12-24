import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/buttons.dart';
import 'package:nida_app/design/widgets/toast.dart';
import 'package:nida_app/l10n/words.dart';

/// One answer to the question of a dialog. The label says what happens, never "OK".
@immutable
final class NAnswer<T> {
  const new(this.label, this.value, {this.look = ButtonLook.mist, this.danger = false});

  final String label;
  final T value;
  final ButtonLook look;
  final bool danger;
}

/// Asks before something that cannot be undone or costs money. [title] is the question, [answers] stand from the main one to the harmless one.
/// Escape and a tap outside mean "no" and give null. On phones it comes from below.
Future<T?> showNDialog<T>(
  BuildContext context, {
  required String title,
  required List<NAnswer<T>> answers,
  String? text,
  Widget? body,
}) => showNSheet<T>(
  context,
  title: title,
  closable: false,
  width: 420,
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (text != null) Text(text, style: context.type.body.copyWith(color: context.colors.inkSoft)),
      if (body != null) ...[if (text != null) const SizedBox(height: Space.x4), body],
      const SizedBox(height: Space.x6),
      for (final (i, answer) in answers.indexed) ...[
        if (i > 0) const SizedBox(height: Space.x2),
        NButton(
          answer.label,
          look: answer.look,
          danger: answer.danger,
          expand: true,
          onPressed: () => Navigator.of(context).pop(answer.value),
        ),
      ],
    ],
  ),
);

/// A sheet for one task: from below on phones, in the middle of wide windows. It scrolls by itself when it is higher than the screen and
/// stays above the keyboard.
Future<T?> showNSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  bool closable = true,
  double width = 520,
}) {
  final wide = context.isWide;
  final still = context.isStill;
  // Whoever goes on to a question has seen what a toast said, and it would cover the lowest answer.
  context.findAncestorStateOfType<NToastHostState>()?.hide();
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.words.close,
    barrierColor: const Color(0xFF0B0E2B).withValues(alpha: context.colors.isDark ? .62 : .38),
    transitionDuration: still ? Motion.quick : Motion.move,
    pageBuilder: (context, _, _) =>
        _Sheet(title: title, wide: wide, closable: closable, width: width, builder: builder),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Motion.moveCurve, reverseCurve: Curves.easeInCubic);
      if (still) return FadeTransition(opacity: curved, child: child);
      return wide
          ? FadeTransition(
              opacity: curved,
              child: ScaleTransition(scale: Tween<double>(begin: .965, end: 1).animate(curved), child: child),
            )
          : SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
              child: child,
            );
    },
  );
}

class _Sheet extends StatelessWidget {
  const new({
    required this.title,
    required this.wide,
    required this.closable,
    required this.width,
    required this.builder,
  });

  final String title;
  final bool wide;
  final bool closable;
  final double width;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final media = MediaQuery.of(context);
    final radius = wide
        ? BorderRadius.circular(Radii.sheet)
        : const BorderRadius.vertical(top: Radius.circular(Radii.sheet));
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Align(
        alignment: wide ? Alignment.center : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: wide ? width : double.infinity,
            maxHeight: (media.size.height - media.viewInsets.bottom) * (wide ? .88 : .92),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: colors.sheet, borderRadius: radius, boxShadow: colors.high),
            child: Material(
              type: MaterialType.transparency,
              child: Semantics(
                scopesRoute: true,
                namesRoute: true,
                explicitChildNodes: true,
                label: title,
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(Space.x6, Space.x5, Space.x6, Space.x6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Semantics(header: true, child: Text(title, style: context.type.title)),
                              ),
                            ),
                            if (closable)
                              NRound(
                                NIcons.close,
                                label: context.words.close,
                                onPressed: () => Navigator.of(context).maybePop(),
                              ),
                          ],
                        ),
                        const SizedBox(height: Space.x2),
                        Builder(builder: builder),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
