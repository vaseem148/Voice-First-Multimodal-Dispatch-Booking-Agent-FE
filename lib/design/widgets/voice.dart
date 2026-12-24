import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/tokens.dart';
import 'package:nida_app/design/widgets/pressable.dart';

/// What the voice does at this moment. It is about this device, not about `Conversation.agent_state`.
enum VoicePhase {
  /// Waits for a tap: half bowls that breathe.
  idle,

  /// The customer speaks: whole rings that follow the voice.
  listening,

  /// Something was sent: the dot rolls in the first bowl.
  thinking,

  /// Nida speaks: bowls run outwards.
  speaking,

  /// Booked: the first bowl closes to a green ring, for two seconds.
  done,

  /// The device cannot or may not listen.
  off,
}

enum VoiceSize {
  /// Next to the field of somebody who writes, without waves.
  small(Sizes.voiceSmall, 23, [], [], [], [], (0, 0)),

  /// At the edge of a page, without waves.
  floating(Sizes.voiceFloating, 28, [], [], [], [], (0, 0)),

  /// On the stage of a phone.
  phone(Sizes.voicePhone, 38, [23, 45, 65], [14, 10, 6.5], [21, 44, 72, 95], [21, 14, 25, 6], (15, 8)),

  /// On the big map of a wide window.
  wide(Sizes.voiceWide, 53, [32, 66, 98, 128], [20, 15, 10, 6], [34, 64, 102, 134], [29, 19, 34, 9], (20, 11));

  new(this.diameter, this.icon, this.bowls, this.bowlWidths, this.rings, this.ringWidths, this.done);

  final double diameter;
  final double icon;

  /// Distance of each bowl from the edge of the button, and how thick it is.
  final List<double> bowls;
  final List<double> bowlWidths;

  /// The same for the whole rings while somebody speaks.
  final List<double> rings;
  final List<double> ringWidths;

  /// The green ring: distance and thickness.
  final (double, double) done;

  /// How far the waves reach from the centre at most. Nothing else that matters should lie there.
  double get reach => diameter / 2 + waves;

  /// How far they reach over the edge of the button.
  double get waves => rings.isEmpty ? 0 : (rings.last + ringWidths.last / 2) * 1.07;
}

/// The heart of Nida: the dot of the letter. The waves are painted around the button, outside of its own box, so that it can be placed by its
/// centre; leave [VoiceSize.reach] free around it.
class VoiceButton extends StatefulWidget {
  const new({
    required this.phase,
    required this.label,
    required this.onPressed,
    this.size = VoiceSize.phone,
    this.level,
    this.person = false,
    this.waves = true,
    super.key,
  });

  final VoicePhase phase;

  /// What a tap does now: "Tap and speak", "Listening. Tap to send".
  final String label;
  final VoidCallback? onPressed;
  final VoiceSize size;

  /// How loud it is, from 0 to 1. Browsers do not tell; without it the rings beat evenly.
  final ValueListenable<double>? level;

  /// A colleague answers instead of Nida: the waves take the colour of ink.
  final bool person;
  final bool waves;

  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton> with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final _change = AnimationController(vsync: this, duration: Motion.move, value: 1);
  final _wave = _Wave();
  late VoicePhase _from = widget.phase;
  Duration _last = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(VoiceButton old) {
    super.didUpdateWidget(old);
    if (old.phase != widget.phase) {
      _from = old.phase;
      if (context.isStill) {
        _change.value = 1;
      } else {
        _change.forward(from: 0);
      }
    }
    _run();
  }

  /// Time only runs while something moves.
  void _run() {
    final moves = widget.waves && widget.size.bowls.isNotEmpty && !context.isStill && widget.phase != VoicePhase.off;
    if (moves && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!moves && _ticker.isActive) {
      _ticker.stop();
      _wave.reset();
    }
  }

