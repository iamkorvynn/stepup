import 'dart:convert';

import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/step_math.dart';
import 'package:stepup/domain/user_settings.dart';

/// Formats local step history and settings into portable JSON or CSV text.
class ExportFormatter {
  const ExportFormatter._();

  static String toJson({
    required List<DailyStepRecord> records,
    required UserSettings settings,
    required DateTime exportedAt,
  }) {
    final sorted = List<DailyStepRecord>.from(records)
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    final payload = <String, Object?>{
      'app': 'StepUp',
      'schemaVersion': 1,
      'exportedAt': exportedAt.toIso8601String(),
      'settings': settings.toJson(),
      'records': sorted
          .map(
            (r) => {
              'date': r.dateKey,
              'sensorSteps': r.safeSensorSteps,
              'manualSteps': r.manualSteps,
              'totalSteps': r.totalSteps,
              'goalSteps': r.goalSteps,
              'goalMet': r.goalMet,
              'distanceMeters': double.parse(
                StepMath.distanceMeters(
                  steps: r.totalSteps,
                  strideLengthMeters: settings.strideLengthMeters,
                ).toStringAsFixed(2),
              ),
              'caloriesKcal': double.parse(
                StepMath.caloriesBurned(
                  steps: r.totalSteps,
                  strideLengthMeters: settings.strideLengthMeters,
                  weightKg: settings.weightKg,
                ).toStringAsFixed(1),
              ),
              if (r.note != null && r.note!.isNotEmpty) 'note': r.note,
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static String toCsv({
    required List<DailyStepRecord> records,
    required UserSettings settings,
  }) {
    final sorted = List<DailyStepRecord>.from(records)
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    final buffer = StringBuffer()
      ..writeln(
        'date,sensor_steps,manual_steps,total_steps,goal_steps,goal_met,distance_m,calories_kcal,note',
      );

    for (final r in sorted) {
      final distance = StepMath.distanceMeters(
        steps: r.totalSteps,
        strideLengthMeters: settings.strideLengthMeters,
      ).toStringAsFixed(2);
      final calories = StepMath.caloriesBurned(
        steps: r.totalSteps,
        strideLengthMeters: settings.strideLengthMeters,
        weightKg: settings.weightKg,
      ).toStringAsFixed(1);
      final escapedNote = _escapeCsv(r.note ?? '');
      buffer.writeln(
        '${r.dateKey},${r.safeSensorSteps},${r.manualSteps},${r.totalSteps},'
        '${r.goalSteps},${r.goalMet},$distance,$calories,$escapedNote',
      );
    }

    return buffer.toString();
  }

  static String _escapeCsv(String value) {
    if (value.isEmpty) return '';
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final doubled = value.replaceAll('"', '""');
    return '"$doubled"';
  }
}
