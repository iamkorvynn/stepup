import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:stepup/data/settings_repository.dart';
import 'package:stepup/data/step_repository.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/domain/export_formatter.dart';
import 'package:stepup/domain/history_stats.dart';
import 'package:stepup/domain/step_math.dart';
import 'package:stepup/domain/streak_calculator.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/domain/weekly_trend.dart';
import 'package:stepup/services/notification_scheduler.dart';
import 'package:stepup/services/pedometer_client.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/services/sensor_sync_service.dart';

enum SensorStreamState {
  idle,
  listening,
  permissionRequired,
  unavailable,
  error,
}

/// Primary application controller coordinating persisted records, live sensor
/// updates, manual adjustments, streaks, reminders, and settings.
class StepController extends ChangeNotifier {
  StepController({
    required StepRepository stepRepository,
    required this._settingsRepository,
    required this._pedometerClient,
    required this._permissionService,
    required this._notificationScheduler,
    DateTime Function()? clock,
  })  : _stepRepository = stepRepository,
        _sensorSync = SensorSyncService(stepRepository),
        _clock = clock ?? DateTime.now;

  final StepRepository _stepRepository;
  final SettingsRepository _settingsRepository;
  final PedometerClient _pedometerClient;
  final PermissionService _permissionService;
  final NotificationScheduler _notificationScheduler;
  final SensorSyncService _sensorSync;
  final DateTime Function() _clock;

  StreamSubscription<int>? _stepSub;
  StreamSubscription<String>? _statusSub;
  Future<void> _sensorQueue = Future<void>.value();

  bool _isLoading = true;
  bool _isDisposed = false;
  UserSettings _settings = const UserSettings();
  List<DailyStepRecord> _records = const [];
  AppPermissionStatus _activityPermission = AppPermissionStatus.unknown;
  AppPermissionStatus _notificationPermission = AppPermissionStatus.unknown;
  SensorStreamState _sensorState = SensorStreamState.idle;
  String _pedestrianStatus = 'unknown';
  String? _sensorErrorMessage;
  int _goalReachedEvents = 0;

  bool get isLoading => _isLoading;
  UserSettings get settings => _settings;
  List<DailyStepRecord> get records => List.unmodifiable(_records);
  AppPermissionStatus get activityPermission => _activityPermission;
  AppPermissionStatus get notificationPermission => _notificationPermission;
  SensorStreamState get sensorState => _sensorState;
  String get pedestrianStatus => _pedestrianStatus;
  String? get sensorErrorMessage => _sensorErrorMessage;
  int get goalReachedEvents => _goalReachedEvents;

  @visibleForTesting
  Future<void> get pendingSensorWork => _sensorQueue;

  String get todayKey => DateKey.fromDateTime(_clock());

  DailyStepRecord get todayRecord {
    final key = todayKey;
    for (final rec in _records) {
      if (rec.dateKey == key) return rec;
    }
    return DailyStepRecord(
      dateKey: key,
      sensorSteps: 0,
      manualSteps: 0,
      goalSteps: _settings.dailyStepGoal,
      updatedAtMillis: _clock().millisecondsSinceEpoch,
    );
  }

  int get todaySteps => todayRecord.totalSteps;

  double get todayDistanceInUnit => StepMath.distanceInUnit(
        steps: todaySteps,
        strideLengthMeters: _settings.strideLengthMeters,
        unitSystem: _settings.unitSystem,
      );

  double get todayCalories => StepMath.caloriesBurned(
        steps: todaySteps,
        strideLengthMeters: _settings.strideLengthMeters,
        weightKg: _settings.weightKg,
      );

  int get todayActiveMinutes => StepMath.estimatedActiveMinutes(todaySteps);

  StreakSummary get streakSummary => StreakCalculator.calculate(
        records: _records,
        todayKey: todayKey,
      );

  List<DailyStepRecord> get activeHistoryRecords => _records
      .where((r) => r.hasAnyActivity)
      .toList(growable: false);

  ChartSeries buildChartSeries({
    required ChartRange range,
    int windowOffset = 0,
  }) {
    return ChartSeriesBuilder.build(
      range: range,
      todayKey: todayKey,
      defaultGoalSteps: _settings.dailyStepGoal,
      records: _records,
      windowOffset: windowOffset,
    );
  }

