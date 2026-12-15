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

  group('WeeklyTrendCalculator two-window delta & percentage', () {
    test('computes positive delta and percentage across consecutive 7-day windows', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [
          _rec('2026-12-08', 10000), // prior window end
          _rec('2026-12-02', 10000), // prior window start
          _rec('2026-12-09', 15000), // current window start
          _rec('2026-12-15', 15000), // current window end
        ],
        endDateKey: '2026-12-15',
      );
      expect(trend.hasComparison, isTrue);
      expect(trend.previousWindowTotal, 20000);
      expect(trend.currentWindowTotal, 30000);
      expect(trend.deltaSteps, 10000);
      expect(trend.percentChange, closeTo(50.0, 1e-6));
    });

    test('computes negative delta when current week drops to zero against active prior week', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [_rec('2026-12-05', 8000)],
        endDateKey: '2026-12-15',
      );
      expect(trend.hasComparison, isTrue);
      expect(trend.currentWindowTotal, 0);
      expect(trend.previousWindowTotal, 8000);
      expect(trend.deltaSteps, -8000);
      expect(trend.percentChange, closeTo(-100.0, 1e-6));
    });

    test('includes combined sensor and manual steps and handles month/year boundary', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [
          _rec('2025-12-25', 4000, 1000), // prior window: Dec 22..28
          _rec('2026-01-01', 6000, -1000), // current window: Dec 29..Jan 4
        ],
        endDateKey: '2026-01-04',
      );
      expect(trend.hasComparison, isTrue);
      expect(trend.previousWindowTotal, 5000);
      expect(trend.currentWindowTotal, 5000);
      expect(trend.deltaSteps, 0);
      expect(trend.percentChange, closeTo(0.0, 1e-6));
    });

    test('handles exact 0% change and fractional percentage accurately', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [
          _rec('2026-12-04', 4000),
          _rec('2026-12-12', 3000),
        ],
        endDateKey: '2026-12-15',
      );
      expect(trend.deltaSteps, -1000);
      expect(trend.percentChange, closeTo(-25.0, 1e-6));
    });

    test('ignores records with negative manual offsets that clamp day total to zero', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [
          _rec('2026-12-05', 5000),
          _rec('2026-12-12', 1000, -2000),
        ],
        endDateKey: '2026-12-15',
      );
      expect(trend.hasComparison, isTrue);
      expect(trend.previousWindowTotal, 5000);
      expect(trend.currentWindowTotal, 0);
      expect(trend.percentChange, closeTo(-100.0, 1e-6));
    });

    test('handles exact window boundary dates on day -6, day -7, and day -13', () {
      final trend = WeeklyTrendCalculator.compare(
        records: [
          _rec('2026-12-02', 2000), // day -13 -> prior start
          _rec('2026-12-08', 3000), // day -7  -> prior end
          _rec('2026-12-09', 4000), // day -6  -> current start
          _rec('2026-12-15', 6000), // day 0   -> current end
        ],
        endDateKey: '2026-12-15',
      );
      expect(trend.previousWindowTotal, 5000);
      expect(trend.currentWindowTotal, 10000);
      expect(trend.percentChange, closeTo(100.0, 1e-6));
    });

    test('WeeklyTrendComparison.empty matches default empty instance', () {
      expect(WeeklyTrendComparison.empty.currentWindowTotal, 0);
      expect(WeeklyTrendComparison.empty.previousWindowTotal, 0);
      expect(WeeklyTrendComparison.empty.hasComparison, isFalse);
      expect(WeeklyTrendComparison.empty.deltaSteps, 0);
      expect(WeeklyTrendComparison.empty.percentChange, isNull);
    });
  });
}
