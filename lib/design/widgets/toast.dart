import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';

@immutable
final class _Toast {
  const new(this.text, {this.icon, this.action, this.onAction});

  final String text;
  final NIconData? icon;
  final String? action;
  final VoidCallback? onAction;
}

/// Says what has just happened, for 5 seconds (8 with a button). One at a time: a new one takes the place of the old one. Errors that need an
/// answer never go into a toast.
void showNToast(BuildContext context, String text, {NIconData? icon, String? action, VoidCallback? onAction}) =>
    context.findAncestorStateOfType<NToastHostState>()!.show(text, icon: icon, action: action, onAction: onAction);

/// Stands around the whole app and shows the toasts above every page and dialog.
class NToastHost extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<NToastHost> createState() => NToastHostState();
}

class NToastHostState extends State<NToastHost> {
  _Toast? _toast;
  Timer? _timer;
  int _count = 0;

  /// Bars at the bottom edge that a toast has to stay above.
  final _bars = <Object, double>{};

  void show(String text, {NIconData? icon, String? action, VoidCallback? onAction}) {
    _timer?.cancel();
    setState(() {
      _count++;
      _toast = _Toast(text, icon: icon, action: action, onAction: onAction);
    });
    _timer = Timer(Duration(seconds: action == null ? 5 : 8), hide);
  }

  void hide() {
    _timer?.cancel();
    if (mounted && _toast != null) setState(() => _toast = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lift = _bars.values.fold<double>(0, (a, b) => a > b ? a : b);
    final toast = _toast;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: Space.x4,
          right: Space.x4,
          bottom: MediaQuery.viewPaddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom + lift + Space.x5,
          child: Center(
            child: AnimatedSwitcher(
              duration: context.isStill ? Duration.zero : Motion.move,
              switchInCurve: Motion.moveCurve,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, .35), end: Offset.zero).animate(animation),
                  child: child,
                ),
              ),
              child: toast == null ? const SizedBox.shrink() : _Bubble(toast, key: ValueKey(_count), onDone: hide),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const new(this.toast, {required this.onDone, super.key});

  final _Toast toast;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final action = toast.action;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480, minHeight: 52),
        padding: EdgeInsetsDirectional.only(start: 18, end: action == null ? 20 : 8, top: 6, bottom: 6),
        decoration: BoxDecoration(
          color: colors.ink,
          borderRadius: BorderRadius.circular(Radii.sheet),
          boxShadow: colors.high,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (toast.icon case final icon?) ...[
              NIcon(icon, size: 20, color: colors.onInk, tone: IconTone.bold),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  toast.text,
                  style: context.type.strong.copyWith(fontWeight: FontWeight.w600, color: colors.onInk),
                ),
              ),
            ),
            if (action != null) ...[
              const SizedBox(width: Space.x2),
              TextButton(
                style: ButtonStyle(
                  foregroundColor: WidgetStatePropertyAll(colors.onInk),
                  textStyle: WidgetStatePropertyAll(context.type.strong.copyWith(decoration: TextDecoration.underline)),
                  overlayColor: WidgetStatePropertyAll(colors.onInk.withValues(alpha: .12)),
                  shape: const WidgetStatePropertyAll(StadiumBorder()),
                  minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
                ),
                onPressed: () {
                  onDone();
                  toast.onAction?.call();
                },
                child: Text(action),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tells the toasts that a bar of [height] stands at the bottom edge as long as [child] is on the screen.
class NToastLift extends StatefulWidget {
  const new({required this.height, required this.child, super.key});

  final double height;
  final Widget child;

  @override
  State<NToastLift> createState() => _NToastLiftState();
}

class _NToastLiftState extends State<NToastLift> {
  NToastHostState? _host;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _host = context.findAncestorStateOfType<NToastHostState>();
    _host?._bars[this] = widget.height;
  }

  @override
  void didUpdateWidget(NToastLift old) {
    super.didUpdateWidget(old);
    _host?._bars[this] = widget.height;
  }

  @override
  void dispose() {
    _host?._bars.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
