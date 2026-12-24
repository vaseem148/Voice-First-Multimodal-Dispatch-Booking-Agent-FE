import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/gallery/parts.dart';
import 'package:nida_app/gallery/signature.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/map/places.dart';

/// The conversation, put together from the parts below: how they are meant to stand together. Nothing in it works.
class SceneSection extends StatefulWidget {
  const new({super.key});

  @override
  State<SceneSection> createState() => _SceneSectionState();
}

class _SceneSectionState extends State<SceneSection> {
  int _state = 0;

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('The conversation, put together', 'المحادثة مجمّعة'),
    children: [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: NTabs(
          value: _state,
          onChanged: (state) => setState(() => _state = state),
          tabs: [
            NTab(0, context.tr('Start', 'البداية')),
            NTab(1, context.tr('Listening', 'أسمعك')),
            NTab(2, context.tr('Price', 'السعر')),
            NTab(3, context.tr('Booked', 'تم الحجز')),
          ],
        ),
      ),
      const SizedBox(height: Space.x4),
      Container(
        height: context.isWide ? 760 : 700,
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.sheet),
          border: Border.all(color: context.colors.line, width: 1.5),
        ),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(Radii.sheet)),
        child: context.isWide ? _WideScene(_state) : _PhoneScene(_state),
      ),
    ],
  );
}

const _jvc = LatLng(25.0566, 55.208);

VoicePhase _phaseOf(int state) =>
    const [VoicePhase.idle, VoicePhase.listening, VoicePhase.idle, VoicePhase.done][state];

String _sentence(BuildContext context, int state) => switch (state) {
  0 => context.tr('Hello Layla, this is Nida. What can we do for you?', 'مرحباً ليلى، معك نداء. كيف نقدر نساعدك؟'),
  1 => context.tr(
    'My AC is not cooling, can someone come tomorrow after six? I’m in JVC',
    'المكيف ما يبرّد، ممكن حد يجي بكرة بعد الساعة ٦؟ أنا في قرية جميرا الدائرية',
  ),
  2 => context.tr(
    'Thursday 24 December, between 6 and 8 in the evening. The price stays 228 dirhams. Shall I book it?',
    'الخميس ٢٤ ديسمبر بين ٦ و٨ مساءً. السعر نفسه ٢٢٨ درهماً. أحجز الموعد؟',
  ),
  _ => context.tr(
    'Booked. Rashid comes on Thursday between 6 and 8 in the evening.',
    'تم الحجز. راشد بيوصلك الخميس بين ٦ و٨ مساءً.',
  ),
};

int? _spoken(BuildContext context, int state) => state == 2
    ? context.tr('Thursday 24 December, between 6 and 8 in the evening.', 'الخميس ٢٤ ديسمبر بين ٦ و٨ مساءً.').length
    : null;

String _caption(BuildContext context, int state) => switch (state) {
  1 => context.tr('Listening', 'أسمعك'),
  2 => context.tr('Tap to answer', 'اضغط للرد'),
  _ => context.tr('Tap and speak', 'اضغط وتكلّم'),
};

NTicketWhat _what(BuildContext context, {bool draft = false}) => NTicketWhat(
  icon: NIcons.ac,
  service: context.tr('AC not cooling', 'المكيف لا يبرّد'),
  place: context.tr('Jumeirah Village Circle', 'قرية جميرا الدائرية'),
  day: draft ? context.tr('Wednesday 23 Dec', 'الأربعاء ٢٣ ديسمبر') : context.tr('Thursday 24 Dec', 'الخميس ٢٤ ديسمبر'),
  window: draft ? context.tr('After 6 pm', 'بعد ٦ مساءً') : context.tr('6 to 8 pm', '٦ – ٨ مساءً'),
);

Widget _ticket(BuildContext context, int state) => switch (state) {
  1 => NTicket.draft(stub: _what(context, draft: true)),
  2 => NTicket(stub: _what(context), pay: const QuotePay()),
  _ => NTicket(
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
        _what(context),
      ],
    ),
    pay: const BookedPay(),
  ),
};

