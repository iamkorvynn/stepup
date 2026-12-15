import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/data/settings_repository.dart';
import 'package:stepup/data/sqlite_step_repository.dart';
import 'package:stepup/data/step_database.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/services/notification_scheduler.dart';
import 'package:stepup/services/pedometer_client.dart';
import 'package:stepup/services/permission_service.dart';

class FakePedometerClient implements PedometerClient {
  FakePedometerClient({this.supported = true});

  final bool supported;
  final StreamController<int> stepController = StreamController<int>.broadcast();
  final StreamController<String> statusController =
      StreamController<String>.broadcast();

  @override
  bool get isSupported => supported;

  @override
  Stream<int> get stepCountStream => stepController.stream;

  @override
  Stream<String> get pedestrianStatusStream => statusController.stream;

  Future<void> dispose() async {
    await stepController.close();
    await statusController.close();
  }
}

class FakePermissionService implements PermissionService {
  AppPermissionStatus activityStatus = AppPermissionStatus.denied;
  AppPermissionStatus activityRequestResult = AppPermissionStatus.granted;
  AppPermissionStatus notificationStatus = AppPermissionStatus.denied;
  AppPermissionStatus notificationRequestResult = AppPermissionStatus.granted;
  bool openedSettings = false;

  @override
  Future<AppPermissionStatus> checkActivityRecognition() async => activityStatus;

  @override
  Future<AppPermissionStatus> requestActivityRecognition() async {
    activityStatus = activityRequestResult;
    return activityStatus;
  }

  @override
  Future<AppPermissionStatus> checkNotifications() async => notificationStatus;

  @override
  Future<AppPermissionStatus> requestNotifications() async {
    notificationStatus = notificationRequestResult;
    return notificationStatus;
  }

  @override
  Future<bool> openSystemAppSettings() async {
    openedSettings = true;
    return true;
  }
}

class FakeNotificationScheduler implements NotificationScheduler {
  bool initialized = false;
  int syncCount = 0;
  UserSettings? lastSyncedSettings;
  bool? lastTodayGoalMet;
  int cancelAllCount = 0;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> syncReminders({
    required UserSettings settings,
    required bool todayGoalMet,
    DateTime? nowOverride,
  }) async {
    syncCount++;
    lastSyncedSettings = settings;
    lastTodayGoalMet = todayGoalMet;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCount++;
  }
}

