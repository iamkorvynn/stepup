import 'package:flutter/foundation.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';

/// Comparison between the current 7-day window and the prior 7-day window.
@immutable
class WeeklyTrendComparison {
  const WeeklyTrendComparison({
    required this.currentWindowTotal,
    required this.previousWindowTotal,
    required this.hasComparison,
  });

  final int currentWindowTotal;
  final int previousWindowTotal;
  final bool hasComparison;

  int get deltaSteps => currentWindowTotal - previousWindowTotal;

  double? get percentChange {
    if (!hasComparison || previousWindowTotal <= 0) return null;
    return ((currentWindowTotal - previousWindowTotal) / previousWindowTotal) *
        100.0;
  }

  static const WeeklyTrendComparison empty = WeeklyTrendComparison(
    currentWindowTotal: 0,
    previousWindowTotal: 0,
    hasComparison: false,
  );
}

class WeeklyTrendCalculator {
  const WeeklyTrendCalculator._();

  static WeeklyTrendComparison compare({
    required Iterable<DailyStepRecord> records,
    required String endDateKey,
  }) {
    final currentKeys = DateKey.trailingDays(endDateKey, 7).toSet();
    final previousEnd = DateKey.addDays(endDateKey, -7);
    final previousKeys = DateKey.trailingDays(previousEnd, 7).toSet();

    var currentSum = 0;
    var previousSum = 0;
    var hasPreviousRecord = false;

    for (final rec in records) {
      if (currentKeys.contains(rec.dateKey)) {
        currentSum += rec.totalSteps;
      } else if (previousKeys.contains(rec.dateKey)) {
        previousSum += rec.totalSteps;
        if (rec.totalSteps > 0) {
          hasPreviousRecord = true;
        }
      }
    }

    if (currentSum == 0 && !hasPreviousRecord) {
      return WeeklyTrendComparison.empty;
    }

    return WeeklyTrendComparison(
      currentWindowTotal: currentSum,
      previousWindowTotal: previousSum,
      hasComparison: hasPreviousRecord,
    );
  }
}
