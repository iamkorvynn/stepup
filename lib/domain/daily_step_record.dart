import 'package:flutter/foundation.dart';

/// Persisted step count record for a single local calendar date (`YYYY-MM-DD`).
///
/// Sensor + manual combination rule:
/// - [sensorSteps] stores non-negative steps derived from the device pedometer.
/// - [manualSteps] stores manual adjustments separately from sensor counts.
///   Adding steps increments [manualSteps]; setting an exact day total sets
///   `manualSteps = targetTotal - sensorSteps` so both sources combine
///   coherently without corrupting raw sensor readings.
/// - [totalSteps] equals `(sensorSteps + manualSteps)` clamped at `0`.
@immutable
class DailyStepRecord {
  const DailyStepRecord({
    required this.dateKey,
    this.sensorSteps = 0,
    this.manualSteps = 0,
    required this.goalSteps,
    this.note,
    required this.updatedAtMillis,
  });

  final String dateKey;
  final int sensorSteps;
  final int manualSteps;
  final int goalSteps;
  final String? note;
  final int updatedAtMillis;

  int get safeSensorSteps => sensorSteps < 0 ? 0 : sensorSteps;

  int get totalSteps {
    final sum = safeSensorSteps + manualSteps;
    return sum < 0 ? 0 : sum;
  }

  bool get goalMet => goalSteps > 0 && totalSteps >= goalSteps;

  int get remainingSteps {
    if (goalSteps <= 0) return 0;
    final diff = goalSteps - totalSteps;
    return diff > 0 ? diff : 0;
  }

  int get surplusSteps {
    if (goalSteps <= 0) return 0;
    final diff = totalSteps - goalSteps;
    return diff > 0 ? diff : 0;
  }

  double get progressRatio {
    if (goalSteps <= 0) return 0.0;
    return (totalSteps / goalSteps).clamp(0.0, 1.0);
  }

  double get uncappedProgressRatio {
    if (goalSteps <= 0) return 0.0;
    return totalSteps / goalSteps;
  }

  bool get hasAnyActivity => totalSteps > 0 || safeSensorSteps > 0 || manualSteps != 0;

  DailyStepRecord copyWith({
    String? dateKey,
    int? sensorSteps,
    int? manualSteps,
    int? goalSteps,
    String? note,
    bool clearNote = false,
    int? updatedAtMillis,
  }) {
    return DailyStepRecord(
      dateKey: dateKey ?? this.dateKey,
      sensorSteps: sensorSteps ?? this.sensorSteps,
      manualSteps: manualSteps ?? this.manualSteps,
      goalSteps: goalSteps ?? this.goalSteps,
      note: clearNote ? null : (note ?? this.note),
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  Map<String, Object?> toMap() => {
        'date_key': dateKey,
        'sensor_steps': safeSensorSteps,
        'manual_steps': manualSteps,
        'goal_steps': goalSteps,
        'note': note,
        'updated_at': updatedAtMillis,
      };

  factory DailyStepRecord.fromMap(Map<String, Object?> map) {
    return DailyStepRecord(
      dateKey: map['date_key'] as String,
      sensorSteps: (map['sensor_steps'] as num?)?.toInt() ?? 0,
      manualSteps: (map['manual_steps'] as num?)?.toInt() ?? 0,
      goalSteps: (map['goal_steps'] as num?)?.toInt() ?? 10000,
      note: map['note'] as String?,
      updatedAtMillis: (map['updated_at'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DailyStepRecord &&
        other.dateKey == dateKey &&
        other.sensorSteps == sensorSteps &&
        other.manualSteps == manualSteps &&
        other.goalSteps == goalSteps &&
        other.note == note &&
        other.updatedAtMillis == updatedAtMillis;
  }

  @override
  int get hashCode => Object.hash(
        dateKey,
        sensorSteps,
        manualSteps,
        goalSteps,
        note,
        updatedAtMillis,
      );
}