  HistoryStats computeStats({
    required ChartRange range,
    int windowOffset = 0,
  }) {
    final series = buildChartSeries(range: range, windowOffset: windowOffset);
    final windowKeys = series.points.map((p) => p.dateKey).toSet();
    final windowRecords = _records.where((r) => windowKeys.contains(r.dateKey));
    return HistoryStats.fromRecords(windowRecords);
  }

  HistoryStats get allTimeStats => HistoryStats.fromRecords(_records);

  WeeklyTrendComparison computeWeeklyTrend({int windowOffset = 0}) {
    final endKey = DateKey.addDays(todayKey, -(windowOffset * 7));
    return WeeklyTrendCalculator.compare(
      records: _records,
      endDateKey: endKey,
    );
  }

  Future<void> initialize() async {
    _isLoading = true;
    _notifySafely();

    _settings = await _settingsRepository.loadSettings();
    _records = await _stepRepository.getAllRecords();
    await _notificationScheduler.initialize();

    _activityPermission = await _permissionService.checkActivityRecognition();
    _notificationPermission = await _permissionService.checkNotifications();

    await _syncSensorSubscription();
    await _syncReminders();

    _isLoading = false;
    _notifySafely();
  }

  Future<void> refresh() async {
    _records = await _stepRepository.getAllRecords();
    _activityPermission = await _permissionService.checkActivityRecognition();
    _notificationPermission = await _permissionService.checkNotifications();
    await _syncSensorSubscription();
    await _syncReminders();
    _notifySafely();
  }

  Future<AppPermissionStatus> requestActivityPermission() async {
    _activityPermission =
        await _permissionService.requestActivityRecognition();
    await _syncSensorSubscription();
    _notifySafely();
    return _activityPermission;
  }

  Future<AppPermissionStatus> requestNotificationPermission() async {
    _notificationPermission =
        await _permissionService.requestNotifications();
    await _syncReminders();
    _notifySafely();
    return _notificationPermission;
  }

  Future<bool> openSystemSettings() {
    return _permissionService.openSystemAppSettings();
  }

  Future<void> _syncSensorSubscription() async {
    if (!_pedometerClient.isSupported ||
        _activityPermission == AppPermissionStatus.unavailable) {
      await _cancelSensorStreams();
      _sensorState = SensorStreamState.unavailable;
      return;
    }

    if (!_activityPermission.isGranted) {
      await _cancelSensorStreams();
      _sensorState = SensorStreamState.permissionRequired;
      return;
    }

    if (_stepSub != null) {
      _sensorState = SensorStreamState.listening;
      return;
    }

    _sensorState = SensorStreamState.listening;
    _sensorErrorMessage = null;

    _stepSub = _pedometerClient.stepCountStream.listen(
      (rawSteps) {
        _sensorQueue = _sensorQueue.then((_) => _handleSensorReading(rawSteps));
      },
      onError: (Object error) {
        _sensorState = SensorStreamState.error;
        _sensorErrorMessage = error.toString();
        _notifySafely();
      },
      cancelOnError: false,
    );

    _statusSub = _pedometerClient.pedestrianStatusStream.listen(
      (status) {
        if (_pedestrianStatus != status) {
          _pedestrianStatus = status;
          _notifySafely();
        }
      },
      onError: (_) {},
      cancelOnError: false,
    );
  }

  Future<void> _handleSensorReading(int rawSteps) async {
    if (_isDisposed) return;
    final wasGoalMet = todayRecord.goalMet;
    final now = _clock();
    await _sensorSync.applyRawBootSteps(
      rawBootSteps: rawSteps,
      todayKey: DateKey.fromDateTime(now),
      defaultGoalSteps: _settings.dailyStepGoal,
      nowMillis: now.millisecondsSinceEpoch,
    );
    _records = await _stepRepository.getAllRecords();
    final isNowGoalMet = todayRecord.goalMet;
    if (!wasGoalMet && isNowGoalMet) {
      _goalReachedEvents++;
      await _syncReminders();
    }
    _notifySafely();
  }

