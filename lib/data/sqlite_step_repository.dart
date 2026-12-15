import 'package:sqflite/sqflite.dart';
import 'package:stepup/data/step_database.dart';
import 'package:stepup/data/step_repository.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';

/// SQLite-backed [StepRepository] implementation.
class SqliteStepRepository implements StepRepository {
  SqliteStepRepository(this._db);

  final Database _db;

  @override
  Future<DailyStepRecord?> getRecord(String dateKey) async {
    final rows = await _db.query(
      StepDatabase.tableDailySteps,
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DailyStepRecord.fromMap(rows.first);
  }

  @override
  Future<List<DailyStepRecord>> getAllRecords() async {
    final rows = await _db.query(
      StepDatabase.tableDailySteps,
      orderBy: 'date_key DESC',
    );
    return rows.map(DailyStepRecord.fromMap).toList();
  }

  @override
  Future<List<DailyStepRecord>> getRecordsInRange(
    String startDateKey,
    String endDateKey,
  ) async {
    final rows = await _db.query(
      StepDatabase.tableDailySteps,
      where: 'date_key >= ? AND date_key <= ?',
      whereArgs: [startDateKey, endDateKey],
      orderBy: 'date_key ASC',
    );
    return rows.map(DailyStepRecord.fromMap).toList();
  }

  @override
  Future<void> upsertRecord(DailyStepRecord record) async {
    await _db.insert(
      StepDatabase.tableDailySteps,
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<DailyStepRecord> updateSensorSteps({
    required String dateKey,
    required int sensorSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
  }) async {
    final clampedSensor = sensorSteps < 0 ? 0 : sensorSteps;
    final existing = await getRecord(dateKey);
    final next = DailyStepRecord(
      dateKey: dateKey,
      sensorSteps: clampedSensor,
      manualSteps: existing?.manualSteps ?? 0,
      goalSteps: existing?.goalSteps ?? defaultGoalSteps,
      note: existing?.note,
      updatedAtMillis: updatedAtMillis,
    );
    await upsertRecord(next);
    return next;
  }

  @override
  Future<DailyStepRecord> addManualSteps({
    required String dateKey,
    required int deltaSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
    String? note,
  }) async {
    final existing = await getRecord(dateKey);
    final currentManual = existing?.manualSteps ?? 0;
    final nextManual = currentManual + deltaSteps;
    final cleanNote =
        (note != null && note.trim().isNotEmpty) ? note.trim() : existing?.note;
    final next = DailyStepRecord(
      dateKey: dateKey,
      sensorSteps: existing?.safeSensorSteps ?? 0,
      manualSteps: nextManual,
      goalSteps: existing?.goalSteps ?? defaultGoalSteps,
      note: cleanNote,
      updatedAtMillis: updatedAtMillis,
    );
    await upsertRecord(next);
    return next;
  }

  @override
  Future<DailyStepRecord> setDayTotalSteps({
    required String dateKey,
    required int targetTotalSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
    String? note,
  }) async {
    final safeTarget = targetTotalSteps < 0 ? 0 : targetTotalSteps;
    final existing = await getRecord(dateKey);
    final sensor = existing?.safeSensorSteps ?? 0;
    final manualAdjustment = safeTarget - sensor;
    final cleanNote = note == null
        ? existing?.note
        : (note.trim().isEmpty ? null : note.trim());
    final next = DailyStepRecord(
      dateKey: dateKey,
      sensorSteps: sensor,
      manualSteps: manualAdjustment,
      goalSteps: existing?.goalSteps ?? defaultGoalSteps,
      note: cleanNote,
      updatedAtMillis: updatedAtMillis,
    );
    await upsertRecord(next);
    return next;
  }

  @override
  Future<DailyStepRecord?> clearManualSteps({
    required String dateKey,
    required int updatedAtMillis,
  }) async {
    final existing = await getRecord(dateKey);
    if (existing == null) return null;
    final next = existing.copyWith(
      manualSteps: 0,
      updatedAtMillis: updatedAtMillis,
    );
    await upsertRecord(next);
    return next;
  }

  @override
  Future<void> updateGoalSnapshot({
    required String dateKey,
    required int goalSteps,
    required int updatedAtMillis,
  }) async {
    final existing = await getRecord(dateKey);
    if (existing == null) return;
    await upsertRecord(
      existing.copyWith(
        goalSteps: goalSteps,
        updatedAtMillis: updatedAtMillis,
      ),
    );
  }

  @override
  Future<SensorCheckpoint?> getSensorCheckpoint() async {
    final rows = await _db.query(
      StepDatabase.tableSensorCheckpoint,
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SensorCheckpoint.fromMap(rows.first);
  }

  @override
  Future<void> saveSensorCheckpoint(SensorCheckpoint checkpoint) async {
    await _db.insert(
      StepDatabase.tableSensorCheckpoint,
      checkpoint.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> clearAllData() async {
    await _db.transaction((txn) async {
      await txn.delete(StepDatabase.tableDailySteps);
      await txn.delete(StepDatabase.tableSensorCheckpoint);
    });
  }

  @override
  Future<void> close() async {
    await _db.close();
  }
}
