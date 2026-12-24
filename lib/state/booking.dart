import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show AsyncNotifierProviderFamily;
import 'package:latlong2/latlong.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/live/live.dart';
import 'package:nida_app/map/moving_van.dart';
import 'package:nida_app/map/ways.dart';
import 'package:nida_app/state/merge.dart';

extension BookingStates on BookingState {
  /// Nothing more will happen.
  bool get isOver => switch (this) {
    BookingState.done || BookingState.notDone || BookingState.cancelled => true,
    _ => false,
  };

  /// The unit has not left yet.
  bool get isAhead => switch (this) {
    BookingState.confirmed || BookingState.assigned || BookingState.accepted => true,
    _ => false,
  };

  /// Somebody drives, stands at the door or works.
  bool get isUnderWay => switch (this) {
    BookingState.enRoute || BookingState.arrived || BookingState.working => true,
    _ => false,
  };
}

/// One booking with everything that its page shows: the history, and where the van is while it drives.
@immutable
final class Visit {
  const new({required this.booking, this.events = const [], this.track, this.heardAt});

  final Booking booking;

  /// The oldest first.
  final List<BookingEvent> events;
  final Track? track;

  /// When [track] has arrived, by the clock of this device.
  final DateTime? heardAt;

  BookingState get state => booking.state;

  /// The clock of the server at this moment. A phone may be minutes wrong, and minutes are what this page is about.
  DateTime get now => switch ((track, heardAt)) {
    (final track?, final heardAt?) => clock.now().toUtc().add(track.at.difference(heardAt)),
    _ => clock.now().toUtc(),
  };

  /// Null unless it drives and has been seen.
  VanSpot? get van => switch (track) {
    Track(:final position?, :final at) when state == BookingState.enRoute => VanSpot(
      LatLng(position.lat, position.lng),
      heading: position.heading.toDouble(),
      at: at,
    ),
    _ => null,
  };

  /// The way that is left, from the van to the place.
  List<LatLng> get legs => van == null ? const [] : [for (final point in track!.legs) LatLng(point.lat, point.lng)];

  LatLng get place => LatLng(booking.place.lat, booking.place.lng);

  /// When the unit will be there, as far as anybody knows.
  DateTime? get etaAt => track?.etaAt ?? booking.etaAt;

  /// The van stands in front of the house, or as good as that. There may still be some minutes until it is parked and somebody rings.
  bool get isNear => switch (van) {
    final van? => metresBetween(van.place, place) < _near,
    _ => false,
  };

  /// How long nothing has been heard of a van that drives, once that is longer than usual: a position comes every two seconds. One that is near does not move
  /// any more, so its silence means nothing.
  Duration? get silence {
    if (van == null || isNear) return null;
    final time = clock.now().difference(heardAt!);
    return time > _patience ? time : null;
  }

  /// The moment that this page is true for: now, or when the van was heard of the last time.
  DateTime get seenAt => silence == null ? now : track!.at.add(_patience);

  static const _patience = Duration(seconds: 6);

  /// In metres.
  static const double _near = 120;

  /// This answer of the server, unless something newer has come over the live connection while it was on its way.
  Visit over(Visit? known) {
    if (known == null) return this;
    final older = known.booking.version > booking.version;
    final base = older ? known : this;
    return Visit(
      booking: base.booking,
      events: base.events,
      track: known.track,
      heardAt: known.heardAt,
    ).withTrack(track, heardAt);
  }

  Visit withBooking(Booking fresh) {
    final booking = newer(this.booking, fresh);
    // A position of an older state is only good while the van still drives.
    final keeps = booking.state == BookingState.enRoute || (track?.version ?? 0) >= booking.version;
    return Visit(booking: booking, events: events, track: keeps ? track : null, heardAt: keeps ? heardAt : null);
  }

  /// A position that is older than the booking or than the one that is known changes nothing.
  Visit withTrack(Track? fresh, DateTime? heardAt) {
    final known = track;
    if (fresh == null || fresh.version < booking.version) return this;
    if (known != null && (fresh.version < known.version || fresh.at.isBefore(known.at))) return this;
    return Visit(booking: booking, events: events, track: fresh, heardAt: heardAt);
  }
}

/// One booking of a customer. It is loaded once and then kept up to date by the topic `booking:<id>`.
final AsyncNotifierProviderFamily<BookingPageState, Visit, String> bookingProvider = AsyncNotifierProvider.autoDispose
    .family(BookingPageState.new);

class BookingPageState extends AsyncNotifier<Visit> {
  new(this.id);

  final String id;

  Future<Visit>? _loading;

  /// What was heard before the first answer was there.
  final List<Visit Function(Visit visit)> _early = [];

  Api get _api => ref.read(apiProvider);

  @override
  Future<Visit> build() {
    final following = ref
        .watch(liveProvider)
        .follow(Topic('booking:$id', ask: _ask, joined: _joined, event: _event, refused: _refused));
    ref.onDispose(following.close);
    return _load();
  }

  /// The page and the live connection may ask at the same time: one question is enough.
  Future<Visit> _load() => _loading ??= _read().whenComplete(() => _loading = null);

  Future<Visit> _read() async {
    final detail = _api.getBooking(id: id);
    // Without the position the page still says everything else.
    final track = _api.trackBooking(id: id).then<Track?>((it) => it).onError<Failure>((_, _) => null);
    final BookingDetail(:booking, :events) = await detail;
    final visit = Visit(booking: booking, events: events).withTrack(await track, clock.now()).over(state.value);
    final heard = _early.fold(visit, (visit, change) => change(visit));
    _early.clear();
    return heard;
  }

  Future<void> _ask() async {
    try {
      final visit = await _load();
      if (ref.mounted) state = AsyncData(visit.over(state.value));
    } on Failure catch (failure, trace) {
      // What is on the screen stays; the frame says that the server does not answer.
      if (ref.mounted && !state.hasValue) state = AsyncError(failure, trace);
    }
  }

  void _joined(Json answer) {
    final live = BookingLive.fromJson(answer);
    _heard(live.booking);
    _update((visit) => visit.withTrack(live.track, clock.now()));
  }

  void _event(String event, Json payload) {
    switch (event) {
      case 'booking':
        _heard(Booking.fromJson(payload));
      case 'track':
        _update((visit) => visit.withTrack(Track.fromJson(payload), clock.now()));
    }
  }

  void _refused(ProblemCode code) => ref.invalidateSelf();

  /// The booking has changed: its history is a step longer, and only the server knows it.
  void _heard(Booking booking) {
    final known = state.value;
    _update((visit) => visit.withBooking(booking));
    if (known != null && booking.version > known.booking.version) _ask().ignore();
  }

  void _update(Visit Function(Visit visit) change) {
    final visit = state.value;
    visit == null ? _early.add(change) : state = AsyncData(change(visit));
  }

  /// Tries again after a page that could not be loaded.
  void again() => ref.invalidateSelf();

  /// [feeFils] is what the person has read and agreed to; when it costs something else by now, the server refuses.
  Future<void> cancel({required EndReason reason, required int feeFils}) async {
    final body = CancelBookingRequest(reason: reason, feeFils: feeFils);
    _heard(await _api.cancelBooking(id: id, body: body));
  }

  Future<void> describe(String addressNote) async => _heard(
    await _api.updateBooking(
      id: id,
      body: UpdateBookingRequest(addressNote: addressNote),
    ),
  );

  Future<void> speedUp() async {
    final track = await _api.speedUpDemo(id: id);
    _update((visit) => visit.withTrack(track, clock.now()));
    _ask().ignore();
  }
}
