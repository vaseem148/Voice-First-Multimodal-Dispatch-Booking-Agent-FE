import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/gallery/parts.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/map/places.dart';

class LetterSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('The letter', 'الحرف'),
    children: [
      Wrap(
        spacing: Space.x10,
        runSpacing: Space.x5,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const NMark(size: 96),
          NMark(size: 44, word: context.tr('Nida', 'نداء')),
          Container(
            padding: const EdgeInsets.all(Space.x4),
            decoration: BoxDecoration(color: context.colors.ink, borderRadius: BorderRadius.circular(22)),
            child: NMark(size: 56, bowl: context.colors.onInk),
          ),
          const RollingDot(size: 72),
          const RollingDot(size: 28),
        ],
      ),
    ],
  );
}

class TypeSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Section(
      title: context.tr('Type', 'الخط'),
      children: [
        for (final (name, style, text) in [
          (
            'voice',
            type.voice,
            context.tr(
              'Bilal is on the way. Arrival 6:10 to 6:13 pm.',
              'بلال في الطريق إليك. الوصول ٦:١٠ – ٦:١٣ مساءً.',
            ),
          ),
          (
            'hero',
            type.hero,
            context.tr('Hello Layla, this is Nida. What can we do for you?', 'مرحباً ليلى، معك نداء. كيف نقدر نساعدك؟'),
          ),
          (
            'say',
            type.say,
            context.tr('Thursday 24 December, between 6 and 8 in the evening.', 'الخميس ٢٤ ديسمبر بين ٦ و٨ مساءً.'),
          ),
          ('title', type.title, context.tr('Cancel this visit?', 'إلغاء هذه الزيارة؟')),
          ('heading', type.heading, context.tr('AC not cooling', 'المكيف لا يبرّد')),
          ('strong', type.strong, context.tr('Rashid Karim', 'راشد كريم')),
          (
            'body',
            type.body,
            context.tr('The price stays 228 dirhams. Shall I book it?', 'السعر نفسه ٢٢٨ درهماً. أحجز الموعد؟'),
          ),
          ('small', type.small, context.tr('Jumeirah Village Circle', 'قرية جميرا الدائرية')),
          ('tiny', type.tiny, context.tr('Held until 6:20 pm', 'السعر ثابت حتى ٦:٢٠ م')),
          // Not in the typeface: phones have these characters, the web gets them from web/fonts.
          ('others', type.body, '👍 नमस्ते, Спасибо, നന്ദി'),
          ('price', type.price, context.tr('AED 228', '٢٢٨ درهم')),
          ('figure', type.figure, context.tr('88.5%', '٨٨٫٥٪')),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SizedBox(
                  width: 72,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    heightFactor: 1,
                    child: Ltr(name, style: type.tiny.copyWith(color: context.colors.inkSoft)),
                  ),
                ),
                Expanded(child: NBalanced.text(text, style: style)),
              ],
            ),
          ),
      ],
    );
  }
}

class ColorSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Section(
      title: context.tr('Colours', 'الألوان'),
      children: [
        Wrap(
          spacing: Space.x3,
          runSpacing: Space.x4,
          children: [
            for (final (name, color) in [
              ('land', c.land), ('sheet', c.sheet), ('sunken', c.sunken), ('sea', c.sea), ('seaMist', c.seaMist), //
              ('seaDeep', c.seaDeep),
              ('road', c.road),
              ('roadMist', c.roadMist),
              ('ink', c.ink),
              ('inkSoft', c.inkSoft),
              ('inkFaint', c.inkFaint),
              ('line', c.line),
              ('lineStrong', c.lineStrong),
              ('sun', c.sun),
              ('sunPress', c.sunPress),
              ('good', c.good),
              ('goodMist', c.goodMist),
              ('warn', c.warn),
              ('warnMist', c.warnMist),
              ('warnMark', c.warnMark),
              ('bad', c.bad),
              ('badMist', c.badMist),
              ('badField', c.badField),
              ('ripple1', c.ripple1),
              ('ripple2', c.ripple2),
              ('ripple3', c.ripple3), ('ripple4', c.ripple4),
            ])
              SizedBox(
                width: 84,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(Radii.field),
                        border: Border.all(color: c.lineStrong.withValues(alpha: .35)),
                      ),
                    ),
                    const SizedBox(height: Space.x1),
                    Ltr(name, style: context.type.tiny),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class IconSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('Icons', 'الأيقونات'),
    children: [
      Wrap(
        spacing: Space.x2,
        runSpacing: Space.x4,
        children: [
          for (final icon in NIcons.all)
            SizedBox(
              width: 92,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      NIcon(icon, size: 28),
                      // A sign has one cut only.
                      if (icon.line != null || icon.stroke != null) ...[
                        const SizedBox(width: 6),
                        NIcon(icon, size: 18),
                        const SizedBox(width: 6),
                        NIcon(icon, size: 18, tone: IconTone.fill),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Ltr(
                    icon.name,
                    style: context.type.tiny.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      color: context.colors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ],
  );
}

class MapSection extends StatelessWidget {
  const new({super.key});

  static const _van = LatLng(25.1062, 55.1883);
  static const _home = LatLng(25.1181, 55.2006);
  static const _corner = LatLng(25.1204, 55.2024);

  @override
  Widget build(BuildContext context) => Section(
    title: context.tr('Map', 'الخريطة'),
    children: [
      Beside(
        minWidth: 460,
        children: [
          Named(
            context.tr('Coast, with a trip', 'الساحل مع رحلة'),
            child: SizedBox(
              height: 380,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.sheet),
                child: Coast(
                  camera: const CoastCamera(LatLng(25.1122, 55.1945), zoom: 13.55),
                  labels: dubaiLabels,
                  children: (context, view) => [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: WayPainter(
                          points: [view(_van), view(_corner), view(_home)],
                          color: context.colors.ink,
                          ground: context.colors.mapLand,
                        ),
                      ),
                    ),
                    OnMap(at: view(_home), size: const PlaceMarker.home().size, child: const PlaceMarker.home()),
                    OnMap(
                      at: view(_van),
                      size: UnitMarker.sizeOf(24),
                      child: const UnitMarker(
                        look: UnitLook.driving,
                        kind: UnitSign.van,
                        heading: 42,
                        radius: 24,
                        halo: true,
                      ),
                    ),
                    const PositionedDirectional(start: 12, bottom: 10, child: MapSource()),
                  ],
                ),
              ),
            ),
          ),
          Named(
            context.tr('Units, jobs and a live call', 'الوحدات والمهام ومكالمة جارية'),
            child: SizedBox(
              height: 380,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.sheet),
                child: Coast(
                  camera: const CoastCamera(LatLng(25.145, 55.262), zoom: 11),
                  labels: dubaiLabels,
                  children: (context, view) => [
                    for (final (place, look, kind, heading) in const [
                      (LatLng(25.0925, 55.1605), UnitLook.driving, UnitSign.van, 215.0),
                      (LatLng(25.171, 55.2484), UnitLook.offered, UnitSign.tools, 0.0),
                      (LatLng(25.2407, 55.352), UnitLook.free, UnitSign.van, 0.0),
                      (LatLng(25.17, 55.41), UnitLook.atCustomer, UnitSign.tools, 0.0),
                      (LatLng(25.274, 55.333), UnitLook.driving, UnitSign.tow, 120.0),
                      (LatLng(24.99, 55.19), UnitLook.off, UnitSign.tools, 0.0),
                    ])
                      OnMap(
                        at: view(place),
                        size: UnitMarker.sizeOf(11.5),
                        child: UnitMarker(look: look, kind: kind, heading: heading),
                      ),
                    for (final (place, risk) in const [
                      (LatLng(25.207, 55.2475), PromiseLook.ok),
                      (LatLng(25.1795, 55.2884), PromiseLook.risk),
                      (LatLng(25.0783, 55.1309), PromiseLook.late),
                    ])
                      OnMap(
                        at: view(place),
                        size: PlaceMarker.job(risk: risk).size,
                        child: PlaceMarker.job(risk: risk),
                      ),
                    OnMap(
                      at: view(const LatLng(25.0566, 55.208)),
                      size: const PlaceMarker.call().size,
                      child: const PlaceMarker.call(),
                    ),
                    const PositionedDirectional(start: 12, bottom: 10, child: MapSource()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.x5),
      Named(
        context.tr('A map to use: drag it, zoom in for the streets', 'خريطة للاستخدام: اسحبها وكبّرها لترى الشوارع'),
        child: const SizedBox(
          height: 380,
          child: ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(Radii.sheet)),
            child: NidaMap(center: LatLng(25.1972, 55.2744), zoom: 12.4, labels: dubaiLabels),
          ),
        ),
      ),
    ],
  );
}
