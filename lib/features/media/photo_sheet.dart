import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/media/photo_source.dart';
import 'package:nida_app/features/media/photo_tray.dart';
import 'package:nida_app/features/media/photo_tray_view.dart';
import 'package:nida_app/l10n/words.dart';

/// Asks for pictures of the problem and sends them to the conversation. What comes back is ready to go with a message; null when somebody goes back.
Future<List<Photo>?> askForPhotos(BuildContext context, {required String conversationId, int limit = 4}) =>
    showNSheet<List<Photo>>(
      context,
      title: context.words.photoTitle,
      builder: (_) => _PhotoSheet(conversationId, limit),
    );

class _PhotoSheet extends ConsumerStatefulWidget {
  const new(this.conversationId, this.limit);

  final String conversationId;
  final int limit;

  @override
  ConsumerState<_PhotoSheet> createState() => _PhotoSheetState();
}

class _PhotoSheetState extends ConsumerState<_PhotoSheet> {
  late final PhotoTray _tray;

  @override
  void initState() {
    super.initState();
    final api = ref.read(apiProvider);
    _tray = PhotoTray(
      source: ref.read(photoSourceProvider),
      limit: widget.limit,
      send: (file) => api.uploadPhoto(
        purpose: PhotoPurpose.problem,
        conversationId: widget.conversationId,
        bytes: file.bytes,
        contentType: file.type,
      ),
    );
  }

  @override
  void dispose() {
    _tray.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PhotoTrayView(_tray),
      const SizedBox(height: Space.x5),
      ListenableBuilder(
        listenable: _tray,
        builder: (context, _) {
          final count = _tray.pictures.length;
          return NButton.sun(
            context.words.photoSend(count < 1 ? 1 : count, context.format.number(count)),
            icon: NIcons.send,
            expand: true,
            busy: _tray.isBusy,
            onPressed: _tray.isReady ? () => Navigator.of(context).pop(_tray.photos) : null,
          );
        },
      ),
    ],
  );
}
