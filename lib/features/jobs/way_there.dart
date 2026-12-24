import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:url_launcher/url_launcher.dart';

/// The apps that can lead a technician to a place.
enum MapsApp {
  google,
  apple,
  waze;

  /// Opens the app on a phone where it is installed, and its page everywhere else.
  Uri wayTo(Place place) {
    final at = '${place.lat},${place.lng}';
    return switch (this) {
      google => Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': at, 'travelmode': 'driving'}),
      apple => Uri.https('maps.apple.com', '/', {'daddr': at, 'dirflg': 'd'}),
      waze => Uri.https('waze.com', '/ul', {'ll': at, 'navigate': 'yes'}),
    };
  }
}

/// The app that this device uses. Null until somebody has chosen one.
final mapsAppProvider = NotifierProvider<MapsChoice, MapsApp?>(MapsChoice.new);

class MapsChoice extends Notifier<MapsApp?> {
  @override
  MapsApp? build() => MapsApp.values.asNameMap()[ref.watch(storeProvider).read(Kept.maps)];

  void choose(MapsApp app) {
    state = app;
    ref.read(storeProvider).write(Kept.maps, app.name);
  }
}

void _go(MapsApp app, Place place) =>
    launchUrl(app.wayTo(place), mode: LaunchMode.externalApplication).onError((_, _) => false).ignore();

/// Leads to a place with the app that was chosen; the first time, or with [choose], it asks which one.
Future<void> openWay(BuildContext context, WidgetRef ref, Place place, {bool choose = false}) async {
  final app = ref.read(mapsAppProvider);
  if (app != null && !choose) return _go(app, place);
  await _sheet(context, place, title: context.words.mapsTitle, app: null);
}

/// Right after somebody has left: does the phone show the way?
Future<void> askForWay(BuildContext context, WidgetRef ref, Place place) =>
    _sheet(context, place, title: context.words.navigateAsk, app: ref.read(mapsAppProvider), canWait: true);

Future<void> _sheet(
  BuildContext context,
  Place place, {
  required String title,
  required MapsApp? app,
  bool canWait = false,
}) => showNSheet<void>(
  context,
  title: title,
  width: 420,
  closable: !canWait,
  builder: (_) => _Apps(place, app: app, canWait: canWait),
);

class _Apps extends ConsumerWidget {
  const new(this.place, {required this.app, required this.canWait});

  final Place place;
  final MapsApp? app;
  final bool canWait;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    // The map opens inside of the tap itself: a browser blocks windows that come later.
    void go(MapsApp app) {
      _go(app, place);
      ref.read(mapsAppProvider.notifier).choose(app);
      Navigator.of(context).pop();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Space.x2,
      children: [
        if (app case final app?)
          NButton(words.navigate, icon: NIcons.navigate, size: ButtonSize.large, expand: true, onPressed: () => go(app))
        else
          for (final (app, name) in [
            (MapsApp.google, words.mapsGoogle),
            (MapsApp.apple, words.mapsApple),
            (MapsApp.waze, words.mapsWaze),
          ])
            NButton.mist(name, size: ButtonSize.large, expand: true, onPressed: () => go(app)),
        if (canWait) NButton.bare(words.notNow, expand: true, onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}
