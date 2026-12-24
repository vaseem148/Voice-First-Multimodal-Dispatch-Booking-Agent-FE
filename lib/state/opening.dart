import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How a conversation begins when somebody comes from a button on another page: "Book again", "Change the time", a service, the voice on the page of a visit.
@immutable
sealed class Opening {
  const new(this.words);

  final String words;
}

/// The words are sent at once, as if the customer had said them.
final class Says extends Opening {
  const new(super.words);
}

/// Nida listens at once, and the words stand below as a chip, so that nobody has to say the number of a visit.
final class Listens extends Opening {
  const new(super.words);
}

/// What waits for the page of the conversation. It is here and not in the address, because a link must never speak in the name of a customer.
final openingProvider = NotifierProvider<OpeningState, Opening?>(OpeningState.new);

class OpeningState extends Notifier<Opening?> {
  @override
  Opening? build() => null;

  /// Called right before the page of the conversation is opened.
  // ignore: use_setters_to_change_properties, it reads as what it is: something is left for the next page
  void leave(Opening opening) => state = opening;

  /// The conversation takes it once: going back and coming again says nothing twice.
  Opening? take() {
    final opening = state;
    state = null;
    return opening;
  }
}
