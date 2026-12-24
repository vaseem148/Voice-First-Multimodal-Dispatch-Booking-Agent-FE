import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/customer_frame.dart';
import 'package:nida_app/app/frames/desk_frame.dart';
import 'package:nida_app/app/frames/technician_frame.dart';
import 'package:nida_app/app/pages/deferred_page.dart';
import 'package:nida_app/app/pages/nobody_page.dart';
import 'package:nida_app/app/pages/waiting_page.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/app/session_watch.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/features/bookings/visit_page.dart';
import 'package:nida_app/features/bookings/visits_page.dart';
import 'package:nida_app/features/conversations/earlier_talk_page.dart';
import 'package:nida_app/features/conversations/talks_page.dart';
import 'package:nida_app/features/desk/desk.dart' deferred as desk;
import 'package:nida_app/features/jobs/day_page.dart';
import 'package:nida_app/features/jobs/job_page.dart';
import 'package:nida_app/features/services/services_page.dart';
import 'package:nida_app/features/settings/settings_page.dart';
import 'package:nida_app/features/sign_in/register_page.dart';
import 'package:nida_app/features/sign_in/sign_in_page.dart';
import 'package:nida_app/features/talk/talk_page.dart';
import 'package:nida_app/features/welcome/welcome_page.dart';
import 'package:nida_app/gallery/gallery_page.dart' deferred as gallery;

/// Pages that anybody may see. Everything else needs a session.
const Set<String> _open = {Paths.welcome, Paths.signIn, Paths.register, Paths.gallery};

/// Where to go instead, or null: people without a session sign in first and come back afterwards, people with one begin on their own page.
String? guard(Uri location, Me? me) {
  final arabic = isArabicPath(location.path);
  final plain = plainPath(location.path);
  if (me == null) {
    if (_open.contains(plain) || !_known(plain)) return null;
    final here = localPath(location.toString(), arabic: false);
    return localPath(
      here == Paths.settings ? Paths.signIn : '${Paths.signIn}?next=${Uri.encodeQueryComponent(here)}',
      arabic: arabic,
    );
  }
  if (plain == Paths.welcome || plain == Paths.signIn || plain == Paths.register) {
    final next = location.queryParameters['next'];
    // Only addresses of this app: never something that a link has smuggled in.
    final own = next != null && next.startsWith('/') && !next.startsWith('//') && !_open.contains(next);
    return localPath(own ? next : me.role.home, arabic: arabic);
  }
  return null;
}

/// An address that does not exist is answered by its own page, not by the sign-in.
bool _known(String plain) => const [
  Paths.talk,
  Paths.bookings,
  Paths.services,
  Paths.conversations,
  Paths.jobs,
  Paths.desk,
  Paths.settings,
].any((path) => plain == path || plain.startsWith('$path/'));

final routerProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier(0);
  ref
    ..onDispose(changes.dispose)
    ..listen(accessProvider, (_, _) => changes.value++);
  final router = GoRouter(
    refreshListenable: changes,
    // While it is not known who this is, everybody stays where they are: the pages wait.
    redirect: (context, state) => switch (ref.read(accessProvider)) {
      Inside(:final me) => guard(state.uri, me),
      Outside() => guard(state.uri, null),
      Asking() || Unknown() => null,
    },
    routes: [..._pages(''), ..._pages('/ar')],
    errorPageBuilder: (context, state) => _page(state, const NobodyPage()),
  );
  ref.onDispose(router.dispose);
  return router;
});

