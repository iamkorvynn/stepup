import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/step_math.dart';
import 'package:stepup/domain/unit_system.dart';

void main() {
  group('StepMath', () {
    test('computes distanceMeters and unit-converted distances', () {
      expect(
        StepMath.distanceMeters(steps: 0, strideLengthMeters: 0.762),
        0.0,
      );
      expect(
        StepMath.distanceMeters(steps: -10, strideLengthMeters: 0.762),
        0.0,
      );
      expect(
        StepMath.distanceMeters(steps: 10000, strideLengthMeters: 0.762),
        closeTo(7620.0, 1e-6),
      );
      expect(
        StepMath.distanceInUnit(
          steps: 10000,
          strideLengthMeters: 0.762,
          unitSystem: UnitSystem.metric,
        ),
        closeTo(7.62, 1e-6),
      );
      expect(
        StepMath.distanceInUnit(
          steps: 10000,
          strideLengthMeters: 0.762,
          unitSystem: UnitSystem.imperial,
        ),
        closeTo(7620.0 / 1609.344, 1e-6),
      );
    });

    test('computes calories burned proportionally to distance and weight', () {
      expect(
        StepMath.caloriesBurned(
          steps: 0,
          strideLengthMeters: 0.762,
          weightKg: 70,
        ),
        0.0,
      );
      expect(
        StepMath.caloriesBurned(
          steps: 10000,
          strideLengthMeters: 0.762,
          weightKg: 70,
        ),
        closeTo(7.62 * 70 * 0.57, 1e-6),
      );
      final light = StepMath.caloriesBurned(
        steps: 5000,
        strideLengthMeters: 0.75,
        weightKg: 55,
      );
      final heavy = StepMath.caloriesBurned(
        steps: 5000,
        strideLengthMeters: 0.75,
        weightKg: 90,
      );
      expect(heavy, greaterThan(light));
    });

    test('estimates active minutes and stride from height', () {
      expect(StepMath.estimatedActiveMinutes(0), 0);
      expect(StepMath.estimatedActiveMinutes(3500), 35);
      expect(StepMath.estimateStrideMetersFromHeightCm(0), 0.762);
      expect(
        StepMath.estimateStrideMetersFromHeightCm(175),
        closeTo(0.72625, 1e-5),
      );
      expect(StepMath.estimateStrideMetersFromHeightCm(50), 0.35);
      expect(StepMath.estimateStrideMetersFromHeightCm(400), 1.40);
    });
  });
}
