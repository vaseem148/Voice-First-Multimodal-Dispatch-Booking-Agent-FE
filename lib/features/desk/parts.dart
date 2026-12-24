import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/frames/desk_frame.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:url_launcher/url_launcher.dart';

/// For whatever somebody sets going on a page: one thing at a time, so that a second tap does nothing, and what goes wrong is said at the place where
/// it was asked for.
mixin Doing<T extends StatefulWidget> on State<T> {
  /// What is on its way, by the name that the page has given it.
  Object? doing;
  Failure? failure;

  Future<bool> act(Object what, Future<void> Function() work) async {
    if (doing != null) return false;
    setState(() {
      doing = what;
      failure = null;
    });
    try {
      await work();
      return true;
    } on Failure catch (problem) {
      if (mounted) setState(() => failure = problem);
      return false;
    } finally {
      if (mounted) setState(() => doing = null);
    }
  }
}

/// Why something did not work, next to the button that was pressed. Read aloud.
class FailureNote extends StatelessWidget {
  const new(this.failure, {this.again, super.key});

  final Failure failure;
  final VoidCallback? again;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 8, 6),
        constraints: const BoxConstraints(minHeight: 44),
        decoration: BoxDecoration(color: colors.badMist, borderRadius: BorderRadius.circular(Radii.field)),
        child: Row(
          children: [
            NIcon(NIcons.warning, size: 18, color: colors.bad),
            const SizedBox(width: Space.x2),
            Expanded(
              child: Text(
                context.explain(failure),
                style: context.type.small.copyWith(fontWeight: FontWeight.w600, color: colors.bad),
              ),
            ),
            if (again case final again?)
              NButton.bare(context.words.tryAgain, size: ButtonSize.small, danger: true, onPressed: again),
          ],
        ),
      ),
    );
  }
}

/// A page, or a large part of one, that could not be loaded.
class PageFailure extends StatelessWidget {
  const new(this.failure, {required this.again, super.key});

  final Failure failure;
  final VoidCallback again;

  @override
  Widget build(BuildContext context) => NEmpty(
    title: context.explain(failure),
    action: NButton(context.words.tryAgain, icon: NIcons.refresh, onPressed: again),
    detail: switch (failure) {
      Refused(:final problem) when problem.status >= 500 => problem.requestId,
      _ => null,
    },
  );
}

/// Something that is loaded when a page opens: bones first, then the thing itself. While it is loaded again the old one stays where it is, and when that
/// does not work it stays as well, with the reason above it.
class Loaded<T extends Object> extends StatefulWidget {
  const new({required this.value, required this.again, required this.bones, required this.builder, super.key});

  final AsyncValue<T> value;
  final VoidCallback again;
  final Widget bones;

  /// `fresh` is false while something newer is on its way.
  final Widget Function(BuildContext context, T data, {required bool fresh}) builder;

  @override
  State<Loaded<T>> createState() => _LoadedState<T>();
}

class _LoadedState<T extends Object> extends State<Loaded<T>> {
  T? _last;

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value.hasValue) _last = value.requireValue;
    final failure = switch (value.error) {
      final Failure failure when !value.isLoading => failure,
      _ => null,
    };
    final data = _last;
    if (data == null) {
      if (failure != null) return PageFailure(failure, again: widget.again);
      return NBones(label: context.words.loading, child: widget.bones);
    }
    final fresh = !value.isLoading && failure == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (failure != null) ...[FailureNote(failure, again: widget.again), const SizedBox(height: Space.x3)],
        widget.builder(context, data, fresh: fresh),
      ],
    );
  }
}

