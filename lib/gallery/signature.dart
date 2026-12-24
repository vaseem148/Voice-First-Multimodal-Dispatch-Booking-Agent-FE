import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/gallery/parts.dart';

/// The parts that make Nida Nida: ticket, dial, gauge, voice.
class TicketSection extends StatefulWidget {
  const new({super.key});

  @override
  State<TicketSection> createState() => _TicketSectionState();
}

class _TicketSectionState extends State<TicketSection> {
  bool _written = false;

  @override
  Widget build(BuildContext context) {
    final what = NTicketWhat(
      icon: NIcons.ac,
      service: context.tr('AC not cooling', 'المكيف لا يبرّد'),
      place: context.tr('Jumeirah Village Circle', 'قرية جميرا الدائرية'),
      day: context.tr('Thursday 24 Dec', 'الخميس ٢٤ ديسمبر'),
      window: context.tr('6 to 8 pm', '٦ – ٨ مساءً'),
    );
    return Section(
      title: context.tr('Ticket', 'التذكرة'),
      children: [
        Beside(
          children: [
            Named(
              context.tr('Quote', 'عرض السعر'),
              child: NTicket(stub: what, pay: const QuotePay()),
            ),
            Named(
              context.tr('Booked', 'محجوز'),
              child: NTicket(
                stub: Column(
                  children: [
                    Row(
                      children: [
                        NBadge.good(context.tr('Booked', 'تم الحجز')),
                        const Spacer(),
                        Ltr('ND-730452', style: context.type.small.copyWith(color: context.colors.inkSoft)),
                      ],
                    ),
                    const SizedBox(height: Space.x3),
                    what,
                  ],
                ),
                pay: const BookedPay(),
              ),
            ),
            Named(
              context.tr('Draft; tap to complete it', 'مسودة؛ اضغط لإكمالها'),
              child: GestureDetector(
                onTap: () => setState(() => _written = !_written),
                child: _written
                    ? NTicket(stub: what, pay: const QuotePay())
                    : NTicket.draft(
                        stub: NTicketWhat(
                          icon: NIcons.ac,
                          service: context.tr('AC not cooling', 'المكيف لا يبرّد'),
                          place: context.tr('Jumeirah Village Circle', 'قرية جميرا الدائرية'),
                          window: context.tr('After 6 pm', 'بعد ٦ مساءً'),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Below the tear of a quote: price, lines, until when, and the two answers.
class QuotePay extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final soft = type.small.copyWith(color: context.colors.inkSoft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: Space.x2,
          children: [
            Text(context.tr('AED 228', '٢٢٨ درهم'), style: type.price),
            Text(context.tr('with VAT', 'شامل الضريبة'), style: type.body.copyWith(color: context.colors.inkSoft)),
          ],
        ),
        const SizedBox(height: 7),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Space.x3,
            children: [
              Text(context.tr('Work 149, call-out 79', 'العمل ١٤٩، الزيارة ٧٩'), style: soft),
              Text(context.tr('Held until 6:20 pm', 'السعر ثابت حتى ٦:٢٠ م'), style: soft),
            ],
          ),
        ),
        const SizedBox(height: 15),
        NTicketButtons(
          first: NButton.sun(context.tr('Yes, book it', 'نعم، احجز'), expand: true, onPressed: () {}),
          second: NButton.mist(context.tr('Another time', 'وقت آخر'), onPressed: () {}),
        ),
      ],
    );
  }
}

/// Below the tear of a booking: who comes, and the way to the booking.
class BookedPay extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      NRow(
        padding: EdgeInsets.zero,
        leading: NAvatar(context.tr('RK', 'رك')),
        title: context.tr('Rashid Karim', 'راشد كريم'),
        subtitle: context.tr('AC technician', 'فني تكييف'),
        trailing: Text(context.tr('AED 228', '٢٢٨ درهم'), style: context.type.heading.copyWith(fontSize: 21)),
      ),
      const SizedBox(height: 15),
      NTicketButtons(
        first: NButton(context.tr('See the booking', 'عرض الحجز'), expand: true, onPressed: () {}),
        second: NButton.mist(context.tr('Calendar', 'التقويم'), onPressed: () {}),
      ),
    ],
  );
}

class DialSection extends StatefulWidget {
  const new({super.key});

  @override
  State<DialSection> createState() => _DialSectionState();
}

class _DialSectionState extends State<DialSection> {
  double _share = .73;

