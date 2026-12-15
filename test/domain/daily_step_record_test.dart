import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/daily_step_record.dart';

void main() {
  group('DailyStepRecord', () {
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

    test('tracks goal reached and surplus when exceeding goal', () {
      const record = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 9500,
        manualSteps: 2000,
        goalSteps: 10000,
        updatedAtMillis: 1000,
      );
      expect(record.totalSteps, 11500);
      expect(record.goalMet, isTrue);
      expect(record.remainingSteps, 0);
      expect(record.surplusSteps, 1500);
      expect(record.progressRatio, 1.0);
      expect(record.uncappedProgressRatio, closeTo(1.15, 1e-6));
    });

    test('handles zero goal without division by zero', () {
      const record = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 500,
        goalSteps: 0,
        updatedAtMillis: 1000,
      );
      expect(record.goalMet, isFalse);
      expect(record.progressRatio, 0.0);
      expect(record.uncappedProgressRatio, 0.0);
      expect(record.remainingSteps, 0);
      expect(record.surplusSteps, 0);
    });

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
    });
  });
}
