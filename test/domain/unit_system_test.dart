import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/unit_system.dart';

void main() {
  group('UnitSystem', () {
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

    test('converts meters to km and miles accurately', () {
      expect(UnitSystem.metric.distanceFromMeters(5000), closeTo(5.0, 1e-6));
      expect(
        UnitSystem.imperial.distanceFromMeters(1609.344),
        closeTo(1.0, 1e-6),
      );
    });

    test('round-trips stride length between meters and cm/inches', () {
      const meters = 0.762;
      final cm = UnitSystem.metric.strideDisplayFromMeters(meters);
      expect(cm, closeTo(76.2, 1e-6));
      expect(
        UnitSystem.metric.strideMetersFromDisplay(cm),
        closeTo(meters, 1e-6),
      );

      final inches = UnitSystem.imperial.strideDisplayFromMeters(meters);
      expect(inches, closeTo(30.0, 1e-6));
      expect(
        UnitSystem.imperial.strideMetersFromDisplay(inches),
        closeTo(meters, 1e-6),
      );
    });

    test('round-trips body weight between kg and lbs', () {
      const kg = 70.0;
      expect(UnitSystem.metric.weightDisplayFromKg(kg), 70.0);
      expect(UnitSystem.metric.weightKgFromDisplay(70.0), 70.0);

      final lbs = UnitSystem.imperial.weightDisplayFromKg(kg);
      expect(lbs, closeTo(154.32358, 1e-3));
      expect(
        UnitSystem.imperial.weightKgFromDisplay(lbs),
        closeTo(kg, 1e-6),
      );
    });
  });
}
