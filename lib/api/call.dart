import 'package:nida_app/api/model.dart';

/// One request, as the contract describes it.
final class Call<T> {
  const new(
    this.operation,
    this.method,
    this.path, {
    required this.read,
    this.query = const {},
    this.body,
    this.bytes,
    this.contentType,
    this.open = false,
  });

  /// `operationId` of the contract.
  final String operation;
  final String method;

  /// The address without the server and without the question mark.
  final String path;
  final Map<String, String> query;

  final Json? body;

  /// A picture or a recording instead of JSON.
  final Uint8List? bytes;
  final String? contentType;

  /// Everybody may call it, also without a session.
  final bool open;

  /// Turns the answer into its type. A picture comes as [Uint8List], everything else as JSON, and null when there is no content.
  final T Function(Object? answer) read;

  @override
  String toString() => '$method $path';
}

/// Brings a call to the server and its answer back. Throws a `Failure` when it does not work.
abstract interface class Carrier {
  Future<T> send<T>(Call<T> call);
}
