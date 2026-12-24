import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show immutable;

export 'dart:typed_data' show Uint8List;

/// An object as JSON has it.
typedef Json = Map<String, Object?>;

/// Something that the server says or hears. It never changes; two with the same content are equal.
@immutable
abstract base class Model {
  const new();

  /// Everything in it, for comparing.
  List<Object?> get values;

  static const _content = DeepCollectionEquality();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Model && other.runtimeType == runtimeType && _content.equals(other.values, values);

  @override
  int get hashCode => Object.hash(runtimeType, _content.hash(values));

  @override
  String toString() => '$runtimeType$values';
}

/// Something that can change. Of two copies the one with the higher version is newer.
abstract interface class Versioned {
  int get version;
}

/// Something that can change and stands in lists.
abstract interface class Listed implements Versioned {
  String get id;
}

/// An instant, always in UTC.
DateTime readInstant(Object? json) => DateTime.parse(json! as String).toUtc();

/// A day in Dubai: only the year, the month and the day of it mean something. It never passes through the time zone of the device.
DateTime readDay(Object? json) => DateTime.parse('${json! as String}T00:00:00Z');

String? writeDay(DateTime? day) => day == null
    ? null
    : '${'${day.year}'.padLeft(4, '0')}-${'${day.month}'.padLeft(2, '0')}-${'${day.day}'.padLeft(2, '0')}';

/// In a browser 5.0 may arrive as 5 and 5 as 5.0.
int readInt(Object? json) => (json! as num).toInt();

double readDouble(Object? json) => (json! as num).toDouble();

List<T> readList<T>(Object? json, T Function(Object it) read) =>
    List.unmodifiable([for (final it in json! as List<Object?>) read(it!)]);

T? maybe<T>(Object? json, T Function(Object it) read) => json == null ? null : read(json);
