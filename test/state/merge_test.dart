import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/state/merge.dart';

import '../support/examples.dart';

BookingBrief _brief(String id, int version, [String state = 'confirmed']) =>
    BookingBrief.fromJson(Examples.of('BookingBrief', {'id': id, 'version': version, 'state': state}));

void main() {
  test('the higher version wins, whatever comes first; with the same version the later one', () {
    final old = _brief('a', 3);
    final fresh = _brief('a', 4, 'en_route');
    expect(newer(old, fresh), fresh);
    expect(newer(fresh, old), fresh);
    final same = _brief('a', 4, 'arrived');
    expect(newer(fresh, same), same);
    expect(newer(null, old), old);
  });

  test('a change takes the place of the older copy, something new stands at the end', () {
    final list = [_brief('a', 1), _brief('b', 5)];
    expect(list.merged(_brief('a', 2)).map((it) => '${it.id}${it.version}'), ['a2', 'b5']);
    expect(list.merged(_brief('b', 4)).map((it) => '${it.id}${it.version}'), ['a1', 'b5']);
    expect(list.merged(_brief('c', 1)).map((it) => '${it.id}${it.version}'), ['a1', 'b5', 'c1']);
    expect(list.without('a').map((it) => it.id), ['b']);
  });

  test('a list that was on its way does not undo what was told meanwhile', () {
    final known = [_brief('a', 7), _brief('gone', 1)];
    final loaded = [_brief('a', 6), _brief('b', 1)];
    expect(loaded.over(known).map((it) => '${it.id}${it.version}'), ['a7', 'b1']);
  });
}
