import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/icons.dart';

/// The pictogram of a service. Help on the road has one for each kind of trouble, everything at home one for its trade.
NIconData iconOfService(String code, Category category) => switch (category) {
  Category.ac => NIcons.ac,
  Category.plumbing => NIcons.plumbing,
  Category.electrical => NIcons.electrical,
  Category.handyman => NIcons.handyman,
  Category.roadside || Category.other => switch (code) {
    'battery_jump' || 'battery_change' => NIcons.battery,
    'flat_tyre' => NIcons.tyre,
    'fuel_delivery' => NIcons.fuel,
    'car_lockout' => NIcons.lockout,
    'tow_car' => NIcons.tow,
    _ => category == Category.roadside ? NIcons.van : NIcons.wrench,
  },
};

extension ServicePicture on ServiceRef {
  NIconData get icon => iconOfService(code, category);
}

extension CatalogPicture on Service {
  NIconData get icon => iconOfService(code, category);
}
