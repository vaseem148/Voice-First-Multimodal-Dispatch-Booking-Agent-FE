import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';

/// An address without a page: the letter with an empty bowl.
class NobodyPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Title(
    title: '${context.words.nobodyAnswers} · ${context.words.appName}',
    color: context.colors.land,
    child: Scaffold(
      backgroundColor: context.colors.land,
      body: NEmpty(
        title: context.words.nobodyAnswers,
        text: context.words.nobodyAnswersText,
        action: NButton(context.words.toTheStart, onPressed: () => context.open(Paths.welcome)),
      ),
    ),
  );
}

/// A page of somebody else: says whose it is, instead of jumping away silently.
class WrongRolePage extends ConsumerWidget {
  const new({required this.me, required this.meant, super.key});

  final Me me;
  final Role meant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    return Scaffold(
      backgroundColor: context.colors.land,
      body: NEmpty(
        icon: NIcons.lock,
        title: switch (meant) {
          Role.customer || Role.other => words.wrongRoleCustomer,
          Role.technician => words.wrongRoleTechnician,
          Role.dispatcher => words.wrongRoleDispatcher,
          Role.admin => words.wrongRoleAdmin,
        },
        text: words.wrongRoleText(me.name.of(arabic: context.isArabic)),
        action: Column(
          children: [
            NButton(words.toMyStart, onPressed: () => context.open(me.role.home)),
            const SizedBox(height: Space.x1),
            NButton.bare(words.signOut, onPressed: () => signOut(context, ref)),
          ],
        ),
      ),
    );
  }
}
