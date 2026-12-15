import 'package:flutter/foundation.dart';

/// Persisted pedometer baseline state used to translate cumulative since-boot
/// hardware readings into accurate per-day step counts across reboots and
/// midnight rollovers.
@immutable
class SensorCheckpoint {
  const SensorCheckpoint({
    required this.activeDateKey,
    this.lastRawBootSteps,
    this.dayBaselineRawSteps,
    this.accumulatedBeforeReset = 0,
    this.updatedAtMillis = 0,
  });

  final String activeDateKey;
  final int? lastRawBootSteps;
  final int? dayBaselineRawSteps;
  final int accumulatedBeforeReset;
  final int updatedAtMillis;

  int get currentDaySensorSteps {
    if (lastRawBootSteps == null || dayBaselineRawSteps == null) {
      return accumulatedBeforeReset < 0 ? 0 : accumulatedBeforeReset;
    }
    final delta = lastRawBootSteps! - dayBaselineRawSteps!;
    final total = accumulatedBeforeReset + (delta < 0 ? 0 : delta);
    return total < 0 ? 0 : total;
  }

  SensorCheckpoint copyWith({
    String? activeDateKey,
    int? lastRawBootSteps,
    bool clearLastRaw = false,
    int? dayBaselineRawSteps,
    bool clearBaseline = false,
    int? accumulatedBeforeReset,
    int? updatedAtMillis,
  }) {
    return SensorCheckpoint(
      activeDateKey: activeDateKey ?? this.activeDateKey,
      lastRawBootSteps:
          clearLastRaw ? null : (lastRawBootSteps ?? this.lastRawBootSteps),
      dayBaselineRawSteps: clearBaseline
          ? null
          : (dayBaselineRawSteps ?? this.dayBaselineRawSteps),
      accumulatedBeforeReset:
          accumulatedBeforeReset ?? this.accumulatedBeforeReset,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  Map<String, Object?> toMap() => {
        'id': 1,
        'active_date_key': activeDateKey,
        'last_raw_boot_steps': lastRawBootSteps,
        'day_baseline_raw_steps': dayBaselineRawSteps,
        'accumulated_before_reset': accumulatedBeforeReset,
        'updated_at': updatedAtMillis,
      };

  factory SensorCheckpoint.fromMap(Map<String, Object?> map) {
    return SensorCheckpoint(
      activeDateKey: map['active_date_key'] as String,
      lastRawBootSteps: (map['last_raw_boot_steps'] as num?)?.toInt(),
      dayBaselineRawSteps: (map['day_baseline_raw_steps'] as num?)?.toInt(),
      accumulatedBeforeReset:
          (map['accumulated_before_reset'] as num?)?.toInt() ?? 0,
      updatedAtMillis: (map['updated_at'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SensorCheckpoint &&
        other.activeDateKey == activeDateKey &&
        other.lastRawBootSteps == lastRawBootSteps &&
        other.dayBaselineRawSteps == dayBaselineRawSteps &&
        other.accumulatedBeforeReset == accumulatedBeforeReset &&
        other.updatedAtMillis == updatedAtMillis;
  }

  @override
  int get hashCode => Object.hash(
        activeDateKey,
        lastRawBootSteps,
        dayBaselineRawSteps,
        accumulatedBeforeReset,
        updatedAtMillis,
      );
}
