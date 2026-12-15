import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stepup/data/settings_repository.dart';
import 'package:stepup/data/sqlite_step_repository.dart';
import 'package:stepup/data/step_database.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';

void main() {
  sqfliteFfiInit();

  group('StepDatabase & SqliteStepRepository', () {
    late Database db;
    late SqliteStepRepository repo;

    setUp(() async {
      db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      repo = SqliteStepRepository(db);
    });

    tearDown(() async {
      await repo.close();
    });

    test('starts completely empty with zero seed records or checkpoints', () async {
      expect(await repo.getAllRecords(), isEmpty);
      expect(await repo.getRecord('2026-12-15'), isNull);
      expect(await repo.getSensorCheckpoint(), isNull);
    });

    test('upserts and queries records by date and range', () async {
      await repo.upsertRecord(const DailyStepRecord(
        dateKey: '2026-12-13',
        sensorSteps: 4000,
        manualSteps: 500,
        goalSteps: 10000,
        updatedAtMillis: 100,
      ));
      await repo.upsertRecord(const DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 9000,
        manualSteps: 1500,
        goalSteps: 10000,
        note: 'Park walk',
        updatedAtMillis: 200,
      ));
      await repo.upsertRecord(const DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 7200,
        manualSteps: 0,
        goalSteps: 10000,
        updatedAtMillis: 150,
      ));

      final all = await repo.getAllRecords();
      expect(all.map((r) => r.dateKey).toList(), [
        '2026-12-15',
        '2026-12-14',
        '2026-12-13',
      ]);

      final ranged = await repo.getRecordsInRange('2026-12-13', '2026-12-14');
      expect(ranged.map((r) => r.dateKey).toList(), [
        '2026-12-13',
        '2026-12-14',
      ]);

      final one = await repo.getRecord('2026-12-15');
      expect(one?.totalSteps, 10500);
      expect(one?.note, 'Park walk');
    });

    test('updateSensorSteps preserves existing manualSteps and goal snapshot', () async {
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 1200,
        defaultGoalSteps: 8000,
        updatedAtMillis: 100,
        note: 'Treadmill',
      );
      final updated = await repo.updateSensorSteps(
        dateKey: '2026-12-15',
        sensorSteps: 5400,
        defaultGoalSteps: 10000,
        updatedAtMillis: 200,
      );

      expect(updated.sensorSteps, 5400);
      expect(updated.manualSteps, 1200);
      expect(updated.totalSteps, 6600);
      expect(updated.goalSteps, 8000);
      expect(updated.note, 'Treadmill');
    });

    test('setDayTotalSteps adjusts manualSteps coherently without overwriting sensorSteps', () async {
      await repo.updateSensorSteps(
        dateKey: '2026-12-15',
        sensorSteps: 3000,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
      );
      final setExact = await repo.setDayTotalSteps(
        dateKey: '2026-12-15',
        targetTotalSteps: 7500,
        defaultGoalSteps: 10000,
        updatedAtMillis: 200,
        note: 'Corrected watch steps',
      );
      expect(setExact.sensorSteps, 3000);
      expect(setExact.manualSteps, 4500);
      expect(setExact.totalSteps, 7500);
      expect(setExact.note, 'Corrected watch steps');

      final cleared = await repo.clearManualSteps(
        dateKey: '2026-12-15',
        updatedAtMillis: 300,
      );
      expect(cleared?.manualSteps, 0);
      expect(cleared?.totalSteps, 3000);
    });

    test('updateGoalSnapshot updates existing record goal only', () async {
      await repo.updateGoalSnapshot(
        dateKey: '2026-12-15',
        goalSteps: 12000,
        updatedAtMillis: 100,
      );
      expect(await repo.getRecord('2026-12-15'), isNull);

      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 5000,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
      );
      await repo.updateGoalSnapshot(
        dateKey: '2026-12-15',
        goalSteps: 12000,
        updatedAtMillis: 200,
      );
      expect((await repo.getRecord('2026-12-15'))?.goalSteps, 12000);
    });

    test('saves and loads SensorCheckpoint and clears all data cleanly', () async {
      const checkpoint = SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 9100,
        dayBaselineRawSteps: 5000,
        accumulatedBeforeReset: 200,
        updatedAtMillis: 500,
      );
      await repo.saveSensorCheckpoint(checkpoint);
      expect(await repo.getSensorCheckpoint(), checkpoint);

      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 1000,
        defaultGoalSteps: 10000,
        updatedAtMillis: 600,
      );

      await repo.clearAllData();
      expect(await repo.getAllRecords(), isEmpty);
      expect(await repo.getSensorCheckpoint(), isNull);
    });

    test('migrates v1 schema to v2 without losing existing records or checkpoints', () async {
      final v1Db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (d, _) => StepDatabase.createV1Schema(d),
        ),
      );
      await v1Db.insert(StepDatabase.tableDailySteps, {
        'date_key': '2026-12-10',
        'sensor_steps': 6400,
        'manual_steps': 600,
        'goal_steps': 10000,
      });
      await v1Db.insert(StepDatabase.tableSensorCheckpoint, {
        'id': 1,
        'active_date_key': '2026-12-10',
        'last_raw_boot_steps': 8000,
        'day_baseline_raw_steps': 1600,
        'accumulated_before_reset': 0,
      });

      await StepDatabase.migrateSchema(v1Db, 1, 2);

      final v1Repo = SqliteStepRepository(v1Db);
      final migrated = await v1Repo.getRecord('2026-12-10');
      expect(migrated?.totalSteps, 7000);
      expect(migrated?.note, isNull);
      expect(migrated?.updatedAtMillis, 0);

      final checkpoint = await v1Repo.getSensorCheckpoint();
      expect(checkpoint?.activeDateKey, '2026-12-10');
      expect(checkpoint?.currentDaySensorSteps, 6400);
      await v1Repo.close();
    });

    test('clearManualSteps returns null when dateKey has no record', () async {
      final result = await repo.clearManualSteps(
        dateKey: '2026-12-01',
        updatedAtMillis: 100,
      );
      expect(result, isNull);
    });

    test('addManualSteps accumulates consecutive additions and trims notes', () async {
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 1200,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
        note: '  Walk 1  ',
      );
      final second = await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 800,
        defaultGoalSteps: 10000,
        updatedAtMillis: 200,
        note: '   ',
      );
      expect(second.manualSteps, 2000);
      expect(second.totalSteps, 2000);
      expect(second.note, 'Walk 1');
    });

    test('setDayTotalSteps clamps negative targets and supports reducing below sensor', () async {
      await repo.updateSensorSteps(
        dateKey: '2026-12-15',
        sensorSteps: 5000,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
      );
      final reduced = await repo.setDayTotalSteps(
        dateKey: '2026-12-15',
        targetTotalSteps: 3200,
        defaultGoalSteps: 10000,
        updatedAtMillis: 200,
        note: 'Trimmed pocket shake',
      );
      expect(reduced.sensorSteps, 5000);
      expect(reduced.manualSteps, -1800);
      expect(reduced.totalSteps, 3200);

      final clamped = await repo.setDayTotalSteps(
        dateKey: '2026-12-15',
        targetTotalSteps: -50,
        defaultGoalSteps: 10000,
        updatedAtMillis: 300,
        note: '',
      );
      expect(clamped.totalSteps, 0);
      expect(clamped.note, isNull);
    });

    test('updateSensorSteps clamps negative values and overwrites checkpoint id=1', () async {
      final updated = await repo.updateSensorSteps(
        dateKey: '2026-12-15',
        sensorSteps: -300,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
      );
      expect(updated.sensorSteps, 0);

      await repo.saveSensorCheckpoint(
        const SensorCheckpoint(
          activeDateKey: '2026-12-14',
          lastRawBootSteps: 100,
          dayBaselineRawSteps: 50,
          updatedAtMillis: 10,
        ),
      );
      await repo.saveSensorCheckpoint(
        const SensorCheckpoint(
          activeDateKey: '2026-12-15',
          lastRawBootSteps: 500,
          dayBaselineRawSteps: 100,
          updatedAtMillis: 20,
        ),
      );
      final loaded = await repo.getSensorCheckpoint();
      expect(loaded?.activeDateKey, '2026-12-15');
      expect(loaded?.currentDaySensorSteps, 400);
    });

    test('getRecordsInRange returns empty outside bounds and respects single-day bounds', () async {
      await repo.addManualSteps(
        dateKey: '2026-12-10',
        deltaSteps: 1000,
        defaultGoalSteps: 10000,
        updatedAtMillis: 10,
      );
      await repo.addManualSteps(
        dateKey: '2026-12-12',
        deltaSteps: 2000,
        defaultGoalSteps: 10000,
        updatedAtMillis: 20,
      );
      expect(
        await repo.getRecordsInRange('2026-12-13', '2026-12-15'),
        isEmpty,
      );
      final single = await repo.getRecordsInRange('2026-12-10', '2026-12-10');
      expect(single.length, 1);
      expect(single.first.totalSteps, 1000);
    });
  });

  group('SharedPreferencesSettingsRepository', () {
    test('returns defaults initially, persists updates, and handles malformed JSON', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesSettingsRepository(prefs);

      expect(await repo.loadSettings(), const UserSettings());

      const updated = UserSettings(
        dailyStepGoal: 12000,
        strideLengthMeters: 0.80,
        weightKg: 74.0,
        unitSystem: UnitSystem.imperial,
        reminderEnabled: true,
        reminderHour: 8,
        reminderMinute: 15,
      );
      await repo.saveSettings(updated);
      expect(await repo.loadSettings(), updated);

      await prefs.setString(
        SharedPreferencesSettingsRepository.settingsKey,
        '{not-valid-json',
      );
      expect(await repo.loadSettings(), const UserSettings());

      await repo.resetSettings();
      expect(await repo.loadSettings(), const UserSettings());
    });

    test('falls back on non-object JSON and sanitizes out-of-range stored values', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesSettingsRepository.settingsKey: '[1, 2, 3]',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesSettingsRepository(prefs);
      expect(await repo.loadSettings(), const UserSettings());

      await prefs.setString(
        SharedPreferencesSettingsRepository.settingsKey,
        '{"dailyStepGoal": 50, "weightKg": 999}',
      );
      final sanitized = await repo.loadSettings();
      expect(sanitized.dailyStepGoal, UserSettings.minDailyStepGoal);
      expect(sanitized.weightKg, UserSettings.maxWeightKg);
    });

    test('persists themeMode and eveningNudge fields across repository instances', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final writer = SharedPreferencesSettingsRepository(prefs);
      const custom = UserSettings(
        themeMode: ThemeMode.dark,
        eveningNudgeEnabled: true,
        eveningNudgeHour: 21,
        eveningNudgeMinute: 45,
      );
      await writer.saveSettings(custom);

      final reader = SharedPreferencesSettingsRepository(prefs);
      final loaded = await reader.loadSettings();
      expect(loaded.themeMode, ThemeMode.dark);
      expect(loaded.eveningNudgeEnabled, isTrue);
      expect(loaded.eveningNudgeHour, 21);
      expect(loaded.eveningNudgeMinute, 45);
    });
  });

  group('StepDatabase persistence & reopening', () {
    test('persists daily records and checkpoints across database close and reopen', () async {
      final path =
          '${Directory.systemTemp.path}/stepup_reopen_${DateTime.now().microsecondsSinceEpoch}.db';
      addTearDown(() async {
        final f = File(path);
        if (await f.exists()) {
          await f.delete();
        }
      });

      final db1 = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: path,
      );
      final repo1 = SqliteStepRepository(db1);
      await repo1.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 3200,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
        note: 'Persisted walk',
      );
      await repo1.saveSensorCheckpoint(
        const SensorCheckpoint(
          activeDateKey: '2026-12-15',
          lastRawBootSteps: 2200,
          dayBaselineRawSteps: 1200,
          updatedAtMillis: 200,
        ),
      );
      await repo1.close();

      final db2 = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: path,
      );
      final repo2 = SqliteStepRepository(db2);
      final loaded = await repo2.getRecord('2026-12-15');
      expect(loaded?.totalSteps, 3200);
      expect(loaded?.note, 'Persisted walk');
      final cp = await repo2.getSensorCheckpoint();
      expect(cp?.currentDaySensorSteps, 1000);
      await repo2.close();
    });

    test('createV2Schema and migrateSchema are idempotent when run repeatedly', () async {
      final db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      await StepDatabase.createV2Schema(db, 2);
      await StepDatabase.migrateSchema(db, 1, 2);
      final repo = SqliteStepRepository(db);
      expect(await repo.getAllRecords(), isEmpty);
      await repo.close();
    });

    test('getRecordsInRange returns chronological ascending order across days', () async {
      final db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      final repo = SqliteStepRepository(db);
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 1500,
        defaultGoalSteps: 10000,
        updatedAtMillis: 3,
      );
      await repo.addManualSteps(
        dateKey: '2026-12-13',
        deltaSteps: 1300,
        defaultGoalSteps: 10000,
        updatedAtMillis: 1,
      );
      await repo.addManualSteps(
        dateKey: '2026-12-14',
        deltaSteps: 1400,
        defaultGoalSteps: 10000,
        updatedAtMillis: 2,
      );
      final ranged = await repo.getRecordsInRange('2026-12-13', '2026-12-15');
      expect(ranged.map((r) => r.dateKey).toList(), [
        '2026-12-13',
        '2026-12-14',
        '2026-12-15',
      ]);
      await repo.close();
    });

    test('upsertRecord overwrites existing date row and preserves DESC sort in getAllRecords', () async {
      final db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      final repo = SqliteStepRepository(db);
      await repo.upsertRecord(const DailyStepRecord(
        dateKey: '2026-12-31',
        sensorSteps: 2000,
        manualSteps: 500,
        goalSteps: 10000,
        note: 'Initial',
        updatedAtMillis: 10,
      ));
      await repo.upsertRecord(const DailyStepRecord(
        dateKey: '2027-01-01',
        sensorSteps: 4000,
        goalSteps: 10000,
        updatedAtMillis: 20,
      ));
      await repo.upsertRecord(const DailyStepRecord(
        dateKey: '2026-12-31',
        sensorSteps: 6000,
        manualSteps: 1500,
        goalSteps: 8000,
        note: 'Updated NYE',
        updatedAtMillis: 30,
      ));

      final all = await repo.getAllRecords();
      expect(all.map((r) => r.dateKey).toList(), ['2027-01-01', '2026-12-31']);
      expect(all.last.totalSteps, 7500);
      expect(all.last.goalSteps, 8000);
      expect(all.last.note, 'Updated NYE');
      await repo.close();
    });

    test('allows fresh writes after clearAllData wipes records and checkpoints', () async {
      final db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      final repo = SqliteStepRepository(db);
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 3000,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
      );
      await repo.saveSensorCheckpoint(const SensorCheckpoint(
        activeDateKey: '2026-12-15',
        lastRawBootSteps: 500,
        dayBaselineRawSteps: 200,
        updatedAtMillis: 100,
      ));

      await repo.clearAllData();
      expect(await repo.getAllRecords(), isEmpty);
      expect(await repo.getSensorCheckpoint(), isNull);

      final fresh = await repo.updateSensorSteps(
        dateKey: '2026-12-16',
        sensorSteps: 900,
        defaultGoalSteps: 8500,
        updatedAtMillis: 200,
      );
      expect(fresh.totalSteps, 900);
      expect(fresh.goalSteps, 8500);
      await repo.close();
    });

    test('opens database at schema version 2 with expected tables', () async {
      final db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name",
      );
      final names = tables.map((row) => row['name'] as String).toSet();
      expect(names, containsAll([
        StepDatabase.tableDailySteps,
        StepDatabase.tableSensorCheckpoint,
      ]));
      expect(await db.getVersion(), StepDatabase.currentVersion);
      await db.close();
    });

    test('addManualSteps ignores empty whitespace note on brand-new day', () async {
      final db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      final repo = SqliteStepRepository(db);
      final rec = await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 1800,
        defaultGoalSteps: 9000,
        updatedAtMillis: 100,
        note: '   ',
      );
      expect(rec.note, isNull);
      expect(rec.goalSteps, 9000);
      expect(rec.totalSteps, 1800);
      await repo.close();
    });

    test('updateGoalSnapshot persists new goal without altering sensor or manual steps', () async {
      final db = await StepDatabase.open(
        factory: databaseFactoryFfi,
        pathOverride: inMemoryDatabasePath,
      );
      final repo = SqliteStepRepository(db);
      await repo.updateSensorSteps(
        dateKey: '2026-12-15',
        sensorSteps: 3400,
        defaultGoalSteps: 10000,
        updatedAtMillis: 100,
      );
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 600,
        defaultGoalSteps: 10000,
        updatedAtMillis: 200,
      );
      await repo.updateGoalSnapshot(
        dateKey: '2026-12-15',
        goalSteps: 6500,
        updatedAtMillis: 300,
      );
      final loaded = await repo.getRecord('2026-12-15');
      expect(loaded?.sensorSteps, 3400);
      expect(loaded?.manualSteps, 600);
      expect(loaded?.goalSteps, 6500);
      expect(loaded?.updatedAtMillis, 300);
      await repo.close();
    });
  });
}
