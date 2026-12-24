import 'dart:convert';
import 'dart:io';

import 'package:nida_app/api/api.dart';

/// The examples of the contract. The real server answers with the same shapes, so the app is tested with what it will meet.
abstract final class Examples {
  static final Json _all = jsonDecode(File('test/support/examples.json').readAsStringSync()) as Json;

  /// What an operation answers: a fresh copy, so that a test may change it.
  static Object? answer(String operation) => _copy((_all['operations']! as Json)[operation]);

  /// The same with some things changed, in depth.
  static Json answerWith(String operation, Json changes) => _with(answer(operation)! as Json, changes);

  /// The example of a schema with some things changed. Objects are changed in depth: `{'can': {'cancel': false}}` leaves the other rights as they are.
  static Json of(String schema, [Json changes = const {}]) =>
      _with(_copy((_all['schemas']! as Json)[schema])! as Json, changes);

  static Iterable<String> get schemas => (_all['schemas']! as Json).keys;

  static Object? _copy(Object? json) => jsonDecode(jsonEncode(json));

  static Json _with(Json json, Json changes) => {
    ...json,
    for (final MapEntry(:key, :value) in changes.entries)
      key: value is Json && json[key] is Json ? _with(json[key]! as Json, value) : value,
  };
}

/// Somebody of a role, as the contract's example describes a person.
Json personOf(Role role) => Examples.of('Me', {
  'role': role.code,
  'guest': role == Role.customer,
  'shared_demo': role != Role.customer,
  'name': switch (role) {
    Role.technician => {'en': 'Rashid Karim', 'ar': 'راشد كريم'},
    Role.dispatcher => {'en': 'Mariam Saeed', 'ar': 'مريم سعيد'},
    Role.admin => {'en': 'Noura Khalil', 'ar': 'نورة خليل'},
    _ => {'en': 'Layla Mansour', 'ar': 'ليلى منصور'},
  },
  // The unit whose day the examples tell.
  'unit': role == Role.technician
      ? (((Examples.answer('getMyDay')! as Json)['jobs']! as List).first as Json)['unit']
      : null,
});
