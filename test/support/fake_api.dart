import 'dart:async';
import 'dart:convert';

import 'package:nida_app/api/api.dart';
import 'package:nida_app/api/call.dart';

import 'examples.dart';

/// A server for tests. Every operation answers with the example of the contract until a test says something else.
///
/// ```dart
/// final server = FakeApi()
///   ..answer('listBookings', {...})
///   ..refuse('cancelBooking', ProblemCode.feeChanged, details: {'fee_fils': 5000});
/// final app = await tester.open('/bookings', role: Role.customer, server: server);
/// expect(server.sent('cancelBooking').single.body, {...});
/// ```
class FakeApi implements Carrier {
  /// Everything that the app has asked for, in order.
  final List<Call<Object?>> calls = [];

  final Map<String, FutureOr<Object?> Function(Call<Object?> call)> _answers = {};

  /// Who has a session when the app starts: what a reload finds.
  Role? signedIn;

  /// The calls of one operation.
  Iterable<Call<Object?>> sent(String operation) => calls.where((call) => call.operation == operation);

  /// Always the same answer, as JSON.
  void answer(String operation, Object? json) => _answers[operation] = (_) => json;

  /// An answer that depends on the call, or that comes later.
  void on(String operation, FutureOr<Object?> Function(Call<Object?> call) answer) => _answers[operation] = answer;

  /// The example of the contract again.
  void usual(String operation) => _answers.remove(operation);

  void refuse(
    String operation,
    ProblemCode code, {
    int status = 409,
    Json details = const {},
    List<Json> fields = const [],
  }) => _answers[operation] = (_) => throw refusal(code, status: status, details: details, fields: fields);

  /// Nobody answers, as without a network.
  void silence(String operation) => _answers[operation] = (_) => throw const NoAnswer();

  /// The answer comes when the test completes what this gives back: with JSON, or with an error.
  Completer<Object?> hold(String operation) {
    final later = Completer<Object?>();
    _answers[operation] = (_) => later.future;
    return later;
  }

  @override
  Future<T> send<T>(Call<T> call) async {
    calls.add(call);
    final own = _answers[call.operation];
    final json = own != null ? await own(call) : _usual(call);
    // Through text and back, as over the network: a test cannot hand in something that is no JSON.
    return call.read(json is Uint8List ? json : jsonDecode(jsonEncode(json)));
  }

  Object? _usual(Call<Object?> call) => switch (call.operation) {
    'demoSignIn' => _session(Role.read(call.body!['role'])),
    'getMe' => personOf(signedIn ?? Role.customer),
    'logout' => null,
    'getPhoto' => _picture,
    _ => Examples.answer(call.operation),
  };

  Json _session(Role role) {
    signedIn = role;
    return Examples.of('SignedIn', {'user': personOf(role)});
  }

  /// What `ApiClient.renew` does: tells who has a session.
  Future<SignedIn> renew() async {
    if (_answers['refresh'] case final own?) {
      return SignedIn.fromJson((await own(Call('refresh', 'POST', '/api/auth/refresh', read: (_) => null)))! as Json);
    }
    final role = signedIn;
    if (role == null) throw refusal(ProblemCode.notSignedIn, status: 401);
    return SignedIn.fromJson(_session(role));
  }

  static Refused refusal(ProblemCode code, {int status = 409, Json details = const {}, List<Json> fields = const []}) =>
      Refused(
        Problem.fromJson({
          'status': status,
          'code': code.code,
          'title': 'A refusal of the test',
          'details': details,
          'fields': fields,
          'request_id': 'F9xkQ2pX3a1cAAAH',
        }),
      );

  /// The smallest picture that there is: one point.
  static final Uint8List _picture = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
}
