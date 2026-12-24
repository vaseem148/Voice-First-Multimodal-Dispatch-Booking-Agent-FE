import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/api/client.dart';
import 'package:nida_app/api/tokens.dart';

import '../support/examples.dart';

/// Answers of a server, one for each address; what was asked stands in [asked].
class _Server {
  final List<http.Request> asked = [];
  FutureOr<http.Response> Function(http.Request request) answer = (_) => _json(const {});

  int times(String path) => asked.where((request) => request.url.path == path).length;
}

http.Response _json(Object? json, [int status = 200]) =>
    http.Response(jsonEncode(json), status, headers: {'content-type': 'application/json; charset=utf-8'});

http.Response _problem(int status, String code, [Json details = const {}]) => http.Response(
  jsonEncode({
    'status': status,
    'code': code,
    'title': 'No',
    'details': details,
    'fields': <Json>[],
    'request_id': 'r1',
  }),
  status,
  headers: {'content-type': 'application/problem+json; charset=utf-8'},
);

SignedIn _session(String token) => SignedIn.fromJson(Examples.of('SignedIn', {'access_token': token}));

({ApiClient client, Api api, Tokens tokens, Reach reach}) _app(_Server server) {
  final tokens = Tokens(keeper: const CookieKeeper());
  final reach = Reach();
  final client = ApiClient(
    tokens: tokens,
    reach: reach,
    base: Uri.parse('https://nida.example/ar/talk?x=1'),
    http: MockClient((request) async {
      server.asked.add(request);
      return await server.answer(request);
    }),
  );
  return (client: client, api: Api(client), tokens: tokens, reach: reach);
}

