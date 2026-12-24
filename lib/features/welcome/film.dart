import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/welcome/doors.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/base_map.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/map/markers.dart';
import 'package:nida_app/state/config.dart';

/// One moment of the film: a call from the first word to the van that drives off. It needs no server and no microphone.
@immutable
final class Film {
  const new(this.at);

  /// Zero before it has begun, one when it is over.
  final double at;

  static const length = Duration(seconds: 7);

  double _part(double from, double to) => ((at - from) / (to - from)).clamp(0, 1);

  bool get hasBegun => at > 0;
  bool get isOver => at >= 1;

  VoicePhase get phase => switch (at) {
    0 || >= .86 => VoicePhase.idle,
    < .38 => VoicePhase.listening,
    < .5 => VoicePhase.thinking,
    < .7 => VoicePhase.speaking,
    _ => VoicePhase.done,
  };

  /// How much of the sentence is on the page. Words come one after the other, as somebody speaks.
  String written(String sentence) {
    final words = sentence.split(' ');
    return words.take((_part(.04, .32) * words.length).ceil()).join(' ');
  }

  /// The caret stands behind the words as long as somebody speaks.
  bool get isWriting => at > 0 && at < .38;

  /// The ticket fills itself from the top: what, where, when, the price.
  bool get hasTicket => at >= .42;
  bool get hasPlace => at >= .49;
  bool get hasTime => at >= .56;
  bool get hasPrice => at >= .63;
  bool get isBooked => at >= .7;

  /// How far the van is on its way.
  double get drive => Curves.easeInOut.transform(_part(.74, 1));
}

/// Plays the film once by itself, a moment after the page has opened, and again whenever somebody asks for it. Who does not want movement sees the last
/// picture at once.
class FilmTheatre extends StatefulWidget {
  const new({required this.builder, super.key});

  final Widget Function(BuildContext context, Film film, VoidCallback play) builder;

  @override
  State<FilmTheatre> createState() => _FilmTheatreState();
}

class _FilmTheatreState extends State<FilmTheatre> with SingleTickerProviderStateMixin {
  static const _pause = Duration(milliseconds: 1200);

  late final _reel = AnimationController(vsync: this, duration: Film.length);
  Timer? _start;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.isStill) {
      _start?.cancel();
      _reel.value = 1;
    } else if (_reel.value == 0 && !_reel.isAnimating) {
      _start ??= Timer(_pause, _play);
    }
  }

  void _play() {
    _start?.cancel();
    if (!mounted) return;
    if (context.isStill) {
      _reel.value = 1;
    } else {
      _reel.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _start?.cancel();
    _reel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: _reel, builder: (context, _) => widget.builder(context, Film(_reel.value), _play));
}

/// What the customer of the film says, written while it is spoken. At the end the way in stands below it.
class FilmWords extends StatelessWidget {
  const new(this.film, {super.key});

  final Film film;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // It is a picture of a conversation: a screen reader gets the sentence above it and the button below.
        ExcludeSemantics(child: NSay(film.hasBegun ? film.written(words.filmWords) : '', caret: film.isWriting)),
        const SizedBox(height: Space.x4),
        FilmTry(film),
      ],
    );
  }
}

/// The film in one line, for a phone: the words, then what Nida has understood, then the way in. The line has its height from the start, so that nothing
/// below it moves.
class FilmLine extends StatelessWidget {
  const new(this.film, {super.key});

  final Film film;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final Widget picture;
    if (film.isOver) {
      picture = FilmTry(film, size: ButtonSize.small);
    } else if (film.hasTicket) {
      picture = ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            children: [
              NChip(words.filmService, icon: NIcons.ac),
              if (film.hasPlace) ...[const SizedBox(width: Space.x2), NChip(words.filmPlace, icon: NIcons.pin)],
              if (film.isBooked) ...[const SizedBox(width: Space.x3), NBadge.good(words.booked)],
            ],
          ),
        ),
      );
    } else {
      picture = ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: NSay(film.hasBegun ? film.written(words.filmWords) : '', caret: film.isWriting),
        ),
      );
    }
    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(Sizes.chip),
      child: Align(alignment: AlignmentDirectional.centerStart, child: picture),
    );
  }
}

/// The way from the film into the conversation itself.
class FilmTry extends ConsumerWidget {
  const new(this.film, {this.size = ButtonSize.medium, super.key});

