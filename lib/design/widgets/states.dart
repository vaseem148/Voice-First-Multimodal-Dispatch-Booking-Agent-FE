import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/mark.dart';

/// Waits [delay] before it shows [child]: what is there in a moment does not need a sign that it is coming.
class NLate extends StatefulWidget {
  const new({required this.child, this.delay = const Duration(milliseconds: 200), super.key});

  final Widget child;
  final Duration delay;

  @override
  State<NLate> createState() => _NLateState();
}

class _NLateState extends State<NLate> {
  Timer? _timer;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () => setState(() => _shown = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Visibility.maintain(visible: _shown, child: widget.child);
}

/// The skeleton of something that is loading: put bones where the words and pictures will be. They breathe together.
class NBones extends StatefulWidget {
  const new({required this.label, required this.child, super.key});

  /// For screen readers, "Loading".
  final String label;
  final Widget child;

  @override
  State<NBones> createState() => _NBonesState();
}

class _NBonesState extends State<NBones> with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.isStill) {
      _breath
        ..stop()
        ..value = 1;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: NLate(
        child: FadeTransition(
          opacity: Tween<double>(begin: .55, end: 1).chain(CurveTween(curve: Curves.easeInOutSine)).animate(_breath),
          child: widget.child,
        ),
      ),
    ),
  );
}

/// One bone. Without a [width] as wide as there is room.
class NBone extends StatelessWidget {
  const new({this.width, this.height = 14, this.radius = 9, super.key});

  const new round(double size, {super.key}) : width = size, height = size, radius = size;

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: context.colors.sunken, borderRadius: BorderRadius.circular(radius)),
  );
}

/// Nothing is here yet, or nothing could be loaded: the letter with a pictogram in its bowl, one sentence that says what will be here, and the
/// button that makes it happen.
class NEmpty extends StatelessWidget {
  const new({required this.title, this.text, this.icon, this.action, this.detail, super.key});

  final String title;
  final String? text;

  /// Without an icon the bowl is empty: nobody answers.
  final NIconData? icon;
  final Widget? action;

  /// Very small below everything, for example the number of a request.
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.x6, vertical: Space.x8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NBowl(child: icon == null ? const SizedBox.shrink() : NIcon(icon!, size: 40)),
              const SizedBox(height: Space.x1),
              Semantics(
                header: true,
                child: Text(title, style: type.title, textAlign: TextAlign.center),
              ),
              if (text case final text?) ...[
                const SizedBox(height: Space.x2),
                Text(
                  text,
                  style: type.body.copyWith(color: colors.inkSoft),
                  textAlign: TextAlign.center,
                ),
              ],
              if (action case final action?) ...[const SizedBox(height: Space.x5), action],
              if (detail case final detail?) ...[
                const SizedBox(height: Space.x4),
                Text(
                  detail,
                  textDirection: TextDirection.ltr,
                  style: type.tiny.copyWith(color: colors.inkFaint),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
