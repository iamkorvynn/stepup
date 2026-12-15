import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';
import 'package:stepup/domain/step_tracker_math.dart';

void main() {
  group('StepTrackerMath', () {
    test('anchors baseline on first sensor reading without crediting boot steps', () {
      final outcome = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: 45210,
        nowDateKey: '2026-12-15',
        nowMillis: 1000,
      );

      expect(outcome.sensorStepsForDate, 0);
      expect(outcome.dateKey, '2026-12-15');
      expect(outcome.checkpoint.dayBaselineRawSteps, 45210);
      expect(outcome.checkpoint.lastRawBootSteps, 45210);
      expect(outcome.checkpoint.accumulatedBeforeReset, 0);
      expect(outcome.detectedReboot, isFalse);
      expect(outcome.detectedRollover, isFalse);
    });

    test('increments daily sensor steps monotonically on same day', () {
      final first = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: 1000,
        nowDateKey: '2026-12-15',
        nowMillis: 1000,
      );
      final second = StepTrackerMath.processSensorReading(
        currentCheckpoint: first.checkpoint,
        rawBootSteps: 1350,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      );
      final third = StepTrackerMath.processSensorReading(
        currentCheckpoint: second.checkpoint,
        rawBootSteps: 2200,
        nowDateKey: '2026-12-15',
        nowMillis: 3000,
      );

      expect(second.sensorStepsForDate, 350);
      expect(third.sensorStepsForDate, 1200);
      expect(third.detectedReboot, isFalse);
    });

    test('handles same-day device reboot without losing prior steps', () {
      var state = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: 5000,
        nowDateKey: '2026-12-15',
        nowMillis: 1000,
      ).checkpoint;

      // Walk 1,400 steps before reboot.
      state = StepTrackerMath.processSensorReading(
        currentCheckpoint: state,
        rawBootSteps: 6400,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      ).checkpoint;
      expect(state.currentDaySensorSteps, 1400);

      // Device reboots and reports 42 steps since fresh boot.
      final postReboot = StepTrackerMath.processSensorReading(
        currentCheckpoint: state,
        rawBootSteps: 42,
        nowDateKey: '2026-12-15',
        nowMillis: 3000,
      );
      expect(postReboot.detectedReboot, isTrue);
      expect(postReboot.sensorStepsForDate, 1442);
      expect(postReboot.checkpoint.accumulatedBeforeReset, 1400);
      expect(postReboot.checkpoint.dayBaselineRawSteps, 0);

      // Second reboot later the same day after another 200 steps.
      final preSecondReboot = StepTrackerMath.processSensorReading(
        currentCheckpoint: postReboot.checkpoint,
        rawBootSteps: 242,
        nowDateKey: '2026-12-15',
        nowMillis: 4000,
      );
      expect(preSecondReboot.sensorStepsForDate, 1642);

      final afterSecondReboot = StepTrackerMath.processSensorReading(
        currentCheckpoint: preSecondReboot.checkpoint,
        rawBootSteps: 10,
        nowDateKey: '2026-12-15',
        nowMillis: 5000,
      );
      expect(afterSecondReboot.detectedReboot, isTrue);
      expect(afterSecondReboot.sensorStepsForDate, 1652);
    });

    test('handles midnight day rollover without reboot and preserves previous day', () {
      const checkpoint = SensorCheckpoint(
        activeDateKey: '2026-12-14',
        lastRawBootSteps: 12000,
        dayBaselineRawSteps: 5000,
        accumulatedBeforeReset: 300,
        updatedAtMillis: 1000,
      );

      final rollover = StepTrackerMath.processSensorReading(
        currentCheckpoint: checkpoint,
        rawBootSteps: 12650,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      );

      expect(rollover.detectedRollover, isTrue);
      expect(rollover.detectedReboot, isFalse);
      expect(rollover.finalizedPreviousDateKey, '2026-12-14');
      expect(rollover.finalizedPreviousSensorSteps, 7300);
      expect(rollover.dateKey, '2026-12-15');
      expect(rollover.sensorStepsForDate, 650);
    });

    test('handles midnight rollover combined with overnight device reboot', () {
      const checkpoint = SensorCheckpoint(
        activeDateKey: '2026-12-14',
        lastRawBootSteps: 12000,
        dayBaselineRawSteps: 5000,
        accumulatedBeforeReset: 0,
        updatedAtMillis: 1000,
      );

      final rollover = StepTrackerMath.processSensorReading(
        currentCheckpoint: checkpoint,
        rawBootSteps: 310,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      );

      expect(rollover.detectedRollover, isTrue);
      expect(rollover.detectedReboot, isTrue);
      expect(rollover.finalizedPreviousDateKey, '2026-12-14');
      expect(rollover.finalizedPreviousSensorSteps, 7000);
      expect(rollover.sensorStepsForDate, 310);
    });

    test('guards against negative raw steps and backwards clock shift', () {
      const checkpoint = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 5000,
        dayBaselineRawSteps: 4000,
        accumulatedBeforeReset: 0,
        updatedAtMillis: 1000,
      );

      final backwards = StepTrackerMath.processSensorReading(
        currentCheckpoint: checkpoint,
        rawBootSteps: -5,
        nowDateKey: '2026-12-14',
        nowMillis: 2000,
      );
      expect(backwards.dateKey, '2026-12-14');
      expect(backwards.sensorStepsForDate, 0);
      expect(backwards.checkpoint.lastRawBootSteps, 0);
    });
  });
}
