import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';

/// A page whose code is loaded when somebody opens it, so that a customer does not wait for the pages of the staff.
class DeferredPage extends StatefulWidget {
  const new({required this.load, required this.builder, super.key});

  final Future<void> Function() load;
  final WidgetBuilder builder;

  @override
  State<DeferredPage> createState() => _DeferredPageState();
}

class _DeferredPageState extends State<DeferredPage> {
  late Future<void> _code = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _code,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          backgroundColor: context.colors.land,
          body: NEmpty(
            title: context.words.problemNoAnswer,
            action: NButton(context.words.tryAgain, onPressed: () => setState(() => _code = widget.load())),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return Scaffold(
          backgroundColor: context.colors.land,
          body: Center(
            child: NLate(
              child: Semantics(label: context.words.loading, child: const RollingDot(size: 56)),
            ),
          ),
        );
      }
      return widget.builder(context);
    },
  );
}
