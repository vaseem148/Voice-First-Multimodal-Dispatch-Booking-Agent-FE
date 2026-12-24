import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';

/// Asks how the technician finds the customer, with what is known already, and saves it. True when it is saved.
Future<bool> askForNote(BuildContext context, String id) async =>
    await showNSheet<bool>(context, title: context.words.addressNote, width: 460, builder: (_) => _NoteSheet(id)) ??
    false;

class _NoteSheet extends ConsumerStatefulWidget {
  const new(this.id);

  final String id;

  @override
  ConsumerState<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends ConsumerState<_NoteSheet> {
  late final _text = TextEditingController(text: ref.read(bookingProvider(widget.id)).value?.booking.addressNote);
  Failure? _failure;
  bool _busy = false;

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await ref.read(bookingProvider(widget.id).notifier).describe(_text.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } on Failure catch (failure) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failure = failure;
        });
      }
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      NField(
        label: context.words.addNote,
        controller: _text,
        example: context.words.addressNoteExample,
        error: _failure == null ? null : context.explain(_failure!),
        autofocus: true,
        maxLines: 3,
        // As long as the server takes it.
        maxLength: 200,
      ),
      const SizedBox(height: Space.x5),
      ListenableBuilder(
        listenable: _text,
        builder: (context, _) =>
            NButton(context.words.save, expand: true, busy: _busy, onPressed: _text.text.trim().isEmpty ? null : _save),
      ),
    ],
  );
}
