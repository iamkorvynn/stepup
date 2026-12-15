import 'package:stepup/domain/sensor_checkpoint.dart';

/// Output of applying one raw hardware pedometer reading to [SensorCheckpoint].
class SensorReadingOutcome {
  const SensorReadingOutcome({
    required this.checkpoint,
    required this.dateKey,
    required this.sensorStepsForDate,
    this.finalizedPreviousDateKey,
    this.finalizedPreviousSensorSteps,
    this.detectedReboot = false,
    this.detectedRollover = false,
  });

  final SensorCheckpoint checkpoint;
  final String dateKey;
  final int sensorStepsForDate;
  final String? finalizedPreviousDateKey;
  final int? finalizedPreviousSensorSteps;
  final bool detectedReboot;
  final bool detectedRollover;
}

/// Pure state machine converting cumulative since-boot pedometer counts into
/// accurate daily sensor step counts across reboots and calendar rollovers.
class StepTrackerMath {
  const StepTrackerMath._();

  static SensorReadingOutcome processSensorReading({
    required SensorCheckpoint? currentCheckpoint,
    required int rawBootSteps,
    required String nowDateKey,
    required int nowMillis,
  }) {
    final safeRaw = rawBootSteps < 0 ? 0 : rawBootSteps;

    // Case 1: Very first hardware reading ever recorded.
    // Anchor the baseline at `safeRaw` so prior since-boot steps are not
    // falsely credited to today.
    if (currentCheckpoint == null || currentCheckpoint.lastRawBootSteps == null) {
      final next = SensorCheckpoint(
        activeDateKey: nowDateKey,
        lastRawBootSteps: safeRaw,
        dayBaselineRawSteps: safeRaw,
        accumulatedBeforeReset: 0,
        updatedAtMillis: nowMillis,
      );
      return SensorReadingOutcome(
        checkpoint: next,
        dateKey: nowDateKey,
        sensorStepsForDate: 0,
      );
    }

    final prevDate = currentCheckpoint.activeDateKey;
    final prevRaw = currentCheckpoint.lastRawBootSteps!;

    // Guard against backwards clock changes.
    if (nowDateKey.compareTo(prevDate) < 0) {
      final reAnchored = SensorCheckpoint(
        activeDateKey: nowDateKey,
        lastRawBootSteps: safeRaw,
        dayBaselineRawSteps: safeRaw,
        accumulatedBeforeReset: 0,
        updatedAtMillis: nowMillis,
      );
      return SensorReadingOutcome(
        checkpoint: reAnchored,
        dateKey: nowDateKey,
        sensorStepsForDate: 0,
      );
    }

    // Case 2: Same calendar date.
    if (nowDateKey == prevDate) {
      if (safeRaw < prevRaw) {
        // Device rebooted mid-day: preserve steps already earned earlier today,
        // and reset baseline to 0 so all post-reboot steps add cleanly.
        final earnedBeforeReboot = currentCheckpoint.currentDaySensorSteps;
        final next = SensorCheckpoint(
          activeDateKey: nowDateKey,
          lastRawBootSteps: safeRaw,
          dayBaselineRawSteps: 0,
          accumulatedBeforeReset: earnedBeforeReboot,
          updatedAtMillis: nowMillis,
        );
        return SensorReadingOutcome(
          checkpoint: next,
          dateKey: nowDateKey,
          sensorStepsForDate: next.currentDaySensorSteps,
          detectedReboot: true,
        );
      }

      // Normal monotonic increment on the active day.
      final baseline = currentCheckpoint.dayBaselineRawSteps ?? prevRaw;
      final next = SensorCheckpoint(
        activeDateKey: nowDateKey,
        lastRawBootSteps: safeRaw,
        dayBaselineRawSteps: baseline,
        accumulatedBeforeReset: currentCheckpoint.accumulatedBeforeReset,
        updatedAtMillis: nowMillis,
      );
      return SensorReadingOutcome(
        checkpoint: next,
        dateKey: nowDateKey,
        sensorStepsForDate: next.currentDaySensorSteps,
      );
    }

    // Case 3: Calendar rollover (`nowDateKey > prevDate`).
    final previousDayTotal = currentCheckpoint.currentDaySensorSteps;
    final rebootedAcrossMidnight = safeRaw < prevRaw;
    final newBaseline = rebootedAcrossMidnight ? 0 : prevRaw;

    final next = SensorCheckpoint(
      activeDateKey: nowDateKey,
      lastRawBootSteps: safeRaw,
      dayBaselineRawSteps: newBaseline,
      accumulatedBeforeReset: 0,
      updatedAtMillis: nowMillis,
    );

    return SensorReadingOutcome(
      checkpoint: next,
      dateKey: nowDateKey,
      sensorStepsForDate: next.currentDaySensorSteps,
      finalizedPreviousDateKey: prevDate,
      finalizedPreviousSensorSteps: previousDayTotal,
      detectedReboot: rebootedAcrossMidnight,
      detectedRollover: true,
    );
  }
}