/// The title of the page in the browser. While somebody is in danger and nobody has answered, their number stands in front of it: that is seen in a tab
/// that lies behind others.
class DeskTitle extends ConsumerWidget {
  const new(this.title, {required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(boardProvider.select((now) => now.board?.unanswered.length ?? 0));
    final name = '$title · ${context.words.appName}';
    return Title(
      title: waiting == 0 ? name : '(${context.format.number(waiting)}) $name',
      color: context.colors.land,
      child: child,
    );
  }
}

/// A page of the desk that is not the board: its title, what one can do there, and what it shows, on the ground of the page.
class DeskSheet extends StatelessWidget {
  const new({
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.under,
    this.back,
    this.fills = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Between the head and the rest: a row of filters.
  final Widget? under;
  final VoidCallback? back;

  /// Whether the child takes what is left of the window and scrolls by itself, instead of the page. In a very low window the page scrolls all the same.
  final bool fills;
  final Widget child;

  /// As wide as the figures in the sketch.
  static const double width = 1212;
  static const double _leastFilled = 440;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final wide = context.isWide;
    final side = DeskFrame.sideOf(context);
    final head = Row(
      children: [
        if (back case final back?) ...[
          NRound(NIcons.back, label: context.words.back, look: RoundLook.sunken, onPressed: back),
          const SizedBox(width: Space.x3),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title, style: DeskFrame.titleOf(context))),
              if (subtitle case final subtitle?)
                Text(subtitle, style: type.body.copyWith(color: context.colors.inkSoft)),
            ],
          ),
        ),
      ],
    );
    final top = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide && actions.isNotEmpty)
          Row(
            children: [
              Expanded(child: head),
              for (final action in actions) ...[const SizedBox(width: Space.x2), action],
            ],
          )
        else ...[
          head,
          if (actions.isNotEmpty) ...[
            const SizedBox(height: Space.x3),
            Wrap(spacing: Space.x2, runSpacing: Space.x2, children: actions),
          ],
        ],
        if (under case final under?) ...[const SizedBox(height: Space.x4), under],
      ],
    );
    Widget within(Widget child) => Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: width),
          child: child,
        ),
      ),
    );
    final below = fills ? side / 2 : Space.x10;
    return DeskTitle(
      title,
      child: Scaffold(
        backgroundColor: context.colors.land,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(top: DeskFrame.topOf(context), bottom: Space.x4),
                sliver: SliverToBoxAdapter(child: within(top)),
              ),
              if (fills)
                SliverLayoutBuilder(
                  builder: (_, room) => SliverToBoxAdapter(
                    child: Container(
                      height: math.max(_leastFilled, room.viewportMainAxisExtent - room.precedingScrollExtent),
                      padding: EdgeInsets.only(bottom: below),
                      child: within(child),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.only(bottom: below),
                  sliver: SliverToBoxAdapter(child: within(child)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What lies at the end of the board, or is a page of its own on a phone: a head that stays, and what scrolls below it.
class DeskPanel extends StatelessWidget {
  const new({
    required this.title,
    required this.onClose,
    required this.child,
    this.subtitle,
    this.trailing,
    this.below,
    this.foot,
    super.key,
  });

  final String title;
  final Widget? subtitle;
  final VoidCallback onClose;
  final Widget? trailing;

  /// Under the head, above what scrolls.
  final Widget? below;
  final Widget child;

  /// Sticks to the lower edge.
  final Widget? foot;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.type;
    final content = LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x4, Space.x3),
            child: Row(
              children: [
                NRound(NIcons.back, label: context.words.close, look: RoundLook.sunken, onPressed: onClose),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: type.heading),
                      ),
                      if (subtitle case final subtitle?)
                        DefaultTextStyle.merge(
                          style: type.small.copyWith(color: colors.inkSoft),
                          child: subtitle,
                        ),
                    ],
                  ),
                ),
                if (trailing case final trailing?) ...[const SizedBox(width: Space.x2), trailing],
              ],
            ),
          ),
          // On a small phone with large letters both would leave nothing for what lies between them.
          if (below case final below?) AtMost(constraints.maxHeight * .32, child: below),
          Expanded(child: child),
          if (foot case final foot?) AtMost(constraints.maxHeight * .48, child: foot),
        ],
      ),
    );
    if (!context.isWide) {
      return ColoredBox(
        color: colors.sheet,
        child: SafeArea(child: content),
      );
    }
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
      child: _TakesKeyboard(child: DeskColumn(child: content)),
    );
  }
}

/// What has just opened gets the keyboard, so that escape closes it and the next step is in it. When it goes away, Flutter gives the keyboard back to
/// where it was.
class _TakesKeyboard extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_TakesKeyboard> createState() => _TakesKeyboardState();
}

class _TakesKeyboardState extends State<_TakesKeyboard> {
  final _scope = FocusScopeNode();

  @override
  void initState() {
    super.initState();
    final before = FocusManager.instance.primaryFocus;
    // Only keyboard and screen reader ever stand on a button. They go on at the first thing in here; after a click nothing gets a ring.
    final steps = before is! FocusScopeNode && before?.context?.findAncestorStateOfType<EditableTextState>() == null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scope.requestFocus();
      if (steps) _scope.nextFocus();
    });
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusScope(node: _scope, child: widget.child);
}

/// As high as it is, but never higher than [height]: then it scrolls.
class AtMost extends StatelessWidget {
  const new(this.height, {required this.child, super.key});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: height),
    child: SingleChildScrollView(primary: false, child: child),
  );
}

/// A white column that floats over the map.
class DeskColumn extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.sheet,
      borderRadius: BorderRadius.circular(Radii.card),
      boxShadow: context.colors.high,
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(Radii.card),
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

/// One thing that is known about a job or a conversation, or that is not known yet.
class Fact extends StatelessWidget {
  const new(this.icon, this.text, {this.missing = false, this.ltr = false, super.key});

  final NIconData icon;
  final String text;
  final bool missing;

  /// A phone number or a code.
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: missing ? null : colors.sunken,
        borderRadius: BorderRadius.circular(14),
        border: missing ? Border.all(color: colors.lineStrong, width: 1.5) : null,
      ),
      child: Row(
        children: [
          NIcon(icon, size: 18, color: missing ? colors.inkSoft : colors.ink),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(
              text,
              textDirection: ltr ? TextDirection.ltr : null,
              textAlign: ltr && context.isArabic ? TextAlign.end : null,
              style: context.type.small.copyWith(
                fontWeight: FontWeight.w600,
                color: missing ? colors.inkSoft : colors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Facts in two columns, or in one where the words need the room.
class Facts extends StatelessWidget {
  const new(this.facts, {super.key});

  final List<Fact> facts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 330 ? 1 : 2;
      return Column(
        children: [
          for (var i = 0; i < facts.length; i += columns) ...[
            if (i > 0) const SizedBox(height: 7),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + columns; j++) ...[
                    if (j > i) const SizedBox(width: 7),
                    Expanded(child: j < facts.length ? facts[j] : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// Calls a number with the phone of the device.
Future<void> callNumber(BuildContext context, String number) async {
  final opened = await launchUrl(Uri(scheme: 'tel', path: number)).onError((_, _) => false);
  // On a computer without a telephone the number itself helps.
  if (!opened && context.mounted) showNToast(context, '\u2066$number\u2069', icon: NIcons.phone);
}
