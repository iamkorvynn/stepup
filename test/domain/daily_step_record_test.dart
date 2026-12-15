import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/daily_step_record.dart';

void main() {
  group('DailyStepRecord calculations', () {
    test('combines sensor and manual steps coherently', () {
      const record = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 4200,
        manualSteps: 1800,
        goalSteps: 10000,
        updatedAtMillis: 1000,
      );
      expect(record.totalSteps, 6000);
      expect(record.goalMet, isFalse);
      expect(record.remainingSteps, 4000);
      expect(record.surplusSteps, 0);
      expect(record.progressRatio, closeTo(0.6, 1e-6));
      expect(record.hasAnyActivity, isTrue);
    });

    test('supports negative manual adjustment when setting total below sensor', () {
      const record = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 5000,
        manualSteps: -1500,
        goalSteps: 10000,
        updatedAtMillis: 1000,
      );
      expect(record.safeSensorSteps, 5000);
      expect(record.totalSteps, 3500);
      expect(record.remainingSteps, 6500);
    });

    test('clamps negative totals and negative sensor steps safely', () {
      const record = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: -100,
        manualSteps: -50,
        goalSteps: 10000,
        updatedAtMillis: 1000,
      );
      expect(record.safeSensorSteps, 0);
      expect(record.totalSteps, 0);
    });

    test('detects goalMet at exact boundary and one step below', () {
      const almost = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 9999,
        goalSteps: 10000,
        updatedAtMillis: 1000,
      );
      expect(almost.goalMet, isFalse);
      expect(almost.remainingSteps, 1);

      final exact = almost.copyWith(manualSteps: 1);
      expect(exact.goalMet, isTrue);
      expect(exact.remainingSteps, 0);
      expect(exact.surplusSteps, 0);
      expect(exact.progressRatio, 1.0);
    });

    test('tracks surplus when exceeding goal', () {
      const record = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 9500,
        manualSteps: 2000,
        goalSteps: 10000,
        updatedAtMillis: 1000,
      );
      expect(record.totalSteps, 11500);
      expect(record.goalMet, isTrue);
      expect(record.surplusSteps, 1500);
      expect(record.progressRatio, 1.0);
      expect(record.uncappedProgressRatio, closeTo(1.15, 1e-6));
    });

    test('handles zero goal and empty zero-step record safely', () {
      const zeroGoal = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 500,
        goalSteps: 0,
        updatedAtMillis: 1000,
      );
      expect(zeroGoal.goalMet, isFalse);
      expect(zeroGoal.progressRatio, 0.0);
      expect(zeroGoal.uncappedProgressRatio, 0.0);
      expect(zeroGoal.remainingSteps, 0);
      expect(zeroGoal.surplusSteps, 0);

      const empty = DailyStepRecord(
        dateKey: '2026-12-15',
        goalSteps: 10000,
        updatedAtMillis: 0,
      );
      expect(empty.hasAnyActivity, isFalse);
    });
  });

  group('DailyStepRecord mapping & equality', () {
    test('toMap and fromMap round-trip including note clearing', () {
      const original = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 3000,
        manualSteps: 500,
        goalSteps: 8000,
        note: 'Evening park loop',
        updatedAtMillis: 123456,
      );
      final mapped = DailyStepRecord.fromMap(original.toMap());
      expect(mapped, original);
      expect(mapped.hashCode, original.hashCode);

      final cleared = original.copyWith(clearNote: true);
      expect(cleared.note, isNull);
      expect(cleared == original, isFalse);
    });

    test('fromMap handles missing nullable fields and negative sensor values cleanly', () {
      final restored = DailyStepRecord.fromMap({
        'date_key': '2026-12-15',
        'sensor_steps': -40,
        'manual_steps': 250,
        'goal_steps': 10000,
      });
      expect(restored.safeSensorSteps, 0);
      expect(restored.totalSteps, 250);
      expect(restored.note, isNull);
      expect(restored.updatedAtMillis, 0);
    });

    test('hasAnyActivity is true when only manualSteps is non-zero or negative', () {
      const manualOnly = DailyStepRecord(
        dateKey: '2026-12-15',
        manualSteps: 400,
        goalSteps: 10000,
        updatedAtMillis: 10,
      );
      expect(manualOnly.hasAnyActivity, isTrue);

      const negManual = DailyStepRecord(
        dateKey: '2026-12-15',
        manualSteps: -200,
        goalSteps: 10000,
        updatedAtMillis: 10,
      );
      expect(negManual.hasAnyActivity, isTrue);
      expect(negManual.totalSteps, 0);
    });

    test('copyWith updates sensor, manual, goal, note, and updatedAtMillis independently', () {
      const base = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 1000,
        manualSteps: 500,
        goalSteps: 8000,
        note: 'Morning',
        updatedAtMillis: 1,
      );
      final updated = base.copyWith(
        sensorSteps: 2500,
        manualSteps: 750,
        goalSteps: 12000,
        note: 'Evening',
        updatedAtMillis: 2,
      );
      expect(updated.dateKey, '2026-12-15');
      expect(updated.sensorSteps, 2500);
      expect(updated.manualSteps, 750);
      expect(updated.goalSteps, 12000);
      expect(updated.note, 'Evening');
      expect(updated.updatedAtMillis, 2);
      expect(updated.totalSteps, 3250);
    });

    test('equality distinguishes dateKey, sensorSteps, manualSteps, goalSteps, and note', () {
      const base = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 1000,
        manualSteps: 200,
        goalSteps: 10000,
        note: 'Walk',
        updatedAtMillis: 5,
      );
      expect(base == base.copyWith(dateKey: '2026-12-14'), isFalse);
      expect(base == base.copyWith(sensorSteps: 1001), isFalse);
      expect(base == base.copyWith(manualSteps: 201), isFalse);
      expect(base == base.copyWith(goalSteps: 9000), isFalse);
      expect(base == base.copyWith(note: 'Run'), isFalse);
    });

    test('uncappedProgressRatio exceeds 1.0 proportionally for surplus days', () {
      const doubleGoal = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 20000,
        goalSteps: 10000,
        updatedAtMillis: 10,
      );
      expect(doubleGoal.progressRatio, 1.0);
      expect(doubleGoal.uncappedProgressRatio, closeTo(2.0, 1e-6));
      expect(doubleGoal.surplusSteps, 10000);
      expect(doubleGoal.remainingSteps, 0);
    });

    test('handles negative goalSteps safely as zero target', () {
      const negGoal = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 1500,
        goalSteps: -500,
        updatedAtMillis: 10,
      );
      expect(negGoal.goalMet, isFalse);
      expect(negGoal.progressRatio, 0.0);
      expect(negGoal.uncappedProgressRatio, 0.0);
      expect(negGoal.remainingSteps, 0);
      expect(negGoal.surplusSteps, 0);
    });
  });
}
