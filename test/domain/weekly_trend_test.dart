import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/weekly_trend.dart';

DailyStepRecord _rec(String dateKey, int sensor, [int manual = 0]) {
  return DailyStepRecord(
    dateKey: dateKey,
    sensorSteps: sensor,
    manualSteps: manual,
    goalSteps: 10000,
    updatedAtMillis: 1,
  );
}

void main() {
  group('WeeklyTrendCalculator empty & single-window cases', () {
    test('returns WeeklyTrendComparison.empty when records list is empty', () {
      final trend = WeeklyTrendCalculator.compare(
        records: const [],
        endDateKey: '2026-12-15',
      );
      expect(trend.currentWindowTotal, 0);
      expect(trend.previousWindowTotal, 0);
      expect(trend.hasComparison, isFalse);
      expect(trend.deltaSteps, 0);
      expect(trend.percentChange, isNull);
    });

    test('returns empty when only zero-step records exist', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [_rec('2026-12-15', 0), _rec('2026-12-08', 0)],
        endDateKey: '2026-12-15',
      );
      expect(trend.hasComparison, isFalse);
      expect(trend.currentWindowTotal, 0);
      expect(trend.percentChange, isNull);
    });

    test('sets hasComparison false when only current 7-day window has steps', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [_rec('2026-12-15', 7000), _rec('2026-12-10', 3000)],
        endDateKey: '2026-12-15',
      );
      expect(trend.currentWindowTotal, 10000);
      expect(trend.previousWindowTotal, 0);
      expect(trend.hasComparison, isFalse);
      expect(trend.deltaSteps, 10000);
      expect(trend.percentChange, isNull);
    });

    test('ignores records older than 14-day window or after endDateKey', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [
          _rec('2026-12-01', 9000), // day -14, outside prior 7d (Dec 2..8)
          _rec('2026-12-16', 8000), // future relative to endDateKey
          _rec('2026-12-15', 4000),
        ],
        endDateKey: '2026-12-15',
      );
      expect(trend.currentWindowTotal, 4000);
      expect(trend.previousWindowTotal, 0);
      expect(trend.hasComparison, isFalse);
    });
  });
}
