import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/map/base_map.dart';
import 'package:nida_app/map/labels.dart';

import '../support/pump.dart';

void main() {
  const middle = LatLng(25.075, 55.262);
  const barsha = MapLabel(middle, en: 'Al Barsha', ar: 'البرشاء');
  final view = MapView.at(middle, zoom: 12, size: phone);
  final centre = phone.center(Offset.zero);

  /// Names of a map with something in front of them.
  Widget map(List<MapLabel> labels, [Widget? thing]) => LabelRoom(
    child: Stack(
      fit: StackFit.expand,
      children: [
        MapLabels(labels, view: view),
        ?thing,
      ],
    ),
  );

  Widget block(Rect rect, {bool round = false, double margin = 0, bool keepFree = true}) {
    const child = SizedBox.expand();
    return Positioned.fromRect(
      rect: rect,
      child: keepFree ? KeepFree(round: round, margin: margin, child: child) : child,
    );
  }

  /// Every name is written twice, first its halo.
  Matcher writes(int names) => paintsExactlyCountTimes(#drawParagraph, names * 2);
  final names = find.byType(MapLabels);

  testWidgets('a name makes room for what must be read', (tester) async {
    final on = Rect.fromCenter(center: centre, width: 60, height: 40);
    await tester.show(map([barsha]));
    expect(names, writes(1));
    await tester.show(map([barsha], block(on, keepFree: false)));
    expect(names, writes(1), reason: 'only for what is in a KeepFree');
    await tester.show(map([barsha], block(on)));
    expect(names, writes(0));
    await tester.show(map([barsha], block(on.translate(0, 200))));
    expect(names, writes(1));
  });

  testWidgets('it comes back by itself when the thing goes', (tester) async {
    final thing = ValueNotifier<double>(60);
    addTearDown(thing.dispose);
    await tester.show(
      map(
        [barsha],
        Center(
          child: ValueListenableBuilder(
            valueListenable: thing,
            builder: (context, side, _) =>
                side == 0 ? const SizedBox() : KeepFree(child: SizedBox.square(dimension: side)),
          ),
        ),
      ),
    );
    bool asked() => tester.renderObject(names).debugNeedsPaint;
    for (final side in [80.0, 0.0, 60.0]) {
      expect(asked(), isFalse);
      thing.value = side;
      await tester.pump(null, EnginePhase.layout);
      expect(asked(), isTrue, reason: 'side $side');
      // The frame above ended before it was painted, and nobody has asked for the next one.
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(names, writes(side == 0 ? 1 : 0));
    }
  });

  testWidgets('a circle keeps only its circle free, and a margin reaches further', (tester) async {
    // The lower right corner of the square touches the name, the circle inside of it does not.
    final corner = Rect.fromLTRB(centre.dx - 150, centre.dy - 120, centre.dx - 30, centre.dy - 10);
    await tester.show(map([barsha], block(corner)));
    expect(names, writes(0));
    await tester.show(map([barsha], block(corner, round: true)));
    expect(names, writes(1));
    await tester.show(map([barsha], block(corner, round: true, margin: 40)));
    expect(names, writes(0));
  });

  testWidgets('of two names that touch, the first one stays', (tester) async {
    const near = MapLabel(LatLng(25.0752, 55.2622), en: 'Al Sufouh', ar: 'الصفوح');
    const far = MapLabel(LatLng(25.11, 55.262), en: 'Umm Suqeim', ar: 'أم سقيم');
    const outside = MapLabel(LatLng(24.5, 54.4), en: 'Abu Dhabi', ar: 'أبوظبي');
    await tester.show(map([barsha, near, far, outside]));
    expect(names, writes(2));
  });

  testWidgets('without a map a KeepFree is only its child', (tester) async {
    await tester.show(const Center(child: KeepFree(margin: 20, child: SizedBox(width: 90, height: 30))));
    expect(tester.getSize(find.byType(KeepFree)), const Size(90, 30));
  });
}
