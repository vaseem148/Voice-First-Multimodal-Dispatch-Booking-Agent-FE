/// Writes the types and the operations of the contract: `dart run tool/api/generate.dart`.
///
/// It reads `tool/api/openapi.yaml`, the file that the server is built from, and writes one class for each schema and one method for each operation.
/// It knows what this contract uses and nothing more: anything else stops it with an error, so that nothing is left out quietly.
library;

import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

const contractFile = 'tool/api/openapi.yaml';

void main() => generate(File(contractFile).readAsStringSync()).forEach((path, text) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(text);
  stdout.writeln(path);
});

/// The files and what stands in them.
Map<String, String> generate(String contract) => _Generator(_plain(loadYaml(contract))! as _Node).files();

typedef _Node = Map<String, Object?>;

/// Names that Flutter or the HTTP package uses for something else.
const _renamed = {'Card': 'MessageCard', 'Client': 'ClientKind'};

/// A list of words that stands inside a schema or a parameter gets its name from both, like `QuotePurpose`. These mean one that has a name already.
const _sameAs = {
  'Config.brain': 'Brain',
  'Conversation.brain': 'Brain',
  'CreateUserRequest.role': 'Role',
  'UpdateUserRequest.role': 'Role',
  'CancelBookingRequest.reason': 'EndReason',
  'TakeStepRequest.end_reason': 'EndReason',
  'listConversations.status': 'ConversationStatus',
  'listConversations.handler': 'ConversationHandler',
  'listConversations.outcome': 'ConversationOutcome',
  'listUnits.duty': 'UnitDuty',
  'uploadPhoto.purpose': 'PhotoPurpose',
};

/// Operations that only other programs call.
const _notForTheApp = {'getOpenapi', 'verifyWhatsapp', 'receiveWhatsapp'};

const _reserved = {'new', 'in', 'is', 'default', 'switch', 'case', 'for', 'if', 'else', 'null', 'true', 'false'};

/// How a value is called in Dart, read from JSON and written back.
final class _Shape {
  const new(this.type, this.read, this.write);

  final String type;
  final String Function(String value) read;
  final String Function(String value, {required bool nullable}) write;
}

class _Generator {
  new(this.contract);

  final _Node contract;

  late final _Node _schemas = _at(contract, 'components.schemas');

  /// Lists of words without a name of their own: found while the classes are written.
  final Map<String, List<String>> _words = {};

  Map<String, String> files() {
    final classes = StringBuffer();
    final named = StringBuffer();
    for (final MapEntry(:key, :value) in _schemas.entries) {
      final schema = value! as _Node;
      if (key == 'None' || _isFree(schema)) continue;
      if (schema['enum'] != null) {
        named.write(_enumeration(_name(key), _values(schema), _text(schema)));
      } else {
        classes.write(_class(key, schema));
      }
    }
    final operations = _operations();
    for (final MapEntry(:key, :value) in _words.entries) {
      if (!_schemas.containsKey(key)) named.write(_enumeration(key, value, null));
    }
    return {
      'lib/api/models.g.dart': "$_head\nimport 'package:nida_app/api/model.dart';\n$named$classes",
      'lib/api/operations.g.dart': operations,
      'test/support/examples.json': '${const JsonEncoder.withIndent(' ').convert(_examples())}\n',
      'test/support/round_trip.g.dart': _roundTrip(),
    };
  }

  static const _head =
      '// Written by tool/api/generate.dart out of the contract, tool/api/openapi.yaml. Changes belong there.\n'
      '// dart format off\n'
      '// ignore_for_file: type=lint\n';

  // Schemas

  /// An object that may hold anything stays the JSON that it is.
  bool _isFree(_Node schema) => schema['type'] == 'object' && schema['properties'] == null;

  String _name(String schema) => _renamed[schema] ?? schema;

  List<String> _values(_Node schema) => [
    for (final value in schema['enum']! as List)
      if (value != null) value as String,
  ];