  @override
  Widget build(BuildContext context) {
    Widget sheet(Widget dial) => Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: context.colors.sheet,
        borderRadius: BorderRadius.circular(Radii.sheet),
        boxShadow: context.colors.low,
      ),
      child: Column(
        children: [
          dial,
          const SizedBox(height: Space.x5),
        ],
      ),
    );
    final left = (label: context.tr('Left', 'انطلق'), time: context.tr('5:49', '٥:٤٩'));
    final here = (label: context.tr('Here', 'الوصول'), time: context.tr('6:11', '٦:١١'));
    return Section(
      title: context.tr('Arrival dial and gauge', 'مؤشر الوصول'),
      children: [
        Beside(
          children: [
            Named(
              context.tr('On the way; tap to drive on', 'في الطريق؛ اضغط للمتابعة'),
              child: GestureDetector(
                onTap: () => setState(() => _share = _share > .9 ? .1 : _share + .12),
                child: sheet(
                  ArrivalDial(
                    look: DialLook.driving,
                    share: _share,
                    figure: context.tr('6', '٦'),
                    caption: context.tr('minutes', 'دقائق'),
                    left: left,
                    here: here,
                    label: context.tr('Bilal arrives in 6 minutes', 'بلال يصل خلال ٦ دقائق'),
                  ),
                ),
              ),
            ),
            Named(
              context.tr('Here', 'وصل'),
              child: sheet(
                ArrivalDial(
                  look: DialLook.here,
                  caption: context.tr('Bilal is here', 'بلال وصل'),
                  label: context.tr('Bilal is here', 'بلال وصل'),
                ),
              ),
            ),
            Named(
              context.tr('On another day', 'في يوم آخر'),
              child: sheet(
                ArrivalDial(
                  look: DialLook.planned,
                  figure: context.tr('24', '٢٤'),
                  caption: context.tr('December', 'ديسمبر'),
                  label: context.tr('24 December', '٢٤ ديسمبر'),
                ),
              ),
            ),
            Named(
              context.tr('Looking for a unit', 'نبحث عن وحدة'),
              child: sheet(
                ArrivalDial(
                  look: DialLook.looking,
                  label: context.tr('We are looking for the right unit', 'نبحث عن الوحدة المناسبة'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.x6),
        Named(
          context.tr('Minutes in hand: late, at risk, fine', 'الدقائق المتبقية: متأخر، في خطر، جيد'),
          child: Wrap(
            spacing: Space.x5,
            runSpacing: Space.x3,
            children: [
              for (final (minutes, risk, figure) in [
                (-4, PromiseLook.late, ''),
                (4, PromiseLook.risk, context.tr('4', '٤')),
                (12, PromiseLook.risk, context.tr('12', '١٢')),
                (22, PromiseLook.ok, context.tr('22', '٢٢')),
                (48, PromiseLook.ok, context.tr('48', '٤٨')),
                (98, PromiseLook.ok, context.tr('98', '٩٨')),
                (110, PromiseLook.ok, context.tr('110', '١١٠')),
              ])
                PromiseGauge(minutes: minutes, risk: risk, figure: figure, unit: context.tr('min', 'د')),
            ],
          ),
        ),
      ],
    );
  }
}

class VoiceSection extends StatefulWidget {
  const new({super.key});

  @override
  State<VoiceSection> createState() => _VoiceSectionState();
}

class _VoiceSectionState extends State<VoiceSection> with SingleTickerProviderStateMixin {
  VoicePhase _phase = VoicePhase.idle;
  final _level = ValueNotifier<double>(0);
  late final _speech = AnimationController(vsync: this, duration: const Duration(seconds: 6))..addListener(_speak);

  /// Something like the loudness of a sentence.
  void _speak() {
    final t = _speech.value * 6;
    _level.value = (.5 + .5 * math.sin(t * 9)) * (.45 + .55 * math.sin(t * 2.3).abs());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!context.isStill && !_speech.isAnimating) _speech.repeat();
  }

  @override
  void dispose() {
    _speech.dispose();
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String name(VoicePhase phase) => switch (phase) {
      VoicePhase.idle => context.tr('Tap and speak', 'اضغط وتكلّم'),
      VoicePhase.listening => context.tr('Listening', 'أسمعك'),
      VoicePhase.thinking => context.tr('One moment', 'لحظة'),
      VoicePhase.speaking => context.tr('Tap to interrupt', 'اضغط للمقاطعة'),
      VoicePhase.done => context.tr('Booked', 'تم الحجز'),
      VoicePhase.off => context.tr('Cannot listen', 'لا يمكن الاستماع'),
    };
    Widget button(VoicePhase phase, VoiceSize size, {bool person = false, VoidCallback? onPressed}) => SizedBox(
      width: size.reach * 2,
      height: size.reach * 2,
      child: Center(
        child: VoiceButton(
          phase: phase,
          size: size,
          level: phase == VoicePhase.listening ? _level : null,
          person: person,
          label: name(phase),
          onPressed: onPressed ?? () {},
        ),
      ),
    );
    return Section(
      title: context.tr('Voice', 'الصوت'),
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.x5,
          runSpacing: Space.x5,
          children: [
            Column(
              children: [
                button(
                  _phase,
                  context.isWide ? VoiceSize.wide : VoiceSize.phone,
                  onPressed: () =>
                      setState(() => _phase = VoicePhase.values[(_phase.index + 1) % VoicePhase.values.length]),
                ),
                NChip(name(_phase)),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (final phase in VoicePhase.values)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(scale: .8, child: button(phase, VoiceSize.phone)),
                      Text(name(phase), style: context.type.tiny),
                    ],
                  ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(scale: .8, child: button(VoicePhase.idle, VoiceSize.phone, person: true)),
                    Text(context.tr('A colleague answers', 'زميل يرد'), style: context.type.tiny),
                  ],
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: Space.x6),
        Named(
          context.tr('Voiceprint', 'بصمة المحادثة'),
          child: VoicePrint(
            label: context.tr(
              '11 messages, 5 from the customer, 2 from a colleague',
              '١١ رسالة، منها ٥ من العميل و٢ من زميل',
            ),
            strokes: const [
              (by: Speaker.nida, size: 3),
              (by: Speaker.customer, size: 5),
              (by: Speaker.nida, size: 4),
              (by: Speaker.customer, size: 1),
              (by: Speaker.nida, size: 3),
              (by: Speaker.customer, size: 4),
              (by: Speaker.person, size: 4),
              (by: Speaker.customer, size: 2),
              (by: Speaker.person, size: 3),
              (by: Speaker.customer, size: 1),
              (by: Speaker.nida, size: 2),
            ],
          ),
        ),
      ],
    );
  }
}

class TalkSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('What is said', 'ما يقال'),
    children: [
      Beside(
        minWidth: 360,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NBubble(
                context.tr(
                  'My AC is not cooling, can someone come tomorrow after six?',
                  'المكيف ما يبرّد، ممكن حد يجي بكرة بعد الساعة ٦؟',
                ),
                by: Speaker.customer,
                spoken: true,
              ),
              const SizedBox(height: Space.x3),
              NBubble(
                context.tr(
                  'That is 228 dirhams with VAT. Shall I book it?',
                  'السعر ٢٢٨ درهماً شامل الضريبة. أحجز الموعد؟',
                ),
                by: Speaker.nida,
              ),
              const SizedBox(height: Space.x3),
              NBubble(
                context.tr('Are you outside now?', 'هل خرجت الآن؟'),
                by: Speaker.person,
                name: context.tr('Mariam', 'مريم'),
              ),
              const SizedBox(height: Space.x3),
              NBubble(context.tr('Yes', 'نعم'), by: Speaker.customer, pending: true),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NSay(
                context.tr(
                  'Thursday 24 December, between 6 and 8 in the evening. The price stays 228 dirhams.',
                  'الخميس ٢٤ ديسمبر بين ٦ و٨ مساءً. السعر نفسه ٢٢٨ درهماً.',
                ),
                spoken: context
                    .tr('Thursday 24 December, between 6 and 8 in the evening.', 'الخميس ٢٤ ديسمبر بين ٦ و٨ مساءً.')
                    .length,
              ),
              const SizedBox(height: Space.x5),
              NSay(
                context.tr('My AC is not cooling, can someone', 'المكيف ما يبرّد، ممكن حد'),
                style: context.type.hero,
                caret: true,
              ),
            ],
          ),
          DangerCard(
            kind: context.tr('Smoke or fire', 'دخان أو حريق'),
            icon: NIcons.fire,
            advice: context.tr(
              'Leave the room now, close the door and call Civil Defence on 997 from outside.',
              'اخرج من الغرفة الآن وأغلق الباب واتصل بالدفاع المدني على ٩٩٧ من الخارج.',
            ),
            calls: [
              (label: context.tr('Civil Defence 997', 'الدفاع المدني ٩٩٧'), onPressed: () {}),
              (label: context.tr('Ambulance 998', 'الإسعاف ٩٩٨'), onPressed: () {}),
              (label: context.tr('Police 999', 'الشرطة ٩٩٩'), onPressed: () {}),
            ],
          ),
        ],
      ),
    ],
  );
}
