import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/tokens.dart';

/// Contrast after WCAG 2.
double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + .05, b.computeLuminance() + .05);
  return math.max(x, y) / math.min(x, y);
}

typedef _Pair = (String name, Color Function(NidaColors) on, Color Function(NidaColors) under);

void main() {
  /// Words need 4.5.
  final words = <_Pair>[
    ('ink on land', (c) => c.ink, (c) => c.land),
    ('ink on sheet', (c) => c.ink, (c) => c.sheet),
    ('ink on sunken', (c) => c.ink, (c) => c.sunken),
    ('ink on sea', (c) => c.ink, (c) => c.sea),
    ('ink on seaMist', (c) => c.ink, (c) => c.seaMist),
    ('ink on roadMist', (c) => c.ink, (c) => c.roadMist),
    ('ink on goodMist', (c) => c.ink, (c) => c.goodMist),
    ('ink on warnMist', (c) => c.ink, (c) => c.warnMist),
    ('ink on badMist', (c) => c.ink, (c) => c.badMist),
    ('onRoad on road', (c) => c.onRoad, (c) => c.road),
    ('onInk on ink', (c) => c.onInk, (c) => c.ink),
    ('onSun on sun', (c) => c.onSun, (c) => c.sun),
    ('onSun on sunPress', (c) => c.onSun, (c) => c.sunPress),
    ('onBad on badField', (c) => c.onBad, (c) => c.badField),
    ('inkSoft on land', (c) => c.inkSoft, (c) => c.land),
    ('inkSoft on sheet', (c) => c.inkSoft, (c) => c.sheet),
    ('inkSoft on sunken', (c) => c.inkSoft, (c) => c.sunken),
    ('inkSoft on seaMist', (c) => c.inkSoft, (c) => c.seaMist),
    ('inkSoft on roadMist', (c) => c.inkSoft, (c) => c.roadMist),
    ('inkFaint on land', (c) => c.inkFaint, (c) => c.land),
    ('inkFaint on sheet', (c) => c.inkFaint, (c) => c.sheet),
    ('seaDeep on land', (c) => c.seaDeep, (c) => c.land),
    ('seaDeep on sheet', (c) => c.seaDeep, (c) => c.sheet),
    ('seaDeep on seaMist', (c) => c.seaDeep, (c) => c.seaMist),
    ('good on land', (c) => c.good, (c) => c.land),
    ('good on sheet', (c) => c.good, (c) => c.sheet),
    ('good on goodMist', (c) => c.good, (c) => c.goodMist),
    ('warn on land', (c) => c.warn, (c) => c.land),
    ('warn on sheet', (c) => c.warn, (c) => c.sheet),
    ('warn on warnMist', (c) => c.warn, (c) => c.warnMist),
    ('bad on land', (c) => c.bad, (c) => c.land),
    ('bad on sheet', (c) => c.bad, (c) => c.sheet),
    ('bad on badMist', (c) => c.bad, (c) => c.badMist),
    ('mapLabel on mapLand', (c) => c.mapLabel, (c) => c.mapLand),
    ('mapLabel on sea', (c) => c.mapLabel, (c) => c.sea),
  ];

  /// Shapes that mean something need 3, and so does the example in a field.
  final shapes = <_Pair>[
    ('inkFaint on sunken', (c) => c.inkFaint, (c) => c.sunken),
    ('sun on land', (c) => c.sun, (c) => c.land),
    ('sun on sheet', (c) => c.sun, (c) => c.sheet),
    ('sun on mapLand', (c) => c.sun, (c) => c.mapLand),
    ('lineStrong on sheet', (c) => c.lineStrong, (c) => c.sheet),
    ('lineStrong on land', (c) => c.lineStrong, (c) => c.land),
  ];

  for (final (look, colors) in [('morning', NidaColors.morning), ('evening', NidaColors.evening)]) {
    for (final (pairs, least) in [(words, 4.5), (shapes, 3.0)]) {
      for (final (name, on, under) in pairs) {
        test('$look: $name is at least $least', () {
          expect(contrast(on(colors), under(colors)), greaterThanOrEqualTo(least));
        });
      }
    }
  }

  test('a theme that is on its way to the other one has every colour of both', () {
    expect(NidaColors.morning.lerp(NidaColors.evening, 0).land, NidaColors.morning.land);
    expect(NidaColors.morning.lerp(NidaColors.evening, 1).shadow, NidaColors.evening.shadow);
    expect(NidaColors.morning.lerp(NidaColors.evening, 1).mapLabel, NidaColors.evening.mapLabel);
  });
}