  String _enumeration(String name, List<String> values, String? text) {
    final result = StringBuffer('\n${_comment(text, '')}enum $name {\n');
    for (final value in values) {
      final member = _camel(value);
      result.writeln("  ${_reserved.contains(member) ? '${member}_' : member}('$value'),");
    }
    if (!values.contains('other')) {
      result
        ..writeln('\n  /// A word that this version of the app does not know yet.')
        ..writeln("  other('');");
    }
    final list = result.toString().trimRight();
    return '${list.endsWith(',') ? '${list.substring(0, list.length - 1)};' : list}\n\n'
        '  const new(this.code);\n\n'
        '  /// The word in the contract.\n'
        '  final String code;\n\n'
        '  static $name read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);\n'
        '}\n';
  }

  String _class(String schema, _Node node) {
    if (node['type'] != 'object') throw UnsupportedError('$schema: only objects and lists of words are schemas');
    final name = _name(schema);
    final required = (node['required'] as List? ?? const []).cast<String>();
    final properties = (node['properties']! as _Node).map((key, value) => MapEntry(key, value! as _Node));
    final fields = [
      for (final MapEntry(:key, :value) in properties.entries)
        (
          key: key,
          name: _camel(key),
          shape: _shape(value, '$schema.$key'),
          required: required.contains(key),
          nullable: !required.contains(key) || _isNullable(value),
          text: _text(value),
        ),
    ];
    // `version` of the server itself is a text.
    final changes = fields.any((f) => f.key == 'version' && f.shape.type == 'int');
    final parts = [
      if (changes && required.contains('id')) 'Listed',
      if (changes && !required.contains('id')) 'Versioned',
    ];
    final result = StringBuffer('\n${_comment(_text(node), '')}')
      ..writeln('final class $name extends Model${parts.isEmpty ? '' : ' implements ${parts.join(', ')}'} {')
      ..writeln('  const new({')
      ..writeAll([for (final f in fields) '    ${f.required ? 'required ' : ''}this.${f.name},\n'])
      ..writeln('  });')
      ..writeln('\n  factory fromJson(Json json) => $name(');
    for (final f in fields) {
      final value = "json['${f.key}']";
      result.writeln('    ${f.name}: ${f.nullable ? _maybe(f.shape, value) : f.shape.read(value)},');
    }
    result.writeln('  );\n');
    for (final f in fields) {
      result
        ..write(f.text == null || f == fields.first ? '' : '\n')
        ..write(_comment(f.text, '  '))
        ..writeln('  final ${f.shape.type}${f.nullable ? '?' : ''} ${f.name};');
    }
    result.writeln('\n  Json toJson() => {');
    for (final f in fields) {
      result.writeln("    '${f.key}': ${f.required ? '' : '?'}${f.shape.write(f.name, nullable: f.nullable)},");
    }
    return (result
          ..writeln('  };\n')
          ..writeln('  @override')
          ..writeln('  List<Object?> get values => [${fields.map((f) => f.name).join(', ')}];')
          ..writeln('}'))
        .toString();
  }

  String _maybe(_Shape shape, String value) =>
      shape.read(value) == '$value! as ${shape.type}' ? '$value as ${shape.type}?' : 'maybe($value, ${_reader(shape)})';

  /// What turns one value into its type: a function that has a name already, or a short one of its own.
  String _reader(_Shape shape) {
    final read = shape.read('it').replaceAll('it!', 'it');
    return RegExp(r'^([\w.]+)\(it\)$').firstMatch(read)?[1] ?? '(it) => $read';
  }

  bool _isNullable(_Node schema) {
    final any = schema['anyOf'] as List?;
    return schema['nullable'] == true ||
        any != null && any.any((one) => (one as _Node)[r'$ref'] == '#/components/schemas/None');
  }

