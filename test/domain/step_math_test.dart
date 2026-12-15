import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/step_math.dart';
import 'package:stepup/domain/unit_system.dart';

void main() {
  group('StepMath distance estimation', () {
    test('returns zero for non-positive steps or stride', () {
      expect(StepMath.distanceMeters(steps: 0, strideLengthMeters: 0.762), 0.0);
      expect(StepMath.distanceMeters(steps: -10, strideLengthMeters: 0.762), 0.0);
      expect(StepMath.distanceMeters(steps: 1000, strideLengthMeters: 0), 0.0);
      expect(StepMath.distanceMeters(steps: 1000, strideLengthMeters: -0.5), 0.0);
    });

    test('computes meters, km, and miles accurately across stride lengths', () {
      for (final steps in [1, 500, 3500, 10000, 42195]) {
        for (final stride in [0.60, 0.762, 0.90]) {
          final meters = StepMath.distanceMeters(
            steps: steps,
            strideLengthMeters: stride,
          );
          expect(meters, closeTo(steps * stride, 1e-6));
          expect(
            StepMath.distanceInUnit(
              steps: steps,
              strideLengthMeters: stride,
              unitSystem: UnitSystem.metric,
            ),
            closeTo(meters / 1000.0, 1e-6),
          );
          expect(
            StepMath.distanceInUnit(
              steps: steps,
              strideLengthMeters: stride,
              unitSystem: UnitSystem.imperial,
            ),
            closeTo(meters / 1609.344, 1e-6),
          );
        }
      }
    });
  });

  group('StepMath calorie estimation', () {
    test('returns zero when steps, stride, or weight is non-positive', () {
      expect(
        StepMath.caloriesBurned(steps: 0, strideLengthMeters: 0.762, weightKg: 70),
        0.0,
      );
      expect(
        StepMath.caloriesBurned(steps: 5000, strideLengthMeters: 0, weightKg: 70),
        0.0,
      );
      expect(
        StepMath.caloriesBurned(steps: 5000, strideLengthMeters: 0.762, weightKg: 0),
        0.0,
      );
    });

    test('matches walking expenditure formula and scales with weight and stride', () {
      final baseline = StepMath.caloriesBurned(
        steps: 10000,
        strideLengthMeters: 0.762,
        weightKg: 70,
      );
      expect(baseline, closeTo(7.62 * 70 * 0.57, 1e-6));

      final heavier = StepMath.caloriesBurned(
        steps: 10000,
        strideLengthMeters: 0.762,
        weightKg: 95,
      );
      final longerStride = StepMath.caloriesBurned(
        steps: 10000,
        strideLengthMeters: 0.92,
        weightKg: 70,
      );
      expect(heavier, greaterThan(baseline));
      expect(longerStride, greaterThan(baseline));
    });
  });

  group('StepMath active minutes & stride helper', () {
    test('estimates active minutes with rounding', () {
      expect(StepMath.estimatedActiveMinutes(0), 0);
      expect(StepMath.estimatedActiveMinutes(-20), 0);
      expect(StepMath.estimatedActiveMinutes(49), 0);
      expect(StepMath.estimatedActiveMinutes(50), 1);
      expect(StepMath.estimatedActiveMinutes(3500), 35);
      expect(StepMath.estimatedActiveMinutes(10000), 100);
    });

    test('estimates stride from height across human range and clamps extremes', () {
      expect(StepMath.estimateStrideMetersFromHeightCm(0), 0.762);
      expect(StepMath.estimateStrideMetersFromHeightCm(-170), 0.762);
      expect(StepMath.estimateStrideMetersFromHeightCm(160), closeTo(0.664, 1e-4));
      expect(StepMath.estimateStrideMetersFromHeightCm(175), closeTo(0.72625, 1e-5));
      expect(StepMath.estimateStrideMetersFromHeightCm(190), closeTo(0.7885, 1e-4));
      expect(StepMath.estimateStrideMetersFromHeightCm(50), 0.35);
      expect(StepMath.estimateStrideMetersFromHeightCm(400), 1.40);
    });

    test('computes zero distance and zero calories when steps or weight is non-positive', () {
      expect(
        StepMath.distanceMeters(steps: 0, strideLengthMeters: 0.762),
        0,
      );
      expect(
        StepMath.distanceMeters(steps: -100, strideLengthMeters: 0.762),
        0,
      );
      expect(
        StepMath.distanceMeters(steps: 5000, strideLengthMeters: 0),
        0,
      );
      expect(
        StepMath.caloriesBurned(
          steps: 5000,
          strideLengthMeters: 0.762,
          weightKg: 0,
        ),
        0,
      );
      expect(
        StepMath.caloriesBurned(
          steps: 0,
          strideLengthMeters: 0.762,
          weightKg: 70,
        ),
        0,
      );
    });

    test('converts distanceInUnit accurately for both metric and imperial systems', () {
      final km = StepMath.distanceInUnit(
        steps: 10000,
        strideLengthMeters: 0.80,
        unitSystem: UnitSystem.metric,
      );
      expect(km, closeTo(8.0, 1e-6));

      final miles = StepMath.distanceInUnit(
        steps: 10000,
        strideLengthMeters: 0.80,
        unitSystem: UnitSystem.imperial,
      );
      expect(miles, closeTo(8000.0 / 1609.344, 1e-6));
    });

    test('handles negative weight and negative stride safely in caloriesBurned', () {
      expect(
        StepMath.caloriesBurned(steps: 4000, strideLengthMeters: -0.7, weightKg: 70),
        0.0,
      );
      expect(
        StepMath.caloriesBurned(steps: 4000, strideLengthMeters: 0.75, weightKg: -60),
        0.0,
      );
    });

    test('caloriesBurned scales linearly with step count', () {
      final c1 = StepMath.caloriesBurned(
        steps: 3000,
        strideLengthMeters: 0.762,
        weightKg: 72,
      );
      final c2 = StepMath.caloriesBurned(
        steps: 6000,
        strideLengthMeters: 0.762,
        weightKg: 72,
      );
      expect(c2, closeTo(c1 * 2, 1e-6));
    });

    test('estimatedActiveMinutes rounds half-up at 150 vs 149 steps', () {
      expect(StepMath.estimatedActiveMinutes(149), 1);
      expect(StepMath.estimatedActiveMinutes(150), 2);
      expect(StepMath.estimatedActiveMinutes(250), 3);
    });

    test('estimateStrideMetersFromHeightCm hits exact lower and upper clamp boundaries', () {
      expect(StepMath.estimateStrideMetersFromHeightCm(80), 0.35);
      expect(StepMath.estimateStrideMetersFromHeightCm(340), 1.40);
      expect(StepMath.estimateStrideMetersFromHeightCm(170), closeTo(0.7055, 1e-4));
    });

    test('computes ultra-distance 100,000 steps without precision loss', () {
      final km = StepMath.distanceInUnit(
        steps: 100000,
        strideLengthMeters: 0.762,
        unitSystem: UnitSystem.metric,
      );
      expect(km, closeTo(76.2, 1e-6));
    });

    test('caloriesBurned yields ~304 kcal for default 10,000 steps at 0.762 m and 70 kg', () {
      final kcal = StepMath.caloriesBurned(
        steps: 10000,
        strideLengthMeters: 0.762,
        weightKg: 70.0,
      );
      expect(kcal.round(), 304);
      expect(kcal, closeTo(304.038, 1e-3));
    });
  });
}
