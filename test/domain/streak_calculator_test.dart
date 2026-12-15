import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/domain/streak_calculator.dart';

DailyStepRecord _rec(
  String dateKey,
  int steps, {
  int manual = 0,
  int goal = 10000,
}) {
  return DailyStepRecord(
    dateKey: dateKey,
    sensorSteps: steps,
    manualSteps: manual,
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

    test('keeps active streak intact while today is not yet met or missing', () {
      final withPartialToday = StreakCalculator.calculate(
        records: [
          _rec('2026-12-12', 10500),
          _rec('2026-12-13', 11000),
          _rec('2026-12-14', 10000),
          _rec('2026-12-15', 3200),
        ],
        todayKey: '2026-12-15',
      );
      expect(withPartialToday.currentStreak, 3);
      expect(withPartialToday.longestStreak, 3);
      expect(withPartialToday.todayGoalMet, isFalse);

      final withMissingToday = StreakCalculator.calculate(
        records: [
          _rec('2026-12-13', 11000),
          _rec('2026-12-14', 10000),
        ],
        todayKey: '2026-12-15',
      );
      expect(withMissingToday.currentStreak, 2);
      expect(withMissingToday.todayGoalMet, isFalse);
    });

    test('increments current streak once today goal is met via sensor + manual', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-13', 11000),
          _rec('2026-12-14', 10000),
          _rec('2026-12-15', 7500, manual: 2500),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 3);
      expect(summary.longestStreak, 3);
      expect(summary.todayGoalMet, isTrue);
    });

    test('breaks current streak if yesterday was missed even if today is met', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-11', 12000),
          _rec('2026-12-12', 12000),
          _rec('2026-12-13', 12000),
          _rec('2026-12-14', 4500),
          _rec('2026-12-15', 10500),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 1);
      expect(summary.longestStreak, 3);
      expect(summary.todayGoalMet, isTrue);
    });

    test('handles missing calendar gaps and unsorted input properly', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-07', 10000),
          _rec('2026-12-02', 10000),
          _rec('2026-12-05', 10000),
          _rec('2026-12-01', 10000),
          _rec('2026-12-06', 10000),
          _rec('2026-12-04', 10000),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 0);
      expect(summary.longestStreak, 4);
    });

    test('computes multi-week streaks across month boundary accurately', () {
      final records = <DailyStepRecord>[];
      for (final key in DateKey.range('2026-11-20', '2026-12-15')) {
        records.add(_rec(key, 10200));
      }
      final summary = StreakCalculator.calculate(
        records: records,
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 26);
      expect(summary.longestStreak, 26);
    });

    test('ignores records with zero goal when calculating streaks', () {
      final summary = StreakCalculator.calculate(
        records: [_rec('2026-12-15', 5000, goal: 0)],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 0);
      expect(summary.longestStreak, 0);
      expect(summary.todayGoalMet, isFalse);
    });

    test('ignores records dated after todayKey when calculating current streak', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-14', 10000),
          _rec('2026-12-15', 10000),
          _rec('2026-12-16', 12000),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 2);
      expect(summary.longestStreak, 2);
      expect(summary.todayGoalMet, isTrue);
    });

    test('handles single-day historical streak without breaking when today is empty', () {
      final summary = StreakCalculator.calculate(
        records: [_rec('2026-12-14', 10500)],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 1);
      expect(summary.longestStreak, 1);
      expect(summary.todayGoalMet, isFalse);
    });

    test('resets current streak to zero when yesterday was missed and today is empty', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-12', 11000),
          _rec('2026-12-13', 11000),
          _rec('2026-12-14', 4000),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 0);
      expect(summary.longestStreak, 2);
    });

    test('computes streaks cleanly across leap-day Feb 29 and year-end Dec 31', () {
      final leapStreak = StreakCalculator.calculate(
        records: [
          _rec('2024-02-28', 10000),
          _rec('2024-02-29', 10000),
          _rec('2024-03-01', 10000),
        ],
        todayKey: '2024-03-01',
      );
      expect(leapStreak.currentStreak, 3);
      expect(leapStreak.longestStreak, 3);

      final nyStreak = StreakCalculator.calculate(
        records: [
          _rec('2025-12-30', 10000),
          _rec('2025-12-31', 10000),
          _rec('2026-01-01', 10000),
        ],
        todayKey: '2026-01-01',
      );
      expect(nyStreak.currentStreak, 3);
      expect(nyStreak.longestStreak, 3);
    });

    test('breaks streak when negative manual adjustment drops day below goal', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-13', 10500),
          _rec('2026-12-14', 10500, manual: -1000),
          _rec('2026-12-15', 10500),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 1);
      expect(summary.longestStreak, 1);
    });

    test('respects custom per-day lowered goal snapshots in streak evaluation', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-13', 5500, goal: 5000),
          _rec('2026-12-14', 5200, goal: 5000),
          _rec('2026-12-15', 6000, goal: 10000),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 2);
      expect(summary.longestStreak, 2);
      expect(summary.todayGoalMet, isFalse);
    });

    test('identifies longest historical streak across multiple separated islands', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-11-01', 10000),
          _rec('2026-11-02', 10000),
          _rec('2026-11-10', 10000),
          _rec('2026-11-11', 10000),
          _rec('2026-11-12', 10000),
          _rec('2026-11-13', 10000),
          _rec('2026-12-14', 10000),
          _rec('2026-12-15', 10000),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 2);
      expect(summary.longestStreak, 4);
    });

    test('returns 1-day streak when only today meets the goal', () {
      final summary = StreakCalculator.calculate(
        records: [_rec('2026-12-15', 10000)],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 1);
      expect(summary.longestStreak, 1);
      expect(summary.todayGoalMet, isTrue);
    });

    test('uses last record when duplicate dateKey entries appear in input', () {
      final summary = StreakCalculator.calculate(
        records: [
          _rec('2026-12-15', 2000),
          _rec('2026-12-15', 10500),
        ],
        todayKey: '2026-12-15',
      );
      expect(summary.currentStreak, 1);
      expect(summary.todayGoalMet, isTrue);
    });

    test('preserves multi-year streak across Dec 31 -> Jan 1 when today is in progress', () {
      final records = <DailyStepRecord>[
        for (final key in DateKey.range('2026-12-28', '2027-01-03'))
          _rec(key, 10000),
        _rec('2027-01-04', 2500),
      ];
      final summary = StreakCalculator.calculate(
        records: records,
        todayKey: '2027-01-04',
      );
      expect(summary.currentStreak, 7);
      expect(summary.longestStreak, 7);
      expect(summary.todayGoalMet, isFalse);
    });
  });
}
