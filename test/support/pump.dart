import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/api/tokens.dart';
import 'package:nida_app/app/app.dart';
import 'package:nida_app/app/mistakes.dart';
import 'package:nida_app/app/router.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/mouth.dart';

import 'fake_api.dart';
import 'fake_live.dart';
import 'fake_speech.dart';

const phone = Size(390, 844);
const smallPhone = Size(360, 640);
const wide = Size(1440, 900);

/// One way to look at a page: language, colours, window and the size of the text.
typedef Glance = ({bool arabic, bool dark, Size size, double text});

/// Language and window in every combination, the colours of the evening and large text once in a while.
const glances = <Glance>[
  (arabic: false, dark: false, size: phone, text: 1),
  (arabic: true, dark: false, size: phone, text: 1),
  (arabic: false, dark: true, size: wide, text: 1),
  (arabic: true, dark: true, size: wide, text: 1),
  (arabic: false, dark: false, size: smallPhone, text: 1.6),
  (arabic: true, dark: true, size: smallPhone, text: 1.6),
  (arabic: false, dark: false, size: wide, text: 1.6),
  (arabic: true, dark: false, size: wide, text: 1.6),
];

String nameOf(Glance glance) =>
    '${glance.arabic ? 'Arabic' : 'English'}, ${glance.dark ? 'evening' : 'morning'}, '
    '${glance.size.width.round()} × ${glance.size.height.round()}, text ${glance.text}';

/// Something without words on it, by what it is called: the words of its tooltip.
Finder named(String name) => find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == name);

extension Pump on WidgetTester {
  /// Sets the window and the text size of the device.
  void look(Glance glance) {
    view
      ..devicePixelRatio = 1
      ..physicalSize = glance.size;
    platformDispatcher.textScaleFactorTestValue = glance.text;
    addTearDown(view.reset);
    addTearDown(platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Shows one thing as a page. [still] is what somebody has chosen who does not want movement; with false things move.
  Future<void> show(
    Widget child, {
    Glance glance = (arabic: false, dark: false, size: phone, text: 1),
    bool still = true,
  }) async {
    look(glance);
    await pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: Locale(glance.arabic ? 'ar' : 'en'),
          supportedLocales: Words.supportedLocales,
          localizationsDelegates: const [Words.delegate, ...GlobalMaterialLocalizations.delegates],
          theme: nidaTheme(glance.dark ? NidaColors.evening : NidaColors.morning, arabic: glance.arabic),
          builder: (context, page) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: NToastHost(child: page!),
          ),
          home: Scaffold(body: child),
        ),
      ),
    );
    await pump();
  }

  /// Starts the app at an address, signed in as somebody or not, with [server] behind it. What was open before in the same test is closed. With [still] off
  /// things move; whatever repeats for ever then needs a last long [pump] or a page that is closed.
  Future<ProviderContainer> open(
    String address, {
    Role? role,
    Glance glance = (arabic: false, dark: false, size: phone, text: 1),
    List<Locale>? device,
    Store? store,
    FakeApi? server,
    FakeLive? live,
    FakeEar? ear,
    FakeMouth? mouth,
    List<Override> overrides = const [],
    bool still = true,
  }) async {
    look(glance);
    platformDispatcher
      ..defaultRouteNameTestValue = address
      ..platformBrightnessTestValue = glance.dark ? Brightness.dark : Brightness.light
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: still);
    if (device != null) platformDispatcher.localesTestValue = device;
    addTearDown(platformDispatcher.clearAllTestValues);
    final api = server ?? FakeApi();
    if (role != null) api.signedIn = role;
    final container = ProviderContainer(
      retry: (_, _) => null,
      observers: const [MistakeObserver()],
      overrides: [
        storeProvider.overrideWithValue(store ?? MemoryStore()),
        apiProvider.overrideWithValue(Api(api)),
        apiClientProvider.overrideWithValue(null),
        renewProvider.overrideWithValue(api.renew),
        tokensProvider.overrideWithValue(Tokens(keeper: const CookieKeeper())),
        liveProvider.overrideWithValue(live ?? FakeLive()),
        earProvider.overrideWithValue(ear ?? FakeEar()),
        mouthProvider.overrideWithValue(mouth ?? FakeMouth()),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    await pumpWidget(UncontrolledProviderScope(key: UniqueKey(), container: container, child: const NidaApp()));
    await settle();
    return container;
  }

  /// Lets addresses change, deferred pages load and short movements end. Never `pumpAndSettle`: something always breathes here.
  Future<void> settle() async {
    for (var i = 0; i < 12; i++) {
      await pump(const Duration(milliseconds: 100));
    }
  }

  /// Everything that can be read on the screen, without the words of people who speak the other language: those are marked with it.
  Iterable<String> get readable => elementList(find.byType(RichText))
      .where((element) {
        final marked = (element.widget as RichText).locale?.languageCode;
        return marked == null || marked == Localizations.localeOf(element).languageCode;
      })
      .map((element) => (element.widget as RichText).text.toPlainText());

  /// Activates something as a screen reader does.
  void activate(String label) => semantics.tap(find.semantics.byLabel(label));
}

extension Address on ProviderContainer {
  GoRouter get router => read(routerProvider);
  String get address => router.routeInformationProvider.value.uri.toString();
}
