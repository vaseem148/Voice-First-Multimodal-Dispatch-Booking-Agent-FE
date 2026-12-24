/// The rules of a price that are the same for every service. The server calculates every price itself; these are only for the page that explains them.
abstract final class PriceRules {
  static const int perKilometreFils = 400;
  static const int afterHoursFils = 5000;
  static const int urgencyPercent = 30;
  static const int vatPercent = 5;

  /// What the way costs when no service tells it.
  static const int callOutHomeFils = 7900;
  static const int callOutRoadFils = 4900;
}
