import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:stepup/domain/reminder_schedule.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Abstraction for scheduling daily step reminders and evening goal nudges.
abstract class NotificationScheduler {
  Future<void> initialize();

  Future<void> syncReminders({
    required UserSettings settings,
    required bool todayGoalMet,
    DateTime? nowOverride,
  });

  Future<void> cancelAll();
}

/// Local notification scheduler backed by `flutter_local_notifications` 19.x.
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int dailyReminderId = 1001;
  static const int eveningNudgeId = 1002;
  static const String channelId = 'stepup_reminders';
  static const String channelName = 'Daily Step Reminders';
  static const String channelDescription =
      'Daily reminders and evening goal nudges from StepUp';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get _supportsMobileScheduling =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> initialize() async {
    if (_initialized || !_supportsMobileScheduling) {
      _initialized = true;
      return;
    }
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (_) {
      // Fail safely on unsupported environments without crashing startup.
      _initialized = false;
    }
  }

  @override
  Future<void> syncReminders({
    required UserSettings settings,
    required bool todayGoalMet,
    DateTime? nowOverride,
  }) async {
    if (!_supportsMobileScheduling) return;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return;

    final now = nowOverride ?? DateTime.now();

    try {
      if (settings.reminderEnabled) {
        final nextDaily = ReminderSchedule.nextOccurrence(
          now: now,
          hour: settings.reminderHour,
          minute: settings.reminderMinute,
        );
        await _scheduleDaily(
          id: dailyReminderId,
          title: 'Time to StepUp',
          body: 'Check your daily stride and keep your momentum rolling.',
          scheduledLocal: nextDaily,
        );
      } else {
        await _plugin.cancel(dailyReminderId);
      }

      if (settings.eveningNudgeEnabled) {
        final nextNudge = ReminderSchedule.nextOccurrence(
          now: now,
          hour: settings.eveningNudgeHour,
          minute: settings.eveningNudgeMinute,
          skipToday: todayGoalMet,
        );
        await _scheduleDaily(
          id: eveningNudgeId,
          title: 'Daily step goal still open',
          body: 'A short evening walk can close out today\'s goal.',
          scheduledLocal: nextNudge,
        );
      } else {
        await _plugin.cancel(eveningNudgeId);
      }
    } catch (_) {
      // Keep UI responsive even if OEM notification scheduling rejects.
    }
  }

  Future<void> _scheduleDaily({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledLocal,
  }) async {
    final tzDate = tz.TZDateTime(
      tz.local,
      scheduledLocal.year,
      scheduledLocal.month,
      scheduledLocal.day,
      scheduledLocal.hour,
      scheduledLocal.minute,
    );

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tzDate,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancelAll() async {
    if (!_supportsMobileScheduling || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
