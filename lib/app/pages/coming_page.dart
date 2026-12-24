import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';

/// Stands where a page will be: its name in the frame that it will have. Goes when the last page is built.
class ComingPage extends StatelessWidget {
  const new({required this.title, required this.icon, this.detail, super.key});

  final String title;
  final NIconData icon;
  final String? detail;

  @override
  Widget build(BuildContext context) => Title(
    title: '$title · ${context.words.appName}',
    color: context.colors.land,
    child: Scaffold(
      backgroundColor: context.colors.land,
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: NEmpty(title: title, icon: icon, detail: detail),
          ),
        ],
      ),
    ),
  );
}
