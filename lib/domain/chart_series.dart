import 'package:flutter/foundation.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';

enum ChartRange {
  week,
  month;

  int get dayCount => switch (this) {
        ChartRange.week => 7,
        ChartRange.month => 30,
      };

  String get label => switch (this) {
        ChartRange.week => '7 Days',
        ChartRange.month => '30 Days',
      };
}

@immutable
class ChartBarPoint {
  const ChartBarPoint({
    required this.dateKey,
    required this.steps,
    required this.goalSteps,
    required this.goalMet,
    required this.isToday,
    required this.hasRecord,
  });

  final String dateKey;
  final int steps;
  final int goalSteps;
  final bool goalMet;
  final bool isToday;
  final bool hasRecord;
}

@immutable
class ChartSeries {
  const ChartSeries({
    required this.range,
    required this.points,
    required this.maxY,
    required this.goalLine,
    required this.startDateKey,
    required this.endDateKey,
  });

  final ChartRange range;
  final List<ChartBarPoint> points;
  final int maxY;
  final int goalLine;
  final String startDateKey;
  final String endDateKey;

  bool get hasAnySteps => points.any((p) => p.steps > 0);
}

class ChartSeriesBuilder {
  const ChartSeriesBuilder._();

  /// Builds a chronological bar chart series for [range] ending on
  /// `todayKey - windowOffset * range.dayCount`.
  static ChartSeries build({
    required ChartRange range,
    required String todayKey,
    required int defaultGoalSteps,
    required Iterable<DailyStepRecord> records,
    int windowOffset = 0,
  }) {
    final safeOffset = windowOffset < 0 ? 0 : windowOffset;
    final endKey = DateKey.addDays(todayKey, -(safeOffset * range.dayCount));
    final keys = DateKey.trailingDays(endKey, range.dayCount);

    final byDate = <String, DailyStepRecord>{};
    for (final rec in records) {
      byDate[rec.dateKey] = rec;
    }

    var peak = defaultGoalSteps > 0 ? defaultGoalSteps : 1000;
    final points = <ChartBarPoint>[];

    for (final key in keys) {
      final rec = byDate[key];
      final steps = rec?.totalSteps ?? 0;
      final goal = rec?.goalSteps ?? defaultGoalSteps;
      if (steps > peak) peak = steps;
      if (goal > peak) peak = goal;
      points.add(
        ChartBarPoint(
          dateKey: key,
          steps: steps,
          goalSteps: goal,
          goalMet: rec?.goalMet ?? false,
          isToday: key == todayKey,
          hasRecord: rec != null,
        ),
      );
    }

    // Add ~15% headroom above the highest bar/goal line rounded cleanly.
    final rawMax = (peak * 1.15).ceil();
    final step = rawMax >= 10000 ? 1000 : 500;
    final roundedMax = ((rawMax + step - 1) ~/ step) * step;

    return ChartSeries(
      range: range,
      points: points,
      maxY: roundedMax < 1000 ? 1000 : roundedMax,
      goalLine: defaultGoalSteps,
      startDateKey: keys.first,
      endDateKey: keys.last,
    );
  }
}
