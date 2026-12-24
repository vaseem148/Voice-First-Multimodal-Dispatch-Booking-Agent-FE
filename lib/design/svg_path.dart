import 'dart:ui';

/// Turns the `d` of an SVG path into a [Path]. It knows every command and the short forms that optimisers write (`a8,8,0,0,1,16,0`,
/// `1.5.5`, flags without a space), so the icons can stay text and no picture has to be loaded.
Path parseSvgPath(String d) => _Reader(d).read();

final class _Reader {
  new(this.d);

  final String d;
  final Path path = Path();
  int at = 0;

  /// The current point, the start of the figure, and the last control point (for the smooth commands).
  double x = 0;
  double y = 0;
  double startX = 0;
  double startY = 0;
  double controlX = 0;
  double controlY = 0;
  String before = '';

  Path read() {
    var command = '';
    while (true) {
      _skip();
      if (at >= d.length) return path;
      if (_isLetter(d.codeUnitAt(at))) {
        command = d[at++];
      } else if (command == 'M') {
        // More pairs after a move are lines.
        command = 'L';
      } else if (command == 'm') {
        command = 'l';
      } else if (command.isEmpty || command == 'Z' || command == 'z') {
        throw FormatException('No command', d, at);
      }
      _run(command);
      before = command.toUpperCase();
    }
  }

  void _run(String command) {
    final relative = command.toLowerCase() == command;
    final fromX = relative ? x : 0.0;
    final fromY = relative ? y : 0.0;
    switch (command.toUpperCase()) {
      case 'M':
        x = fromX + _number();
        y = fromY + _number();
        startX = x;
        startY = y;
        path.moveTo(x, y);
      case 'L':
        _line(fromX + _number(), fromY + _number());
      case 'H':
        _line(fromX + _number(), y);
      case 'V':
        _line(x, fromY + _number());
      case 'C':
        _cubic(
          fromX + _number(),
          fromY + _number(),
          fromX + _number(),
          fromY + _number(),
          fromX + _number(),
          fromY + _number(),
        );
      case 'S':
        final smooth = before == 'C' || before == 'S';
        _cubic(
          smooth ? 2 * x - controlX : x,
          smooth ? 2 * y - controlY : y,
          fromX + _number(),
          fromY + _number(),
          fromX + _number(),
          fromY + _number(),
        );
      case 'Q':
        _quadratic(fromX + _number(), fromY + _number(), fromX + _number(), fromY + _number());
      case 'T':
        final smooth = before == 'Q' || before == 'T';
        _quadratic(smooth ? 2 * x - controlX : x, smooth ? 2 * y - controlY : y, fromX + _number(), fromY + _number());
      case 'A':
        final radius = Radius.elliptical(_number(), _number());
        final rotation = _number();
        final large = _flag();
        final clockwise = _flag();
        x = fromX + _number();
        y = fromY + _number();
        path.arcToPoint(Offset(x, y), radius: radius, rotation: rotation, largeArc: large, clockwise: clockwise);
      case 'Z':
        path.close();
        x = startX;
        y = startY;
      default:
        throw FormatException('Unknown command $command', d, at);
    }
  }

  void _line(double toX, double toY) {
    x = toX;
    y = toY;
    path.lineTo(x, y);
  }

  void _cubic(double x1, double y1, double x2, double y2, double toX, double toY) {
    path.cubicTo(x1, y1, x2, y2, toX, toY);
    controlX = x2;
    controlY = y2;
    x = toX;
    y = toY;
  }

  void _quadratic(double x1, double y1, double toX, double toY) {
    path.quadraticBezierTo(x1, y1, toX, toY);
    controlX = x1;
    controlY = y1;
    x = toX;
    y = toY;
  }

  void _skip() {
    while (at < d.length) {
      final c = d.codeUnitAt(at);
      if (c != 0x20 && c != 0x2C && c != 0x0A && c != 0x09 && c != 0x0D) return;
      at++;
    }
  }

  bool _flag() {
    _skip();
    final c = d[at++];
    if (c != '0' && c != '1') throw FormatException('A flag is 0 or 1', d, at - 1);
    return c == '1';
  }

  double _number() {
    _skip();
    final start = at;
    if (at < d.length && (d[at] == '-' || d[at] == '+')) at++;
    var dot = false;
    while (at < d.length) {
      final c = d.codeUnitAt(at);
      if (c == 0x2E && !dot) {
        dot = true;
      } else if (c == 0x65 || c == 0x45) {
        // An exponent, with its sign.
        at++;
        if (at < d.length && (d[at] == '-' || d[at] == '+')) at++;
        while (at < d.length && _isDigit(d.codeUnitAt(at))) {
          at++;
        }
        break;
      } else if (!_isDigit(c)) {
        break;
      }
      at++;
    }
    return double.tryParse(d.substring(start, at)) ?? (throw FormatException('No number', d, start));
  }

  static bool _isDigit(int c) => c >= 0x30 && c <= 0x39;
  static bool _isLetter(int c) => (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A);
}