  _Shape _shape(_Node schema, String where) {
    final reference = schema[r'$ref'] as String?;
    if (reference != null) return _reference(reference.split('/').last);

    final all = schema['allOf'] as List?;
    if (all != null) {
      if (all.length != 1) throw UnsupportedError('$where: allOf with more than one schema');
      return _shape(all.single as _Node, where);
    }
    final any = schema['anyOf'] as List?;
    if (any != null) {
      final real = [
        for (final one in any.cast<_Node>())
          if (one[r'$ref'] != '#/components/schemas/None') one,
      ];
      if (real.length != 1 || any.length != 2) throw UnsupportedError('$where: anyOf is only for "this or null"');
      return _shape(real.single, where);
    }

    switch (schema['type']) {
      case 'string':
        final words = schema['enum'] as List?;
        if (words != null && words.every((word) => word == null || RegExp(r'^[a-z]\w*$').hasMatch(word as String))) {
          return _enum(_inline(where, _values(schema)));
        }
        return switch (schema['format']) {
          'date-time' => _Shape(
            'DateTime',
            (v) => 'readInstant($v)',
            (v, {required nullable}) => '$v${nullable ? '?' : ''}.toIso8601String()',
          ),
          'date' => _Shape(
            'DateTime',
            (v) => 'readDay($v)',
            (v, {required nullable}) => 'writeDay($v)${nullable ? '' : '!'}',
          ),
          'binary' => _Shape('Uint8List', (v) => '$v! as Uint8List', (v, {required nullable}) => v),
          null || 'uuid' => _same('String'),
          final other => throw UnsupportedError('$where: format $other'),
        };
      case 'integer':
        return _Shape('int', (v) => 'readInt($v)', (v, {required nullable}) => v);
      case 'number':
        return _Shape('double', (v) => 'readDouble($v)', (v, {required nullable}) => v);
      case 'boolean':
        return _same('bool');
      case 'array':
        final item = _shape(schema['items']! as _Node, where);
        final write = item.write('it', nullable: false);
        return _Shape(
          'List<${item.type}>',
          (v) => 'readList($v, ${_reader(item)})',
          (v, {required nullable}) => write == 'it'
              ? v
              : nullable
              ? '$v?.map((it) => $write).toList()'
              : '[for (final it in $v) $write]',
        );
      case 'object' when _isFree(schema):
        return _same('Json');
    }
    throw UnsupportedError('$where: ${schema.keys.join(', ')}');
  }

  _Shape _reference(String schema) {
    final target = _schemas[schema] as _Node?;
    if (target == null) throw StateError('No schema $schema');
    if (target['enum'] != null) return _enum(_name(schema));
    if (_isFree(target)) return _same('Json');
    final name = _name(schema);
    return _Shape(
      name,
      (v) => '$name.fromJson($v! as Json)',
      (v, {required nullable}) => '$v${nullable ? '?' : ''}.toJson()',
    );
  }

  /// A value that is the same in JSON.
  _Shape _same(String type) => _Shape(type, (v) => '$v! as $type', (v, {required nullable}) => v);

  _Shape _enum(String name) =>
      _Shape(name, (v) => '$name.read($v)', (v, {required nullable}) => '$v${nullable ? '?' : ''}.code');

  /// The name of a list of words that stands in the middle of something else.
  String _inline(String where, List<String> values) {
    final [owner, field] = where.split('.');
    final name = _sameAs[where] ?? '${_pascal(owner)}${_pascal(field)}';
    final known = _schemas[name] is _Node ? _values(_schemas[name]! as _Node) : _words.putIfAbsent(name, () => values);
    if (values.any((value) => !known.contains(value))) throw StateError('$where has words that $name does not have');
    return name;
  }

  // Operations

