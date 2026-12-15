import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:stepup/app.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/data/settings_repository.dart';
import 'package:stepup/data/step_repository.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/sensor_checkpoint.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/services/notification_scheduler.dart';
import 'package:stepup/services/pedometer_client.dart';
import 'package:stepup/services/permission_service.dart';

class InMemoryStepRepository implements StepRepository {
  final Map<String, DailyStepRecord> _records = {};
  SensorCheckpoint? _checkpoint;

  @override
  Future<DailyStepRecord?> getRecord(String dateKey) async => _records[dateKey];

  @override
  Future<List<DailyStepRecord>> getAllRecords() async {
    final list = _records.values.toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return list;
  }

  @override
  Future<List<DailyStepRecord>> getRecordsInRange(
    String startDateKey,
    String endDateKey,
  ) async {
    final list = _records.values
        .where(
          (r) =>
              r.dateKey.compareTo(startDateKey) >= 0 &&
              r.dateKey.compareTo(endDateKey) <= 0,
        )
        .toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    return list;
  }

  @override
  Future<void> upsertRecord(DailyStepRecord record) async {
    _records[record.dateKey] = record;
  }

  @override
  Future<DailyStepRecord> updateSensorSteps({
    required String dateKey,
    required int sensorSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
  }) async {
    final clamped = sensorSteps < 0 ? 0 : sensorSteps;
    final existing = _records[dateKey];
    final next = DailyStepRecord(
      dateKey: dateKey,
      sensorSteps: clamped,
      manualSteps: existing?.manualSteps ?? 0,
      goalSteps: existing?.goalSteps ?? defaultGoalSteps,
      note: existing?.note,
      updatedAtMillis: updatedAtMillis,
    );
    _records[dateKey] = next;
    return next;
  }

  @override
  Future<DailyStepRecord> addManualSteps({
    required String dateKey,
    required int deltaSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
    String? note,
  }) async {
    final existing = _records[dateKey];
    final cleanNote =
        (note != null && note.trim().isNotEmpty) ? note.trim() : existing?.note;
    final next = DailyStepRecord(
      dateKey: dateKey,
      sensorSteps: existing?.safeSensorSteps ?? 0,
      manualSteps: (existing?.manualSteps ?? 0) + deltaSteps,
      goalSteps: existing?.goalSteps ?? defaultGoalSteps,
      note: cleanNote,
      updatedAtMillis: updatedAtMillis,
    );
    _records[dateKey] = next;
    return next;
  }

  @override
  Future<DailyStepRecord> setDayTotalSteps({
    required String dateKey,
    required int targetTotalSteps,
    required int defaultGoalSteps,
    required int updatedAtMillis,
    String? note,
  }) async {
    final safeTarget = targetTotalSteps < 0 ? 0 : targetTotalSteps;
    final existing = _records[dateKey];
    final sensor = existing?.safeSensorSteps ?? 0;
    final cleanNote = note == null
        ? existing?.note
        : (note.trim().isEmpty ? null : note.trim());
    final next = DailyStepRecord(
      dateKey: dateKey,
      sensorSteps: sensor,
      manualSteps: safeTarget - sensor,
      goalSteps: existing?.goalSteps ?? defaultGoalSteps,
      note: cleanNote,
      updatedAtMillis: updatedAtMillis,
    );
    _records[dateKey] = next;
    return next;
  }

  @override
  Future<DailyStepRecord?> clearManualSteps({
    required String dateKey,
    required int updatedAtMillis,
  }) async {
    final existing = _records[dateKey];
    if (existing == null) return null;
    final next = existing.copyWith(
      manualSteps: 0,
      updatedAtMillis: updatedAtMillis,
    );
    _records[dateKey] = next;
    return next;
  }

  @override
  Future<void> updateGoalSnapshot({
    required String dateKey,
    required int goalSteps,
    required int updatedAtMillis,
  }) async {
    final existing = _records[dateKey];
    if (existing == null) return;
    _records[dateKey] = existing.copyWith(
      goalSteps: goalSteps,
      updatedAtMillis: updatedAtMillis,
    );
  }

