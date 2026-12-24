import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/gallery/basics.dart';
import 'package:nida_app/gallery/controls.dart';
import 'package:nida_app/gallery/parts.dart';
import 'package:nida_app/gallery/scene.dart';
import 'package:nida_app/gallery/signature.dart';

/// Every component of Nida in every state. No page links here; open `/gallery` or `/ar/gallery`.
class GalleryPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = context.isWide;
    return Title(
      title: context.tr('Components · Nida', 'المكونات · نداء'),
      color: context.colors.land,
      child: Scaffold(
        backgroundColor: context.colors.land,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: wide ? Space.x10 : Space.phone, vertical: Space.x5),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: NMark(size: wide ? 34 : 27, word: context.tr('Nida', 'نداء')),
                          ),
                        ),
                        const LookButton(),
                        const LanguageButton(),
                      ],
                    ),
                    const SizedBox(height: Space.x6),
                    const SceneSection(),
                    const LetterSection(),
                    const TicketSection(),
                    const DialSection(),
                    const VoiceSection(),
                    const TalkSection(),
                    const ButtonSection(),
                    const FieldSection(),
                    const ChipSection(),
                    const CardSection(),
                    const TableSection(),
                    const OverlaySection(),
                    const StateSection(),
                    const MapSection(),
                    const TypeSection(),
                    const ColorSection(),
                    const IconSection(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
