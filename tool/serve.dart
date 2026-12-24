import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The release build on this computer, served the way the host does it: the addresses and headers of `vercel.json`, with the API of this
/// computer in the place of the published one. What the policy of the page forbids is forbidden here too, `flutter run` would not notice.
///
///     flutter build web --release --wasm --no-web-resources-cdn
///     dart run tool/serve.dart [port]                              http://localhost:3019, the API at http://127.0.0.1:4019
///     API_URL=http://127.0.0.1:4119 dart run tool/serve.dart 3119
Future<void> main(List<String> arguments) async {
  final port = arguments.isEmpty ? 3019 : int.parse(arguments.first);
  final api = Uri.parse(Platform.environment['API_URL'] ?? 'http://127.0.0.1:4019');
  if (!File('build/web/index.html').existsSync()) {
    stderr.writeln('There is no build yet. First: flutter build web --release --wasm --no-web-resources-cdn');
    exit(1);
  }
  final site = Site(folder: Directory('build/web'), host: File('vercel.json').readAsStringSync(), api: api);
  await site.listen(port);
  stdout.writeln('http://localhost:$port, the API at $api');
}

/// A folder with a finished build, and the rules by which it is served.
class Site {
  new({required this.folder, required String host, required this.api}) {
    final config = jsonDecode(host) as Map<String, dynamic>;
    final rewrites = [for (final rule in config['rewrites'] as List) rule as Map<String, dynamic>];
    final published = Uri.parse(rewrites.first['destination'] as String);
    _apiPaths = _pattern(rewrites.first['source'] as String);
    _pages = _pattern(rewrites.last['source'] as String);
    // The live connection goes to the API directly, under whichever of its names the API gives.
    final live = {'localhost', '127.0.0.1', api.host}.map((name) => 'ws://$name:${api.port}').join(' ');
    for (final rule in config['headers'] as List) {
      final map = rule as Map<String, dynamic>;
      _headers.add((
        _pattern(map['source'] as String),
        {
          for (final header in map['headers'] as List)
            (header as Map<String, dynamic>)['key'] as String: (header['value'] as String).replaceAll(
              'wss://${published.host}',
              live,
            ),
        },
      ));
    }
  }

  final Directory folder;
  final Uri api;
  late final RegExp _apiPaths;
  late final RegExp _pages;
  final List<(RegExp, Map<String, String>)> _headers = [];
  final HttpClient _client = HttpClient()..autoUncompress = false;
  final List<HttpServer> _servers = [];

  /// Both addresses that `localhost` can mean: a browser that asks the other one first would wait for its refusal.
  Future<int> listen(int port) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    _servers.add(server);
    try {
      _servers.add(await HttpServer.bind(InternetAddress.loopbackIPv6, server.port));
    } on SocketException {
      // A computer without IPv6.
    }
    for (final server in _servers) {
      server.defaultResponseHeaders.clear();
      server.listen((request) => unawaited(_answer(request)));
    }
    return server.port;
  }

  Future<void> close() async {
    _client.close(force: true);
    for (final server in _servers) {
      await server.close(force: true);
    }
  }

  Future<void> _answer(HttpRequest request) async {
    try {
      if (_apiPaths.hasMatch(request.uri.path)) {
        await _pass(request);
      } else {
        await _file(request);
      }
      await request.response.close();
    } on IOException {
      // The browser or the API went away in the middle of an answer; the rest of this connection is of no use.
      request.response.close().ignore();
    }
  }

  /// To the API and back, unchanged: with its cookie, its refusals and its waiting times.
  Future<void> _pass(HttpRequest request) async {
    final response = request.response;
    final HttpClientResponse answer;
    try {
      final asked = await _client.openUrl(request.method, api.replace(path: request.uri.path, query: _query(request)));
      asked.followRedirects = false;
      request.headers.forEach((name, values) {
        if (!_ofTheConnection.contains(name)) asked.headers.set(name, values);
      });
      if (request.contentLength >= 0) asked.contentLength = request.contentLength;
      await asked.addStream(request);
      answer = await asked.close();
    } on IOException {
      // What a visitor gets from the host while the API is asleep or gone.
      response.statusCode = HttpStatus.badGateway;
      return;
    }
    response.statusCode = answer.statusCode;
    answer.headers.forEach((name, values) {
      if (!_ofTheConnection.contains(name)) response.headers.set(name, values);
    });
    final empty = answer.statusCode == HttpStatus.noContent || answer.statusCode == HttpStatus.notModified;
    response.contentLength = empty ? 0 : answer.contentLength;
    await response.addStream(answer);
  }

  Future<void> _file(HttpRequest request) async {
    final path = request.uri.path;
    final response = request.response;
    for (final (pattern, headers) in _headers) {
      if (pattern.hasMatch(path)) headers.forEach(response.headers.set);
    }
    final parts = request.uri.pathSegments.where((part) => part.isNotEmpty);
    final inside = !parts.any((part) => part == '..' || part.contains(RegExp(r'[\\/:]')));
    var file = File([folder.path, ...parts].join('/'));
    if (!inside || !file.existsSync()) {
      if (!inside || !_pages.hasMatch(path)) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      file = File('${folder.path}/index.html');
    }
    // A new build has to be seen at the next look, an old one need not be sent twice.
    final changed = file.lastModifiedSync().toUtc();
    response.headers.set(HttpHeaders.lastModifiedHeader, HttpDate.format(changed));
    if (response.headers.value(HttpHeaders.cacheControlHeader) == null) {
      response.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    }
    final known = request.headers.ifModifiedSince;
    if (known != null && !changed.isAfter(known.add(const Duration(seconds: 1)))) {
      response.statusCode = HttpStatus.notModified;
      return;
    }
    response.headers.set(HttpHeaders.contentTypeHeader, _types[_ending(file.path)] ?? 'application/octet-stream');
    response.contentLength = file.lengthSync();
    await response.addStream(file.openRead());
  }

  static String? _query(HttpRequest request) => request.uri.hasQuery ? request.uri.query : null;

  static String _ending(String path) => path.substring(path.lastIndexOf('.') + 1);

  /// The addresses of `vercel.json` are regular expressions already, apart from "the rest of the path".
  static RegExp _pattern(String source) => RegExp('^${source.replaceAll(':path*', '(.*)')}\$');
}

const _ofTheConnection = {'connection', 'content-length', 'host', 'keep-alive', 'transfer-encoding', 'upgrade'};

const _types = {
  'css': 'text/css; charset=utf-8',
  'html': 'text/html; charset=utf-8',
  'ico': 'image/x-icon',
  'jpg': 'image/jpeg',
  'js': 'text/javascript; charset=utf-8',
  'json': 'application/json; charset=utf-8',
  'mjs': 'text/javascript; charset=utf-8',
  'png': 'image/png',
  'svg': 'image/svg+xml',
  'ttf': 'font/ttf',
  'txt': 'text/plain; charset=utf-8',
  // Without this type a browser refuses to compile the program while it arrives.
  'wasm': 'application/wasm',
  'webp': 'image/webp',
  'woff2': 'font/woff2',
};
