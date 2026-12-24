import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';

/// The words of the gallery itself. They are not in the word list, because nobody but a builder reads them.
extension GalleryWords on BuildContext {
  String tr(String en, String ar) => isArabic ? ar : en;
}

/// A part of the gallery with its name.
class Section extends StatelessWidget {
  const new({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: context.type.title)),
        const SizedBox(height: Space.x4),
        ...children,
      ],
    ),
  );
}

/// Things next to each other in wide windows and below each other on phones.
class Beside extends StatelessWidget {
  const new({required this.children, this.minWidth = 320, super.key});

  final List<Widget> children;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = (constraints.maxWidth / minWidth).floor().clamp(1, children.length);
      const gap = Space.x5;
      final width = (constraints.maxWidth - gap * (count - 1)) / count;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final child in children) SizedBox(width: width, child: child)],
      );
    },
  );
}

/// A small name above an example.
class Named extends StatelessWidget {
  const new(this.name, {required this.child, super.key});

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(name, style: context.type.tiny.copyWith(color: context.colors.inkSoft)),
      const SizedBox(height: Space.x2),
      child,
    ],
  );
}
