import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/frames/connection_line.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/router.dart';
import 'package:nida_app/app/session_watch.dart';
import 'package:nida_app/app/web/document.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/toast.dart';
import 'package:nida_app/l10n/words.dart';

/// The app. Its language follows the address and nothing else: a device or a browser in Arabic still opens it in English.
class NidaApp extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<NidaApp> createState() => _NidaAppState();
}

class _NidaAppState extends ConsumerState<NidaApp> {
  late final GoRouter _router = ref.read(routerProvider);
  late bool _arabic = isArabicPath(_router.routeInformationProvider.value.uri.path);

  @override
  void initState() {
    super.initState();
    _router.routeInformationProvider.addListener(_follow);
    setDocumentLanguage(arabic: _arabic);
  }

  void _follow() {
    final arabic = isArabicPath(_router.routeInformationProvider.value.uri.path);
    if (arabic == _arabic) return;
    setDocumentLanguage(arabic: arabic);
    setState(() => _arabic = arabic);
  }

  @override
  void dispose() {
    _router.routeInformationProvider.removeListener(_follow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    routerConfig: _router,
    onGenerateTitle: (context) => context.words.appTitle,
    locale: Locale(_arabic ? 'ar' : 'en'),
    supportedLocales: Words.supportedLocales,
    localizationsDelegates: const [Words.delegate, ...GlobalMaterialLocalizations.delegates],
    theme: nidaTheme(NidaColors.morning, arabic: _arabic),
    darkTheme: nidaTheme(NidaColors.evening, arabic: _arabic),
    themeMode: ref.watch(lookProvider).mode,
    themeAnimationDuration: Motion.move,
    debugShowCheckedModeBanner: false,
    scrollBehavior: const _Scrolling(),
    builder: (context, child) => NToastHost(
      child: SessionWatch(child: ConnectionLine(child: child!)),
    ),
  );
}

/// Lists can be dragged with a finger and a pen, and with the mouse as well where a page is a row that scrolls.
class _Scrolling extends MaterialScrollBehavior {
  const new();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
