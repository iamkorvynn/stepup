import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';

void main() {
  group('SensorCheckpoint calculations & clamping', () {
    test('returns 0 when raw boot or baseline is missing and accumulated is 0', () {
      const cp = SensorCheckpoint(activeDateKey: '2026-12-15');
      expect(cp.currentDaySensorSteps, 0);
    });

    test('clamps negative accumulatedBeforeReset to 0 when raw/baseline missing', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        accumulatedBeforeReset: -25,
      );
      expect(cp.currentDaySensorSteps, 0);
    });

    test('adds accumulatedBeforeReset to positive raw delta', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 1200,
        dayBaselineRawSteps: 500,
        accumulatedBeforeReset: 2300,
      );
      expect(cp.currentDaySensorSteps, 3000);
    });

    test('treats negative raw delta safely without subtracting accumulated steps', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 100,
        dayBaselineRawSteps: 500,
        accumulatedBeforeReset: 800,
      );
      expect(cp.currentDaySensorSteps, 800);
    });
  });
}
