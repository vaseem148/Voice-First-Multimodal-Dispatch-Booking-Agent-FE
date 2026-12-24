import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/welcome/wide_coast.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/labels.dart';
import 'package:nida_app/map/nida_map.dart';
import 'package:nida_app/map/places.dart';

/// What the sign-in and the new account have in common: one card over the coast, on a phone a sheet that fills the screen.
class EntryCard extends StatelessWidget {
  const new({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  static const double _width = 420;

  @override
  Widget build(BuildContext context) {
    final form = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: context.type.title)),
        const SizedBox(height: Space.x5),
        ...children,
      ],
    );
    return Title(
      title: '$title · ${context.words.appName}',
      color: context.colors.land,
      child: context.isWide ? _Wide(form) : _Phone(form),
    );
  }
}

class _Wide extends StatelessWidget {
  const new(this.form);

  final Widget form;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.land,
    body: LayoutBuilder(
      builder: (context, constraints) => Coast(
        camera: wideCoast(context, constraints.biggest),
        labels: dubaiLabels,
        children: (context, view) => [
          PositionedDirectional(
            start: 40,
            top: 28,
            end: EntryCard._width + Space.x10,
            child: KeepFree(
              child: Row(
                children: [
                  Pressable(
                    onPressed: () => context.open(Paths.welcome),
                    label: context.words.appName,
                    link: true,
                    builder: (context, _) => NMark(size: 34, word: context.words.appName),
                  ),
                  const Spacer(),
                  const LookButton(),
                  const SizedBox(width: Space.x1),
                  const LanguageButton(),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            top: Space.x4,
            end: Space.x4,
            width: EntryCard._width,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight - Space.x8),
              child: KeepFree(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.colors.sheet,
                    borderRadius: BorderRadius.circular(Radii.sheet),
                    boxShadow: context.colors.high,
                  ),
                  child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(26, 28, 26, 24), child: form),
                ),
              ),
            ),
          ),
          const PositionedDirectional(start: Space.x4, bottom: Space.x3, child: MapSource()),
        ],
      ),
    ),
  );
}

class _Phone extends StatelessWidget {
  const new(this.form);

  final Widget form;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.sheet,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.phone, Space.x3, Space.phone, Space.x8),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: EntryCard._width),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    NRound(NIcons.back, label: context.words.back, onPressed: () => context.open(Paths.welcome)),
                    const Spacer(),
                    const LookButton(look: RoundLook.flat),
                    const LanguageButton(raised: false),
                  ],
                ),
                const SizedBox(height: Space.x5),
                form,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// From one card to the other, without forgetting where somebody wanted to go.
void openCard(BuildContext context, String card) {
  final next = context.location.queryParameters['next'];
  context.open(next == null ? card : '$card?next=${Uri.encodeQueryComponent(next)}');
}
