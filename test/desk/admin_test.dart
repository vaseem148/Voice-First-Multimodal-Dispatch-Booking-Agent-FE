import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/admin/form_parts.dart';

import '../support/desk_board.dart';
import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/pump.dart';
import '../support/shoot.dart';

const Glance _wide = (arabic: false, dark: false, size: wide, text: 1);

void main() {
  late FakeApi server;

  Json service(String code, String category, String en, String ar, int fils, [Json changes = const {}]) => {
    'code': code,
    'category': category,
    'skill': 'ac',
    'name': {'en': en, 'ar': ar},
    'description': {'en': 'The unit runs but the room stays warm', 'ar': 'الوحدة تعمل لكن الغرفة تبقى دافئة'},
    'price_fils': fils,
    'from_fils': fils + 7900,
    'duration_min': 60,
    'urgent': true,
    'scheduled': true,
    'needs_destination': false,
    'active': true,
    'version': 3,
    ...changes,
  };

  Json person(int number, String role, String en, String ar, [Json changes = const {}]) => {
    'id': '01975b1e-0000-7000-8000-00000000000$number',
    'email': '${en.toLowerCase().replaceAll(' ', '.')}@nida.example',
    'role': role,
    'name': {'en': en, 'ar': ar},
    'phone': '+97150000000$number',
    'disabled': false,
    'shared_demo': false,
    'unit': null,
    'last_seen_at': '2026-12-22T13:50:00.000000Z',
    'created_at': '2026-09-16T20:00:00.000000Z',
    'version': 1,
    ...changes,
  };

  Json pageOf(List<Json> items) => {'items': items, 'page': 1, 'limit': 25, 'total': items.length};

  Json entry(int number, String action, String en, String ar, Json details) => {
    'id': '01975b1e-0000-7000-8000-00000000010$number',
    'at': '2026-12-22T1$number:20:00.000000Z',
    'actor': {
      'id': '01975b1e-0000-7000-8000-000000000001',
      'name': {'en': 'Mariam Saeed', 'ar': 'مريم سعيد'},
      'role': 'dispatcher',
    },
    'action': action,
    'subject': {'en': en, 'ar': ar},
    'details': details,
  };

  setUp(() {
    server = DeskBoardExample.server(danger: false)
      ..answer('listServices', {
        'items': [
          service('ac_not_cooling', 'ac', 'AC not cooling', 'المكيف لا يبرّد', 14900),
          service('tow', 'roadside', 'Tow truck', 'سطحة لنقل السيارة', 25000, {'active': false}),
        ],
      })
      ..answer(
        'listUsers',
        pageOf([
          person(1, 'dispatcher', 'Mariam Saeed', 'مريم سعيد', {'shared_demo': true}),
          person(2, 'technician', 'Bilal Hassan', 'بلال حسن', {'unit': DeskBoardExample.job(1)['unit']}),
          person(3, 'admin', 'Noura Khalil', 'نورة خليل', {'disabled': true, 'last_seen_at': null}),
        ]),
      )
      ..answer(
        'listActivity',
        pageOf([
          entry(1, 'conversation_taken', 'Omar Farouk', 'عمر فاروق', {
            'conversation_id': DeskBoardExample.conversation(1)['id'],
          }),
          entry(2, 'service_changed', 'AC not cooling', 'المكيف لا يبرّد', {
            'before': {'price_fils': 14900, 'duration_min': 60, 'active': true},
            'after': {'price_fils': 15900, 'duration_min': 60, 'active': true},
          }),
          entry(3, 'plan_applied', '2026-12-24', '2026-12-24', {'moved': 12, 'saved_min': 95}),
          {
            ...entry(4, 'unit_off', 'PL-02', 'PL-02', {
              'reason': 'Flat tyre',
              'until': '2026-12-22T16:00:00.000000Z',
              'moved': 2,
              'without_unit': 1,
            }),
            'actor': null,
          },
          entry(5, 'booking_cancelled', 'ND-482137', 'ND-482137', {
            'reason': 'customer_changed_mind',
            'fee_fils': 0,
            'note': null,
          }),
          entry(6, 'user_role_changed', 'Bilal Hassan', 'بلال حسن', {'from': 'technician', 'to': 'dispatcher'}),
        ]),
      );
  });

  Future<ProviderContainer> open(WidgetTester tester, String address, {Glance glance = _wide}) =>
      tester.open(address, role: Role.admin, glance: glance, server: server, live: FakeLive());

  test('amounts are read with the digits and the comma of either language', () {
    expect(filsOf('149'), 14900);
    expect(filsOf(' 1,149.5 '), 114950);
    expect(filsOf('١٤٩٫٥٠'), 14950);
    expect(filsOf('14.999'), isNull);
    expect(filsOf('-5'), isNull);
    expect(filsOf(''), isNull);
  });

  group('the pages of the administrator fit', () {
    for (final glance in [
      ...glances,
      (arabic: false, dark: false, size: const Size(1024, 768), text: 1.0),
      (arabic: true, dark: false, size: const Size(920, 640), text: 1.6),
    ]) {
      testWidgets(nameOf(glance), (tester) async {
        for (final (address, row) in [
          ('/desk/services', glance.arabic ? 'المكيف لا يبرّد' : 'AC not cooling'),
          ('/desk/people', glance.arabic ? 'بلال حسن' : 'Bilal Hassan'),
          ('/desk/activity', null),
        ]) {
          await open(tester, glance.arabic ? '/ar$address' : address, glance: glance);
          expect(tester.takeException(), isNull, reason: address);
          await tester.keep(address, glance);
          if (row == null) continue;
          await tester.ensureVisible(find.text(row).first);
          await tester.tap(find.text(row).first);
          await tester.settle();
          expect(tester.takeException(), isNull, reason: '$address, opened');
        }
      });
    }
  });

  testWidgets('a price is changed, with what the customer pays at least below it', (tester) async {
    await open(tester, '/desk/services');
    await tester.tap(find.text('AC not cooling'));
    await tester.settle();
    expect(find.text('المكيف لا يبرّد'), findsOne, reason: 'both languages stand next to each other');
    expect(find.text('from AED 228 with call-out'), findsOne);

    final price = find.byType(TextField).at(1);
    await tester.enterText(price, 'much');
    await tester.settle();
    await tester.tap(find.text('Save'));
    await tester.settle();
    expect(find.text('Between 0 and 5,000'), findsOne);
    expect(server.sent('updateService'), isEmpty);

    await tester.enterText(price, '159.50');
    await tester.settle();
    expect(find.text('from AED 238.50 with call-out'), findsOne);
    final answer = server.hold('updateService');
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(server.sent('updateService').single.body, {
      'version': 3,
      'price_fils': 15950,
      'duration_min': 60,
      'active': true,
    });
    answer.complete(service('ac_not_cooling', 'ac', 'AC not cooling', 'المكيف لا يبرّد', 15950, {'version': 4}));
    await tester.settle();
    expect(find.text('Save'), findsNothing);
  });

  testWidgets('somebody else was faster: both versions, and one of them is chosen', (tester) async {
    server.refuse(
      'updateService',
      ProblemCode.conflict,
      details: {
        'current': service('ac_not_cooling', 'ac', 'AC not cooling', 'المكيف لا يبرّد', 17900, {'version': 4}),
      },
    );
    await open(tester, '/desk/services');
    await tester.tap(find.text('AC not cooling'));
    await tester.settle();
    await tester.enterText(find.byType(TextField).at(1), '159');
    await tester.settle();
    await tester.tap(find.text('Save'));
    await tester.settle();
    expect(find.text('AED 159'), findsOne);
    expect(find.text('AED 179'), findsOne);

    server.answer('updateService', service('ac_not_cooling', 'ac', 'AC not cooling', 'المكيف لا يبرّد', 15900));
    await tester.tap(find.text('Use mine'));
    await tester.settle();
    expect(server.sent('updateService').last.body, containsPair('version', 4));
    expect(server.sent('updateService').last.body, containsPair('price_fils', 15900));
  });

  testWidgets('a demo account is only read, of everybody else the role can be changed', (tester) async {
    await open(tester, '/desk/people');
    await tester.tap(find.text('Mariam Saeed').first);
    await tester.settle();
    expect(find.text('Demo accounts stay as they are.'), findsOne);
    expect(find.text('Save'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.settle();

    server.refuse('updateUser', ProblemCode.lastAdmin);
    await tester.tap(find.text('Bilal Hassan'));
    await tester.settle();
    await tester.tap(find.text('Dispatcher').last);
    await tester.settle();
    await tester.tap(find.text('Save'));
    await tester.settle();
    expect(server.sent('updateUser').single.body, {'version': 1, 'role': 'dispatcher'});
    expect(find.text('There must be at least one administrator.'), findsOne);

    server.answer('updateUser', person(2, 'technician', 'Bilal Hassan', 'بلال حسن', {'disabled': true, 'version': 2}));
    await tester.tap(find.text('Switch the account off'));
    await tester.settle();
    expect(server.sent('updateUser').last.body, {'version': 1, 'disabled': true});
    expect(find.text('Switch the account on'), findsOne);
  });

  testWidgets('a new technician: the role first, then a unit without an account, a password that is suggested', (
    tester,
  ) async {
    server
      ..on(
        'getBoard',
        (_) => {
          ...DeskBoardExample.board(danger: false),
          'units': [
            {...DeskBoardExample.unit(104), 'has_account': true},
            {...DeskBoardExample.unit(108), 'has_account': false},
          ],
        },
      )
      ..answer('createUser', person(4, 'technician', 'Sami Aziz', 'سامي عزيز'));
    await open(tester, '/desk/people');
    await tester.tap(find.text('New person'));
    await tester.settle();
    expect(find.text('Create the account'), findsNothing, reason: 'the role comes first');
    await tester.tap(find.text('Technician').last);
    await tester.settle();
    await tester.ensureVisible(find.text('Create the account'));
    await tester.tap(find.text('Create the account'));
    await tester.settle();
    expect(server.sent('createUser'), isEmpty);
    expect(find.text('Fill this in'), findsAtLeast(3), reason: 'unit, name and e-mail');

    await tester.ensureVisible(find.byType(NMenu).last);
    await tester.settle();
    await tester.tap(find.byType(NMenu).last);
    await tester.settle();
    expect(find.textContaining('PL-02'), findsNothing, reason: 'that unit has an account');
    await tester.tap(find.textContaining('PL-05').last);
    await tester.settle();
    final fields = find.descendant(of: find.byType(NField), matching: find.byType(TextField));
    await tester.enterText(fields.at(0), 'Sami Aziz');
    await tester.enterText(fields.at(2), 'sami@nida');
    await tester.settle();
    expect(find.text('Write it like name@example.com'), findsOne);
    await tester.enterText(fields.at(2), 'sami@nida.example');
    await tester.enterText(fields.at(3), '+971 50 123 4567');
    await tester.settle();
    await tester.ensureVisible(find.text('Suggest one'));
    await tester.tap(find.text('Suggest one'));
    await tester.settle();
    await tester.ensureVisible(find.text('Create the account'));
    await tester.settle();
    await tester.tap(find.text('Create the account'));
    await tester.settle();
    final body = server.sent('createUser').single.body!;
    expect(body, containsPair('role', 'technician'));
    expect(body, containsPair('unit_id', DeskBoardExample.unit(108)['id']));
    expect(body, containsPair('phone', '+971501234567'));
    expect(body['password'], matches(RegExp(r'^([a-z2-9]{4}-){3}[a-z2-9]{4}$')));
    expect(find.text('Create the account'), findsNothing);
  });

  testWidgets('an e-mail that is taken is said at the field', (tester) async {
    server.refuse('createUser', ProblemCode.emailTaken);
    await open(tester, '/desk/people');
    await tester.tap(find.text('New person'));
    await tester.settle();
    await tester.tap(find.text('Administrator').last);
    await tester.settle();
    final fields = find.descendant(of: find.byType(NField), matching: find.byType(TextField));
    await tester.enterText(fields.at(0), 'Sami Aziz');
    await tester.enterText(fields.at(2), 'sami@nida.example');
    await tester.enterText(fields.at(4), 'a long password');
    await tester.settle();
    await tester.ensureVisible(find.text('Create the account'));
    await tester.settle();
    await tester.tap(find.text('Create the account'));
    await tester.settle();
    expect(find.text('There is already an account with this e-mail.'), findsOne);
  });

  testWidgets('what was done, in sentences; a row opens what exactly', (tester) async {
    final app = await open(tester, '/desk/activity');
    expect(find.text('Mariam Saeed took over the conversation with Omar Farouk'), findsOne);
    expect(find.textContaining('A former colleague took \u2066PL-02\u2069 off duty'), findsOne);
    await tester.tap(find.textContaining('changed the service AC not cooling'));
    await tester.settle();
    expect(find.text('AED 149 before, AED 159 now'), findsOne);
    await tester.tap(find.textContaining('PL-02'));
    await tester.settle();
    expect(find.text('2 jobs went to colleagues'), findsOne);
    expect(find.text('One job finds no unit'), findsOne);
    await tester.tap(find.textContaining('changed the role of Bilal Hassan'));
    await tester.settle();
    expect(find.text('Technician before, Dispatcher now'), findsOne);

    await tester.tap(find.textContaining('took over the conversation'));
    await tester.settle();
    await tester.tap(find.text('Open the conversation'));
    await tester.settle();
    expect(app.address, '/desk/conversations?talk=${DeskBoardExample.conversation(1)['id']}');
  });
}
