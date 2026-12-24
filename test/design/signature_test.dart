import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';

import '../support/pump.dart';

void main() {
  group('NTicket', () {
    const what = NTicketWhat(icon: NIcons.ac, service: 'AC not cooling', place: 'JVC', window: '6 to 8 pm');

    testWidgets('its outline has a bite on both sides at the tear', (tester) async {
      final outline = ticketOutline(const Rect.fromLTWH(0, 0, 300, 200), tear: 80, bite: 11);
      expect(outline.contains(const Offset(4, 80)), isFalse);
      expect(outline.contains(const Offset(296, 80)), isFalse);
      expect(outline.contains(const Offset(20, 80)), isTrue);
      expect(outline.contains(const Offset(4, 100)), isTrue);
      final whole = ticketOutline(const Rect.fromLTWH(0, 0, 300, 200), tear: 80, bite: 0);
      expect(whole.contains(const Offset(1, 80)), isTrue);
    });

    testWidgets('a draft becomes a quote in the same place, with its bones gone', (tester) async {
      await tester.show(const Center(child: NTicket.draft(stub: what)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(NBone), findsWidgets);
      final state = tester.state(find.byType(TweenAnimationBuilder<double>).first);

      await tester.show(
        Center(
          child: NTicket(
            stub: what,
            pay: NButton.sun('Yes, book it', onPressed: () {}),
          ),
        ),
      );
      await tester.settle();
      expect(find.byType(NBone), findsNothing);
      expect(find.text('Yes, book it'), findsOneWidget);
      expect(tester.state(find.byType(TweenAnimationBuilder<double>).first), same(state));
    });

    testWidgets('fills a panel and keeps the price at its lower edge', (tester) async {
      await tester.show(
        const Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: 500,
            child: NTicket(
              expand: true,
              padding: EdgeInsets.zero,
              stub: what,
              pay: SizedBox(height: 90, child: Text('AED 228')),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(NTicket)).height, 500);
      expect(tester.getTopLeft(find.text('AED 228')).dy, 410);
    });

    for (final (text, beside) in [(1.0, true), (1.6, false)]) {
      testWidgets('its answers stand ${beside ? 'beside' : 'below'} each other on a small phone, text $text', (
        tester,
      ) async {
        for (final arabic in [false, true]) {
          final (yes, no) = arabic ? ('نعم، احجز', 'وقت ثانٍ غير هذا') : ('Yes, book it', 'Another time');
          await tester.show(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.phone),
              child: Center(
                child: NTicket(
                  stub: what,
                  pay: NTicketButtons(
                    first: NButton.sun(yes, expand: true, onPressed: () {}),
                    second: NButton.mist(no, onPressed: () {}),
                  ),
                ),
              ),
            ),
            glance: (arabic: arabic, dark: false, size: smallPhone, text: text),
          );
          final (one, two) = (tester.getRect(find.byType(NButton).first), tester.getRect(find.byType(NButton).last));
          final ticket = tester.getRect(find.byType(NTicket)).deflate(Space.x4);
          expect(ticket.expandToInclude(one).expandToInclude(two), ticket, reason: yes);
          if (beside) {
            expect(one.center.dy, two.center.dy, reason: yes);
            expect(arabic ? two.right : one.right, lessThan(arabic ? one.left : two.left), reason: yes);
          } else {
            expect(one.bottom, lessThan(two.top), reason: yes);
            expect(one.width, greaterThanOrEqualTo(two.width), reason: yes);
          }
          for (final words in [yes, no]) {
            final paragraph = tester.renderObject<RenderParagraph>(find.text(words, findRichText: true).last);
            final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: words.length));
            expect(boxes.map((box) => box.top.round()).toSet(), hasLength(1), reason: '$words is in one line');
          }
        }
      });
    }
  });

  group('ArrivalDial', () {
    testWidgets('is one sentence for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.show(
        const ArrivalDial(
          look: DialLook.driving,
          share: .7,
          figure: '6',
          caption: 'minutes',
          label: 'Bilal arrives in 6 minutes',
        ),
      );
      expect(find.bySemanticsLabel('Bilal arrives in 6 minutes'), findsOneWidget);
      expect(find.bySemanticsLabel('6'), findsNothing);
      handle.dispose();
    });

    testWidgets('is as high as its bowl, whatever it shows', (tester) async {
      for (final look in DialLook.values) {
        await tester.show(
          Align(
            alignment: Alignment.topCenter,
            child: ArrivalDial(look: look, label: 'x', radius: 150, figure: look == DialLook.planned ? '24' : null),
          ),
        );
        expect(tester.getSize(find.byType(ArrivalDial)).height, 178);
      }
    });
  });

  group('ArrivalDial, its words', () {
    /// How far the van reaches from the middle of the page, and the point that it covers when it is at the lowest point.
    (double, double) van(double radius) => (radius * 1.136 + 2, radius - ArrivalDial.strokeOf(radius) * 1.18 - 2);

    for (final width in [320.0, 360.0, 390.0, 468.0]) {
      for (final text in [1.0, 1.6]) {
        testWidgets('stand beside and above the van: ${width.round()} px, text $text', (tester) async {
          for (final arabic in [false, true]) {
            final (time, caption) = arabic ? ('١٢:٤٨', 'دقائق') : ('12:48', 'minutes');
            await tester.show(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ArrivalDial(
                    look: DialLook.driving,
                    share: .5,
                    radius: width == 468 ? 150 : 114,
                    figure: '6',
                    caption: caption,
                    left: (label: arabic ? 'انطلق' : 'Left', time: time),
                    here: (label: arabic ? 'الوصول' : 'Here', time: time),
                    label: 'x',
                  ),
                ),
              ),
              glance: (arabic: arabic, dark: false, size: Size(width, 640), text: text),
            );
            final radius = tester.getSize(find.byType(ArrivalDial)).height - 28;
            final (aside, above) = van(radius);
            final times = find.text(time);
            expect(times, findsNWidgets(2));
            for (final box in [tester.getRect(times.first), tester.getRect(times.last)]) {
              expect((box.center.dx - width / 2).abs() - box.width / 2, greaterThan(aside));
              expect(box.height, greaterThan(14), reason: 'can still be read');
            }
            expect(tester.getRect(find.text(caption)).bottom, lessThan(above));
          }
        });
      }
    }
  });

  group('PromiseGauge', () {
    /// How far the coloured arc reaches; the first arc is the empty bowl.
    PaintPattern filled(double share) => paints
      ..arc(sweepAngle: math.pi)
      ..arc(sweepAngle: -math.pi * share);

    testWidgets('sixty minutes fill it', (tester) async {
      await tester.show(
        const Center(
          child: PromiseGauge(minutes: 15, risk: PromiseLook.ok, figure: '15', unit: 'min'),
        ),
      );
      expect(find.byType(PromiseGauge), filled(.25));
      await tester.show(
        const Center(
          child: PromiseGauge(minutes: 200, risk: PromiseLook.ok, figure: '200'),
        ),
      );
      expect(find.byType(PromiseGauge), filled(1));
    });

    testWidgets('an offer fills it with the time that is left to answer', (tester) async {
      await tester.show(
        const Center(
          child: PromiseGauge(minutes: 9, share: .9, risk: PromiseLook.ok, figure: '9', unit: 'min'),
        ),
      );
      expect(find.byType(PromiseGauge), filled(.9));
    });

    testWidgets('is empty when it is too late, whatever is left', (tester) async {
      await tester.show(
        const Center(
          child: PromiseGauge(minutes: -4, share: .9, risk: PromiseLook.late, figure: '4'),
        ),
      );
      expect(find.text('!'), findsOneWidget);
      expect(find.byType(PromiseGauge), paintsExactlyCountTimes(#drawArc, 1));
    });
  });

  group('VoiceButton', () {
    testWidgets('says what a tap does, and does nothing while Nida thinks', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      Widget button(VoicePhase phase) => Center(
        child: VoiceButton(phase: phase, label: phase.name, onPressed: () => taps++),
      );
      for (final phase in VoicePhase.values) {
        await tester.show(button(phase));
        await tester.tap(find.bySemanticsLabel(phase.name));
      }
      expect(taps, VoicePhase.values.length - 1);
      handle.dispose();
    });

    testWidgets('moves only for people who like movement', (tester) async {
      const button = Center(
        child: VoiceButton(phase: VoicePhase.idle, label: 'Tap and speak', onPressed: null),
      );
      await tester.show(button);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.show(button, still: false);
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.show(const SizedBox());
      await tester.settle();
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('while somebody speaks the rings are as wide as it is loud, the outer ones a moment later', (
      tester,
    ) async {
      final level = ValueNotifier<double>(0);
      addTearDown(level.dispose);
      await tester.show(
        Center(
          child: VoiceButton(phase: VoicePhase.listening, label: 'Listening', level: level, onPressed: () {}),
        ),
        still: false,
      );
      Future<void> frames(int count) async {
        for (var i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      // From the inside to the outside.
      List<double> rings() {
        final found = <double>[];
        bool take(Symbol method, List<dynamic> arguments) {
          if (method == #drawArc) found.insert(0, (arguments.first as Rect).width / 2);
          return true;
        }

        expect(find.byType(VoiceButton), paints..everything(take));
        return found;
      }

      await frames(40);
      final quiet = rings();
      level.value = 1;
      await frames(5);
      final soon = rings();
      expect(soon.first, greaterThan(quiet.first + 1));
      expect(soon.last, moreOrLessEquals(quiet.last));
      await frames(40);
      for (final (i, ring) in rings().indexed) {
        expect(ring, greaterThan(quiet[i] + 4));
      }
      await tester.show(const SizedBox());
      await tester.settle();
    });

    test('nothing reaches farther than it says', () {
      for (final size in VoiceSize.values) {
        final bowls = [for (final (i, gap) in size.bowls.indexed) size.diameter / 2 + gap + size.bowlWidths[i] / 2];
        expect(bowls.every((edge) => edge <= size.reach), isTrue, reason: size.name);
      }
    });
  });

  group('NSay', () {
    testWidgets('writes the words that are still to be spoken in a paler colour', (tester) async {
      await tester.show(const NSay('One. Two.', spoken: 4));
      final spans = <String, Color?>{};
      tester.widget<RichText>(find.byType(RichText).first).text.visitChildren((span) {
        if (span case TextSpan(:final text?, :final style)) spans[text] = style?.color;
        return true;
      });
      expect(spans['One.'], isNull);
      expect(spans[' Two.'], NidaColors.morning.inkFaint);
    });

    testWidgets('breaks into lines of about the same length', (tester) async {
      const sentence = 'Thursday 24 December, between 6 and 8 in the evening, at home in Al Barsha.';
      List<double> widths() {
        final lines = <double, double>{};
        final boxes = tester
            .renderObject<RenderParagraph>(find.byType(RichText).first)
            .getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: sentence.length));
        for (final box in boxes) {
          lines.update(box.top, (width) => width + box.right - box.left, ifAbsent: () => box.right - box.left);
        }
        return [...lines.values];
      }

      await tester.show(const NSay(sentence));
      final balanced = widths();
      await tester.show(Builder(builder: (context) => Text(sentence, style: context.type.say)));
      final plain = widths();
      expect(balanced, hasLength(plain.length), reason: 'never a line more');
      expect(balanced.reduce(math.min) / balanced.reduce(math.max), greaterThan(.7));
      expect(balanced.last, greaterThan(plain.last));
    });
  });

  testWidgets('bones wait a moment, so that something quick never flickers', (tester) async {
    await tester.show(const NBones(label: 'Loading', child: NBone(width: 100)));
    bool visible() => tester.widget<Visibility>(find.byType(Visibility)).visible;
    expect(visible(), isFalse);
    await tester.pump(const Duration(milliseconds: 210));
    expect(visible(), isTrue);
  });

  testWidgets('in danger the first number has the whole width', (tester) async {
    final called = <String>[];
    await tester.show(
      DangerCard(
        kind: 'Smoke or fire',
        icon: NIcons.fire,
        advice: 'Leave the room now.',
        calls: [
          for (final number in ['Civil Defence 997', 'Ambulance 998', 'Police 999'])
            (label: number, onPressed: () => called.add(number)),
        ],
      ),
    );
    final buttons = find.byType(NButton);
    expect(tester.getSize(buttons.first).width, greaterThan(tester.getSize(buttons.last).width * 1.8));
    await tester.tap(buttons.first);
    expect(called, ['Civil Defence 997']);
  });
}