NChips _starters(BuildContext context) => NChips(
  children: [
    NChip(context.tr('My AC is not cooling', 'المكيف لا يبرّد'), icon: NIcons.ac, onPressed: () {}),
    NChip(context.tr('Water is leaking', 'عندي تسريب ماء'), icon: NIcons.plumbing, onPressed: () {}),
    NChip(context.tr('I have a flat tyre', 'إطار سيارتي مثقوب'), icon: NIcons.tyre, onPressed: () {}),
    NChip(context.tr('I need a tow truck', 'أحتاج سطحة'), icon: NIcons.tow, onPressed: () {}),
  ],
);

NChips _understood(BuildContext context) => NChips(
  children: [
    NChip(context.tr('AC not cooling', 'المكيف لا يبرّد'), icon: NIcons.ac),
    NChip(context.tr('JVC', 'قرية جميرا الدائرية'), icon: NIcons.pin),
    NChip(context.tr('Tomorrow after 6 pm', 'بكرة بعد ٦ مساءً'), icon: NIcons.clock),
  ],
);

class _WideScene extends StatelessWidget {
  const new(this.state);

  final int state;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      const panel = 420.0;
      final free = size.width - panel - Space.x8;
      final voice = Offset(context.isArabic ? size.width - free / 2 : free / 2, size.height * .68);
      final home = state == 0;
      const button = VoiceSize.wide;
      return Coast(
        camera: CoastCamera(
          home ? const LatLng(25.028, 55.236) : _jvc,
          zoom: home ? 11.75 : 12.35,
          focus: Offset(voice.dx / size.width, voice.dy / size.height),
        ),
        labels: dubaiLabels,
        children: (context, view) => [
          if (home) ..._trip(context, view.call),
          Positioned(
            left: voice.dx - button.diameter / 2,
            top: voice.dy - button.diameter / 2,
            child: KeepFree(
              round: true,
              margin: button.waves,
              child: VoiceButton(
                phase: _phaseOf(state),
                size: button,
                label: _caption(context, state),
                onPressed: () {},
              ),
            ),
          ),
          Positioned(
            left: voice.dx - 130,
            width: 260,
            top: (voice.dy + button.reach + 8).clamp(0, size.height - 48),
            child: Center(child: KeepFree(child: NChip(_caption(context, state)))),
          ),
          PositionedDirectional(
            start: 36,
            top: 36,
            width: free - 60,
            child: KeepFree(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NSay(
                    _sentence(context, state),
                    style: context.type.voice.copyWith(fontSize: context.isArabic ? 36 : 40),
                    spoken: _spoken(context, state),
                    caret: state == 1,
                  ),
                  const SizedBox(height: Space.x5),
                  if (home) _starters(context) else if (state == 1) _understood(context),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            end: Space.x4,
            top: Space.x4,
            bottom: Space.x4,
            width: panel,
            child: KeepFree(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.sheet,
                  borderRadius: BorderRadius.circular(Radii.sheet),
                  boxShadow: context.colors.high,
                ),
                child: home ? const _HomePanel() : _TalkPanel(state),
              ),
            ),
          ),
          const PositionedDirectional(start: Space.x4, bottom: Space.x3, child: MapSource()),
        ],
      );
    },
  );

  /// The visit that is under way, small on the big map: the place is the letter itself.
  static List<Widget> _trip(BuildContext context, Offset Function(LatLng place) view) {
    final van = view(const LatLng(25.1062, 55.1883));
    final place = view(const LatLng(25.1181, 55.2006));
    return [
      Positioned.fill(
        child: CustomPaint(
          painter: WayPainter.small(points: [van, place], color: context.colors.ink, ground: context.colors.mapLand),
        ),
      ),
      OnMap(at: place, size: const Size.square(34), child: const NMark(size: 34)),
      OnMap(
        at: van,
        size: UnitMarker.sizeOf(15),
        child: const UnitMarker(look: UnitLook.driving, kind: UnitSign.van, heading: 42, radius: 15),
      ),
    ];
  }
}

