import 'package:flutter/foundation.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';

/// Result of computing daily-goal streak metrics from persisted step records.
@immutable
class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.longestStreak,
    required this.todayGoalMet,
  });

  final int currentStreak;
  final int longestStreak;
  final bool todayGoalMet;

  static const StreakSummary empty = StreakSummary(
    currentStreak: 0,
    longestStreak: 0,
    todayGoalMet: false,
  );
}

/// Computes current and longest consecutive goal-met streaks.
///
/// If [todayKey] has not yet met its goal, the active streak from yesterday
/// remains intact until the day ends (grace window).
class StreakCalculator {
  const StreakCalculator._();

  static StreakSummary calculate({
    required Iterable<DailyStepRecord> records,
    required String todayKey,
  }) {
    final byDate = <String, DailyStepRecord>{};
    for (final record in records) {
      if (record.dateKey.compareTo(todayKey) <= 0) {
        byDate[record.dateKey] = record;
      }
    }

    if (byDate.isEmpty) {
      return StreakSummary.empty;
    }

    final todayRecord = byDate[todayKey];
    final todayMet = todayRecord?.goalMet ?? false;

    // Current streak: start at today if met, otherwise preserve yesterday's
    // streak until midnight.
    var cursor = todayMet ? todayKey : DateKey.addDays(todayKey, -1);
    var currentStreak = 0;
    while (true) {
      final rec = byDate[cursor];
      if (rec != null && rec.goalMet) {
        currentStreak++;
        cursor = DateKey.addDays(cursor, -1);
      } else {
        break;
      }
    }

    // Longest streak across all stored history.
    final sortedKeys = byDate.keys.toList()..sort();
    var longestStreak = 0;
    var runningStreak = 0;
    String? prevMetDate;

    for (final key in sortedKeys) {
      final rec = byDate[key]!;
      if (!rec.goalMet) {
        runningStreak = 0;
        prevMetDate = null;
        continue;
      }

      if (prevMetDate != null && DateKey.daysBetween(prevMetDate, key) == 1) {
        runningStreak++;
      } else {
        runningStreak = 1;
      }
      prevMetDate = key;
      if (runningStreak > longestStreak) {
        longestStreak = runningStreak;
      }
    }

    return StreakSummary(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      todayGoalMet: todayMet,
    );
  }
}
