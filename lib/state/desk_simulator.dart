import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';

/// A button under an answer. A real phone sends back its id.
typedef PhoneButton = ({String id, String title});

/// What stands on the phone of the simulator: words of the customer or an answer.
@immutable
class PhoneLine {
  const new(this.text, {this.isOwn = false, this.isPlace = false, this.asksForPlace = false, this.buttons = const []});

  /// An answer, read out of the request that would go to the Cloud API.
  factory answer(Json request) => PhoneLine(
    switch (request) {
      {'interactive': {'body': {'text': final String text}}} => text,
      {'text': {'body': final String text}} => text,
      _ => '',
    },
    asksForPlace: switch (request) {
      {'interactive': {'type': 'location_request_message'}} => true,
      _ => false,
    },
    buttons: switch (request) {
      {'interactive': {'action': {'buttons': final List<Object?> buttons}}} => [
        for (final button in buttons)
          if (button case {'reply': {'id': final String id, 'title': final String title}}) (id: id, title: title),
      ],
      {'interactive': {'action': {'sections': final List<Object?> sections}}} => [
        for (final section in sections)
          if (section case {'rows': final List<Object?> rows})
            for (final row in rows)
              if (row case {'id': final String id, 'title': final String title}) (id: id, title: title),
      ],
      _ => const [],
    },
  );

  final String text;
  final bool isOwn;

  /// A place on the map instead of words.
  final bool isPlace;

  /// The phone offers to send where it is. Its words are those of the button.
  final bool asksForPlace;
  final List<PhoneButton> buttons;
}

/// One message over the wire: out is what we would send, everything else comes to us.
typedef Wire = ({bool isOut, Json json});

@immutable
class PhoneTalk {
  const new({required this.number, this.lines = const [], this.wires = const [], this.isWaiting = false, this.failure});

  /// The number is the customer: another one is somebody else.
  final String number;
  final List<PhoneLine> lines;

  /// What was exchanged last stands first, and in itself in the order in which it happened.
  final List<Wire> wires;
  final bool isWaiting;

  /// Why the last message has not arrived. It is not among the [lines] then.
  final Failure? failure;
}

/// A customer who writes on WhatsApp, played by us. The server signs what a real phone would send and answers with what it would send back.
class Simulator extends Notifier<PhoneTalk> {
  static const customer = 'Samir Aziz';

  @override
  PhoneTalk build() => PhoneTalk(number: _nobody());

  /// Numbers of the demo belong to nobody.
  static String _nobody() => '+97150000${1000 + math.Random().nextInt(9000)}';

  void startAgain() => state = PhoneTalk(number: _nobody());

  /// Whether it has arrived.
  Future<bool> write(String text) => _send(PhoneLine(text, isOwn: true), SimulateWhatsappRequestType.text, text: text);

  Future<bool> press(PhoneButton button) =>
      _send(PhoneLine(button.title, isOwn: true), SimulateWhatsappRequestType.button, text: button.id);

  Future<bool> place(PinRequest pin) =>
      _send(const PhoneLine('', isOwn: true, isPlace: true), SimulateWhatsappRequestType.location, location: pin);

  Future<bool> _send(PhoneLine line, SimulateWhatsappRequestType type, {String? text, PinRequest? location}) async {
    final before = state;
    if (before.isWaiting) return false;
    state = PhoneTalk(number: before.number, lines: [...before.lines, line], wires: before.wires, isWaiting: true);
    try {
      final exchange = await ref
          .read(apiProvider)
          .simulateWhatsapp(
            body: SimulateWhatsappRequest(
              phone: before.number,
              name: customer,
              type: type,
              text: text,
              location: location,
            ),
          );
      // Somebody has taken another phone in the meantime.
      if (!ref.mounted || state.number != before.number) return true;
      state = PhoneTalk(
        number: before.number,
        lines: [...state.lines, for (final request in exchange.outgoing) PhoneLine.answer(request)],
        wires: [
          (isOut: false, json: exchange.incoming),
          for (final request in exchange.outgoing) (isOut: true, json: request),
          ...before.wires,
        ],
      );
      return true;
    } on Failure catch (failure) {
      if (!ref.mounted || state.number != before.number) return false;
      state = PhoneTalk(number: before.number, lines: before.lines, wires: before.wires, failure: failure);
      return false;
    }
  }
}

final NotifierProvider<Simulator, PhoneTalk> simulatorProvider = NotifierProvider.autoDispose(Simulator.new);
