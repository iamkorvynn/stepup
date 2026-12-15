import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stepup/app.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/data/settings_repository.dart';
import 'package:stepup/data/sqlite_step_repository.dart';
import 'package:stepup/data/step_database.dart';
import 'package:stepup/services/notification_scheduler.dart';
import 'package:stepup/services/pedometer_client.dart';
import 'package:stepup/services/permission_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await StepDatabase.open();
  final prefs = await SharedPreferences.getInstance();

  final controller = StepController(
    stepRepository: SqliteStepRepository(db),
    settingsRepository: SharedPreferencesSettingsRepository(prefs),
    pedometerClient: const DevicePedometerClient(),
    permissionService: const DevicePermissionService(),
    notificationScheduler: LocalNotificationScheduler(),
  );

  unawaited(controller.initialize());

  runApp(StepUpApp(controller: controller));
}