  final Film film;
  final ButtonSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entering = ref.watch(entranceProvider);
    final config = ref.watch(configProvider);
    // Only where there is a demo to try, and only when it is ready.
    final canTry = switch (config.value) {
      final config? => config.demo && config.demoReady,
      null => !config.hasError,
    };
    return _Appear(
      visible: film.isOver && canTry,
      child: NButton(
        context.words.filmTry,
        size: size,
        icon: NIcons.chats,
        busy: entering == Role.customer,
        onPressed: film.isOver && canTry && entering == null
            ? () => unawaited(enterDemo(context, ref, Role.customer))
            : null,
      ),
    );
  }
}

/// The ticket of the film, with the lines that are known by now.
class FilmTicket extends StatelessWidget {
  const new(this.film, {super.key});

  final Film film;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final type = context.type;
    final stub = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NTicketWhat(
          icon: NIcons.ac,
          service: words.filmService,
          place: film.hasPlace ? words.filmPlace : ' ',
          window: film.hasTime ? words.withinTime(context.format.wait(const Duration(minutes: 60))) : null,
        ),
      ],
    );
    final ticket = film.hasPrice
        ? NTicket(
            stub: stub,
            pay: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: Space.x2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(context.format.money(22800), style: type.price),
                      Text(words.withVat, style: type.small.copyWith(color: context.colors.inkSoft)),
                    ],
                  ),
                ),
                _Appear(visible: film.isBooked, child: NBadge.good(words.booked)),
              ],
            ),
          )
        : NTicket.draft(stub: stub);
    return ExcludeSemantics(
      child: context.isStill
          ? ticket
          : AnimatedSize(
              duration: Motion.move,
              curve: Motion.moveCurve,
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              child: ticket,
            ),
    );
  }
}

/// Free units stand in the city, one of them lights up when the visit is booked, and drives there.
List<Widget> filmVans(
  BuildContext context,
  MapView view,
  Film film, {
  required List<LatLng> way,
  required List<LatLng> others,
}) {
  final points = [for (final place in way) view(place)];
  final (at, heading) = _along(points, film.drive);
  final colors = context.colors;
  const lit = 15.0;
  const quiet = 11.5;
  return [
    for (final place in others)
      OnMap(
        at: view(place),
        size: UnitMarker.sizeOf(quiet),
        child: const UnitMarker(look: UnitLook.free, kind: UnitSign.van),
      ),
    if (film.isBooked) ...[
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
            painter: WayPainter.small(points: _rest(points, film.drive), color: colors.ink, ground: colors.mapLand),
          ),
        ),
      ),
      OnMap(at: points.last, size: const Size.square(34), child: const NMark(size: 34)),
    ],
    OnMap(
      at: at,
      size: UnitMarker.sizeOf(film.isBooked ? lit : quiet),
      child: film.isBooked
          ? UnitMarker(look: UnitLook.driving, kind: UnitSign.van, heading: heading, radius: lit, halo: !film.isOver)
          : const UnitMarker(look: UnitLook.free, kind: UnitSign.van),
    ),
  ];
}

/// The point after [share] of the way, and the direction of travel there in degrees from the top. The van stops short of the place, so that both can be seen.
(Offset, double) _along(List<Offset> points, double share) {
  final lengths = [for (var i = 1; i < points.length; i++) (points[i] - points[i - 1]).distance];
  final whole = lengths.fold<double>(0, (sum, it) => sum + it);
  var left = whole * share * .72;
  for (var i = 0; i < lengths.length; i++) {
    final step = points[i + 1] - points[i];
    if (left <= lengths[i] || i == lengths.length - 1) {
      final at = lengths[i] == 0 ? points[i] : points[i] + step * (left / lengths[i]);
      return (at, math.atan2(step.dx, -step.dy) * 180 / math.pi);
    }
    left -= lengths[i];
  }
  return (points.first, 0);
}

/// The way that is still ahead.
List<Offset> _rest(List<Offset> points, double share) {
  final (at, _) = _along(points, share);
  final lengths = [for (var i = 1; i < points.length; i++) (points[i] - points[i - 1]).distance];
  final whole = lengths.fold<double>(0, (sum, it) => sum + it);
  var driven = whole * share * .72;
  var next = 1;
  for (; next < points.length - 1 && driven > lengths[next - 1]; next++) {
    driven -= lengths[next - 1];
  }
  return [at, ...points.skip(next)];
}

/// Comes in without moving anything around it.
class _Appear extends StatelessWidget {
  const new({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !visible,
    child: ExcludeFocus(
      excluding: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedOpacity(
          duration: context.isStill ? Duration.zero : Motion.move,
          opacity: visible ? 1 : 0,
          child: child,
        ),
      ),
    ),
  );
}
