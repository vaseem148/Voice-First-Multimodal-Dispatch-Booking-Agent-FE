import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Builds its child again and again, for minutes that run down while nothing else changes.
class Ticking extends StatefulWidget {
  const new({required this.builder, this.every = const Duration(seconds: 1), super.key});

  final Duration every;
  final WidgetBuilder builder;

  @override
  State<Ticking> createState() => _TickingState();
}

class _TickingState extends State<Ticking> {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = _start();
  }

  Timer _start() => Timer.periodic(widget.every, (_) => setState(() {}));

  @override
  void didUpdateWidget(Ticking old) {
    super.didUpdateWidget(old);
    if (old.every == widget.every) return;
    _timer.cancel();
    _timer = _start();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
