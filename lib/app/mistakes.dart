import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:nida_app/api/api.dart';

/// Tells the console what has gone wrong inside of a provider. Without it nobody would learn of it: whoever reads a failed provider only stops there.
final class MistakeObserver extends ProviderObserver {
  const new();

  @override
  void providerDidFail(ProviderObserverContext context, Object error, StackTrace stackTrace) {
    // A server that says no or does not answer is no mistake, and the page tells it. The second kind has been told where it came from.
    if (error is Failure || error is ProviderException) return;
    reportMistake(error, stackTrace, '${context.provider}');
  }
}

/// Something that must not happen, and that does not have to stop anybody.
void reportMistake(Object error, StackTrace stackTrace, String where) => FlutterError.reportError(
  FlutterErrorDetails(exception: error, stack: stackTrace, library: 'nida', context: ErrorDescription('in $where')),
);