  /// Adds [deltaSteps] to [dateKey] (defaults to today) as manual adjustment.
  Future<void> addManualSteps(
    int deltaSteps, {
    String? dateKey,
    String? note,
  }) async {
    if (deltaSteps == 0) return;
    final targetKey = dateKey ?? todayKey;
    final wasTodayGoalMet = todayRecord.goalMet;
    final now = _clock();

    await _stepRepository.addManualSteps(
      dateKey: targetKey,
      deltaSteps: deltaSteps,
      defaultGoalSteps: _settings.dailyStepGoal,
      updatedAtMillis: now.millisecondsSinceEpoch,
      note: note,
    );
    _records = await _stepRepository.getAllRecords();
    await _checkGoalCrossed(wasTodayGoalMet: wasTodayGoalMet);
    _notifySafely();
  }

  /// Sets the exact combined step total for [dateKey] while preserving raw
  /// sensor steps separately.
  Future<void> setDayTotalSteps(
    String dateKey,
    int targetTotalSteps, {
    String? note,
  }) async {
    final wasTodayGoalMet = todayRecord.goalMet;
    final now = _clock();

    await _stepRepository.setDayTotalSteps(
      dateKey: dateKey,
      targetTotalSteps: targetTotalSteps,
      defaultGoalSteps: _settings.dailyStepGoal,
      updatedAtMillis: now.millisecondsSinceEpoch,
      note: note,
    );
    _records = await _stepRepository.getAllRecords();
    await _checkGoalCrossed(wasTodayGoalMet: wasTodayGoalMet);
    _notifySafely();
  }

  Future<void> clearManualSteps(String dateKey) async {
    final now = _clock();
    await _stepRepository.clearManualSteps(
      dateKey: dateKey,
      updatedAtMillis: now.millisecondsSinceEpoch,
    );
    _records = await _stepRepository.getAllRecords();
    await _syncReminders();
    _notifySafely();
  }

  Future<void> updateSettings(UserSettings next) async {
    final sanitized = next.sanitized();
    final goalChanged = sanitized.dailyStepGoal != _settings.dailyStepGoal;
    final wasTodayGoalMet = todayRecord.goalMet;

    _settings = sanitized;
    await _settingsRepository.saveSettings(sanitized);

    if (goalChanged) {
      await _stepRepository.updateGoalSnapshot(
        dateKey: todayKey,
        goalSteps: sanitized.dailyStepGoal,
        updatedAtMillis: _clock().millisecondsSinceEpoch,
      );
      _records = await _stepRepository.getAllRecords();
      if (!wasTodayGoalMet && todayRecord.goalMet) {
        _goalReachedEvents++;
      }
    }

    await _syncReminders();
    _notifySafely();
  }

  Future<void> _checkGoalCrossed({required bool wasTodayGoalMet}) async {
    final nowMet = todayRecord.goalMet;
    if (!wasTodayGoalMet && nowMet) {
      _goalReachedEvents++;
      await _syncReminders();
    } else if (wasTodayGoalMet != nowMet) {
      await _syncReminders();
    }
  }

  Future<void> _syncReminders() async {
    await _notificationScheduler.syncReminders(
      settings: _settings,
      todayGoalMet: todayRecord.goalMet,
      nowOverride: _clock(),
    );
  }

  String exportJson() => ExportFormatter.toJson(
        records: _records,
        settings: _settings,
        exportedAt: _clock(),
      );

  String exportCsv() => ExportFormatter.toCsv(
        records: _records,
        settings: _settings,
      );

  Future<void> clearAllData({bool resetSettings = false}) async {
    await _stepRepository.clearAllData();
    _records = const [];
    _goalReachedEvents = 0;
    if (resetSettings) {
      await _settingsRepository.resetSettings();
      _settings = const UserSettings();
    }
    await _syncReminders();
    _notifySafely();
  }

  Future<void> _cancelSensorStreams() async {
    await _stepSub?.cancel();
    await _statusSub?.cancel();
    _stepSub = null;
    _statusSub = null;
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_cancelSensorStreams());
    super.dispose();
  }
}
