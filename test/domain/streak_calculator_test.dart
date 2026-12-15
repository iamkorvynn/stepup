import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/streak_calculator.dart';

DailyStepRecord _rec(String dateKey, int steps, {int goal = 10000}) {
  return DailyStepRecord(
    dateKey: dateKey,
    sensorSteps: steps,
    goalSteps: goal,
    updatedAtMillis: 1000,
  );
}

void main() {
  group('StreakCalculator', () {
    test('returns empty summary when there are no records', () {
      final summary = StreakCalculator.calculate(
        records: const [],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 0);
      expect(summary.longestStreak, 0);
      expect(summary.todayGoalMet, isFalse);
    });

    test('keeps active streak intact while today is not yet met', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-12', 10500),
          _rec('2026-12-13', 11000),
          _rec('2026-12-14', 10000),
          _rec('2026-12-15', 3200),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 3);
      expect(summary.longestStreak, 3);
      expect(summary.todayGoalMet, isFalse);
    });

    test('increments current streak once today goal is met', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-13', 11000),
          _rec('2026-12-14', 10000),
          _rec('2026-12-15', 10000),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 3);
      expect(summary.longestStreak, 3);
      expect(summary.todayGoalMet, isTrue);
    });

    test('breaks current streak if yesterday was missed even if today is not met', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-11', 12000),
          _rec('2026-12-12', 12000),
          _rec('2026-12-13', 12000),
          _rec('2026-12-14', 4500),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 0);
      expect(summary.longestStreak, 3);
    });

    test('handles missing calendar gaps properly when computing longest streak', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-01', 10000),
          _rec('2026-12-02', 10000),
          // 2026-12-03 missing
          _rec('2026-12-04', 10000),
          _rec('2026-12-05', 10000),
          _rec('2026-12-06', 10000),
          _rec('2026-12-07', 10000),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 0);
      expect(summary.longestStreak, 4);
    });
  });
}
