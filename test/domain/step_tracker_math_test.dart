import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';
import 'package:stepup/domain/step_tracker_math.dart';

void main() {
  group('StepTrackerMath initial baseline & same-day ticks', () {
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

    test('handles zero first reading cleanly', () {
      final outcome = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: 0,
        nowDateKey: '2026-12-15',
        nowMillis: 1000,
      );
      expect(outcome.sensorStepsForDate, 0);
      expect(outcome.checkpoint.dayBaselineRawSteps, 0);
    });

    test('increments daily sensor steps monotonically including duplicate readings', () {
      var state = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: 1000,
        nowDateKey: '2026-12-15',
        nowMillis: 1000,
      ).checkpoint;

      for (final raw in [1350, 1350, 1800, 2200, 4999]) {
        final out = StepTrackerMath.processSensorReading(
          currentCheckpoint: state,
          rawBootSteps: raw,
          nowDateKey: '2026-12-15',
          nowMillis: 2000,
        );
        state = out.checkpoint;
        expect(out.sensorStepsForDate, raw - 1000);
        expect(out.detectedReboot, isFalse);
      }
    });
  });

  group('StepTrackerMath reboots & rollovers', () {
    test('handles three consecutive same-day reboots without losing or double-counting', () {
      var state = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: 5000,
        nowDateKey: '2026-12-15',
        nowMillis: 1000,
      ).checkpoint;

      state = StepTrackerMath.processSensorReading(
        currentCheckpoint: state,
        rawBootSteps: 6400,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      ).checkpoint;
      expect(state.currentDaySensorSteps, 1400);

      // Reboot 1 -> 42 steps
      var out = StepTrackerMath.processSensorReading(
        currentCheckpoint: state,
        rawBootSteps: 42,
        nowDateKey: '2026-12-15',
        nowMillis: 3000,
      );
      expect(out.detectedReboot, isTrue);
      expect(out.sensorStepsForDate, 1442);

      // Walk to 242, then Reboot 2 -> 0
      state = StepTrackerMath.processSensorReading(
        currentCheckpoint: out.checkpoint,
        rawBootSteps: 242,
        nowDateKey: '2026-12-15',
        nowMillis: 4000,
      ).checkpoint;
      out = StepTrackerMath.processSensorReading(
        currentCheckpoint: state,
        rawBootSteps: 0,
        nowDateKey: '2026-12-15',
        nowMillis: 5000,
      );
      expect(out.detectedReboot, isTrue);
      expect(out.sensorStepsForDate, 1642);

      // Walk to 500, then Reboot 3 -> 15
      state = StepTrackerMath.processSensorReading(
        currentCheckpoint: out.checkpoint,
        rawBootSteps: 500,
        nowDateKey: '2026-12-15',
        nowMillis: 6000,
      ).checkpoint;
      out = StepTrackerMath.processSensorReading(
        currentCheckpoint: state,
        rawBootSteps: 15,
        nowDateKey: '2026-12-15',
        nowMillis: 7000,
      );
      expect(out.sensorStepsForDate, 2157);
    });

    test('handles midnight rollover without reboot and multi-day app gaps', () {
      const checkpoint = SensorCheckpoint(
        activeDateKey: '2026-12-10',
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
      expect(rollover.finalizedPreviousDateKey, '2026-12-10');
      expect(rollover.finalizedPreviousSensorSteps, 7300);
      expect(rollover.dateKey, '2026-12-15');
      expect(rollover.sensorStepsForDate, 650);
    });

    test('handles midnight rollover combined with overnight device reboot', () {
      const checkpoint = SensorCheckpoint(
        activeDateKey: '2026-12-14',
        lastRawBootSteps: 12000,
        dayBaselineRawSteps: 5000,
        accumulatedBeforeReset: 450,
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
      expect(rollover.finalizedPreviousSensorSteps, 7450);
      expect(rollover.sensorStepsForDate, 310);
      expect(rollover.checkpoint.accumulatedBeforeReset, 0);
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

    test('SensorCheckpoint toMap and fromMap round-trip accurately', () {
      const cp = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 9200,
        dayBaselineRawSteps: 4200,
        accumulatedBeforeReset: 500,
        updatedAtMillis: 9999,
      );
      final restored = SensorCheckpoint.fromMap(cp.toMap());
      expect(restored, cp);
      expect(restored.hashCode, cp.hashCode);
      expect(restored.currentDaySensorSteps, 5500);
    });

    test('re-anchors when lastRawBootSteps is null and falls back to prevRaw when baseline is null', () {
      const missingLastRaw = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        accumulatedBeforeReset: 200,
        updatedAtMillis: 1000,
      );
      final anchored = StepTrackerMath.processSensorReading(
        currentCheckpoint: missingLastRaw,
        rawBootSteps: 1500,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      );
      expect(anchored.sensorStepsForDate, 0);
      expect(anchored.checkpoint.dayBaselineRawSteps, 1500);
      expect(anchored.checkpoint.lastRawBootSteps, 1500);

      const missingBaseline = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 1500,
        accumulatedBeforeReset: 200,
        updatedAtMillis: 2000,
      );
      final continued = StepTrackerMath.processSensorReading(
        currentCheckpoint: missingBaseline,
        rawBootSteps: 1750,
        nowDateKey: '2026-12-15',
        nowMillis: 3000,
      );
      expect(continued.sensorStepsForDate, 450);
      expect(continued.checkpoint.dayBaselineRawSteps, 1500);
    });

    test('handles rollover when zero new steps occurred overnight', () {
      const checkpoint = SensorCheckpoint(
        activeDateKey: '2026-12-14',
        lastRawBootSteps: 8200,
        dayBaselineRawSteps: 2200,
        accumulatedBeforeReset: 0,
        updatedAtMillis: 1000,
      );
      final rollover = StepTrackerMath.processSensorReading(
        currentCheckpoint: checkpoint,
        rawBootSteps: 8200,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      );
      expect(rollover.detectedRollover, isTrue);
      expect(rollover.detectedReboot, isFalse);
      expect(rollover.finalizedPreviousSensorSteps, 6000);
      expect(rollover.sensorStepsForDate, 0);
      expect(rollover.checkpoint.dayBaselineRawSteps, 8200);
    });

    test('crosses leap-year Feb 29 and year-end Dec 31 rollovers cleanly', () {
      const leapCp = SensorCheckpoint(
        activeDateKey: '2024-02-29',
        lastRawBootSteps: 10000,
        dayBaselineRawSteps: 4000,
      );
      final mar1 = StepTrackerMath.processSensorReading(
        currentCheckpoint: leapCp,
        rawBootSteps: 10450,
        nowDateKey: '2024-03-01',
        nowMillis: 5000,
      );
      expect(mar1.finalizedPreviousDateKey, '2024-02-29');
      expect(mar1.finalizedPreviousSensorSteps, 6000);
      expect(mar1.sensorStepsForDate, 450);

      final jan1 = StepTrackerMath.processSensorReading(
        currentCheckpoint: const SensorCheckpoint(
          activeDateKey: '2026-12-31',
          lastRawBootSteps: 5000,
          dayBaselineRawSteps: 1000,
        ),
        rawBootSteps: 5250,
        nowDateKey: '2027-01-01',
        nowMillis: 6000,
      );
      expect(jan1.finalizedPreviousDateKey, '2026-12-31');
      expect(jan1.finalizedPreviousSensorSteps, 4000);
      expect(jan1.sensorStepsForDate, 250);
    });

    test('accumulates post-reboot steps smoothly across subsequent ticks', () {
      var cp = const SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 4000,
        dayBaselineRawSteps: 1000,
      );
      final reboot = StepTrackerMath.processSensorReading(
        currentCheckpoint: cp,
        rawBootSteps: 0,
        nowDateKey: '2026-12-15',
        nowMillis: 2000,
      );
      expect(reboot.detectedReboot, isTrue);
      expect(reboot.sensorStepsForDate, 3000);

      cp = StepTrackerMath.processSensorReading(
        currentCheckpoint: reboot.checkpoint,
        rawBootSteps: 350,
        nowDateKey: '2026-12-15',
        nowMillis: 3000,
      ).checkpoint;
      expect(cp.currentDaySensorSteps, 3350);
      expect(cp.updatedAtMillis, 3000);
    });

    test('clamps negative first rawBootSteps to zero baseline', () {
      final first = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: -42,
        nowDateKey: '2026-12-15',
        nowMillis: 1000,
      );
      expect(first.sensorStepsForDate, 0);
      expect(first.checkpoint.lastRawBootSteps, 0);
      expect(first.checkpoint.dayBaselineRawSteps, 0);
    });

    test('handles consecutive rollovers across three days without reboot', () {
      var cp = StepTrackerMath.processSensorReading(
        currentCheckpoint: null,
        rawBootSteps: 1000,
        nowDateKey: '2026-12-13',
        nowMillis: 1000,
      ).checkpoint;

      cp = StepTrackerMath.processSensorReading(
        currentCheckpoint: cp,
        rawBootSteps: 3500,
        nowDateKey: '2026-12-13',
        nowMillis: 2000,
      ).checkpoint;

      final day2 = StepTrackerMath.processSensorReading(
        currentCheckpoint: cp,
        rawBootSteps: 5100,
        nowDateKey: '2026-12-14',
        nowMillis: 3000,
      );
      expect(day2.finalizedPreviousSensorSteps, 2500);
      expect(day2.sensorStepsForDate, 1600);

      final day3 = StepTrackerMath.processSensorReading(
        currentCheckpoint: day2.checkpoint,
        rawBootSteps: 7200,
        nowDateKey: '2026-12-15',
        nowMillis: 4000,
      );
      expect(day3.finalizedPreviousDateKey, '2026-12-14');
      expect(day3.finalizedPreviousSensorSteps, 1600);
      expect(day3.sensorStepsForDate, 2100);
    });
  });
}
