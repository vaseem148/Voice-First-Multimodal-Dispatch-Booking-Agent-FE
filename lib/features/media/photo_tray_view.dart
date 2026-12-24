import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/features/media/photo_tray.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';

/// Taking and choosing pictures, and those that were chosen. On a phone there are two buttons, in a wide window a field to drop files onto.
class PhotoTrayView extends StatefulWidget {
  const new(this.tray, {super.key});

  final PhotoTray tray;

  @override
  State<PhotoTrayView> createState() => _PhotoTrayViewState();
}

class _PhotoTrayViewState extends State<PhotoTrayView> {
  late final StreamSubscription<List<Uint8List>> _drops;
  bool _noCamera = false;

  PhotoTray get _tray => widget.tray;

  @override
  void initState() {
    super.initState();
    _drops = _tray.source.dropped.listen((files) => _tray.add(files));
  }

  @override
  void dispose() {
    unawaited(_drops.cancel());
    super.dispose();
  }

  Future<void> _take() async {
    try {
      await _tray.take();
    } on NoCamera {
      if (mounted) setState(() => _noCamera = true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _tray,
    builder: (context, _) {
      final words = context.words;
      final type = context.type;
      final colors = context.colors;
      final soft = type.small.copyWith(color: colors.inkSoft);
      final full = _tray.room < 1;
      final failure = _tray.pictures.map((it) => it.failure).nonNulls.firstOrNull;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_tray.source.hasCamera) ...[
            NButton(words.photoTake, icon: NIcons.camera, expand: true, onPressed: full ? null : _take),
            const SizedBox(height: Space.x2),
            NButton.mist(words.photoChoose, icon: NIcons.photo, expand: true, onPressed: full ? null : _tray.choose),
          ] else
            _DropField(onPressed: full ? null : _tray.choose),
          const SizedBox(height: Space.x2),
          Text(
            _noCamera ? words.photoDenied : words.photoLimit(context.format.number(_tray.limit)),
            textAlign: TextAlign.center,
            style: soft.copyWith(color: _noCamera ? colors.warn : null),
          ),
          if (_tray.pictures.isNotEmpty) ...[
            const SizedBox(height: Space.x4),
            Wrap(
              spacing: Space.x3,
              runSpacing: Space.x3,
              children: [
                for (final (i, picture) in _tray.pictures.indexed)
                  _Thumb(
                    key: ObjectKey(picture),
                    picture,
                    number: context.format.number(i + 1),
                    onRemove: () => _tray.remove(picture),
                    onAgain: () => _tray.again(picture),
                  ),
              ],
            ),
          ],
          if (failure != null) ...[
            const SizedBox(height: Space.x3),
            Semantics(
              liveRegion: true,
              child: Text(
                failure is Failure ? context.explain(failure) : words.problemPhotoUnreadable,
                style: type.small.copyWith(color: colors.bad),
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _DropField extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: Radii.card,
    onPressed: onPressed,
    builder: (context, state) {
      final colors = context.colors;
      final color = onPressed == null ? colors.inkFaint : colors.seaDeep;
      return CustomPaint(
        painter: _Dashes(state.hovered ? colors.seaDeep : colors.lineStrong),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 128),
          padding: const EdgeInsets.all(Space.x5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            color: colors.seaMist.withValues(alpha: state.hovered ? .9 : .5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: Space.x2,
            children: [
              NIcon(NIcons.photo, size: 30, color: color),
              Text(
                context.words.photoDrop,
                textAlign: TextAlign.center,
                style: context.type.strong.copyWith(color: color),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The edge of the field in short lines: something may be put here.
class _Dashes extends CustomPainter {
  const new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final edge = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), const Radius.circular(Radii.card)));
    for (final line in edge.computeMetrics()) {
      for (var at = 0.0; at < line.length; at += 13) {
        canvas.drawPath(line.extractPath(at, at + 7), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => color != old.color;
}

/// A chosen picture: pale with a rolling point while it is on its way, with a way to take it back.
class _Thumb extends StatelessWidget {
  const new(this.picture, {required this.number, required this.onRemove, required this.onAgain, super.key});

  final Picture picture;
  final String number;
  final VoidCallback onRemove;
  final VoidCallback onAgain;

  static const double _size = 96;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final failed = picture.state == PictureState.failed;
    final busy = picture.state == PictureState.waiting || picture.state == PictureState.sending;
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(Radii.field),
      child: SizedBox.square(
        dimension: _size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: colors.sunken),
            AnimatedOpacity(
              duration: context.isStill ? Duration.zero : Motion.move,
              opacity: busy || failed ? .4 : 1,
              child: Image.memory(
                picture.bytes,
                fit: BoxFit.cover,
                cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context) * 1.5).round(),
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox(),
              ),
            ),
            if (busy) const Center(child: RollingDot(size: 30)),
            if (failed) Center(child: NIcon(picture.isReadable ? NIcons.refresh : NIcons.warning, color: colors.bad)),
          ],
        ),
      ),
    );
    final name = '${words.photo} $number';
    return SizedBox(
      width: _size + Space.x2,
      height: _size + Space.x2,
      child: Stack(
        children: [
          Align(
            alignment: AlignmentDirectional.bottomStart,
            child: failed && picture.isReadable
                ? Pressable(
                    label: '$name, ${words.tryAgain}',
                    radius: Radii.field,
                    onPressed: onAgain,
                    builder: (_, _) => image,
                  )
                : Semantics(
                    image: true,
                    liveRegion: true,
                    label: busy ? words.photoSending(number) : name,
                    child: ExcludeSemantics(child: image),
                  ),
          ),
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: Pressable(
              label: words.photoRemove(number),
              tooltip: words.photoRemove(number),
              onPressed: onRemove,
              builder: (context, state) => Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: state.hovered ? colors.sunken : colors.sheet,
                  boxShadow: colors.low,
                ),
                child: const Center(child: NIcon(NIcons.close, size: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