class _HomePanel extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: Space.x4),
      child: Text(
        text,
        style: context.type.small.copyWith(fontWeight: FontWeight.w700, color: context.colors.inkSoft),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.sheet),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArrivalDial(
              look: DialLook.driving,
              share: .73,
              radius: 130,
              figure: context.tr('6', '٦'),
              caption: context.tr('minutes', 'دقائق'),
              left: (label: context.tr('Left', 'انطلق'), time: context.tr('5:49', '٥:٤٩')),
              here: (label: context.tr('Here', 'الوصول'), time: context.tr('6:11', '٦:١١')),
              label: context.tr('Bilal arrives in 6 minutes', 'بلال يصل خلال ٦ دقائق'),
            ),
            NRow(
              leading: NAvatar(context.tr('BH', 'بح'), size: 48),
              title: context.tr('Bilal is on the way', 'بلال في الطريق إليك'),
              subtitle: context.tr('Battery, Mall of the Emirates', 'البطارية، مول الإمارات'),
              trailing: NButton(context.tr('Follow', 'تتبّع'), onPressed: () {}),
            ),
            label(context.tr('Coming up', 'القادم')),
            NRow(
              leading: const NPic(NIcons.ac, size: 46),
              title: context.tr('AC not cooling', 'المكيف لا يبرّد'),
              subtitle: context.tr('Thursday 24 Dec, 6 to 8 pm', 'الخميس ٢٤ ديسمبر، ٦ – ٨ مساءً'),
              trailing: NBadge(context.tr('Booked', 'محجوز')),
            ),
            label(context.tr('Earlier', 'سابقاً')),
            NRow(
              leading: const NPic(NIcons.plumbing, size: 46),
              title: context.tr('Kitchen tap replaced', 'تبديل حنفية المطبخ'),
              subtitle: context.tr('2 December, Joseph Daniel', '٢ ديسمبر، جوزيف دانيال'),
              trailing: NButton.mist(context.tr('Book again', 'احجز مجدداً'), size: ButtonSize.small, onPressed: () {}),
            ),
            NRow(
              leading: const NPic(NIcons.lockout, size: 46),
              title: context.tr('Locked out of the car', 'المفتاح داخل السيارة'),
              subtitle: context.tr('14 November, Bilal Hassan', '١٤ نوفمبر، بلال حسن'),
              trailing: NButton.mist(context.tr('Book again', 'احجز مجدداً'), size: ButtonSize.small, onPressed: () {}),
            ),
          ],
        ),
      ),
    );
  }
}

class _TalkPanel extends StatelessWidget {
  const new(this.state);

  final int state;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(22, 14, 14, 8),
        child: Row(
          children: [
            Expanded(child: Text(context.tr('Conversation', 'المحادثة'), style: context.type.heading)),
            NRound(NIcons.sound, label: context.tr('Sound is on', 'الصوت مشغّل'), onPressed: () {}),
            NRound(NIcons.close, label: context.tr('Close', 'إغلاق'), onPressed: () {}),
          ],
        ),
      ),
      Expanded(
        child: SingleChildScrollView(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NBubble(_sentence(context, 0), by: Speaker.nida),
              if (state > 1) ...[
                const SizedBox(height: Space.x3),
                NBubble(_sentence(context, 1), by: Speaker.customer, spoken: true),
                const SizedBox(height: Space.x3),
                NBubble(_sentence(context, 2), by: Speaker.nida),
              ],
              if (state > 2) ...[
                const SizedBox(height: Space.x3),
                NBubble(context.tr('Yes, book it', 'نعم، احجز'), by: Speaker.customer),
                const SizedBox(height: Space.x3),
                NBubble(_sentence(context, 3), by: Speaker.nida),
              ],
              const SizedBox(height: Space.x4),
              _ticket(context, state),
            ],
          ),
        ),
      ),
      Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: ShapeDecoration(color: context.colors.sunken, shape: const StadiumBorder()),
        child: Row(
          children: [
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                context.tr('Write instead of speaking', 'اكتب بدلاً من الكلام'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.body.copyWith(color: context.colors.inkSoft),
              ),
            ),
            NRound(NIcons.camera, label: context.tr('Photo', 'صورة'), onPressed: () {}),
            NRound(NIcons.pin, label: context.tr('Place', 'الموقع'), onPressed: () {}),
            NRound(NIcons.send, label: context.tr('Send', 'إرسال'), look: RoundLook.ink, onPressed: () {}),
          ],
        ),
      ),
    ],
  );
}