void main() {
  late _Server server;
  setUp(() => server = _Server());

  test('sends what the contract asks for', () async {
    final app = _app(server);
    await app.tokens.keep(_session('key-1'));
    server.answer = (_) => _json(Examples.of('BookingPage'));
    await app.api.listBookings(
      state: [BookingState.done, BookingState.notDone],
      from: DateTime.utc(2026, 12, 3),
      limit: 20,
    );
    final request = server.asked.single;
    expect('${request.url}', 'https://nida.example/api/bookings?state=done%2Cnot_done&from=2026-12-03&limit=20');
    expect(request.headers['authorization'], 'Bearer key-1');

    server.answer = (_) => _json(Examples.of('Message'), 201);
    await app.api.sendMessage(
      id: '01975b20-0000-7000-8000-000000000001',
      body: const SendMessageRequest(
        clientId: '0f0c7f6e-7a55-4a4c-9f0e-3a52a5a5b001',
        kind: MessageKind.text,
        text: 'المكيف لا يبرّد',
        input: InputMode.voice,
      ),
    );
    expect(server.asked.last.headers['content-type'], startsWith('application/json'));
    expect(jsonDecode(utf8.decode(server.asked.last.bodyBytes)), {
      'client_id': '0f0c7f6e-7a55-4a4c-9f0e-3a52a5a5b001',
      'kind': 'text',
      'text': 'المكيف لا يبرّد',
      'input': 'voice',
    });
  });

  test('requests that need nobody carry no key', () async {
    final app = _app(server);
    await app.tokens.keep(_session('key-1'));
    server.answer = (_) => _json(Examples.answer('getConfig'));
    await app.api.getConfig();
    expect(server.asked.single.headers, isNot(contains('authorization')));
  });

  test('five requests that meet the end of a key renew it once and are sent again', () async {
    final app = _app(server);
    await app.tokens.keep(_session('old'));
    SignedIn? told;
    app.client.onRenewed = (session) => told = session;
    server.answer = (request) async {
      await Future<void>.delayed(Duration.zero);
      if (request.url.path == '/api/auth/refresh') return _json(Examples.of('SignedIn', {'access_token': 'new'}));
      return request.headers['authorization'] == 'Bearer new'
          ? _json(Examples.of('Me'))
          : _problem(401, 'not_signed_in');
    };
    await Future.wait([for (var i = 0; i < 5; i++) app.api.getMe()]);
    expect(server.times('/api/auth/refresh'), 1);
    expect(server.times('/api/me'), 10);
    expect(told?.accessToken, 'new');
  });

  test('a session that the server has ended is over, and it is said once', () async {
    final app = _app(server);
    await app.tokens.keep(_session('old'));
    var ended = 0;
    app.client.onEnded = () => ended++;
    server.answer = (_) => _problem(401, 'session_ended');
    final answers = await Future.wait([
      for (var i = 0; i < 3; i++) app.api.getMe().then<Object>((_) => 'in', onError: (Object error) => error),
    ]);
    expect(answers, everyElement(isA<Refused>().having((it) => it.code, 'code', ProblemCode.sessionEnded)));
    expect(ended, 1);
    expect(app.tokens.access, isNull);
  });

  test('the key is not thrown away when nobody answers', () async {
    final app = _app(server);
    await app.tokens.keep(_session('old'));
    server.answer = (request) =>
        request.url.path == '/api/me' ? _problem(401, 'not_signed_in') : throw http.ClientException('gone');
    await expectLater(app.api.getMe(), throwsA(isA<NoAnswer>()));
    expect(app.tokens.access, 'old');
  });

  test('an answer to an old question does not sign out who has just signed in', () async {
    final app = _app(server);
    await app.tokens.keep(_session('old'));
    final late = Completer<http.Response>();
    server.answer = (request) => request.url.path == '/api/auth/refresh' ? late.future : _problem(401, 'not_signed_in');
    var ended = false;
    app.client.onEnded = () => ended = true;
    final old = expectLater(app.api.getMe(), throwsA(isA<Refused>()));
    await Future<void>.delayed(Duration.zero);
    await app.tokens.keep(_session('mine'));
    late.complete(_problem(401, 'session_ended'));
    await old;
    expect(app.tokens.access, 'mine');
    expect(ended, isFalse);
  });

  group('trying again', () {
    /// Lets a call run with a clock that the test moves, and gives back how often it was sent.
    ({int sent, Object? result}) run(
      Future<Object?> Function(Api api) call,
      FutureOr<http.Response> Function(int attempt) answer, {
      Duration wait = const Duration(minutes: 5),
    }) {
      Object? result;
      fakeAsync((async) {
        final app = _app(server);
        server.answer = (_) => answer(server.asked.length);
        unawaited(call(app.api).then((value) => result = value, onError: (Object error) => result = error));
        async.elapse(wait);
      });
      return (sent: server.asked.length, result: result);
    }

    test('a page that is read is asked for three times', () {
      final outcome = run((api) => api.getConfig(), (_) => throw http.ClientException('gone'));
      expect(outcome.sent, 3);
      expect(outcome.result, isA<NoAnswer>());
    });

    test('and is there when the network comes back in between', () {
      final outcome = run(
        (api) => api.getConfig(),
        (attempt) => attempt < 3 ? throw http.ClientException('gone') : _json(Examples.answer('getConfig')),
      );
      expect(outcome.result, isA<Config>());
    });

    test('a command is sent once, because nobody knows whether it has arrived', () {
      final outcome = run(
        (api) => api.startConversation(body: const StartConversationRequest(language: Language.en, resume: true)),
        (_) => throw http.ClientException('gone'),
      );
      expect(outcome.sent, 1);
    });

    test('unless the server recognises it', () {
      const message = SendMessageRequest(
        clientId: '0f0c7f6e-7a55-4a4c-9f0e-3a52a5a5b001',
        kind: MessageKind.text,
        text: 'x',
      );
      final outcome = run((api) => api.sendMessage(id: '1', body: message), (_) => throw http.ClientException('gone'));
      expect(outcome.sent, 3);
      final bodies = server.asked.map((request) => request.body).toSet();
      expect(bodies, hasLength(1), reason: 'the same client_id every time');
    });

    test('a server that is busy says when; more than ten seconds are for the person to decide', () {
      expect(run((api) => api.getConfig(), (_) => _problem(503, 'busy', {'retry_after': 3})).sent, 3);
      server.asked.clear();
      expect(run((api) => api.getConfig(), (_) => _problem(429, 'too_many_requests', {'retry_after': 30})).sent, 1);
    });

    test('a refusal is final', () {
      expect(run((api) => api.getConfig(), (_) => _problem(422, 'invalid')).sent, 1);
    });

    test('the page of a proxy is no answer of the server', () {
      final outcome = run((api) => api.getConfig(), (_) => http.Response('<html>Bad gateway</html>', 502));
      expect(outcome.sent, 3);
      expect(outcome.result, isA<NoAnswer>());
    });

    test('the first answer may take a minute, later ones a quarter of that', () {
      fakeAsync((async) {
        final app = _app(server);
        final states = <bool>[];
        app.reach.addListener(() => states.add(app.reach.isWaking));
        Object? result;
        void ask() => unawaited(app.api.getConfig().then((it) => result = it, onError: (Object it) => result = it));

        server.answer = (_) => Future.delayed(const Duration(seconds: 50), () => _json(Examples.answer('getConfig')));
        ask();
        async.elapse(const Duration(seconds: 5));
        expect(app.reach.isWaking, isTrue);
        async.elapse(const Duration(seconds: 46));
        expect(result, isA<Config>());
        expect(states, [true, false]);

        ask();
        async.elapse(const Duration(seconds: 16));
        expect(result, isA<NoAnswer>().having((it) => it.late, 'late', isTrue));
        expect(app.reach.isLost, isTrue);
        async.flushTimers();
      });
    });
  });

  test('something that is no answer of this API is a refusal, not a crash', () async {
    final app = _app(server);
    server.answer = (_) => _json({'hello': 'world'});
    await expectLater(app.api.getConfig(), throwsA(isA<Refused>().having((it) => it.code, 'code', ProblemCode.other)));
    server.answer = (_) => http.Response('<html></html>', 404);
    await expectLater(app.api.getConfig(), throwsA(isA<Refused>().having((it) => it.problem.status, 'status', 404)));
  });
}
