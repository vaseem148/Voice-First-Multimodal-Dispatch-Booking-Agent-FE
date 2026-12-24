import 'package:nida_app/api/api.dart';
import 'package:nida_app/map/markers.dart';

/// How a unit is drawn: a van, a van with tools, a tow truck.
UnitSign signOf(UnitKind? kind) => switch (kind) {
  UnitKind.technician => UnitSign.tools,
  UnitKind.towTruck => UnitSign.tow,
  _ => UnitSign.van,
};