  String _operations() {
    final result = StringBuffer(
      '$_head\n'
      "import 'package:nida_app/api/call.dart';\n"
      "import 'package:nida_app/api/model.dart';\n"
      "import 'package:nida_app/api/models.g.dart';\n\n"
      '/// Every operation of the contract that the app uses, one method for each.\n'
      'final class Api {\n'
      '  const new(this._carrier);\n\n'
      '  final Carrier _carrier;\n',
    );
    _eachOperation((path, method, operation) {
      final id = operation['operationId']! as String;
      if (_notForTheApp.contains(id)) return;
      final parameters = [for (final one in operation['parameters'] as List? ?? const []) _resolved(one as _Node)];
      final signature = <String>[];
      final query = StringBuffer();
      var address = path;
      for (final parameter in parameters) {
        final key = parameter['name']! as String;
        final name = _camel(key);
        final schema = parameter['schema']! as _Node;
        final shape = _shape(schema, '$id.$key');
        final required = parameter['required'] == true;
        signature.add('${required ? 'required ' : ''}${shape.type}${required ? '' : '?'} $name');
        if (parameter['in'] == 'path') {
          address = address.replaceFirst('{$key}', '\${Uri.encodeComponent($name)}');
        } else {
          query.write(
            "'$key': ${required ? '' : '?'}${_inAddress(shape, name, nullable: !required, where: '$id.$key')}, ",
          );
        }
      }
      final body = (operation['requestBody'] as _Node?)?['content'] as _Node?;
      var sent = '';
      if (body != null) {
        final json = body['application/json'] as _Node?;
        if (json != null) {
          signature.add('required ${_shape(json['schema']! as _Node, '$id.body').type} body');
          sent = ', body: body.toJson()';
        } else {
          signature.addAll(['required Uint8List bytes', 'required String contentType']);
          sent = ', bytes: bytes, contentType: contentType';
        }
      }
      final answer = _answer(id, operation['responses']! as _Node);
      final open = (operation['x-roles']! as List).contains('public');
      final (type, read) = switch (answer) {
        null => ('void', '(_) {}'),
        'Uint8List' => ('Uint8List', '(answer) => answer! as Uint8List'),
        _ => (answer, '(answer) => $answer.fromJson(answer! as Json)'),
      };
      result
        ..write('\n${_comment('${operation['summary']}.\n${_text(operation) ?? ''}', '  ')}')
        ..writeln('  Future<$type> $id(${signature.isEmpty ? '' : '{${signature.join(', ')}}'}) => _carrier.send(')
        ..writeln(
          "    Call('$id', '${method.toUpperCase()}', '$address', read: $read"
          "${query.isEmpty ? '' : ', query: {${query.toString().trimRight().replaceFirst(RegExp(r',$'), '')}}'}$sent${open ? ', open: true' : ''}),",
        )
        ..writeln('  );');
    });
    return (result..writeln('}')).toString();
  }

  void _eachOperation(void Function(String path, String method, _Node operation) visit) {
    for (final MapEntry(key: path, value: methods) in (contract['paths']! as _Node).entries) {
      for (final MapEntry(key: method, value: operation) in (methods! as _Node).entries) {
        visit(path, method, operation! as _Node);
      }
    }
  }

  _Node _resolved(_Node node) {
    final reference = node[r'$ref'] as String?;
    return reference == null ? node : _at(contract, reference.substring(2).replaceAll('/', '.'));
  }

  /// A value as it stands in an address: words by their code, days as days, several of them with commas.
  String _inAddress(_Shape shape, String name, {required bool nullable, required String where}) {
    final mark = nullable ? '?' : '';
    if (shape.type == 'String') return name;
    if (shape.type == 'int' || shape.type == 'bool') return '$name$mark.toString()';
    if (shape.type == 'DateTime') return 'writeDay($name)';
    if (shape.type.startsWith('List<')) return "$name$mark.map((it) => it.code).join(',')";
    if (shape.write('v', nullable: false) == 'v.code') return '$name$mark.code';
    throw UnsupportedError('$where: ${shape.type} in an address');
  }

