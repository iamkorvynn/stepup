import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:stepup/domain/user_settings.dart';

/// Persistence contract for [UserSettings].
abstract class SettingsRepository {
  Future<UserSettings> loadSettings();

  Future<void> saveSettings(UserSettings settings);

  Future<void> resetSettings();
}

/// [SharedPreferences]-backed implementation of [SettingsRepository].
class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._prefs);

  static const String settingsKey = 'stepup.user_settings.v1';

  final SharedPreferences _prefs;

  @override
  Future<UserSettings> loadSettings() async {
    final raw = _prefs.getString(settingsKey);
    if (raw == null || raw.isEmpty) {
      return const UserSettings();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return UserSettings.fromJson(decoded);
      }
      if (decoded is Map) {
        return UserSettings.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {
      // Fall back to safe defaults if stored JSON is malformed.
    }
    return const UserSettings();
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    await _prefs.setString(settingsKey, jsonEncode(settings.toJson()));
  }

  @override
  Future<void> resetSettings() async {
    await _prefs.remove(settingsKey);
  }
}
