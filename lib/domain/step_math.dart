import 'package:stepup/domain/unit_system.dart';

/// Biomechanical step-derived estimation formulas for StepUp.
///
/// Formulas:
/// - **Distance (m):** `steps * strideLengthMeters`
/// - **Calories (kcal):** `distanceKm * weightKg * 0.57`
///   (walking energy expenditure factor ~0.57 kcal per kg per km, yielding
///   ~304 kcal for 10,000 steps at 0.762 m stride and 70 kg body weight).
/// - **Stride from height:** `heightCm * 0.415 / 100.0` (standard walking
///   stride estimate used when the user uses the optional height helper).
class StepMath {
  const StepMath._();

  static const double kcalPerKgPerKm = 0.57;
  static const double strideHeightRatio = 0.415;
  static const double stepsPerActiveMinute = 100.0;

  static double distanceMeters({
    required int steps,
    required double strideLengthMeters,
  }) {
    if (steps <= 0 || strideLengthMeters <= 0) return 0.0;
    return steps * strideLengthMeters;
  }

  static double distanceInUnit({
    required int steps,
    required double strideLengthMeters,
    required UnitSystem unitSystem,
  }) {
    final meters = distanceMeters(
      steps: steps,
      strideLengthMeters: strideLengthMeters,
    );
    return unitSystem.distanceFromMeters(meters);
  }

  static double caloriesBurned({
    required int steps,
    required double strideLengthMeters,
    required double weightKg,
  }) {
    if (steps <= 0 || strideLengthMeters <= 0 || weightKg <= 0) return 0.0;
    final distanceKm = distanceMeters(
          steps: steps,
          strideLengthMeters: strideLengthMeters,
        ) /
        UnitSystem.metersPerKilometer;
    return distanceKm * weightKg * kcalPerKgPerKm;
  }

  static int estimatedActiveMinutes(int steps) {
    if (steps <= 0) return 0;
    return (steps / stepsPerActiveMinute).round();
  }

  static double estimateStrideMetersFromHeightCm(double heightCm) {
    if (heightCm <= 0) return 0.762;
    return (heightCm * strideHeightRatio / 100.0).clamp(0.35, 1.40);
  }
}
