import 'package:nida_app/api/models.g.dart';

/// Why something that the app wanted from the server did not work.
sealed class Failure implements Exception {
  const new();
}

/// The server has answered, and the answer is no.
final class Refused extends Failure {
  const new(this.problem);

  /// An answer that is no problem of the contract: a page of a proxy, or something that the app cannot read.
  new unreadable(int status)
    : problem = Problem(
        status: status,
        code: ProblemCode.other,
        title: 'Not an answer of this API',
        details: const {},
        fields: const [],
        requestId: null,
      );

  final Problem problem;

  ProblemCode get code => problem.code;

  /// When it makes sense to try again, where the server knows it.
  Duration? get retryAfter => switch (problem.details['retry_after']) {
    final num seconds => Duration(seconds: seconds.ceil()),
    _ => null,
  };

  /// What stands in `details`, or null when it is not there or something else.
  T? detail<T extends Object>(String key) => problem.details[key] is T ? problem.details[key]! as T : null;

  /// What is wrong with one field of the request, by its name in the contract.
  FieldProblem? field(String name) => problem.fields.where((field) => field.path == '/$name').firstOrNull;

  @override
  String toString() => 'Refused: ${problem.status} ${problem.code.code} (${problem.requestId})';
}

/// Nobody has answered: there is no network, the server is gone, or it took too long.
final class NoAnswer extends Failure {
  const new({this.late = false});

  /// It was waited for as long as it makes sense. The request may have arrived all the same.
  final bool late;

  @override
  String toString() => late ? 'NoAnswer: too late' : 'NoAnswer';
}