  void _tick(Duration elapsed) {
    final step = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _wave.advance(step, widget.phase == VoicePhase.listening ? widget.level?.value : null);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _change.dispose();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = widget.size;
    final phase = widget.phase;
    final off = phase == VoicePhase.off;
    final (icon, tone) = switch (phase) {
      VoicePhase.idle || VoicePhase.thinking => (NIcons.mic, IconTone.bold),
      VoicePhase.listening => (NIcons.stop, IconTone.fill),
      VoicePhase.speaking => (NIcons.waves, IconTone.bold),
      VoicePhase.done => (NIcons.check, IconTone.bold),
      VoicePhase.off => (NIcons.micOff, IconTone.bold),
    };
    return CustomPaint(
      painter: size.bowls.isEmpty || !widget.waves
          ? null
          : _WavePainter(
              wave: _wave,
              change: _change,
              from: _from,
              to: phase,
              size: size,
              colors: colors,
              person: widget.person,
            ),
      child: Pressable(
        onPressed: phase == VoicePhase.thinking ? null : widget.onPressed,
        label: widget.label,
        tooltip: size == VoiceSize.floating ? widget.label : null,
        builder: (context, state) => AnimatedScale(
          scale: context.isStill
              ? 1
              : state.pressed
              ? .94
              : state.hovered
              ? 1.03
              : 1,
          duration: Motion.quick,
          curve: Motion.quickCurve,
          child: AnimatedContainer(
            duration: Motion.quick,
            width: size.diameter,
            height: size.diameter,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: off
                  ? colors.sheet
                  : state.pressed
                  ? colors.sunPress
                  : colors.sun,
              boxShadow: off
                  ? colors.low
                  : [
                      BoxShadow(
                        color: colors.sun.withValues(alpha: colors.isDark ? .34 : .4),
                        blurRadius: 22,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: AnimatedSwitcher(
              duration: context.isStill ? Duration.zero : Motion.quick,
              child: AnimatedOpacity(
                key: ValueKey(icon),
                opacity: phase == VoicePhase.thinking ? .5 : 1,
                duration: Motion.quick,
                child: NIcon(icon, size: size.icon, tone: tone, color: off ? colors.inkSoft : colors.onSun),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Time and loudness of the waves. It repaints the picture without building anything.
class _Wave extends ChangeNotifier {
  double time = 0;

  /// The loudness, smoothed over 90 ms, now and in the moments before: outer rings follow later. Null while the device does not tell it.
  double? level;
  final List<double> _past = List.filled(24, 0, growable: true);

  void advance(double seconds, double? target) {
    time += seconds;
    if (target == null) {
      level = null;
    } else {
      level = (level ?? 0) + (target.clamp(0, 1) - (level ?? 0)) * (1 - math.exp(-seconds / .09));
      _past
        ..removeLast()
        ..insert(0, level!);
    }
    notifyListeners();
  }

  double levelOf(int ring) => _past[ring * 5];

  void reset() {
    time = 0;
    level = null;
    notifyListeners();
  }
}

/// One wave: how far from the centre, how thick, how much of the circle, in which colour.
typedef _Ring = ({double radius, double width, double sweep, Color color});

class _WavePainter extends CustomPainter {
  new({
    required this.wave,
    required this.change,
    required this.from,
    required this.to,
    required this.size,
    required this.colors,
    required this.person,
  }) : super(repaint: Listenable.merge([wave, change]));

  final _Wave wave;
  final Animation<double> change;
  final VoicePhase from;
  final VoicePhase to;
  final VoiceSize size;
  final NidaColors colors;
  final bool person;

  Color _color(int ring) =>
      person ? colors.ink.withValues(alpha: const [.42, .28, .17, .09][ring]) : colors.ripples[ring];

  _Ring _ring(VoicePhase phase, int i) {
    final radius = size.diameter / 2;
    final bowls = size.bowls.length;
    final t = wave.time;
    final last = i >= bowls;
    final gap = last ? size.bowls.last : size.bowls[i];
    final width = last ? 0.0 : size.bowlWidths[i];
    final bowl = (radius: radius + gap, width: width, sweep: .5, color: _color(i));
    switch (phase) {
      case VoicePhase.idle:
        final breath = 1 + .035 * (.5 - .5 * math.cos((t - i * .22) * math.pi / 3.4));
        return (radius: bowl.radius * breath, width: width, sweep: .5, color: bowl.color);
      case VoicePhase.thinking:
        return bowl;
      case VoicePhase.listening:
        final level = wave.level;
        final loud = level == null ? .5 - .5 * math.cos((t - i * .27) * math.pi / .72) : wave.levelOf(i);
        return (
          radius: (radius + size.rings[i]) * (.94 + .13 * loud),
          width: size.ringWidths[i],
          sweep: 1,
          color: _color(i),
        );
      case VoicePhase.speaking:
        // Every bowl travels from the button to the edge and fades there.
        final way = (t / 1.9 + i / 4) % 1;
        final reach = size.bowls.last - size.bowls.first * .55;
        final fade = math.min(1, math.min(way / .12, (1 - way) / .3)).toDouble();
        return (
          radius: radius + size.bowls.first * .55 + reach * way,
          width: mix(size.bowlWidths.first, size.bowlWidths.last * .7, way),
          sweep: .5,
          color: Color.lerp(_color(0), _color(3), way)!.withValues(alpha: _color(0).a * fade),
        );
      case VoicePhase.done:
        return i == 0
            ? (radius: radius + size.done.$1, width: size.done.$2, sweep: 1, color: colors.good)
            : (radius: bowl.radius, width: width * .66, sweep: .5, color: bowl.color);
      case VoicePhase.off:
        return (radius: bowl.radius * .9, width: 0, sweep: .5, color: bowl.color);
    }
  }

  @override
  void paint(Canvas canvas, Size box) {
    final centre = box.center(Offset.zero);
    final t = Motion.moveCurve.transform(change.value);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = size.rings.length - 1; i >= 0; i--) {
      final a = _ring(from, i);
      final b = _ring(to, i);
      final width = mix(a.width, b.width, t);
      if (width < .1) continue;
      final sweep = mix(a.sweep, b.sweep, t) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: mix(a.radius, b.radius, t)),
        // The middle of the arc is always at the bottom.
        math.pi / 2 - sweep / 2,
        sweep,
        false,
        pen
          ..strokeWidth = width
          ..color = Color.lerp(a.color, b.color, t)!,
      );
    }
    if (to == VoicePhase.thinking) {
      // The marble rolls between the button and the first bowl.
      final radius = size.diameter / 2;
      final inner = size.bowls.first - size.bowlWidths.first / 2;
      final swing = math.sin(wave.time * math.pi / 1.1);
      canvas.drawCircle(
        centre + Offset.fromDirection(math.pi / 2 - swing * 1.15, radius + inner / 2 + .5),
        inner * .4 * t,
        Paint()..color = person ? colors.ink : colors.sun,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      from != old.from || to != old.to || size != old.size || colors != old.colors || person != old.person;
}

/// Who spoke: the customer, Nida, or a colleague.
enum Speaker { customer, nida, person }

/// One message in the picture of a conversation; its size goes from 1 (a word) to 5 (long).
typedef VoiceStroke = ({Speaker by, int size});

/// A conversation as a small picture, in the order of time: the customer stands above the line in ink, Nida below it in blue, a colleague below it
/// in the colour of the sun. One sees at once who talks how much, and where a person stepped in.
class VoicePrint extends StatelessWidget {
  const new({required this.strokes, required this.label, super.key});

  /// At most 32, as the server sends them.
  final List<VoiceStroke> strokes;

  /// "9 messages, 4 from the customer, 1 from a colleague".
  final String label;

  static const double _step = 8.5;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    child: CustomPaint(
      size: Size(strokes.isEmpty ? 0 : strokes.length * _step - 3.5, 46),
      painter: _PrintPainter(strokes, context.colors, rtl: context.isArabic),
    ),
  );
}

class _PrintPainter extends CustomPainter {
  const new(this.strokes, this.colors, {required this.rtl});

  final List<VoiceStroke> strokes;
  final NidaColors colors;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const heights = [6.0, 10.0, 14.0, 18.0, 22.0];
    final middle = size.height / 2;
    for (final (i, stroke) in strokes.indexed) {
      final height = heights[(stroke.size - 1).clamp(0, 4)];
      final x = rtl ? size.width - 5 - i * VoicePrint._step : i * VoicePrint._step;
      final above = stroke.by == Speaker.customer;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, above ? middle - 1 - height : middle + 1, 5, height),
          const Radius.circular(2.5),
        ),
        Paint()
          ..color = switch (stroke.by) {
            Speaker.customer => colors.ink,
            Speaker.nida => colors.seaDeep,
            Speaker.person => colors.sun,
          },
      );
    }
  }

  @override
  bool shouldRepaint(_PrintPainter old) => !listEquals(strokes, old.strokes) || colors != old.colors || rtl != old.rtl;
}
