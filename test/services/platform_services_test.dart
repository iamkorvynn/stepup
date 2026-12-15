import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/services/notification_scheduler.dart';
import 'package:stepup/services/pedometer_client.dart';
import 'package:stepup/services/permission_service.dart';

void main() {
  group('AppPermissionStatus helpers', () {
    test('isGranted is true only for granted status', () {
      expect(AppPermissionStatus.granted.isGranted, isTrue);
      expect(AppPermissionStatus.denied.isGranted, isFalse);
      expect(AppPermissionStatus.permanentlyDenied.isGranted, isFalse);
      expect(AppPermissionStatus.unknown.isGranted, isFalse);
      expect(AppPermissionStatus.unavailable.isGranted, isFalse);
    });

    test('needsSettings is true only for permanentlyDenied status', () {
      expect(AppPermissionStatus.permanentlyDenied.needsSettings, isTrue);
      expect(AppPermissionStatus.denied.needsSettings, isFalse);
      expect(AppPermissionStatus.granted.needsSettings, isFalse);
      expect(AppPermissionStatus.unavailable.needsSettings, isFalse);
    });
  });

  group('DevicePedometerClient & DevicePermissionService desktop fallback', () {
    test('DevicePedometerClient reports unsupported on Linux host and emits empty streams', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const client = DevicePedometerClient();
      expect(client.isSupported, isFalse);
      expect(await client.stepCountStream.isEmpty, isTrue);
      expect(await client.pedestrianStatusStream.isEmpty, isTrue);
    });

    test('DevicePermissionService returns unavailable and false on unsupported host', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const perms = DevicePermissionService();
      expect(
        await perms.checkActivityRecognition(),
        AppPermissionStatus.unavailable,
      );
      expect(
        await perms.requestActivityRecognition(),
        AppPermissionStatus.unavailable,
      );
      expect(
        await perms.checkNotifications(),
        AppPermissionStatus.unavailable,
      );
      expect(
        await perms.requestNotifications(),
        AppPermissionStatus.unavailable,
      );
      expect(await perms.openSystemAppSettings(), isFalse);
    });
  });

  group('LocalNotificationScheduler desktop fallback & constants', () {
    test('initialize, syncReminders, and cancelAll complete safely on Linux host', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final scheduler = LocalNotificationScheduler();
      await scheduler.initialize();
      await scheduler.syncReminders(
        settings: const UserSettings(
          reminderEnabled: true,
          eveningNudgeEnabled: true,
        ),
        todayGoalMet: false,
        nowOverride: DateTime(2026, 12, 15, 10, 0),
      );
      await scheduler.cancelAll();

      expect(LocalNotificationScheduler.dailyReminderId, 1001);
      expect(LocalNotificationScheduler.eveningNudgeId, 1002);
      expect(LocalNotificationScheduler.channelId, 'stepup_reminders');
    });

    test('LocalNotificationScheduler skips mobile calls when reminders disabled on desktop', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final scheduler = LocalNotificationScheduler();
      await scheduler.initialize();
      await scheduler.syncReminders(
        settings: const UserSettings(
          reminderEnabled: false,
          eveningNudgeEnabled: false,
        ),
        todayGoalMet: true,
      );
      await scheduler.cancelAll();
    });

    test('AppPermissionStatus covers all enum values for isGranted and needsSettings', () {
      for (final status in AppPermissionStatus.values) {
        expect(status.isGranted, status == AppPermissionStatus.granted);
        expect(
          status.needsSettings,
          status == AppPermissionStatus.permanentlyDenied,
        );
      }
    });

    test('DevicePedometerClient reports supported on Android/iOS target platforms', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(const DevicePedometerClient().isSupported, isTrue);

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(const DevicePedometerClient().isSupported, isTrue);

      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(const DevicePedometerClient().isSupported, isFalse);

      debugDefaultTargetPlatformOverride = null;
    });

    test('DevicePermissionService returns unavailable across Windows and macOS hosts', () async {
      for (final platform in [TargetPlatform.windows, TargetPlatform.macOS]) {
        debugDefaultTargetPlatformOverride = platform;
        const perms = DevicePermissionService();
        expect(
          await perms.checkActivityRecognition(),
          AppPermissionStatus.unavailable,
        );
        expect(
          await perms.checkNotifications(),
          AppPermissionStatus.unavailable,
        );
        expect(await perms.openSystemAppSettings(), isFalse);
      }
      debugDefaultTargetPlatformOverride = null;
    });

    test('LocalNotificationScheduler initialize is idempotent and exposes channel metadata', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final scheduler = LocalNotificationScheduler();
      await scheduler.initialize();
      await scheduler.initialize();
      await scheduler.cancelAll();

      expect(LocalNotificationScheduler.channelName, 'Daily Step Reminders');
      expect(
        LocalNotificationScheduler.channelDescription,
        contains('evening goal nudges'),
      );
    });

    test('LocalNotificationScheduler handles fuchsia target platform without throwing', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final scheduler = LocalNotificationScheduler();
      await scheduler.initialize();
      await scheduler.syncReminders(
        settings: const UserSettings(
          reminderEnabled: true,
          eveningNudgeEnabled: true,
        ),
        todayGoalMet: false,
        nowOverride: DateTime(2026, 12, 15, 19, 30),
      );
      await scheduler.cancelAll();
    });
  });
}