void main() {
  sqfliteFfiInit();

  late SqliteStepRepository stepRepo;
  late SharedPreferencesSettingsRepository settingsRepo;
  late FakePedometerClient pedometer;
  late FakePermissionService permissions;
  late FakeNotificationScheduler notifications;
  late DateTime fakeNow;
  late StepController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = await StepDatabase.open(
      factory: databaseFactoryFfi,
      pathOverride: inMemoryDatabasePath,
    );
    stepRepo = SqliteStepRepository(db);
    settingsRepo = SharedPreferencesSettingsRepository(prefs);
    pedometer = FakePedometerClient();
    permissions = FakePermissionService();
    notifications = FakeNotificationScheduler();
    fakeNow = DateTime(2026, 12, 15, 10, 30);

    controller = StepController(
      stepRepository: stepRepo,
      settingsRepository: settingsRepo,
      pedometerClient: pedometer,
      permissionService: permissions,
      notificationScheduler: notifications,
      clock: () => fakeNow,
    );
  });

  tearDown(() async {
    await controller.pendingSensorWork;
    controller.dispose();
    await pedometer.dispose();
    await stepRepo.close();
  });

  group('StepController initialization & permissions', () {
    test('initializes with empty records and permissionRequired when denied', () async {
      await controller.initialize();
      expect(controller.isLoading, isFalse);
      expect(controller.records, isEmpty);
      expect(controller.todaySteps, 0);
      expect(controller.sensorState, SensorStreamState.permissionRequired);
      expect(notifications.initialized, isTrue);
    });

    test('enters unavailable state cleanly when pedometer unsupported', () async {
      final unsupportedPedometer = FakePedometerClient(supported: false);
      final c = StepController(
        stepRepository: stepRepo,
        settingsRepository: settingsRepo,
        pedometerClient: unsupportedPedometer,
        permissionService: permissions,
        notificationScheduler: notifications,
        clock: () => fakeNow,
      );
      await c.initialize();
      expect(c.sensorState, SensorStreamState.unavailable);
      c.dispose();
      await unsupportedPedometer.dispose();
    });

    test('requestActivityPermission transitions into listening when granted', () async {
      await controller.initialize();
      expect(controller.sensorState, SensorStreamState.permissionRequired);

      final result = await controller.requestActivityPermission();
      expect(result, AppPermissionStatus.granted);
      expect(controller.sensorState, SensorStreamState.listening);
    });

    test('openSystemSettings delegates to PermissionService', () async {
      await controller.initialize();
      final ok = await controller.openSystemSettings();
      expect(ok, isTrue);
      expect(permissions.openedSettings, isTrue);
    });
  });

  group('StepController live sensor stream, reboot & rollover', () {
    test('processes live pedometer stream ticks, reboots, and midnight rollover', () async {
      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.initialize();
      expect(controller.sensorState, SensorStreamState.listening);

      Future<void> flushSensor(int rawSteps) async {
        pedometer.stepController.add(rawSteps);
        await Future<void>.delayed(Duration.zero);
        await controller.pendingSensorWork;
      }

      await flushSensor(5000);
      expect(controller.todaySteps, 0);

      await flushSensor(5600);
      expect(controller.todaySteps, 600);

      // Device reboot same day.
      await flushSensor(150);
      expect(controller.todaySteps, 750);

      // Midnight rollover to 2026-12-16 with +300 steps.
      fakeNow = DateTime(2026, 12, 16, 8, 0);
      await flushSensor(450);

      expect(controller.todayKey, '2026-12-16');
      expect(controller.todaySteps, 300);
      final yesterday = await stepRepo.getRecord('2026-12-15');
      expect(yesterday?.totalSteps, 750);
    });

    test('updates pedestrianStatus and handles sensor stream errors gracefully', () async {
      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.initialize();

      pedometer.statusController.add('walking');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(controller.pedestrianStatus, 'walking');

      pedometer.stepController.addError(StateError('sensor offline'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(controller.sensorState, SensorStreamState.error);
      expect(controller.sensorErrorMessage, contains('sensor offline'));
    });
  });

  group('StepController manual entry, goal celebrations & past days', () {
    test('adds manual steps, triggers goalReachedEvents once, and computes distance/calories', () async {
      await controller.initialize();

      await controller.addManualSteps(6000, note: 'Morning walk');
      expect(controller.todaySteps, 6000);
      expect(controller.goalReachedEvents, 0);
      expect(controller.todayActiveMinutes, 60);
      expect(controller.todayDistanceInUnit, closeTo(6000 * 0.762 / 1000, 1e-4));
      expect(controller.todayCalories, greaterThan(0));

      await controller.addManualSteps(4500);
      expect(controller.todaySteps, 10500);
      expect(controller.todayRecord.goalMet, isTrue);
      expect(controller.goalReachedEvents, 1);
      expect(notifications.lastTodayGoalMet, isTrue);

      // Additional steps past goal do not re-trigger celebration.
      await controller.addManualSteps(500);
      expect(controller.goalReachedEvents, 1);
    });

    test('edits past days, computes streaks, and clears manual adjustments', () async {
      await controller.initialize();

      await controller.setDayTotalSteps('2026-12-13', 10200);
      await controller.setDayTotalSteps('2026-12-14', 10500);
      await controller.addManualSteps(2500); // today not met yet

      expect(controller.streakSummary.currentStreak, 2);
      expect(controller.streakSummary.longestStreak, 2);
      expect(controller.activeHistoryRecords.length, 3);

      final weekSeries = controller.buildChartSeries(range: ChartRange.week);
      expect(weekSeries.points.length, 7);
      final weekStats = controller.computeStats(range: ChartRange.week);
      expect(weekStats.goalsMetCount, 2);

      await controller.clearManualSteps('2026-12-15');
      expect(controller.todaySteps, 0);
    });
  });

  group('StepController settings, export & clearAllData', () {
    test('persists settings updates and updates today goal snapshot', () async {
      await controller.initialize();
      await controller.addManualSteps(8000);
      expect(controller.todayRecord.goalMet, isFalse);

      await controller.updateSettings(
        controller.settings.copyWith(
          dailyStepGoal: 8000,
          unitSystem: UnitSystem.imperial,
          themeMode: ThemeMode.dark,
          reminderEnabled: true,
          eveningNudgeEnabled: true,
        ),
      );

      expect(controller.todayRecord.goalSteps, 8000);
      expect(controller.todayRecord.goalMet, isTrue);
      expect(controller.goalReachedEvents, 1);
      expect(notifications.lastSyncedSettings?.reminderEnabled, isTrue);
      expect(await settingsRepo.loadSettings(), controller.settings);
    });

    test('exports JSON and CSV and resets completely on clearAllData', () async {
      await controller.initialize();
      await controller.addManualSteps(4000, note: 'Evening stroll');

      final json = controller.exportJson();
      final csv = controller.exportCsv();
      expect(json, contains('Evening stroll'));
      expect(csv, contains('2026-12-15,0,4000,4000'));

      await controller.clearAllData(resetSettings: true);
      expect(controller.records, isEmpty);
      expect(controller.todaySteps, 0);
      expect(controller.goalReachedEvents, 0);
      expect(controller.settings, const UserSettings());
    });

    test('refresh reloads permission status and re-subscribes when permission granted externally', () async {
      await controller.initialize();
      expect(controller.sensorState, SensorStreamState.permissionRequired);

      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.refresh();
      expect(controller.sensorState, SensorStreamState.listening);
    });

    test('requestNotificationPermission updates permission and re-syncs reminders', () async {
      await controller.initialize();
      final beforeSyncs = notifications.syncCount;
      final status = await controller.requestNotificationPermission();
      expect(status, AppPermissionStatus.granted);
      expect(controller.notificationPermission, AppPermissionStatus.granted);
      expect(notifications.syncCount, greaterThan(beforeSyncs));
    });

    test('addManualSteps ignores zero delta and setDayTotalSteps preserves sensor steps', () async {
      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.initialize();

      pedometer.stepController.add(1000);
      await Future<void>.delayed(Duration.zero);
      await controller.pendingSensorWork;
      pedometer.stepController.add(2500);
      await Future<void>.delayed(Duration.zero);
      await controller.pendingSensorWork;

      final notifyBefore = notifications.syncCount;
      await controller.addManualSteps(0);
      expect(controller.todaySteps, 1500);
      expect(notifications.syncCount, notifyBefore);

      await controller.setDayTotalSteps(controller.todayKey, 10200, note: 'Adjusted');
      expect(controller.todayRecord.sensorSteps, 1500);
      expect(controller.todayRecord.manualSteps, 8700);
      expect(controller.goalReachedEvents, 1);

      await controller.setDayTotalSteps(controller.todayKey, 4000);
      expect(controller.todayRecord.sensorSteps, 1500);
      expect(controller.todayRecord.manualSteps, 2500);
      expect(controller.todayRecord.goalMet, isFalse);
    });

    test('clearAllData with resetSettings false keeps user settings intact', () async {
      await controller.initialize();
      await controller.updateSettings(
        controller.settings.copyWith(dailyStepGoal: 7500),
      );
      await controller.addManualSteps(3000);

      await controller.clearAllData(resetSettings: false);
      expect(controller.records, isEmpty);
      expect(controller.settings.dailyStepGoal, 7500);
    });

    test('computeWeeklyTrend and allTimeStats reflect recorded history across windows', () async {
      await controller.initialize();
      await controller.setDayTotalSteps('2026-12-06', 5000);
      await controller.setDayTotalSteps('2026-12-14', 10000);
      await controller.setDayTotalSteps('2026-12-15', 0);

      expect(controller.activeHistoryRecords.length, 2);
      expect(controller.allTimeStats.totalSteps, 15000);
      expect(controller.allTimeStats.activeDaysCount, 2);

      final trend = controller.computeWeeklyTrend();
      expect(trend.currentWindowTotal, 10000);
      expect(trend.previousWindowTotal, 5000);
      expect(trend.hasComparison, isTrue);

      final shifted = controller.computeWeeklyTrend(windowOffset: 1);
      expect(shifted.currentWindowTotal, 5000);
    });

    test('triggers goalReachedEvents when sensor reading pushes today across daily goal', () async {
      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.initialize();
      await controller.addManualSteps(8500);
      expect(controller.goalReachedEvents, 0);

      pedometer.stepController.add(1000);
      await Future<void>.delayed(Duration.zero);
      await controller.pendingSensorWork;
      pedometer.stepController.add(2600);
      await Future<void>.delayed(Duration.zero);
      await controller.pendingSensorWork;

      expect(controller.todaySteps, 10100);
      expect(controller.todayRecord.goalMet, isTrue);
      expect(controller.goalReachedEvents, 1);
      expect(notifications.lastTodayGoalMet, isTrue);
    });

    test('updates todayDistanceInUnit and todayCalories dynamically on settings change', () async {
      await controller.initialize();
      await controller.addManualSteps(10000);

      final metricDist = controller.todayDistanceInUnit;
      final baseCals = controller.todayCalories;

      await controller.updateSettings(
        controller.settings.copyWith(
          unitSystem: UnitSystem.imperial,
          weightKg: 95.0,
          strideLengthMeters: 0.90,
        ),
      );

      expect(controller.todayDistanceInUnit, isNot(closeTo(metricDist, 0.01)));
      expect(controller.todayCalories, greaterThan(baseCals));
    });

    test('clearManualSteps preserves sensorSteps and re-syncs reminders if goal drops below met', () async {
      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.initialize();

      pedometer.stepController.add(1000);
      await Future<void>.delayed(Duration.zero);
      await controller.pendingSensorWork;
      pedometer.stepController.add(4000);
      await Future<void>.delayed(Duration.zero);
      await controller.pendingSensorWork;

      await controller.addManualSteps(7500);
      expect(controller.todayRecord.goalMet, isTrue);

      await controller.clearManualSteps(controller.todayKey);
      expect(controller.todaySteps, 3000);
      expect(controller.todayRecord.goalMet, isFalse);
      expect(notifications.lastTodayGoalMet, isFalse);
    });

    test('sensor reading after dispose is ignored safely without throwing', () async {
      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.initialize();
      pedometer.stepController.add(1000);
      await Future<void>.delayed(Duration.zero);
      await controller.pendingSensorWork;

      controller.dispose();
      pedometer.stepController.add(2000);
      await Future<void>.delayed(Duration.zero);
      expect(controller.todaySteps, 0);

      // Replace controller so tearDown disposes a fresh un-disposed instance.
      controller = StepController(
        stepRepository: stepRepo,
        settingsRepository: settingsRepo,
        pedometerClient: pedometer,
        permissionService: permissions,
        notificationScheduler: notifications,
        clock: () => fakeNow,
      );
    });

    test('computeStats filters records strictly to selected chart window', () async {
      await controller.initialize();
      await controller.setDayTotalSteps('2026-12-01', 15000);
      await controller.setDayTotalSteps('2026-12-14', 6000);
      await controller.setDayTotalSteps('2026-12-15', 8000);

      final weekStats = controller.computeStats(range: ChartRange.week);
      expect(weekStats.totalSteps, 14000);
      expect(weekStats.activeDaysCount, 2);

      final monthStats = controller.computeStats(range: ChartRange.month);
      expect(monthStats.totalSteps, 29000);
      expect(monthStats.activeDaysCount, 3);
      expect(monthStats.bestDayKey, '2026-12-01');
    });

    test('addManualSteps for a past date does not trigger today goalReachedEvents', () async {
      await controller.initialize();
      await controller.addManualSteps(12000, dateKey: '2026-12-13', note: 'Weekend hike');
      expect(controller.todaySteps, 0);
      expect(controller.goalReachedEvents, 0);
      final past = await stepRepo.getRecord('2026-12-13');
      expect(past?.totalSteps, 12000);
      expect(past?.goalMet, isTrue);
    });

    test('setDayTotalSteps re-triggers goalReachedEvents if lowered below goal then raised again', () async {
      await controller.initialize();
      await controller.setDayTotalSteps(controller.todayKey, 10500);
      expect(controller.goalReachedEvents, 1);

      await controller.setDayTotalSteps(controller.todayKey, 4000);
      expect(controller.todayRecord.goalMet, isFalse);
      expect(notifications.lastTodayGoalMet, isFalse);

      await controller.setDayTotalSteps(controller.todayKey, 10000);
      expect(controller.todayRecord.goalMet, isTrue);
      expect(controller.goalReachedEvents, 2);
      expect(notifications.lastTodayGoalMet, isTrue);
    });

    test('refresh cancels active sensor stream when activity permission is revoked', () async {
      permissions.activityStatus = AppPermissionStatus.granted;
      await controller.initialize();
      expect(controller.sensorState, SensorStreamState.listening);

      permissions.activityStatus = AppPermissionStatus.denied;
      await controller.refresh();
      expect(controller.sensorState, SensorStreamState.permissionRequired);
    });

    test('updateSettings sanitizes bounds and preserves today record goal when goal unchanged', () async {
      await controller.initialize();
      await controller.addManualSteps(2000);
      final beforeUpdatedAt = controller.todayRecord.updatedAtMillis;

      await controller.updateSettings(
        controller.settings.copyWith(
          dailyStepGoal: 10000,
          weightKg: 999,
          strideLengthMeters: 0.05,
        ),
      );
      expect(controller.settings.weightKg, UserSettings.maxWeightKg);
      expect(controller.settings.strideLengthMeters, UserSettings.minStrideLengthMeters);
      expect(controller.todayRecord.updatedAtMillis, beforeUpdatedAt);
    });

    test('enters unavailable sensorState when activityPermission is unavailable', () async {
      permissions.activityStatus = AppPermissionStatus.unavailable;
      await controller.initialize();
      expect(controller.sensorState, SensorStreamState.unavailable);
    });
  });
}
