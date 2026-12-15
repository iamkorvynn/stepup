import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';

void main() {
  group('UserSettings', () {
    test('has sensible offline defaults', () {
      const settings = UserSettings();
      expect(settings.dailyStepGoal, 10000);
      expect(settings.strideLengthMeters, closeTo(0.762, 1e-6));
      expect(settings.weightKg, 70.0);
      expect(settings.unitSystem, UnitSystem.metric);
      expect(settings.themeMode, ThemeMode.system);
      expect(settings.reminderEnabled, isFalse);
      expect(settings.reminderHour, 9);
      expect(settings.reminderMinute, 0);
      expect(settings.eveningNudgeEnabled, isFalse);
      expect(settings.eveningNudgeHour, 20);
      expect(settings.eveningNudgeMinute, 0);
    });

    test('sanitized and copyWith clamp out-of-range inputs', () {
      const base = UserSettings();
      final low = base.copyWith(
        dailyStepGoal: 10,
        strideLengthMeters: 0.05,
        weightKg: 2.0,
        reminderHour: -5,
        reminderMinute: -1,
        eveningNudgeHour: 99,
        eveningNudgeMinute: 88,
      );
      expect(low.dailyStepGoal, UserSettings.minDailyStepGoal);
      expect(low.strideLengthMeters, UserSettings.minStrideLengthMeters);
      expect(low.weightKg, UserSettings.minWeightKg);
      expect(low.reminderHour, 0);
      expect(low.reminderMinute, 0);
      expect(low.eveningNudgeHour, 23);
      expect(low.eveningNudgeMinute, 59);

      final high = base.copyWith(
        dailyStepGoal: 999999,
        strideLengthMeters: 5.0,
        weightKg: 999.0,
      );
      expect(high.dailyStepGoal, UserSettings.maxDailyStepGoal);
      expect(high.strideLengthMeters, UserSettings.maxStrideLengthMeters);
      expect(high.weightKg, UserSettings.maxWeightKg);
    });

    test('toJson and fromJson round-trip all properties', () {
      const original = UserSettings(
        dailyStepGoal: 12500,
        strideLengthMeters: 0.81,
        weightKg: 78.5,
        unitSystem: UnitSystem.imperial,
        themeMode: ThemeMode.dark,
        reminderEnabled: true,
        reminderHour: 8,
        reminderMinute: 30,
        eveningNudgeEnabled: true,
        eveningNudgeHour: 21,
        eveningNudgeMinute: 15,
      );
      final restored = UserSettings.fromJson(original.toJson());
      expect(restored, original);
      expect(restored.hashCode, original.hashCode);
      expect(restored.reminderTime, const TimeOfDay(hour: 8, minute: 30));
      expect(restored.eveningNudgeTime, const TimeOfDay(hour: 21, minute: 15));
    });

    test('fromJson falls back gracefully on unknown enum strings or empty map', () {
      final restored = UserSettings.fromJson({
        'unitSystem': 'mars_units',
        'themeMode': 'neon',
      });
      expect(restored, const UserSettings());
    });
  });
}
