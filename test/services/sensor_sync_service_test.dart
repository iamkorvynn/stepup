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

  group('SensorSyncService midnight rollover & manual preservation', () {
    test('finalizes previous day sensor steps on midnight rollover and resets new day', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 3000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 3750,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );

      final rolled = await service.applyRawBootSteps(
        rawBootSteps: 4100,
        todayKey: '2026-12-16',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect(rolled.dateKey, '2026-12-16');
      expect(rolled.sensorSteps, 350);

      final prev = await repo.getRecord('2026-12-15');
      expect(prev?.sensorSteps, 750);
    });

    test('preserves existing manual adjustments across sensor updates and rollovers', () async {
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 1200,
        defaultGoalSteps: 10000,
        updatedAtMillis: 500,
        note: 'Morning jog',
      );
      await service.applyRawBootSteps(
        rawBootSteps: 1000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      final sameDay = await service.applyRawBootSteps(
        rawBootSteps: 1500,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      expect(sameDay.sensorSteps, 500);
      expect(sameDay.manualSteps, 1200);
      expect(sameDay.totalSteps, 1700);
      expect(sameDay.note, 'Morning jog');
    });

    test('handles rollover when device also rebooted overnight', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 5000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 5800,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );

      // Overnight reboot drops raw counter to 90 on the next day.
      final nextDay = await service.applyRawBootSteps(
        rawBootSteps: 90,
        todayKey: '2026-12-16',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect(nextDay.dateKey, '2026-12-16');
      expect(nextDay.sensorSteps, 90);
      final prev = await repo.getRecord('2026-12-15');
      expect(prev?.sensorSteps, 800);
    });

    test('preserves historical goalSnapshot when finalizing previous day', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 100,
        todayKey: '2026-12-15',
        defaultGoalSteps: 8000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 400,
        todayKey: '2026-12-15',
        defaultGoalSteps: 8000,
        nowMillis: 2000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 500,
        todayKey: '2026-12-16',
        defaultGoalSteps: 12000,
        nowMillis: 3000,
      );
      final dec15 = await repo.getRecord('2026-12-15');
      final dec16 = await repo.getRecord('2026-12-16');
      expect(dec15?.goalSteps, 8000);
      expect(dec16?.goalSteps, 12000);
    });

    test('persists sensor steps across multi-day rollover gap without losing prior day', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 1000,
        todayKey: '2026-12-10',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 4200,
        todayKey: '2026-12-10',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      // App reopened 5 days later without reboot.
      final dec15 = await service.applyRawBootSteps(
        rawBootSteps: 5800,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect((await repo.getRecord('2026-12-10'))?.sensorSteps, 3200);
      expect(dec15.sensorSteps, 1600);
    });

    test('handles same-day reboot after prior manual steps without altering manual adjustment', () async {
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 1500,
        defaultGoalSteps: 10000,
        updatedAtMillis: 500,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 1000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 1800,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      final afterReboot = await service.applyRawBootSteps(
        rawBootSteps: 200,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect(afterReboot.sensorSteps, 1000);
      expect(afterReboot.manualSteps, 1500);
      expect(afterReboot.totalSteps, 2500);
    });

    test('handles backwards clock shift cleanly in repository checkpoint', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 2000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 2600,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      final shifted = await service.applyRawBootSteps(
        rawBootSteps: 2700,
        todayKey: '2026-12-14',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect(shifted.dateKey, '2026-12-14');
      expect(shifted.sensorSteps, 0);
      final cp = await repo.getSensorCheckpoint();
      expect(cp?.activeDateKey, '2026-12-14');
      expect(cp?.dayBaselineRawSteps, 2700);
    });

    test('duplicate rawBootSteps ticks are idempotent and preserve manual steps', () async {
      await repo.addManualSteps(
        dateKey: '2026-12-15',
        deltaSteps: 900,
        defaultGoalSteps: 10000,
        updatedAtMillis: 500,
        note: 'Track intervals',
      );
      await service.applyRawBootSteps(
        rawBootSteps: 1000,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 1600,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      final duplicate = await service.applyRawBootSteps(
        rawBootSteps: 1600,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      expect(duplicate.sensorSteps, 600);
      expect(duplicate.manualSteps, 900);
      expect(duplicate.totalSteps, 1500);
      expect(duplicate.note, 'Track intervals');
    });

    test('rollover after same-day reboot finalizes accumulated pre- and post-reboot steps', () async {
      await service.applyRawBootSteps(
        rawBootSteps: 2000,
        todayKey: '2026-12-14',
        defaultGoalSteps: 10000,
        nowMillis: 1000,
      );
      await service.applyRawBootSteps(
        rawBootSteps: 3200,
        todayKey: '2026-12-14',
        defaultGoalSteps: 10000,
        nowMillis: 2000,
      );
      // Mid-day reboot on Dec 14, then 500 steps post-reboot.
      await service.applyRawBootSteps(
        rawBootSteps: 500,
        todayKey: '2026-12-14',
        defaultGoalSteps: 10000,
        nowMillis: 3000,
      );
      // Midnight rollover to Dec 15 with +250 more steps.
      final dec15 = await service.applyRawBootSteps(
        rawBootSteps: 750,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        nowMillis: 4000,
      );
      final dec14 = await repo.getRecord('2026-12-14');
      expect(dec14?.sensorSteps, 1700);
      expect(dec15.sensorSteps, 250);
    });
  });
}
