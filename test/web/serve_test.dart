import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/serve.dart';

/// The server for a release build on this computer: it has to behave like the host, otherwise a look at it says nothing.
void main() {
  late Directory build;
  late HttpServer api;
  late Site site;
  late HttpClient browser;
  late Uri home;

  setUp(() async {
    // Tests of widgets answer every request themselves; here real ones are wanted.
    HttpOverrides.global = null;
    build = Directory.systemTemp.createTempSync('nida_build');
    File('${build.path}/index.html').writeAsStringSync('<html>the app</html>');
    File('${build.path}/main.dart.wasm').writeAsBytesSync([0, 97, 115, 109]);
    api = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    site = Site(
      folder: build,
      host: File('vercel.json').readAsStringSync(),
      api: Uri.parse('http://127.0.0.1:${api.port}'),
    );
    home = Uri.parse('http://127.0.0.1:${await site.listen(0)}');
    browser = HttpClient();
  });

  tearDown(() async {
    browser.close(force: true);
    await site.close();
    await api.close(force: true);
    build.deleteSync(recursive: true);
  });

  Future<(HttpClientResponse, String)> get(String path, {Map<String, String> headers = const {}}) async {
    final request = await browser.getUrl(home.resolve(path));
    headers.forEach(request.headers.set);
    final response = await request.close();
    return (response, await response.transform(const Utf8Decoder(allowMalformed: true)).join());
  }

  test('every address of the app gets the page, a file that is not there does not', () async {
    for (final path in ['/', '/talk', '/ar/bookings/0199-1', '/desk?state=late']) {
      final (response, text) = await get(path);
      expect((response.statusCode, text), (200, '<html>the app</html>'), reason: path);
    }
    for (final path in ['/assets/missing.png', '/main.dart.js', '/..%2fvercel.json', '/c:%5cwindows']) {
      expect((await get(path)).$1.statusCode, 404, reason: path);
    }
  });

  test('files have the type that a browser wants and the headers of the host, with the API of this computer', () async {
    final (response, _) = await get('/main.dart.wasm');
    expect(response.headers.value('content-type'), 'application/wasm');
    expect(response.headers.value('cross-origin-opener-policy'), 'same-origin');
    final policy = response.headers.value('content-security-policy')!;
    expect(policy, contains('ws://localhost:${api.port} ws://127.0.0.1:${api.port}'));
    expect(policy, isNot(contains('wss:')));
  });

  test('a file that has not changed is not sent twice', () async {
    final (first, _) = await get('/main.dart.wasm');
    final known = first.headers.value('last-modified')!;
    final (second, text) = await get('/main.dart.wasm', headers: {'if-modified-since': known});
    expect((second.statusCode, text), (304, ''));
  });

  test('a request to the API goes through unchanged, and so does its answer', () async {
    api.listen((request) async {
      final body = await utf8.decodeStream(request);
      request.response
        ..statusCode = 409
        ..headers.add('set-cookie', 'one=1; HttpOnly')
        ..headers.add('set-cookie', 'two=2; HttpOnly')
        ..write('${request.method} ${request.uri} ${request.headers.value('cookie')} $body');
      await request.response.close();
    });
    final request = await browser.postUrl(home.resolve('/api/bookings?state=open'));
    request.headers.set('cookie', 'refresh=r');
    request.add(utf8.encode('{"note":"مرحبا"}'));
    final response = await request.close();
    expect(response.statusCode, 409);
    expect(response.headers['set-cookie'], ['one=1; HttpOnly', 'two=2; HttpOnly']);
    expect(await utf8.decodeStream(response), 'POST /api/bookings?state=open refresh=r {"note":"مرحبا"}');
  });

  test('without the API a visitor gets what the host says then', () async {
    await api.close(force: true);
    expect((await get('/api/config')).$1.statusCode, 502);
  });
}
