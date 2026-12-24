import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/buttons.dart';
import 'package:nida_app/design/widgets/chips.dart';
import 'package:nida_app/design/widgets/voice.dart';

/// What somebody said. The customer stands at the end side; Nida and a colleague at the start side, the colleague in ink with a name above it.
class NBubble extends StatelessWidget {
  const new(
    this.text, {
    required this.by,
    this.name,
    this.spoken = false,
    this.pending = false,
    this.locale,
    this.icon,
    super.key,
  });

  final String text;
  final Speaker by;

  /// Above the words of a colleague.
  final String? name;

  /// It was said, not typed: a small microphone in front.
  final bool spoken;

  /// The server does not have it yet.
  final bool pending;

  /// The language of the words, when it is not the one of the page: they run in its direction and are read aloud in it.
  final Locale? locale;

  /// In front of the words, when they stand for something else: a place, a photo.
  final NIconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final own = by == Speaker.customer;
    final (fill, ink) = switch (by) {
      Speaker.customer => (colors.roadMist, colors.ink),
      Speaker.nida => (colors.seaMist, colors.ink),
      Speaker.person => (colors.ink, colors.onInk),
    };
    const round = Radius.circular(Radii.bubble);
    const tail = Radius.circular(Radii.tail);
    return Align(
      alignment: own ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: FractionallySizedBox(
        widthFactor: .88,
        alignment: own ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Align(
          alignment: own ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: Column(
            crossAxisAlignment: own ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (name case final name?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 3),
                  child: Text(name, style: type.tiny.copyWith(color: colors.inkSoft)),
                ),
              AnimatedOpacity(
                opacity: pending ? .6 : 1,
                duration: Motion.quick,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadiusDirectional.only(
                      topStart: round,
                      topEnd: round,
                      bottomStart: own ? round : tail,
                      bottomEnd: own ? tail : round,
                    ),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (icon ?? (spoken ? NIcons.mic : null) case final icon?)
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: NIcon(icon, size: 16, color: ink),
                            ),
                          ),
                        TextSpan(text: text),
                      ],
                    ),
                    locale: locale,
                    textDirection: switch (locale?.languageCode) {
                      null => null,
                      'ar' => TextDirection.rtl,
                      _ => TextDirection.ltr,
                    },
                    style: type.body.copyWith(color: ink),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line of text that breaks in balance: no single word on the last line. For the sentences of Nida and for titles in the middle.
class NBalanced extends StatelessWidget {
  const new(this.span, {this.textAlign = TextAlign.start, this.measure, this.spare = 1, super.key});

  new text(String text, {required TextStyle style, TextAlign textAlign = TextAlign.start, Key? key})
    : this(
        TextSpan(text: text, style: style),
        textAlign: textAlign,
        key: key,
      );

  final InlineSpan span;
  final TextAlign textAlign;

  /// The same text without widgets in it, when [span] has some, and the room that these need at the end.
  final InlineSpan? measure;
  final double spare;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(text: measure ?? span, textDirection: direction, textScaler: scaler)
          ..layout(maxWidth: math.max(0, constraints.maxWidth - spare));
        final lines = painter.computeLineMetrics().length;
        var width = constraints.maxWidth - spare;
        // Up to four lines: the narrowest width that needs no line more.
        if (lines > 1 && lines <= 4 && width.isFinite) {
          var low = width / 2;
          var high = width;
          while (high - low > 4) {
            final middle = (low + high) / 2;
            painter.layout(maxWidth: middle);
            final fits = painter.computeLineMetrics().length <= lines && painter.minIntrinsicWidth <= middle;
            if (fits) {
              high = middle;
            } else {
              low = middle;
            }
          }
          width = high.ceilToDouble();
        }
        width = math.min(constraints.maxWidth, width + spare);
        painter.dispose();
        final text = SizedBox(
          width: width.isFinite ? width : null,
          child: Text.rich(
            span,
            textAlign: textAlign,
            locale: switch (span) {
              TextSpan(:final locale) => locale,
              _ => null,
            },
          ),
        );
        return switch (textAlign) {
          TextAlign.center => Center(heightFactor: 1, child: text),
          _ => Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: text),
        };
      },
    );
  }
}