class _PhoneScene extends StatelessWidget {
  const new(this.state);

  final int state;

  static const double _stage = 252;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final voice = Offset(size.width / 2, size.height - _stage + 98);
      final home = state == 0;
      const button = VoiceSize.phone;
      final land = context.colors.land;
      return ColoredBox(
        color: land,
        child: Stack(
          children: [
            Positioned.fill(
              child: Coast(
                camera: CoastCamera(
                  home ? const LatLng(25.092, 55.2) : _jvc,
                  zoom: home ? 10.6 : 11.2,
                  focus: Offset(.5, voice.dy / size.height),
                ),
              ),
            ),
            // The conversation stands on calm ground; the map comes out below it.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [land, land.withValues(alpha: 0)],
                      stops: home ? const [.26, .6] : const [.46, .74],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: Space.phone,
              right: Space.phone,
              top: 0,
              bottom: _stage + 10,
              child: SingleChildScrollView(
                // A conversation stands right above the voice, a greeting begins at the top.
                reverse: !home,
                padding: const EdgeInsets.only(top: Space.x5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (home)
                      const _TripCard()
                    else
                      NBubble(_sentence(context, state == 1 ? 0 : 1), by: state == 1 ? Speaker.nida : Speaker.customer),
                    SizedBox(height: home ? Space.x8 : Space.x4),
                    NSay(
                      _sentence(context, state),
                      style: state < 2 ? context.type.hero : context.type.say,
                      spoken: _spoken(context, state),
                      caret: state == 1,
                    ),
                    const SizedBox(height: Space.x4),
                    if (home) _starters(context) else if (state == 1) _understood(context) else _ticket(context, state),
                  ],
                ),
              ),
            ),
            Positioned(
              left: voice.dx - button.diameter / 2,
              top: voice.dy - button.diameter / 2,
              child: VoiceButton(phase: _phaseOf(state), label: _caption(context, state), onPressed: () {}),
            ),
            for (final (start, icon, label) in [
              (true, NIcons.camera, context.tr('Photo', 'صورة')),
              (false, NIcons.pin, context.tr('Place', 'الموقع')),
            ])
              PositionedDirectional(
                start: start ? 18 : null,
                end: start ? null : 18,
                bottom: _stage - 74 - 78,
                width: 76,
                child: Column(
                  children: [
                    NRound(icon, label: label, look: RoundLook.sheet, small: false, onPressed: () {}),
                    const SizedBox(height: 6),
                    ExcludeSemantics(child: Text(label, style: context.type.tiny)),
                  ],
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: Center(
                child: NChip(
                  state == 1 ? _caption(context, state) : context.tr('Type instead', 'اكتب بدلاً من ذلك'),
                  icon: state == 1 ? null : NIcons.keyboard,
                  onPressed: () {},
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The visit that is under way: the first thing a guest sees on a phone.
class _TripCard extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => NCard(
    padding: const EdgeInsetsDirectional.fromSTEB(16, 9, 12, 9),
    child: Row(
      children: [
        Column(
          children: [
            Text(
              context.tr('6', '٦'),
              style: context.type.price.copyWith(fontSize: 33, height: 1).copyWith(height: context.isArabic ? 1.1 : 1),
            ),
            Text(
              context.tr('min', 'دقائق'),
              style: context.type.tiny.copyWith(fontWeight: FontWeight.w700, color: context.colors.inkSoft),
            ),
          ],
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('Bilal is on the way', 'بلال في الطريق إليك'), style: context.type.strong),
              Text(
                context.tr('Battery, Mall of the Emirates', 'البطارية، مول الإمارات'),
                style: context.type.small.copyWith(color: context.colors.inkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.x2),
        NButton(context.tr('Follow', 'تتبّع'), size: ButtonSize.small, onPressed: () {}),
      ],
    ),
  );
}
