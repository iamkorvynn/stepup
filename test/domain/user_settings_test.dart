import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';

void main() {
  group('UserSettings defaults & clamping', () {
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

    test('sanitized clamps lower bounds accurately', () {
      final low = const UserSettings().copyWith(
        dailyStepGoal: 10,
        strideLengthMeters: 0.05,
        weightKg: 2.0,
        reminderHour: -5,
        reminderMinute: -1,
        eveningNudgeHour: -2,
        eveningNudgeMinute: -9,
      );
      expect(low.dailyStepGoal, UserSettings.minDailyStepGoal);
      expect(low.strideLengthMeters, UserSettings.minStrideLengthMeters);
      expect(low.weightKg, UserSettings.minWeightKg);
      expect(low.reminderHour, 0);
      expect(low.reminderMinute, 0);
      expect(low.eveningNudgeHour, 0);
      expect(low.eveningNudgeMinute, 0);
    });

    test('sanitized clamps upper bounds accurately', () {
      final high = const UserSettings().copyWith(
        dailyStepGoal: 999999,
        strideLengthMeters: 5.0,
        weightKg: 999.0,
        reminderHour: 30,
        reminderMinute: 70,
        eveningNudgeHour: 99,
        eveningNudgeMinute: 88,
      );
      expect(high.dailyStepGoal, UserSettings.maxDailyStepGoal);
      expect(high.strideLengthMeters, UserSettings.maxStrideLengthMeters);
      expect(high.weightKg, UserSettings.maxWeightKg);
      expect(high.reminderHour, 23);
      expect(high.reminderMinute, 59);
      expect(high.eveningNudgeHour, 23);
      expect(high.eveningNudgeMinute, 59);
    });

    test('copyWith updates individual fields while preserving others', () {
      const base = UserSettings();
      expect(base.copyWith(dailyStepGoal: 6500).dailyStepGoal, 6500);
      expect(base.copyWith(unitSystem: UnitSystem.imperial).unitSystem, UnitSystem.imperial);
      expect(base.copyWith(themeMode: ThemeMode.dark).themeMode, ThemeMode.dark);
      expect(base.copyWith(reminderEnabled: true).reminderEnabled, isTrue);
      expect(base.copyWith(eveningNudgeEnabled: true).eveningNudgeEnabled, isTrue);
      expect(base.copyWith(dailyStepGoal: 6500).weightKg, base.weightKg);
    });
  });

  group('UserSettings serialization & equality', () {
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
      expect(UserSettings.fromJson(const {}), const UserSettings());
      final restored = UserSettings.fromJson({
        'unitSystem': 'mars_units',
        'themeMode': 'neon',
        'dailyStepGoal': 7500,
      });
      expect(restored.unitSystem, UnitSystem.metric);
      expect(restored.themeMode, ThemeMode.system);
      expect(restored.dailyStepGoal, 7500);
    });

    test('equality distinguishes changed fields', () {
      const a = UserSettings();
      expect(a == a.copyWith(dailyStepGoal: 9000), isFalse);
      expect(a == a.copyWith(themeMode: ThemeMode.light), isFalse);
      expect(a == a.copyWith(reminderHour: 11), isFalse);
    });

    test('fromJson clamps out-of-range numeric values via sanitized', () {
      final restored = UserSettings.fromJson({
        'dailyStepGoal': 9999999,
        'strideLengthMeters': 0.01,
        'weightKg': 999.0,
        'reminderHour': 40,
        'reminderMinute': -5,
      });
      expect(restored.dailyStepGoal, UserSettings.maxDailyStepGoal);
      expect(restored.strideLengthMeters, UserSettings.minStrideLengthMeters);
      expect(restored.weightKg, UserSettings.maxWeightKg);
      expect(restored.reminderHour, 23);
      expect(restored.reminderMinute, 0);
    });

    test('fromJson handles integer numeric values for double fields safely', () {
      final restored = UserSettings.fromJson({
        'strideLengthMeters': 1,
        'weightKg': 75,
        'reminderEnabled': true,
        'eveningNudgeEnabled': true,
      });
      expect(restored.strideLengthMeters, 1.0);
      expect(restored.weightKg, 75.0);
      expect(restored.reminderEnabled, isTrue);
      expect(restored.eveningNudgeEnabled, isTrue);
    });

    test('equality distinguishes stride, weight, unitSystem, and reminder toggles', () {
      const a = UserSettings();
      expect(a == a.copyWith(strideLengthMeters: 0.80), isFalse);
      expect(a == a.copyWith(weightKg: 82.0), isFalse);
      expect(a == a.copyWith(unitSystem: UnitSystem.imperial), isFalse);
      expect(a == a.copyWith(reminderEnabled: true), isFalse);
      expect(a == a.copyWith(eveningNudgeEnabled: true), isFalse);
      expect(a == a.copyWith(reminderMinute: 15), isFalse);
      expect(a == a.copyWith(eveningNudgeHour: 21), isFalse);
      expect(a == a.copyWith(eveningNudgeMinute: 30), isFalse);
    });

    test('fromJson parses all ThemeMode and UnitSystem enum names accurately', () {
      for (final mode in ThemeMode.values) {
        final s = UserSettings.fromJson({'themeMode': mode.name});
        expect(s.themeMode, mode);
      }
      for (final unit in UnitSystem.values) {
        final s = UserSettings.fromJson({'unitSystem': unit.name});
        expect(s.unitSystem, unit);
      }
    });

    test('copyWith with no arguments returns an equal UserSettings instance', () {
      const original = UserSettings(
        dailyStepGoal: 9500,
        strideLengthMeters: 0.78,
        weightKg: 72.5,
      );
      expect(original.copyWith(), original);
      expect(original.copyWith().hashCode, original.hashCode);
    });
  });
}
