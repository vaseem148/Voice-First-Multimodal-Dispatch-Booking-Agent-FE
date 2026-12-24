import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/photos.dart';

/// A photo of a customer or a technician, small; a tap shows it large.
class DeskPhoto extends ConsumerWidget {
  const new(this.photo, {this.height = 132, super.key});

  final Photo photo;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final bytes = ref.watch(photoBytesProvider(photo.id));
    final width = (height * photo.width / photo.height).clamp(height * .6, height * 1.8);
    return Pressable(
      label: words.photo,
      radius: Radii.field,
      onPressed: switch (bytes) {
        AsyncData(:final value) => () => showNSheet<void>(
          context,
          title: words.photo,
          width: 720,
          builder: (context) => ClipRRect(
            borderRadius: BorderRadius.circular(Radii.field),
            child: Image.memory(value, fit: BoxFit.contain, semanticLabel: words.photo),
          ),
        ),
        AsyncError() => () => ref.invalidate(photoBytesProvider(photo.id)),
        _ => null,
      },
      builder: (context, state) => ClipRRect(
        borderRadius: BorderRadius.circular(Radii.field),
        child: Container(
          width: width,
          height: height,
          color: context.colors.sunken,
          alignment: Alignment.center,
          child: switch (bytes) {
            AsyncData(:final value) => Image.memory(
              value,
              width: width,
              height: height,
              fit: BoxFit.cover,
              cacheHeight: (height * MediaQuery.devicePixelRatioOf(context)).round(),
              excludeFromSemantics: true,
            ),
            AsyncError() => NIcon(NIcons.refresh, color: context.colors.inkSoft),
            _ => null,
          },
        ),
      ),
    );
  }
}
