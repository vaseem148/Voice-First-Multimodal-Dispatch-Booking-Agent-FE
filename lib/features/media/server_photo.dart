import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/photos.dart';

/// A picture of the server, cut to [width] by [height]. A tap shows it large.
class ServerPhoto extends ConsumerWidget {
  const new(
    this.id, {
    required this.label,
    this.width = 96,
    this.height = 96,
    this.radius = Radii.field,
    this.onPressed,
    super.key,
  });

  final String id;

  /// What it shows, for screen readers: "Photo 1".
  final String label;
  final double width;
  final double height;
  final double radius;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final photo = ref.watch(photoBytesProvider(id));
    final box = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: switch (photo) {
          AsyncData(:final value) => Image.memory(
            value,
            fit: BoxFit.cover,
            // Not larger in memory than it is on the screen: these come from cameras.
            cacheWidth: _pixels(context),
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => _broken(colors),
          ),
          AsyncError() => _broken(colors),
          _ => NLate(
            child: NBone(width: width, height: height, radius: radius),
          ),
        },
      ),
    );
    if (photo.hasError) {
      return Pressable(
        label: '$label, ${context.words.tryAgain}',
        radius: radius,
        onPressed: () => ref.invalidate(photoBytesProvider(id)),
        builder: (_, _) => box,
      );
    }
    if (onPressed == null) {
      return Semantics(
        image: true,
        label: label,
        child: ExcludeSemantics(child: box),
      );
    }
    return Pressable(label: label, radius: radius, onPressed: onPressed, builder: (_, _) => box);
  }

  int? _pixels(BuildContext context) =>
      width.isFinite ? (width * MediaQuery.devicePixelRatioOf(context) * 1.5).round() : null;

  Widget _broken(NidaColors colors) => ColoredBox(
    color: colors.sunken,
    child: Center(child: NIcon(NIcons.refresh, color: colors.inkSoft)),
  );
}

/// The pictures of a visit or a message next to each other; a tap shows them large.
class PhotoRow extends StatelessWidget {
  const new(this.photos, {this.size = 96, super.key});

  final List<Photo> photos;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.x2,
    runSpacing: Space.x2,
    children: [
      for (final (i, photo) in photos.indexed)
        ServerPhoto(
          photo.id,
          label: '${context.words.photo} ${context.format.number(i + 1)}',
          width: size,
          height: size,
          onPressed: () => showPhotos(context, photos, first: i),
        ),
    ],
  );
}

/// Shows pictures over the whole window, one at a time.
Future<void> showPhotos(BuildContext context, List<Photo> photos, {int first = 0}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: context.words.close,
  barrierColor: const Color(0xF0000000),
  transitionDuration: context.isStill ? Duration.zero : Motion.move,
  pageBuilder: (context, _, _) => _Large(photos, first: first),
  transitionBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
);

class _Large extends StatefulWidget {
  const new(this.photos, {required this.first});

  final List<Photo> photos;
  final int first;

  @override
  State<_Large> createState() => _LargeState();
}

class _LargeState extends State<_Large> {
  late int _at = widget.first;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final photo = widget.photos[_at];
    final several = widget.photos.length > 1;
    return SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x4, 72, Space.x4, 84),
            child: Consumer(
              key: ValueKey(photo.id),
              builder: (context, ref, _) => switch (ref.watch(photoBytesProvider(photo.id))) {
                AsyncData(:final value) => InteractiveViewer(
                  maxScale: 5,
                  child: Image.memory(
                    value,
                    semanticLabel: '${words.photo} ${context.format.number(_at + 1)}',
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
                AsyncError() => Center(
                  child: NButton(words.tryAgain, onPressed: () => ref.invalidate(photoBytesProvider(photo.id))),
                ),
                _ => const SizedBox(),
              },
            ),
          ),
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: Padding(
              padding: const EdgeInsets.all(Space.x3),
              child: NRound(
                NIcons.close,
                label: words.close,
                look: RoundLook.sheet,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
          if (several)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(Space.x4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: Space.x4,
                  children: [
                    NRound(
                      NIcons.back,
                      label: words.previousPhoto,
                      look: RoundLook.sheet,
                      onPressed: _at == 0 ? null : () => setState(() => _at--),
                    ),
                    NRound(
                      NIcons.forward,
                      label: words.nextPhoto,
                      look: RoundLook.sheet,
                      onPressed: _at == widget.photos.length - 1 ? null : () => setState(() => _at++),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