/// The pages, once for each language: [language] is the prefix of their addresses.
List<RouteBase> _pages(String language) {
  GoRoute page(
    String path,
    Widget Function(BuildContext context, GoRouterState state) build, {
    List<RouteBase> routes = const [],
  }) => GoRoute(
    path: path == '/' && language.isNotEmpty ? language : '$language$path',
    pageBuilder: (context, state) => _page(state, build(context, state)),
    routes: routes,
  );

  /// A page above another one: it slides in on phones, and back leads to the one below.
  GoRoute detail(Widget Function(BuildContext context, String id) build) => GoRoute(
    path: ':id',
    pageBuilder: (context, state) =>
        MaterialPage(key: state.pageKey, child: build(context, state.pathParameters['id']!)),
  );

  ShellRoute frame(Set<Role> roles, Widget Function(String path, Widget child) build, List<RouteBase> routes) =>
      ShellRoute(
        builder: (context, state, child) => _ForRoles(roles: roles, child: build(plainPath(state.uri.path), child)),
        routes: routes,
      );

  return [
    page(Paths.welcome, (_, _) => const WelcomePage()),
    page(Paths.signIn, (_, _) => const SessionEnded(child: SignInPage())),
    page(Paths.register, (_, _) => const RegisterPage()),
    page(Paths.gallery, (_, _) => DeferredPage(load: gallery.loadLibrary, builder: (_) => gallery.GalleryPage())),
    frame(
      {Role.customer},
      (path, child) => CustomerFrame(path: path, child: child),
      [
        page(Paths.talk, (_, _) => const TalkPage()),
        page(
          Paths.bookings,
          (_, _) => const VisitsPage(),
          routes: [detail((_, id) => VisitPage(id, key: ValueKey(id)))],
        ),
        page(Paths.services, (_, _) => const ServicesPage()),
        page(Paths.conversations, (_, _) => const TalksPage(), routes: [detail((_, id) => EarlierTalkPage(id))]),
      ],
    ),
    frame(
      {Role.technician},
      (path, child) => TechnicianFrame(path: path, child: child),
      [
        page(Paths.jobs, (_, _) => const DayPage(), routes: [detail((_, id) => JobPage(id, key: ValueKey(id)))]),
      ],
    ),
    frame(
      {Role.dispatcher, Role.admin},
      (path, child) => DeskFrame(path: path, child: child),
      [
        for (final path in const [
          Paths.desk,
          Paths.deskPlan,
          Paths.deskConversations,
          Paths.deskBookings,
          Paths.deskUnits,
          Paths.deskFigures,
          Paths.deskSimulator,
        ])
          page(path, (_, _) => DeferredPage(load: desk.loadLibrary, builder: (_) => desk.DeskPage(path))),
      ],
    ),
    frame(
      {Role.admin},
      (path, child) => DeskFrame(path: path, child: child),
      [
        for (final path in const [Paths.deskServices, Paths.deskPeople, Paths.deskActivity])
          page(path, (_, _) => DeferredPage(load: desk.loadLibrary, builder: (_) => desk.DeskPage(path))),
      ],
    ),
    // Everybody has settings, in the frame of their own pages.
    ShellRoute(
      builder: (context, state, child) => _OwnFrame(path: plainPath(state.uri.path), child: child),
      routes: [page(Paths.settings, (_, _) => const SettingsPage())],
    ),
  ];
}

/// Pages change with a short fade: nothing slides in only because an address has changed.
Page<void> _page(GoRouterState state, Widget child) => CustomTransitionPage(
  key: state.pageKey,
  transitionDuration: Motion.quick,
  reverseTransitionDuration: Motion.quick,
  transitionsBuilder: (context, animation, _, child) =>
      context.isStill ? child : FadeTransition(opacity: animation, child: child),
  child: child,
);

/// Shows the page to the people it is made for, and to everybody else whose page it is.
class _ForRoles extends ConsumerWidget {
  const new({required this.roles, required this.child});

  final Set<Role> roles;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(accessProvider)) {
    Inside(:final me) => roles.contains(me.role) ? child : WrongRolePage(me: me, meant: roles.first),
    Asking() || Unknown() => const WaitingPage(),
    // Signing out: the redirect is on its way.
    Outside() => const Scaffold(),
  };
}

class _OwnFrame extends ConsumerWidget {
  const new({required this.path, required this.child});

  final String path;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(accessProvider)) {
    Inside(:final me) => switch (me.role) {
      Role.customer || Role.other => CustomerFrame(path: path, child: child),
      Role.technician => TechnicianFrame(path: path, child: child),
      Role.dispatcher || Role.admin => DeskFrame(path: path, child: child),
    },
    Asking() || Unknown() => const WaitingPage(),
    Outside() => const Scaffold(),
  };
}
