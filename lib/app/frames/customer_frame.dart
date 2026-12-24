import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/frames/parts.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/talk/talk_menu.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/bookings.dart';

/// What stands around the pages of a customer.
///
/// Phone: a bar without a surface, and the voice button at the end of the bottom edge of every page except the conversation, so that the call is never more than one
/// tap away. Wide: logo and pills; on the conversation and the live map they float over the map, elsewhere the page is at most 1080 px wide.
class CustomerFrame extends StatelessWidget {
  const new({required this.path, required this.child, super.key});

  /// The address without the language.
  final String path;
  final Widget child;

  static const double barHeight = 66;
  static const double wideBarHeight = 92;

  /// Pages that are a map from edge to edge; the bar floats over them.
  bool get _onMap => path == Paths.talk || _onVisit;

  /// The page of one visit has a voice button of its own, which knows what the question will be about, and on phones its number at the top.
  bool get _onVisit => path.startsWith('${Paths.bookings}/');

  @override
  Widget build(BuildContext context) {
    final wide = context.isWide;
    final bar = SafeArea(
      bottom: false,
      child: wide ? _WideBar(path: path, onMap: _onMap) : _PhoneBar(path: path, backOnly: _onVisit),
    );
    // The end of an earlier conversation has a large button of its own for going on.
    final speaks = path != Paths.talk && !_onVisit && !path.startsWith('${Paths.conversations}/');
    final body = _onMap
        ? Stack(
            fit: StackFit.expand,
            children: [
              child,
              Align(alignment: Alignment.topCenter, child: bar),
            ],
          )
        : Column(
            children: [
              bar,
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Sizes.content),
                    child: child,
                  ),
                ),
              ),
            ],
          );
    return NToastLift(
      height: speaks ? 84 : 0,
      child: Scaffold(
        backgroundColor: context.colors.land,
        body: Stack(
          fit: StackFit.expand,
          children: [
            body,
            if (speaks)
              PositionedDirectional(
                end: wide ? null : 18,
                start: wide ? 40 : null,
                bottom: MediaQuery.viewPaddingOf(context).bottom + (wide ? 32 : 18),
                child: VoiceButton(
                  phase: VoicePhase.idle,
                  size: VoiceSize.floating,
                  label: context.words.talkToNida,
                  onPressed: () => context.open(Paths.talk),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhoneBar extends StatelessWidget {
  const new({required this.path, required this.backOnly});

  final String path;
  final bool backOnly;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final home = path == Paths.talk;
    return SizedBox(
      height: CustomerFrame.barHeight,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: Space.phone, end: Space.x3),
        child: Row(
          children: [
            if (home)
              const HomeMark(path: Paths.talk)
            else
              NRound(
                NIcons.arrowBack,
                label: words.back,
                look: RoundLook.sheet,
                onPressed: () => context.canPop() ? context.pop() : context.open(_above(path)),
              ),
            const Spacer(),
            if (!backOnly) ...[
              const SoundButton(),
              Consumer(
                builder: (context, ref, _) => NRound(
                  NIcons.calendar,
                  label: words.navBookings,
                  // Somebody is on the way.
                  dot: ref.watch(tripProvider) != null,
                  onPressed: () => context.open(Paths.bookings),
                ),
              ),
              TalkMenu(
                isOnTalk: home,
                pages: [
                  (label: words.servicesTitle, icon: NIcons.price, path: Paths.services),
                  (label: words.conversationsTitle, icon: NIcons.chats, path: Paths.conversations),
                ],
                builder: (context, open) => NRound(NIcons.menu, label: words.menu, onPressed: open),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The page above this one, for somebody who has opened a link and has nothing to go back to.
  static String _above(String path) {
    final at = path.lastIndexOf('/');
    return at > 0 ? path.substring(0, at) : Paths.talk;
  }
}

class _WideBar extends StatelessWidget {
  const new({required this.path, required this.onMap});

  final String path;
  final bool onMap;

  static const double _forLook = 590;
  static const double _forLanguage = 530;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final panel = onMap ? Sizes.panelIn(MediaQuery.sizeOf(context).width) : 0.0;
    return SizedBox(
      height: CustomerFrame.wideBarHeight,
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: Space.x8, end: panel + Space.x8),
        child: LayoutBuilder(
          builder: (context, room) => Row(
            children: [
              const HomeMark(path: Paths.talk, size: 34),
              const SizedBox(width: Space.x5),
              // Large letters make the pills smaller instead of longer than the bar.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: NavPills(
                    path: path,
                    pages: [
                      (label: words.navTalk, path: Paths.talk),
                      (label: words.navBookings, path: Paths.bookings),
                      (label: words.navServices, path: Paths.services),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Space.x2),
              // Without room for them the colours and the language are in the menu only.
              if (room.maxWidth >= _forLook) ...[const LookButton(), const SizedBox(width: Space.x1)],
              if (room.maxWidth >= _forLanguage) ...[const LanguageButton(), const SizedBox(width: Space.x1)],
              TalkMenu(
                isOnTalk: path == Paths.talk,
                pages: [(label: words.conversationsTitle, icon: NIcons.chats, path: Paths.conversations)],
                builder: (context, open) => AccountButton(onPressed: open),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pages of the customer as pills that float; the one that is open is ink.
class NavPills extends StatelessWidget {
  const new({required this.path, required this.pages, super.key});

  final String path;
  final List<({String label, String path})> pages;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: context.colors.sheet, shape: const StadiumBorder(), shadows: context.colors.low),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final page in pages)
            Pressable(
              onPressed: () => context.open(page.path),
              link: true,
              selected: _here(page.path),
              builder: (context, state) {
                final colors = context.colors;
                return AnimatedContainer(
                  duration: context.isStill ? Duration.zero : Motion.move,
                  curve: Motion.moveCurve,
                  height: 38,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: _here(page.path) ? colors.ink : colors.ink.withValues(alpha: state.hovered ? .06 : 0),
                  ),
                  child: Text(
                    page.label,
                    style: context.type.strong.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: _here(page.path) ? colors.onInk : colors.ink,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    ),
  );

  bool _here(String page) => path == page || path.startsWith('$page/');
}
