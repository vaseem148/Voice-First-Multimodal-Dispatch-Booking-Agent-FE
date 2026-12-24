import 'dart:io';

/// How much a visitor waits for: every file that the first page loads in a browser with WebAssembly, compressed as hosts do it.
///
///     dart run tool/first_page.dart [limit in KB]
///
/// Ends with an error above the limit, so that nobody makes the first second longer without noticing.
void main(List<String> arguments) {
  final limit = arguments.isEmpty ? 3500 : int.parse(arguments.first);
  var sum = 0;
  for (final name in _files) {
    final file = File('build/web/$name');
    if (!file.existsSync()) {
      stderr.writeln('$name is missing. First: flutter build web --release --wasm --no-web-resources-cdn');
      exit(1);
    }
    final size = GZipCodec(level: 9).encode(file.readAsBytesSync()).length;
    sum += size;
    stdout.writeln('${_kb(size)}  $name');
  }
  stdout.writeln('${_kb(sum)}  together, the limit is $limit KB');
  if (sum > limit * 1024) exit(1);
}

const _files = [
  'index.html',
  'start.js',
  'flutter_bootstrap.js',
  'canvaskit/skwasm.js',
  'canvaskit/skwasm.wasm',
  'main.dart.mjs',
  'main.dart.wasm',
  'assets/FontManifest.json',
  'assets/assets/fonts/AlanSans.ttf',
  'assets/assets/map/dubai.bin',
];

String _kb(int bytes) => '${(bytes / 1024).toStringAsFixed(0).padLeft(6)} KB';