  /// What comes back when everything went well; null when nothing does.
  String? _answer(String id, _Node responses) {
    final types = <String?>{};
    for (final MapEntry(key: status, value: response) in responses.entries) {
      if (!status.startsWith('2')) continue;
      final content = _resolved(response! as _Node)['content'] as _Node?;
      final json = content?['application/json'] as _Node?;
      types.add(
        content == null ? null : (json == null ? 'Uint8List' : _shape(json['schema']! as _Node, '$id.answer').type),
      );
    }
    if (types.length != 1) throw UnsupportedError('$id: ${types.length} kinds of answers');
    return types.single;
  }

  // Examples, for the tests

  Map<String, Object?> _examples() {
    final operations = <String, Object?>{};
    _eachOperation((_, _, operation) {
      for (final MapEntry(key: status, value: response) in (operation['responses']! as _Node).entries) {
        final json = (_resolved(response! as _Node)['content'] as _Node?)?['application/json'] as _Node?;
        if (!status.startsWith('2') || json == null) continue;
        final example = json['example'] ?? _exampleOf(json['schema']! as _Node);
        if (example != null) operations[operation['operationId']! as String] = example;
      }
    });
    return {
      'operations': operations,
      'schemas': {
        for (final MapEntry(:key, :value) in _schemas.entries)
          if ((value! as _Node)['example'] != null) key: (value as _Node)['example'],
      },
    };
  }

  Object? _exampleOf(_Node schema) {
    final reference = schema[r'$ref'] as String?;
    return reference == null ? schema['example'] : (_schemas[reference.split('/').last]! as _Node)['example'];
  }

  String _roundTrip() {
    final result = StringBuffer(
      '$_head\n'
      "import 'package:nida_app/api/model.dart';\n"
      "import 'package:nida_app/api/models.g.dart';\n\n"
      '/// Every schema that has an example, read and written again.\n'
      'final Map<String, Json Function(Json json)> roundTrip = {\n',
    );
    for (final MapEntry(:key, :value) in _schemas.entries) {
      final schema = value! as _Node;
      if (schema['example'] == null || schema['enum'] != null || _isFree(schema)) continue;
      result.writeln("  '$key': (json) => ${_name(key)}.fromJson(json).toJson(),");
    }
    return (result..writeln('};')).toString();
  }

  // Text

  String? _text(_Node node) => node['description'] as String?;

  /// A comment of at most 150 characters in a line. Lists of the contract stay lists.
  String _comment(String? text, String indent) {
    if (text == null || text.trim().isEmpty) return '';
    final result = StringBuffer();
    for (final paragraph in text.trim().split(RegExp(r'\n(?=\s*(?:- |\n))|\n\n'))) {
      if (paragraph.trim().isEmpty) {
        result.writeln('$indent///');
        continue;
      }
      final line = StringBuffer();
      for (final word in paragraph.trim().split(RegExp(r'\s+'))) {
        if (line.length + word.length + indent.length > 144) {
          result.writeln('$indent///$line');
          line.clear();
        }
        line.write(' $word');
      }
      result.writeln('$indent///$line');
    }
    return result.toString();
  }

  String _pascal(String name) => _camel(name).replaceRange(0, 1, name[0].toUpperCase());

  String _camel(String name) => name.replaceAllMapped(RegExp('_([a-z0-9])'), (match) => match[1]!.toUpperCase());
}

_Node _at(_Node node, String path) => path.split('.').fold(node, (at, key) => at[key]! as _Node);

/// YAML as plain maps and lists, with text as keys (`200` and `'200'` are the same status).
Object? _plain(Object? node) => switch (node) {
  final YamlMap map => <String, Object?>{for (final MapEntry(:key, :value) in map.entries) '$key': _plain(value)},
  final YamlList list => <Object?>[for (final value in list) _plain(value)],
  _ => node,
};
