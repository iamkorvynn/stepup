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

      pedometer.stepController.add(5000);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.todaySteps, 0);

      pedometer.stepController.add(5600);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.todaySteps, 600);

      // Device reboot same day.
      pedometer.stepController.add(150);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.todaySteps, 750);

      // Midnight rollover to 2026-12-16 with +300 steps.
      fakeNow = DateTime(2026, 12, 16, 8, 0);
      pedometer.stepController.add(450);
      await Future<void>.delayed(const Duration(milliseconds: 20));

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
  });
}
