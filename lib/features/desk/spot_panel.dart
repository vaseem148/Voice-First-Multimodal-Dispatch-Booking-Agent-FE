import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/features/desk/board/board_map.dart';
import 'package:nida_app/features/desk/board/job_panel.dart';
import 'package:nida_app/features/desk/board/talk_panel.dart';
import 'package:nida_app/features/desk/board/unit_panel.dart';

/// What the address opens beside a page: `?job=`, `?unit=` or `?talk=`.
Spot? spotOf(Uri address) {
  for (final kind in SpotKind.values) {
    final id = address.queryParameters[kind.name];
    if (id != null && id.isNotEmpty) return (kind: kind, id: id);
  }
  return null;
}

extension DeskAddress on BuildContext {
  /// The address of this page. Who asks is built again when it changes.
  Uri get deskAddress => GoRouterState.of(this).uri;

  /// Opens something beside this page, or closes it with null. The way back of the browser closes it as well.
  void openSpot(Spot? spot) =>
      _ask({for (final kind in SpotKind.values) kind.name: kind == spot?.kind ? spot!.id : null});

  /// Changes some of what stands behind the question mark: null takes it away.
  void ask(Map<String, String?> changes) => _ask(changes);

  /// The same without a new step for the way back of the browser: for what changes with every letter.
  void askQuietly(Map<String, String?> changes) => Router.neglect(this, () => _ask(changes));

  void _ask(Map<String, String?> changes) {
    final here = GoRouter.of(this).routeInformationProvider.value.uri;
    final query = {...here.queryParameters};
    for (final MapEntry(:key, :value) in changes.entries) {
      value == null || value.isEmpty ? query.remove(key) : query[key] = value;
    }
    go(Uri(path: here.path, queryParameters: query.isEmpty ? null : query).toString());
  }
}

/// The panel of a job, a unit or a conversation.
class SpotPanel extends StatelessWidget {
  const new(this.spot, {super.key});

  final Spot spot;

  /// As wide as the sketch has it.
  static const double width = 456;

  @override
  Widget build(BuildContext context) {
    void close() => context.openSpot(null);
    void job(String id) => context.openSpot((kind: SpotKind.job, id: id));
    void unit(String id) => context.openSpot((kind: SpotKind.unit, id: id));
    void talk(String id) => context.openSpot((kind: SpotKind.talk, id: id));
    return switch (spot.kind) {
      SpotKind.job => JobPanel(spot.id, onClose: close, onTalk: talk, onUnit: unit, key: ValueKey(spot)),
      SpotKind.unit => UnitPanel(spot.id, onClose: close, onJob: job, key: ValueKey(spot)),
      SpotKind.talk => TalkPanel(spot.id, onClose: close, onJob: job, key: ValueKey(spot)),
    };
  }
}
