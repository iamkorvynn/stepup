import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';

/// Persistence contract for daily step records and hardware sensor checkpoints.
abstract class StepRepository {
  Future<DailyStepRecord?> getRecord(String dateKey);

  Future<List<DailyStepRecord>> getAllRecords();

  Future<List<DailyStepRecord>> getRecordsInRange(
    String startDateKey,
    String endDateKey,
  );

  Future<void> upsertRecord(DailyStepRecord record);

  Future<DailyStepRecord> updateSensorSteps({
    required String dateKey,
    required int sensorSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
  });

  Future<DailyStepRecord> addManualSteps({
    required String dateKey,
    required int deltaSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
    String? note,
  });

  Future<DailyStepRecord> setDayTotalSteps({
    required String dateKey,
    required int targetTotalSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
    String? note,
  });

  Future<DailyStepRecord?> clearManualSteps({
    required String dateKey,
    required int updatedAtMillis,
  });

  Future<void> updateGoalSnapshot({
    required String dateKey,
    required int goalSteps,
    required int updatedAtMillis,
  });

  Future<SensorCheckpoint?> getSensorCheckpoint();

  Future<void> saveSensorCheckpoint(SensorCheckpoint checkpoint);

  Future<void> clearAllData();

  Future<void> close();
}
