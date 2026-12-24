import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/gallery/signature.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/nida_map.dart';

import '../../test/flutter_test_config.dart';
import '../../test/support/pump.dart';

/// Draws `web/preview.png`, the picture that stands beside a link to the app, out of the parts of the app:
///
///     flutter test tool/assets/preview.dart
Future<void> main() => testExecutable(() {
  testWidgets('web/preview.png', (tester) async {
    debugDisableShadows = false;
    await tester.show(const _Preview(), glance: (arabic: false, dark: false, size: _size, text: 1));
    final picture = tester.renderObject<RenderRepaintBoundary>(find.byKey(_picture));
    await tester.runAsync(() async {
      final image = await picture.toImage(pixelRatio: 1200 / _size.width);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('web/preview.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    debugDisableShadows = true;
  });
});

/// Two thirds of 1200 × 630: links are often shown small, so everything on the picture is large.
const _size = Size(800, 420);
const _picture = Key('picture');

class _Preview extends StatelessWidget {
  const new();

  static const _voice = Offset(330, 322);

  @override
  Widget build(BuildContext context) {
    const button = VoiceSize.wide;
    return RepaintBoundary(
      key: _picture,
      child: Coast(
        camera: CoastCamera(
          const LatLng(25.062, 55.214),
          zoom: 11.2,
          focus: Offset(_voice.dx / _size.width, _voice.dy / _size.height),
        ),
        children: (context, view) => [
          Positioned(
            left: _voice.dx - button.diameter / 2,
            top: _voice.dy - button.diameter / 2,
            child: VoiceButton(phase: VoicePhase.idle, size: button, label: context.words.voiceIdle, onPressed: () {}),
          ),
          Positioned(
            left: 40,
            top: 34,
            width: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NMark(size: 34, word: context.words.appName),
                const SizedBox(height: Space.x5),
                NBalanced.text(context.words.welcomeTitle, style: context.type.voice.copyWith(fontSize: 52)),
              ],
            ),
          ),
          const Positioned(
            right: 32,
            top: 44,
            width: 326,
            child: NTicket(
              stub: NTicketWhat(
                icon: NIcons.ac,
                service: 'AC not cooling',
                place: 'Jumeirah Village Circle',
                day: 'Thursday 24 Dec',
                window: '6 to 8 pm',
              ),
              pay: QuotePay(),
            ),
          ),
          const Positioned(left: Space.x3, bottom: Space.x2, child: MapSource()),
        ],
      ),
    );
  }
}
