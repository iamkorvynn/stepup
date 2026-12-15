import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/unit_system.dart';

void main() {
  group('UnitSystem metadata', () {
    test('exposes human-readable labels and unit suffixes', () {
      expect(UnitSystem.metric.distanceUnit, 'km');
      expect(UnitSystem.metric.strideUnit, 'cm');
      expect(UnitSystem.metric.weightUnit, 'kg');
      expect(UnitSystem.metric.label, contains('Metric'));

      expect(UnitSystem.imperial.distanceUnit, 'mi');
      expect(UnitSystem.imperial.strideUnit, 'in');
      expect(UnitSystem.imperial.weightUnit, 'lb');
      expect(UnitSystem.imperial.label, contains('Imperial'));
    });
  });

  group('UnitSystem conversions', () {
    test('converts zero meters cleanly in both systems', () {
      expect(UnitSystem.metric.distanceFromMeters(0), 0.0);
      expect(UnitSystem.imperial.distanceFromMeters(0), 0.0);
    });

    test('converts meters to km and miles accurately', () {
      expect(UnitSystem.metric.distanceFromMeters(5000), closeTo(5.0, 1e-6));
      expect(UnitSystem.metric.distanceFromMeters(762), closeTo(0.762, 1e-6));
      expect(
        UnitSystem.imperial.distanceFromMeters(1609.344),
        closeTo(1.0, 1e-6),
      );
      expect(
        UnitSystem.imperial.distanceFromMeters(8046.72),
        closeTo(5.0, 1e-5),
      );
    });

    test('round-trips stride length across multiple values in cm and inches', () {
      for (final meters in [0.45, 0.65, 0.762, 0.90, 1.15]) {
        final cm = UnitSystem.metric.strideDisplayFromMeters(meters);
        expect(cm, closeTo(meters * 100, 1e-6));
        expect(
          UnitSystem.metric.strideMetersFromDisplay(cm),
          closeTo(meters, 1e-6),
        );

        final inches = UnitSystem.imperial.strideDisplayFromMeters(meters);
        expect(
          UnitSystem.imperial.strideMetersFromDisplay(inches),
          closeTo(meters, 1e-6),
        );
      }
    });

    test('round-trips body weight across multiple values in kg and lbs', () {
      for (final kg in [45.0, 60.5, 70.0, 88.2, 120.0]) {
        expect(UnitSystem.metric.weightDisplayFromKg(kg), kg);
        expect(UnitSystem.metric.weightKgFromDisplay(kg), kg);

        final lbs = UnitSystem.imperial.weightDisplayFromKg(kg);
        expect(lbs, greaterThan(kg * 2.2));
        expect(
          UnitSystem.imperial.weightKgFromDisplay(lbs),
          closeTo(kg, 1e-6),
        );
      }
    });

    test('handles zero stride and zero weight without NaN', () {
      expect(UnitSystem.metric.strideDisplayFromMeters(0), 0.0);
      expect(UnitSystem.imperial.strideDisplayFromMeters(0), 0.0);
      expect(UnitSystem.metric.weightDisplayFromKg(0), 0.0);
      expect(UnitSystem.imperial.weightDisplayFromKg(0), 0.0);
    });
  });
}
