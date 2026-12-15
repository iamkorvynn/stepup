/// Measurement system preference for distance, stride, and weight displays.
enum UnitSystem {
  metric,
  imperial;

  String get label => switch (this) {
        UnitSystem.metric => 'Metric (km, cm, kg)',
        UnitSystem.imperial => 'Imperial (mi, in, lb)',
      };

  String get distanceUnit => switch (this) {
        UnitSystem.metric => 'km',
        UnitSystem.imperial => 'mi',
      };

  String get strideUnit => switch (this) {
        UnitSystem.metric => 'cm',
        UnitSystem.imperial => 'in',
      };

  String get weightUnit => switch (this) {
        UnitSystem.metric => 'kg',
        UnitSystem.imperial => 'lb',
      };

  static const double metersPerMile = 1609.344;
  static const double metersPerKilometer = 1000.0;
  static const double cmPerInch = 2.54;
  static const double lbsPerKg = 2.20462262185;

  double distanceFromMeters(double meters) => switch (this) {
        UnitSystem.metric => meters / metersPerKilometer,
        UnitSystem.imperial => meters / metersPerMile,
      };

  double strideDisplayFromMeters(double meters) => switch (this) {
        UnitSystem.metric => meters * 100.0,
        UnitSystem.imperial => (meters * 100.0) / cmPerInch,
      };

  double strideMetersFromDisplay(double value) => switch (this) {
        UnitSystem.metric => value / 100.0,
        UnitSystem.imperial => (value * cmPerInch) / 100.0,
      };

  double weightDisplayFromKg(double kg) => switch (this) {
        UnitSystem.metric => kg,
        UnitSystem.imperial => kg * lbsPerKg,
      };

  double weightKgFromDisplay(double value) => switch (this) {
        UnitSystem.metric => value,
        UnitSystem.imperial => value / lbsPerKg,
      };
}