  @override
  Future<SensorCheckpoint?> getSensorCheckpoint() async => _checkpoint;

  @override
  Future<void> saveSensorCheckpoint(SensorCheckpoint checkpoint) async {
    _checkpoint = checkpoint;
  }

  @override
  Future<void> clearAllData() async {
    _records.clear();
    _checkpoint = null;
  }

  @override
  Future<void> close() async {}
}

class InMemorySettingsRepository implements SettingsRepository {
  UserSettings _settings = const UserSettings();

  @override
  Future<UserSettings> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(UserSettings settings) async {
    _settings = settings;
  }

  @override
  Future<void> resetSettings() async {
    _settings = const UserSettings();
  }
}

class TestPedometerClient implements PedometerClient {
  TestPedometerClient({this.supported = true});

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

class TestPermissionService implements PermissionService {
  TestPermissionService({
    this.activityStatus = AppPermissionStatus.denied,
    this.activityRequestResult = AppPermissionStatus.granted,
    this.notificationStatus = AppPermissionStatus.denied,
    this.notificationRequestResult = AppPermissionStatus.granted,
  });

  AppPermissionStatus activityStatus;
  AppPermissionStatus activityRequestResult;
  AppPermissionStatus notificationStatus;
  AppPermissionStatus notificationRequestResult;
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

class TestNotificationScheduler implements NotificationScheduler {
  bool initialized = false;
  int syncCount = 0;
  UserSettings? lastSettings;
  bool? lastGoalMet;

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
    lastSettings = settings;
    lastGoalMet = todayGoalMet;
  }

  @override
  Future<void> cancelAll() async {}
}

class StepUpTestHarness {
  StepUpTestHarness._({
    required this.stepRepo,
    required this.settingsRepo,
    required this.pedometer,
    required this.permissions,
    required this.notifications,
    required this.controller,
  });

  final InMemoryStepRepository stepRepo;
  final InMemorySettingsRepository settingsRepo;
  final TestPedometerClient pedometer;
  final TestPermissionService permissions;
  final TestNotificationScheduler notifications;
  final StepController controller;

  static Future<StepUpTestHarness> create({
    DateTime? clockTime,
    bool pedometerSupported = true,
    AppPermissionStatus initialActivityPermission = AppPermissionStatus.denied,
    AppPermissionStatus initialNotificationPermission =
        AppPermissionStatus.denied,
    UserSettings? initialSettings,
    List<DailyStepRecord> initialRecords = const [],
    bool initializeController = true,
  }) async {
    final stepRepo = InMemoryStepRepository();
    for (final rec in initialRecords) {
      await stepRepo.upsertRecord(rec);
    }
    final settingsRepo = InMemorySettingsRepository();
    if (initialSettings != null) {
      await settingsRepo.saveSettings(initialSettings);
    }
    final pedometer = TestPedometerClient(supported: pedometerSupported);
    final permissions = TestPermissionService(
      activityStatus: initialActivityPermission,
      notificationStatus: initialNotificationPermission,
    );
    final notifications = TestNotificationScheduler();
    var now = clockTime ?? DateTime(2026, 12, 15, 10, 0);

    final controller = StepController(
      stepRepository: stepRepo,
      settingsRepository: settingsRepo,
      pedometerClient: pedometer,
      permissionService: permissions,
      notificationScheduler: notifications,
      clock: () => now,
    );

    if (initializeController) {
      await controller.initialize();
    }

    return StepUpTestHarness._(
      stepRepo: stepRepo,
      settingsRepo: settingsRepo,
      pedometer: pedometer,
      permissions: permissions,
      notifications: notifications,
      controller: controller,
    );
  }

  Widget buildApp({
    int initialTabIndex = 0,
    bool disableAnimations = false,
  }) {
    final app = StepUpApp(
      controller: controller,
      useGoogleFonts: false,
      enableAmbientLoops: false,
      initialTabIndex: initialTabIndex,
    );
    if (!disableAnimations) return app;
    return MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: app,
    );
  }

  Future<void> dispose() async {
    controller.dispose();
    await pedometer.dispose();
  }
}
