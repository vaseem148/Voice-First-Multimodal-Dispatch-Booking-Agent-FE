import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';

/// A page, or a part of one, that could not be loaded: what is wrong, and the way to try it again.
class FailureView extends StatelessWidget {
  const new(this.failure, {required this.onTryAgain, super.key});

  final Failure failure;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) => NEmpty(
    title: context.explain(failure),
    // Trying again does not bring back what does not exist.
    action: switch (failure) {
      Refused(code: ProblemCode.notFound || ProblemCode.notAllowed) => null,
      _ => NButton(context.words.tryAgain, onPressed: onTryAgain),
    },
    detail: switch (failure) {
      Refused(:final problem) when problem.status >= 500 => problem.requestId,
      _ => null,
    },
  );
}
