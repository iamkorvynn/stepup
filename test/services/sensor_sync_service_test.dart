import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stepup/data/sqlite_step_repository.dart';
import 'package:stepup/data/step_database.dart';
import 'package:stepup/services/sensor_sync_service.dart';

void main() {
  sqfliteFfiInit();

  late SqliteStepRepository repo;
  late SensorSyncService service;

  setUp(() async {
    final db = await StepDatabase.open(
      factory: databaseFactoryFfi,
      pathOverride: inMemoryDatabasePath,
    );
    repo = SqliteStepRepository(db);
    service = SensorSyncService(repo);
  });

  tearDown(() async {
    await repo.close();
  });

  group('SensorSyncService baseline & same-day updates', () {
    test('anchors first reading as 0 today steps and persists checkpoint', () async {
      final rec = await service.applyRawBootSteps(
        rawBootSteps: 4200,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      expect(rec.sensorSteps, 0);
      expect(rec.totalSteps, 0);
      final cp = await repo.getSensorCheckpoint();
      expect(cp?.activeDateKey, '2026-12-15');
      expect(cp?.dayBaselineRawSteps, 4200);
      expect(cp?.lastRawBootSteps, 4200);
    });

    test('accumulates monotonic boot ticks on same day', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 1000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      final rec1 = await service.applyRawBootSteps(
        rawBootSteps: 1450,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      final rec2 = await service.applyRawBootSteps(
        rawBootSteps: 1900,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect(rec1.sensorSteps, 450);
      expect(rec2.sensorSteps, 900);
    });

    test('preserves steps across same-day device reboot', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 2000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 2800,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      // Reboot resets boot counter to 120.
      final afterReboot = await service.applyRawBootSteps(
        rawBootSteps: 120,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect(afterReboot.sensorSteps, 920);

      final postRebootTick = await service.applyRawBootSteps(
        rawBootSteps: 300,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 4000,
      );
      expect(postRebootTick.sensorSteps, 1100);
    });

    test('clamps negative raw boot steps safely without losing prior steps', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 500,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      final rec = await service.applyRawBootSteps(
        rawBootSteps: -20,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      expect(rec.sensorSteps, 0);
    });
  });
}
