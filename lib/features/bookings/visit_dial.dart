import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/trip_times.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/features/parts/ticking.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/ways.dart';
import 'package:nida_app/state/booking.dart';

/// The arrival dial of a visit. It runs by itself between two answers of the server, never goes back, and stands still while nothing is heard of the van.
class VisitDial extends StatefulWidget {
  const new(this.visit, {this.radius = 114, this.staff = false, super.key});

  final Visit visit;
  final double radius;

  /// The staff reads 24 hours.
  final bool staff;

  /// A visit that has ended has no dial.
  static bool isFor(Booking booking) => !booking.state.isOver;

  @override
  State<VisitDial> createState() => _VisitDialState();
}

class _VisitDialState extends State<VisitDial> {
  /// The furthest that the van has been drawn; a later arrival makes it wait, not turn round.
  double _furthest = 0;

  @override
  void didUpdateWidget(VisitDial old) {
    super.didUpdateWidget(old);
    final (before, after) = (old.visit.booking, widget.visit.booking);
    // Another unit begins from the start, and so does the same one when it leaves again.
    if (before.id != after.id ||
        before.unit?.id != after.unit?.id ||
        before.times.departedAt != after.times.departedAt) {
      _furthest = 0;
    }
  }

  @override
  Widget build(BuildContext context) => Ticking(builder: _dial);

  Widget _dial(BuildContext context) {
    final visit = widget.visit;
    final booking = visit.booking;
    final words = context.words;
    final format = context.format;
    final sentence = context.sentenceOf(visit).whole;
    ArrivalDial dial(
      DialLook look, {
      String? label,
      double share = 0,
      String? figure,
      String? caption,
      DialEnd? left,
      DialEnd? here,
    }) => ArrivalDial(
      look: look,
      label: label ?? sentence,
      share: share,
      figure: figure,
      caption: caption,
      left: left,
      here: here,
      radius: widget.radius,
    );
    String time(DateTime at) => widget.staff ? format.time24(at) : format.timeShort(at);
    switch (booking.state) {
      case BookingState.enRoute:
      case BookingState.assigned || BookingState.accepted when booking.kind == BookingKind.urgent:
        final eta = visit.etaAt;
        if (eta == null) return dial(DialLook.driving);
        final departed = booking.state == BookingState.enRoute ? booking.times.departedAt : null;
        final times = TripTimes(now: visit.seenAt, eta: eta, departed: departed);
        final share = _furthest = math.max(_furthest, times.share);
        final minutes = times.minutes;
        final van = visit.van;
        return dial(
          DialLook.driving,
          share: share,
          figure: format.number(minutes),
          caption: words.minutesCaption(minutes),
          label: van == null || booking.unit == null
              ? null
              : visit.isNear
              ? words.trackLabelNear(context.firstName(booking.unit!.name), format.duration(Duration(minutes: minutes)))
              : words.trackLabel(
                  context.firstName(booking.unit!.name),
                  format.distance(roadMetres(van.place, visit.place)),
                  format.duration(Duration(minutes: minutes)),
                ),
          left: departed == null ? null : (label: words.dialLeft, time: time(departed)),
          here: (label: words.dialHere, time: time(eta)),
        );
      case BookingState.assigned || BookingState.accepted:
        final (:day, :month) = format.dayParts(booking.windowStart);
        return dial(DialLook.planned, figure: day, caption: month);
      case BookingState.arrived:
        return dial(DialLook.here);
      case BookingState.working:
        final started = booking.times.startedAt;
        final end = (started ?? visit.now).add(Duration(minutes: booking.durationMin));
        final left = (end.difference(visit.now).inSeconds / 60).ceil();
        // Work takes as long as it takes: then a tick says that somebody is there.
        if (left < 1) return dial(DialLook.here);
        return dial(DialLook.here, figure: format.number(left), caption: words.minutesCaption(left));
      case _:
        return dial(DialLook.looking);
    }
  }
}
