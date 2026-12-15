import 'package:stepup/domain/user_settings.dart';

/// Computes next scheduled notification timestamps and status descriptions
/// for daily reminders and evening goal nudges.
class ReminderSchedule {
  const ReminderSchedule._();

  static DateTime nextOccurrence({
    required DateTime now,
    required int hour,
    required int minute,
    bool skipToday = false,
  }) {
    final candidate = DateTime(now.year, now.month, now.day, hour, minute);
    if (!skipToday && candidate.isAfter(now)) {
      return candidate;
    }
    return DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  static String formatTime24Or12(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final minStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minStr $period';
  }

  static String describeStatus({
    required UserSettings settings,
    required bool todayGoalMet,
  }) {
    if (!settings.reminderEnabled && !settings.eveningNudgeEnabled) {
      return 'Reminders off';
    }
    final parts = <String>[];
    if (settings.reminderEnabled) {
      parts.add(
        'Daily at ${formatTime24Or12(settings.reminderHour, settings.reminderMinute)}',
      );
    }
    if (settings.eveningNudgeEnabled) {
      final timeStr = formatTime24Or12(
        settings.eveningNudgeHour,
        settings.eveningNudgeMinute,
      );
      if (todayGoalMet) {
        parts.add('Evening nudge paused (goal reached)');
      } else {
        parts.add('Nudge at $timeStr if under goal');
      }
    }
    return parts.join(' · ');
  }
}
