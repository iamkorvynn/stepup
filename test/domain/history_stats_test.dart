import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/history_stats.dart';

DailyStepRecord _rec(
  String dateKey,
  int sensor, {
  int manual = 0,
  int goal = 10000,
}) {
  return DailyStepRecord(
    dateKey: dateKey,
    sensorSteps: sensor,
    manualSteps: manual,
    goalSteps: goal,
    updatedAtMillis: 1000,
  );
}

void main() {
  group('HistoryStats', () {
    test('returns empty stats when records are empty or all zero', () {
      expect(HistoryStats.fromRecords(const []), HistoryStats.empty);
      expect(
        HistoryStats.fromRecords([_rec('2026-12-15', 0)]),
        HistoryStats.empty,
      );
    });

    test('computes single-day stats cleanly', () {
      final stats = HistoryStats.fromRecords([_rec('2026-12-15', 8400)]);
      expect(stats.totalSteps, 8400);
      expect(stats.dailyAverage, 8400);
      expect(stats.bestDaySteps, 8400);
      expect(stats.bestDayKey, '2026-12-15');
      expect(stats.goalsMetCount, 0);
      expect(stats.activeDaysCount, 1);
    });

    test('computes total, average over active days, best day, and goals met', () {
      final stats = HistoryStats.fromRecords([
        _rec('2026-12-12', 8000, manual: 2500),
        _rec('2026-12-13', 6000),
        _rec('2026-12-14', 12000),
        _rec('2026-12-15', 0),
      ]);

      expect(stats.totalSteps, 28500);
      expect(stats.activeDaysCount, 3);
      expect(stats.dailyAverage, 9500);
      expect(stats.bestDaySteps, 12000);
      expect(stats.bestDayKey, '2026-12-14');
      expect(stats.goalsMetCount, 2);
    });

    test('supports custom per-day goal snapshots when counting goals met', () {
      final stats = HistoryStats.fromRecords([
        _rec('2026-12-13', 6500, goal: 6000),
        _rec('2026-12-14', 9500, goal: 10000),
      ]);
      expect(stats.goalsMetCount, 1);
      expect(stats.bestDayKey, '2026-12-14');
    });

    test('supports averaging over full window when requested', () {
      final stats = HistoryStats.fromRecords(
        [
          _rec('2026-12-14', 7000),
          _rec('2026-12-15', 7000),
        ],
        windowDayCount: 7,
        averageOverActiveDaysOnly: false,
      );
      expect(stats.totalSteps, 14000);
      expect(stats.dailyAverage, 2000);
    });

    test('ignores zero-step records when computing activeDays and dailyAverage', () {
      final stats = HistoryStats.fromRecords([
        _rec('2026-12-13', 0),
        _rec('2026-12-14', 6000),
        _rec('2026-12-15', 8000),
      ]);
      expect(stats.activeDaysCount, 2);
      expect(stats.totalSteps, 14000);
      expect(stats.dailyAverage, 7000);
      expect(stats.bestDayKey, '2026-12-15');
    });

    test('handles empty record list cleanly with null bestDayKey', () {
      final stats = HistoryStats.fromRecords(const []);
      expect(stats.totalSteps, 0);
      expect(stats.activeDaysCount, 0);
      expect(stats.dailyAverage, 0);
      expect(stats.bestDaySteps, 0);
      expect(stats.bestDayKey, isNull);
      expect(stats.goalsMetCount, 0);
    });

    test('ties on bestDaySteps select the first encountered or deterministic best day', () {
      final stats = HistoryStats.fromRecords([
        _rec('2026-12-13', 10000),
        _rec('2026-12-14', 10000),
      ]);
      expect(stats.bestDaySteps, 10000);
      expect(stats.bestDayKey, isNotNull);
      expect(stats.goalsMetCount, 2);
    });

    test('includes combined sensor and manual steps in totals and averages', () {
      final stats = HistoryStats.fromRecords([
        _rec('2026-12-14', 4000, manual: 6000),
        _rec('2026-12-15', 7000, manual: -1000),
      ]);
      expect(stats.totalSteps, 16000);
      expect(stats.dailyAverage, 8000);
      expect(stats.bestDaySteps, 10000);
      expect(stats.goalsMetCount, 1);
    });

    test('handles averageOverActiveDaysOnly false with zero windowDayCount safely', () {
      final stats = HistoryStats.fromRecords(
        [_rec('2026-12-15', 5000)],
        windowDayCount: 0,
        averageOverActiveDaysOnly: false,
      );
      expect(stats.totalSteps, 5000);
      expect(stats.dailyAverage, 5000);
    });

    test('equality and hashCode compare all HistoryStats fields', () {
      const a = HistoryStats(
        totalSteps: 10000,
        dailyAverage: 5000,
        bestDaySteps: 6000,
        bestDayKey: '2026-12-15',
        goalsMetCount: 1,
        activeDaysCount: 2,
      );
      const b = HistoryStats(
        totalSteps: 10000,
        dailyAverage: 5000,
        bestDaySteps: 6000,
        bestDayKey: '2026-12-15',
        goalsMetCount: 1,
        activeDaysCount: 2,
      );
      const c = HistoryStats(
        totalSteps: 12000,
        dailyAverage: 6000,
        bestDaySteps: 6000,
        bestDayKey: '2026-12-15',
        goalsMetCount: 1,
        activeDaysCount: 2,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });

    test('ignores records whose negative manual offsets clamp total to zero', () {
      final stats = HistoryStats.fromRecords([
        _rec('2026-12-14', 1000, manual: -1500),
        _rec('2026-12-15', 4000),
      ]);
      expect(stats.activeDaysCount, 1);
      expect(stats.totalSteps, 4000);
      expect(stats.dailyAverage, 4000);
    });
  });
}
