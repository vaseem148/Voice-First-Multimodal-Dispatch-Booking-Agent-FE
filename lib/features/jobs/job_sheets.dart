import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/features/media/photo_source.dart';
import 'package:nida_app/features/media/photo_tray.dart';
import 'package:nida_app/features/media/photo_tray_view.dart';
import 'package:nida_app/l10n/words.dart';

/// So long the server takes a note.
const int _longest = 200;

/// Why somebody does not take a job. One tap is enough; the sentence becomes the note.
Future<String?> askWhyNot(BuildContext context) =>
    showNSheet<String>(context, title: context.words.declineWhy, width: 440, builder: (_) => const _WhyNot());

class _WhyNot extends StatefulWidget {
  const new();

  @override
  State<_WhyNot> createState() => _WhyNotState();
}

class _WhyNotState extends State<_WhyNot> {
  bool _other = false;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    void say(String note) => Navigator.of(context).pop(note);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.x2,
      children: [
        if (!_other)
          for (final reason in [words.declineFar, words.declineTools, words.declineVan])
            NButton.mist(reason, size: ButtonSize.large, expand: true, onPressed: () => say(reason)),
        if (_other)
          _Note(answer: words.decline, onSaid: say)
        else
          NButton.line(
            words.reasonOther,
            size: ButtonSize.large,
            expand: true,
            onPressed: () => setState(() => _other = true),
          ),
      ],
    );
  }
}

/// A field that has to be filled, and the button that sends it.
class _Note extends StatefulWidget {
  const new({required this.answer, required this.onSaid});

  final String answer;
  final ValueChanged<String> onSaid;

  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  final _text = TextEditingController();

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
      NField(label: context.words.finishNote, controller: _text, autofocus: true, maxLines: 3, maxLength: _longest),
      const SizedBox(height: Space.x5),
      ListenableBuilder(
        listenable: _text,
        builder: (context, _) {
          final note = _text.text.trim();
          return NButton(
            widget.answer,
            size: ButtonSize.large,
            expand: true,
            onPressed: note.isEmpty ? null : () => widget.onSaid(note),
          );
        },
      ),
    ],
  );
}

/// The van has broken down, or something else keeps somebody from going on. The job goes to a colleague, and they have to know why.
Future<String?> askToGiveBack(BuildContext context) => showNSheet<String>(
  context,
  title: context.words.cannotGoOn,
  width: 440,
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(context.words.cannotGoOnText, style: context.type.body.copyWith(color: context.colors.inkSoft)),
      const SizedBox(height: Space.x4),
      _Note(answer: context.words.cannotGoOn, onSaid: (note) => Navigator.of(context).pop(note)),
    ],
  ),
);

typedef WhyFailed = ({EndReason reason, String note});

/// Why a visit has ended without the work being done.
Future<WhyFailed?> askWhyFailed(BuildContext context) => showNSheet<WhyFailed>(
  context,
  title: context.words.couldNotFinish,
  width: 460,
  builder: (_) => const _WhyFailedSheet(),
);

class _WhyFailedSheet extends StatefulWidget {
  const new();

  @override
  State<_WhyFailedSheet> createState() => _WhyFailedSheetState();
}

class _WhyFailedSheetState extends State<_WhyFailedSheet> {
  static const List<EndReason> _reasons = [
    EndReason.customerAbsent,
    EndReason.noAccess,
    EndReason.needsParts,
    EndReason.unsafe,
    EndReason.other,
  ];

  final _text = TextEditingController();
  EndReason? _reason;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(words.couldNotFinishText, style: context.type.body.copyWith(color: context.colors.inkSoft)),
        const SizedBox(height: Space.x4),
        NChips(
          children: [
            for (final reason in _reasons)
              NChip(
                context.reasonOf(reason)!,
                flat: true,
                selected: _reason == reason,
                onPressed: () => setState(() => _reason = reason),
              ),
          ],
        ),
        const SizedBox(height: Space.x4),
        NField(label: words.finishNote, controller: _text, maxLines: 3, maxLength: _longest),
        const SizedBox(height: Space.x5),
        ListenableBuilder(
          listenable: _text,
          builder: (context, _) {
            final reason = _reason;
            final note = _text.text.trim();
            // "Something else" alone says nothing. Every other reason is a note by itself.
            final isEnough = reason != null && (reason != EndReason.other || note.isNotEmpty);
            return NButton(
              words.couldNotFinish,
              look: ButtonLook.line,
              danger: true,
              size: ButtonSize.large,
              expand: true,
              onPressed: !isEnough
                  ? null
                  : () =>
                        Navigator.of(context)
                            .pop((reason: reason, note: note.isEmpty ? context.reasonOf(reason)! : note)),
            );
          },
        ),
      ],
    );
  }
}

typedef Proof = ({List<PhotoFile> photos, String? note});

/// What somebody has begun to say about finished work. It stays when the sheet is closed by mistake.
final class ProofDraft {
  new(PhotoSource source) : tray = PhotoTray(source: source, limit: 6);

  final PhotoTray tray;
  final TextEditingController note = TextEditingController();

  /// Its work is on the way. The sheet still needs it while it leaves the screen, and throws it away after that.
  bool isSent = false;

  void dispose() {
    tray.dispose();
    note.dispose();
  }
}

final proofDraftsProvider = Provider<Map<String, ProofDraft>>((ref) {
  final drafts = <String, ProofDraft>{};
  ref.onDispose(() {
    for (final draft in drafts.values) {
      draft.dispose();
    }
  });
  return drafts;
});

/// What was done: up to six photos and a note, and one of the two is needed.
Future<Proof?> askForProof(BuildContext context, WidgetRef ref, String id) {
  final draft = ref.read(proofDraftsProvider).putIfAbsent(id, () => ProofDraft(ref.read(photoSourceProvider)));
  return showNSheet<Proof>(context, title: context.words.finishTitle, builder: (_) => _ProofSheet(draft));
}

class _ProofSheet extends StatefulWidget {
  const new(this.draft);

  final ProofDraft draft;

  @override
  State<_ProofSheet> createState() => _ProofSheetState();
}

class _ProofSheetState extends State<_ProofSheet> {
  @override
  void dispose() {
    super.dispose();
    if (widget.draft.isSent) widget.draft.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final draft = widget.draft;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PhotoTrayView(draft.tray),
        const SizedBox(height: Space.x5),
        NField(label: words.finishNote, controller: draft.note, maxLines: 3, maxLength: _longest),
        const SizedBox(height: Space.x5),
        ListenableBuilder(
          listenable: Listenable.merge([draft.tray, draft.note]),
          builder: (context, _) {
            final note = draft.note.text.trim();
            final photos = draft.tray.files;
            final isEnough = note.isNotEmpty || photos.isNotEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NButton.sun(
                  words.finishDone,
                  size: ButtonSize.large,
                  expand: true,
                  onPressed: !isEnough || draft.tray.isBusy
                      ? null
                      : () => Navigator.of(context).pop((photos: photos, note: note.isEmpty ? null : note)),
                ),
                if (!isEnough && !draft.tray.isBusy) ...[
                  const SizedBox(height: Space.x2),
                  Text(
                    words.finishNeed,
                    textAlign: TextAlign.center,
                    style: context.type.small.copyWith(color: context.colors.inkSoft),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
