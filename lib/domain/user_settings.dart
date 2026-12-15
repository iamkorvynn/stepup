import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/unit_system.dart';

/// Persisted user preferences for StepUp.
@immutable
class UserSettings {
  const UserSettings({
    this.dailyStepGoal = defaultDailyStepGoal,
    this.strideLengthMeters = defaultStrideLengthMeters,
    this.weightKg = defaultWeightKg,
    this.unitSystem = UnitSystem.metric,
    this.themeMode = ThemeMode.system,
    this.reminderEnabled = false,
    this.reminderHour = defaultReminderHour,
    this.reminderMinute = defaultReminderMinute,
    this.eveningNudgeEnabled = false,
    this.eveningNudgeHour = defaultEveningNudgeHour,
    this.eveningNudgeMinute = defaultEveningNudgeMinute,
  });

  static const int defaultDailyStepGoal = 10000;
  static const int minDailyStepGoal = 500;
  static const int maxDailyStepGoal = 100000;

  static const double defaultStrideLengthMeters = 0.762;
  static const double minStrideLengthMeters = 0.35;
  static const double maxStrideLengthMeters = 1.40;

  static const double defaultWeightKg = 70.0;
  static const double minWeightKg = 25.0;
  static const double maxWeightKg = 300.0;

  static const int defaultReminderHour = 9;
  static const int defaultReminderMinute = 0;
  static const int defaultEveningNudgeHour = 20;
  static const int defaultEveningNudgeMinute = 0;

  final int dailyStepGoal;
  final double strideLengthMeters;
  final double weightKg;
  final UnitSystem unitSystem;
  final ThemeMode themeMode;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool eveningNudgeEnabled;
  final int eveningNudgeHour;
  final int eveningNudgeMinute;

  TimeOfDay get reminderTime =>
      TimeOfDay(hour: reminderHour, minute: reminderMinute);

  TimeOfDay get eveningNudgeTime =>
      TimeOfDay(hour: eveningNudgeHour, minute: eveningNudgeMinute);

  UserSettings sanitized() {
    return UserSettings(
      dailyStepGoal: dailyStepGoal.clamp(minDailyStepGoal, maxDailyStepGoal),
      strideLengthMeters: strideLengthMeters.clamp(
        minStrideLengthMeters,
        maxStrideLengthMeters,
      ),
      weightKg: weightKg.clamp(minWeightKg, maxWeightKg),
      unitSystem: unitSystem,
      themeMode: themeMode,
      reminderEnabled: reminderEnabled,
      reminderHour: reminderHour.clamp(0, 23),
      reminderMinute: reminderMinute.clamp(0, 59),
      eveningNudgeEnabled: eveningNudgeEnabled,
      eveningNudgeHour: eveningNudgeHour.clamp(0, 23),
      eveningNudgeMinute: eveningNudgeMinute.clamp(0, 59),
    );
  }

  UserSettings copyWith({
    int? dailyStepGoal,
    double? strideLengthMeters,
    double? weightKg,
    UnitSystem? unitSystem,
    ThemeMode? themeMode,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? eveningNudgeEnabled,
    int? eveningNudgeHour,
    int? eveningNudgeMinute,
  }) {
    return UserSettings(
      dailyStepGoal: dailyStepGoal ?? this.dailyStepGoal,
      strideLengthMeters: strideLengthMeters ?? this.strideLengthMeters,
      weightKg: weightKg ?? this.weightKg,
      unitSystem: unitSystem ?? this.unitSystem,
      themeMode: themeMode ?? this.themeMode,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      eveningNudgeEnabled: eveningNudgeEnabled ?? this.eveningNudgeEnabled,
      eveningNudgeHour: eveningNudgeHour ?? this.eveningNudgeHour,
      eveningNudgeMinute: eveningNudgeMinute ?? this.eveningNudgeMinute,
    ).sanitized();
  }

  Map<String, Object?> toJson() => {
        'dailyStepGoal': dailyStepGoal,
        'strideLengthMeters': strideLengthMeters,
        'weightKg': weightKg,
        'unitSystem': unitSystem.name,
        'themeMode': themeMode.name,
        'reminderEnabled': reminderEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'eveningNudgeEnabled': eveningNudgeEnabled,
        'eveningNudgeHour': eveningNudgeHour,
        'eveningNudgeMinute': eveningNudgeMinute,
      };

  factory UserSettings.fromJson(Map<String, Object?> json) {
    final unitName = json['unitSystem'] as String?;
    final themeName = json['themeMode'] as String?;
    return UserSettings(
      dailyStepGoal:
          (json['dailyStepGoal'] as num?)?.toInt() ?? defaultDailyStepGoal,
      strideLengthMeters: (json['strideLengthMeters'] as num?)?.toDouble() ??
          defaultStrideLengthMeters,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? defaultWeightKg,
      unitSystem: UnitSystem.values.firstWhere(
        (u) => u.name == unitName,
        orElse: () => UnitSystem.metric,
      ),
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => ThemeMode.system,
      ),
      reminderEnabled: json['reminderEnabled'] as bool? ?? false,
      reminderHour:
          (json['reminderHour'] as num?)?.toInt() ?? defaultReminderHour,
      reminderMinute:
          (json['reminderMinute'] as num?)?.toInt() ?? defaultReminderMinute,
      eveningNudgeEnabled: json['eveningNudgeEnabled'] as bool? ?? false,
      eveningNudgeHour: (json['eveningNudgeHour'] as num?)?.toInt() ??
          defaultEveningNudgeHour,
      eveningNudgeMinute: (json['eveningNudgeMinute'] as num?)?.toInt() ??
          defaultEveningNudgeMinute,
    ).sanitized();
  }

  @override
  bool operator ==(Object other) {
    return other is UserSettings &&
        other.dailyStepGoal == dailyStepGoal &&
        other.strideLengthMeters == strideLengthMeters &&
        other.weightKg == weightKg &&
        other.unitSystem == unitSystem &&
        other.themeMode == themeMode &&
        other.reminderEnabled == reminderEnabled &&
        other.reminderHour == reminderHour &&
        other.reminderMinute == reminderMinute &&
        other.eveningNudgeEnabled == eveningNudgeEnabled &&
        other.eveningNudgeHour == eveningNudgeHour &&
        other.eveningNudgeMinute == eveningNudgeMinute;
  }

  @override
  int get hashCode => Object.hash(
        dailyStepGoal,
        strideLengthMeters,
        weightKg,
        unitSystem,
        themeMode,
        reminderEnabled,
        reminderHour,
        reminderMinute,
        eveningNudgeEnabled,
        eveningNudgeHour,
        eveningNudgeMinute,
      );
}
