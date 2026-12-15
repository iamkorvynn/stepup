import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/history_stats.dart';

DailyStepRecord _rec(String dateKey, int sensor, {int manual = 0, int goal = 10000}) {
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

    test('computes total, average over active days, best day, and goals met', () {
      final stats = HistoryStats.fromRecords([
        _rec('2026-12-12', 8000, manual: 2500), // 10500 (goal met)
        _rec('2026-12-13', 6000), // 6000
        _rec('2026-12-14', 12000), // 12000 (best, goal met)
        _rec('2026-12-15', 0), // inactive day
      ]);

      expect(stats.totalSteps, 28500);
      expect(stats.activeDaysCount, 3);
      expect(stats.dailyAverage, 9500);
      expect(stats.bestDaySteps, 12000);
      expect(stats.bestDayKey, '2026-12-14');
      expect(stats.goalsMetCount, 2);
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
  });
}
