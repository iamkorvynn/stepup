import 'package:stepup/data/step_repository.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/step_tracker_math.dart';

/// Applies hardware pedometer readings to [StepRepository] while maintaining
/// a persistent [SensorCheckpoint] across reboots and calendar rollovers.
class SensorSyncService {
  const SensorSyncService(this._repository);

  final StepRepository _repository;

  Future<DailyStepRecord> applyRawBootSteps({
    required int rawBootSteps,
    required String todayKey,
    required int defaultGoalSteps,
    required int nowMillis,
  }) async {
    final currentCheckpoint = await _repository.getSensorCheckpoint();
    final outcome = StepTrackerMath.processSensorReading(
      currentCheckpoint: currentCheckpoint,
      rawBootSteps: rawBootSteps,
      nowDateKey: todayKey,
      nowMillis: nowMillis,
    );

    if (outcome.detectedRollover &&
        outcome.finalizedPreviousDateKey != null &&
        outcome.finalizedPreviousSensorSteps != null) {
      await _repository.updateSensorSteps(
        dateKey: outcome.finalizedPreviousDateKey!,
        sensorSteps: outcome.finalizedPreviousSensorSteps!,
        defaultGoalSteps: defaultGoalSteps,
        updatedAtMillis: nowMillis,
      );
    }

    await _repository.saveSensorCheckpoint(outcome.checkpoint);

    return _repository.updateSensorSteps(
      dateKey: outcome.dateKey,
      sensorSteps: outcome.sensorStepsForDate,
      defaultGoalSteps: defaultGoalSteps,
      updatedAtMillis: nowMillis,
    );
  }
}
