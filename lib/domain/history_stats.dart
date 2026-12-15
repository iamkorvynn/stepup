import 'package:flutter/foundation.dart';
import 'package:stepup/domain/daily_step_record.dart';

/// Aggregated statistics for a window of step records.
@immutable
class HistoryStats {
  const HistoryStats({
    required this.totalSteps,
    required this.dailyAverage,
    required this.bestDaySteps,
    required this.bestDayKey,
    required this.goalsMetCount,
    required this.activeDaysCount,
  });

  final int totalSteps;
  final int dailyAverage;
  final int bestDaySteps;
  final String? bestDayKey;
  final int goalsMetCount;
  final int activeDaysCount;

  static const HistoryStats empty = HistoryStats(
    totalSteps: 0,
    dailyAverage: 0,
    bestDaySteps: 0,
    bestDayKey: null,
    goalsMetCount: 0,
    activeDaysCount: 0,
  );

  /// Computes summary statistics across [records].
  ///
  /// When [windowDayCount] is provided and positive, [dailyAverage] divides by
  /// [activeDaysCount] when [averageOverActiveDaysOnly] is `true`, or over the
  /// full window otherwise. By default, divides by active logged days so empty
  /// days before a user started using the app do not drag down their average.
  static HistoryStats fromRecords(
    Iterable<DailyStepRecord> records, {
    int? windowDayCount,
    bool averageOverActiveDaysOnly = true,
  }) {
    var total = 0;
    var bestSteps = 0;
    String? bestKey;
    var goalsMet = 0;
    var activeDays = 0;

    for (final rec in records) {
      final steps = rec.totalSteps;
      if (steps > 0) {
        activeDays++;
      }
      total += steps;
      if (steps > bestSteps) {
        bestSteps = steps;
        bestKey = rec.dateKey;
      }
      if (rec.goalMet) {
        goalsMet++;
      }
    }

    if (total == 0 && activeDays == 0) {
      return HistoryStats.empty;
    }

    final denominator = averageOverActiveDaysOnly
        ? (activeDays > 0 ? activeDays : 1)
        : ((windowDayCount != null && windowDayCount > 0)
            ? windowDayCount
            : (activeDays > 0 ? activeDays : 1));

    return HistoryStats(
      totalSteps: total,
      dailyAverage: (total / denominator).round(),
      bestDaySteps: bestSteps,
      bestDayKey: bestKey,
      goalsMetCount: goalsMet,
      activeDaysCount: activeDays,
    );
  }
}
