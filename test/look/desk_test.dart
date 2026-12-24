import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';

import '../support/desk_board.dart';
import '../support/pump.dart';
import '../support/shoot.dart';

const _tall = Size(1440, 900);

void main() {
  for (final (name, glance) in <(String, Glance)>[
    ('wide', (arabic: false, dark: false, size: _tall, text: 1)),
    ('wide-dark', (arabic: false, dark: true, size: _tall, text: 1)),
    ('wide-ar', (arabic: true, dark: false, size: _tall, text: 1)),
    ('small', (arabic: false, dark: false, size: const Size(1024, 768), text: 1)),
    ('phone', (arabic: false, dark: false, size: phone, text: 1)),
    ('phone-ar-dark', (arabic: true, dark: true, size: phone, text: 1)),
  ]) {
    for (final (page, address, taken) in [
      ('board', '/desk', false),
      ('talk', '/desk?talk=01975b20-0000-7000-8000-000000000001', true),
      ('job', '/desk?job=01975b20-0000-7000-8000-000000000801', false),
      ('unit', '/desk?unit=01975b20-0000-7000-8000-000000000202', false),
      if (glance.size == phone) ...[('promises', '/desk?show=promises', false), ('talks', '/desk?show=talks', false)],
    ]) {
      testWidgets('$page, $name', skip: lookFolder == null, (tester) async {
        final server = DeskBoardExample.server()..on('getConversation', (_) => DeskBoardExample.detail(taken: taken));
        await tester.open(
          glance.arabic ? '/ar$address' : address,
          role: Role.dispatcher,
          glance: glance,
          server: server,
        );
        await tester.shoot('desk-$page-$name');
      });
    }
  }
}