/// What Nida says now. While she speaks, the words already spoken are ink and the others wait in a paler colour; while the customer speaks, a caret
/// in the colour of the sun stands at the end.
class NSay extends StatelessWidget {
  const new(this.text, {this.style, this.spoken, this.caret = false, this.locale, super.key});

  final String text;

  /// `say` by default, `hero` on an empty phone, `voice` over the map in a wide window.
  final TextStyle? style;

  /// How many characters have been spoken. Null: all of them, or the device does not tell.
  final int? spoken;
  final bool caret;

  /// The language of the words, when it is not the one of the page.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? context.type.say;
    final at = (spoken ?? text.length).clamp(0, text.length);
    final sentence = Semantics(
      // Not while somebody speaks: the screen reader would talk into their words.
      liveRegion: !caret,
      child: NBalanced(
        measure: TextSpan(text: text, style: style),
        spare: caret ? 12 : 1,
        TextSpan(
          style: style,
          locale: locale,
          children: [
            TextSpan(text: text.substring(0, at)),
            if (at < text.length)
              TextSpan(
                text: text.substring(at),
                style: TextStyle(color: context.colors.inkFaint),
              ),
            if (caret)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Container(
                  width: 3,
                  height: style.fontSize! * .86,
                  margin: const EdgeInsetsDirectional.only(start: 4),
                  decoration: BoxDecoration(color: context.colors.sun, borderRadius: BorderRadius.circular(2)),
                ),
              ),
          ],
        ),
      ),
    );
    return switch (locale?.languageCode) {
      null => sentence,
      final other => Directionality(
        textDirection: other == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: sentence,
      ),
    };
  }
}

/// A number to call in danger.
typedef DangerCall = ({String label, VoidCallback onPressed});

/// People may be in danger: the conversation gives way to what to do now. The [advice] is the sentence of the server, the numbers call at once.
class DangerCard extends StatelessWidget {
  const new({required this.kind, required this.icon, required this.advice, required this.calls, super.key});

  /// "Smoke or fire".
  final String kind;
  final NIconData icon;
  final String advice;

  /// The first one is the one that matters and gets the whole width.
  final List<DangerCall> calls;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    Widget call(DangerCall call, {required bool first}) => NButton(
      call.label,
      look: ButtonLook.white,
      icon: first ? NIcons.phoneCall : null,
      size: first ? ButtonSize.large : ButtonSize.medium,
      expand: first,
      onPressed: call.onPressed,
    );
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: colors.badField,
          borderRadius: BorderRadius.circular(Radii.sheet),
          boxShadow: colors.high,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                NIcon(icon, size: 20, tone: IconTone.fill, color: colors.onBad),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Text(kind, style: type.strong.copyWith(color: colors.onBad)),
                ),
              ],
            ),
            const SizedBox(height: Space.x2),
            Text(
              advice,
              style: type.title.copyWith(
                fontSize: context.isArabic ? 24 : 26,
                height: context.isArabic ? 1.4 : 1.16,
                color: colors.onBad,
              ),
            ),
            const SizedBox(height: 18),
            if (calls.isNotEmpty) call(calls.first, first: true),
            if (calls.length > 1) ...[
              const SizedBox(height: 9),
              Wrap(spacing: 9, runSpacing: 9, children: [for (final other in calls.skip(1)) call(other, first: false)]),
            ],
          ],
        ),
      ),
    );
  }
}

/// The words that Nida has understood, or what one can say first: a row of chips that wraps.
class NChips extends StatelessWidget {
  const new({required this.children, super.key});

  final List<NChip> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: Space.x2, runSpacing: Space.x2, crossAxisAlignment: WrapCrossAlignment.center, children: children);
}
