import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/controllers/step_controller_scope.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/screens/formulas_info_screen.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/app_page_route.dart';
import 'package:stepup/widgets/clear_data_dialog.dart';
import 'package:stepup/widgets/export_preview_sheet.dart';
import 'package:stepup/widgets/number_setting_dialog.dart';
import 'package:stepup/widgets/reminder_settings_card.dart';
import 'package:stepup/widgets/staggered_entrance.dart';
import 'package:stepup/widgets/stepup_sheet.dart';
import 'package:stepup/widgets/stepup_snackbar.dart';
import 'package:stepup/widgets/theme_mode_selector.dart';

/// Settings screen for goals, stride/weight calibration, units, theme,
/// reminders, permissions, and local data export/reset.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  Future<void> _editDailyGoal(
    BuildContext context,
    StepController controller,
  ) async {
    final result = await showDialog<double>(
      context: context,
      builder: (_) => NumberSettingDialog(
        title: 'Daily step goal',
        label: 'Target steps per day',
        initialValue: controller.settings.dailyStepGoal.toDouble(),
        min: UserSettings.minDailyStepGoal.toDouble(),
        max: UserSettings.maxDailyStepGoal.toDouble(),
        allowDecimal: false,
        unitSuffix: 'steps',
        helperText: 'Updates today\'s goal ring without altering past records.',
      ),
    );
    if (result == null || !context.mounted) return;
    await controller.updateSettings(
      controller.settings.copyWith(dailyStepGoal: result.round()),
    );
    if (context.mounted) {
      showStepUpSnackBar(
        context,
        message: 'Daily goal set to ${_numberFormat.format(result.round())} steps',
      );
    }
  }

  Future<void> _editStrideLength(
    BuildContext context,
    StepController controller,
  ) async {
    final units = controller.settings.unitSystem;
    final currentDisplay =
        units.strideDisplayFromMeters(controller.settings.strideLengthMeters);
    final minDisplay =
        units.strideDisplayFromMeters(UserSettings.minStrideLengthMeters);
    final maxDisplay =
        units.strideDisplayFromMeters(UserSettings.maxStrideLengthMeters);

    final result = await showDialog<double>(
      context: context,
      builder: (_) => NumberSettingDialog(
        title: 'Stride length',
        label: 'Average stride',
        initialValue: currentDisplay,
        min: minDisplay,
        max: maxDisplay,
        allowDecimal: true,
        unitSuffix: units.strideUnit,
        helperText: 'Used to estimate walking distance and calories.',
        showHeightEstimator: true,
      ),
    );
    if (result == null || !context.mounted) return;
    await controller.updateSettings(
      controller.settings.copyWith(
        strideLengthMeters: units.strideMetersFromDisplay(result),
      ),
    );
    if (context.mounted) {
      showStepUpSnackBar(context, message: 'Stride length updated');
    }
  }

  Future<void> _editWeight(
    BuildContext context,
    StepController controller,
  ) async {
    final units = controller.settings.unitSystem;
    final currentDisplay =
        units.weightDisplayFromKg(controller.settings.weightKg);
    final minDisplay = units.weightDisplayFromKg(UserSettings.minWeightKg);
    final maxDisplay = units.weightDisplayFromKg(UserSettings.maxWeightKg);

    final result = await showDialog<double>(
      context: context,
      builder: (_) => NumberSettingDialog(
        title: 'Body weight',
        label: 'Weight',
        initialValue: currentDisplay,
        min: minDisplay,
        max: maxDisplay,
        allowDecimal: true,
        unitSuffix: units.weightUnit,
        helperText: 'Used to estimate walking calorie burn (kcal).',
      ),
    );
    if (result == null || !context.mounted) return;
    await controller.updateSettings(
      controller.settings.copyWith(
        weightKg: units.weightKgFromDisplay(result),
      ),
    );
    if (context.mounted) {
      showStepUpSnackBar(context, message: 'Weight updated');
    }
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    StepController controller, {
    required bool isEveningNudge,
  }) async {
    final initial = isEveningNudge
        ? controller.settings.eveningNudgeTime
        : controller.settings.reminderTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !context.mounted) return;

    final next = isEveningNudge
        ? controller.settings.copyWith(
            eveningNudgeHour: picked.hour,
            eveningNudgeMinute: picked.minute,
          )
        : controller.settings.copyWith(
            reminderHour: picked.hour,
            reminderMinute: picked.minute,
          );
    await controller.updateSettings(next);
  }

  Future<void> _openExport(
    BuildContext context,
    StepController controller,
  ) async {
    await showStepUpSheet<void>(
      context: context,
      builder: (_) => ExportPreviewSheet(
        jsonData: controller.exportJson(),
        csvData: controller.exportCsv(),
      ),
    );
  }

  Future<void> _confirmClearAll(
    BuildContext context,
    StepController controller,
  ) async {
    final choice = await showDialog<ClearDataChoice>(
      context: context,
      builder: (_) => const ClearDataDialog(),
    );
    if (choice == null || !context.mounted) return;
    await controller.clearAllData(resetSettings: choice.resetSettings);
    if (context.mounted) {
      showStepUpSnackBar(
        context,
        message: choice.resetSettings
            ? 'All data and preferences cleared'
            : 'All step history cleared',
        icon: AppIcons.trash,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = StepControllerScope.of(context);
    final theme = Theme.of(context);
    final settings = controller.settings;
    final units = settings.unitSystem;

    final strideText =
        '${units.strideDisplayFromMeters(settings.strideLengthMeters).toStringAsFixed(1)} ${units.strideUnit}';
    final weightText =
        '${units.weightDisplayFromKg(settings.weightKg).toStringAsFixed(1)} ${units.weightUnit}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      children: [
        StaggeredEntrance(
          index: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Settings', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 2),
              Text(
                'Goals, calibration, reminders & local storage',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StaggeredEntrance(
          index: 1,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(AppIcons.target, size: 20),
                    title: const Text('Daily step goal'),
                    subtitle: Text(
                      '${_numberFormat.format(settings.dailyStepGoal)} steps',
                    ),
                    trailing: const Icon(AppIcons.edit, size: 18),
                    onTap: () => _editDailyGoal(context, controller),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(AppIcons.ruler, size: 20),
                    title: const Text('Stride length'),
                    subtitle: Text(strideText),
                    trailing: const Icon(AppIcons.edit, size: 18),
                    onTap: () => _editStrideLength(context, controller),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(AppIcons.weight, size: 20),
                    title: const Text('Body weight'),
                    subtitle: Text(weightText),
                    trailing: const Icon(AppIcons.edit, size: 18),
                    onTap: () => _editWeight(context, controller),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Units', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<UnitSystem>(
                            segments: const [
                              ButtonSegment(
                                value: UnitSystem.metric,
                                label: Text('Metric (km, cm, kg)'),
                              ),
                              ButtonSegment(
                                value: UnitSystem.imperial,
                                label: Text('Imperial (mi, in, lb)'),
                              ),
                            ],
                            selected: {settings.unitSystem},
                            onSelectionChanged: (sel) {
                              controller.updateSettings(
                                settings.copyWith(unitSystem: sel.first),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          index: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appearance', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  ThemeModeSelector(
                    selected: settings.themeMode,
                    onChanged: (mode) => controller.updateSettings(
                      settings.copyWith(themeMode: mode),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          index: 3,
          child: ReminderSettingsCard(
            settings: settings,
            notificationPermission: controller.notificationPermission,
            todayGoalMet: controller.todayRecord.goalMet,
            onToggleReminder: (enabled) async {
              await controller.updateSettings(
                settings.copyWith(reminderEnabled: enabled),
              );
            },
            onPickReminderTime: () => _pickReminderTime(
              context,
              controller,
              isEveningNudge: false,
            ),
            onToggleEveningNudge: (enabled) async {
              await controller.updateSettings(
                settings.copyWith(eveningNudgeEnabled: enabled),
              );
            },
            onPickEveningNudgeTime: () => _pickReminderTime(
              context,
              controller,
              isEveningNudge: true,
            ),
            onRequestNotificationPermission:
                controller.requestNotificationPermission,
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          index: 4,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(AppIcons.shieldCheck, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Step Sensor & Permissions',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _permissionDescription(
                      controller.activityPermission,
                      controller.sensorState,
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (controller.activityPermission ==
                              AppPermissionStatus.denied ||
                          controller.activityPermission ==
                              AppPermissionStatus.unknown)
                        FilledButton.tonalIcon(
                          onPressed: controller.requestActivityPermission,
                          icon: const Icon(
                            AppIcons.shieldCheck,
                            size: 16,
                          ),
                          label: const Text('Request Permission'),
                        ),
                      if (controller.activityPermission ==
                          AppPermissionStatus.permanentlyDenied)
                        FilledButton.tonalIcon(
                          onPressed: controller.openSystemSettings,
                          icon: const Icon(AppIcons.settings, size: 16),
                          label: const Text('Open App Settings'),
                        ),
                      OutlinedButton.icon(
                        onPressed: controller.refresh,
                        icon: const Icon(AppIcons.refresh, size: 16),
                        label: const Text('Refresh Status'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          index: 5,
          child: Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(AppIcons.target, size: 20),
                  title: const Text('How StepUp calculates'),
                  subtitle: const Text('Formulas, sensor merge rule & privacy'),
                  trailing: const Icon(AppIcons.chevronRight, size: 16),
                  onTap: () {
                    Navigator.of(context).push(
                      AppPageRoute<void>(
                        builder: (_) => const FormulasInfoScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(AppIcons.exportData, size: 20),
                  title: const Text('Export step history'),
                  subtitle: const Text('View or copy JSON & CSV offline'),
                  trailing: const Icon(AppIcons.chevronRight, size: 16),
                  onTap: () => _openExport(context, controller),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    AppIcons.trash,
                    size: 20,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Clear all local data',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  subtitle: const Text('Delete stored days and checkpoints'),
                  onTap: () => _confirmClearAll(context, controller),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _permissionDescription(
    AppPermissionStatus permission,
    SensorStreamState sensorState,
  ) {
    if (sensorState == SensorStreamState.unavailable ||
        permission == AppPermissionStatus.unavailable) {
      return 'Status: Hardware pedometer unavailable on this platform. Manual step logging remains active.';
    }
    return switch (permission) {
      AppPermissionStatus.granted =>
        'Status: Physical Activity permission granted. Hardware sensor steps combine additively with manual adjustments.',
      AppPermissionStatus.permanentlyDenied =>
        'Status: Permanently denied in system settings. Enable Physical Activity in App Settings or log steps manually.',
      AppPermissionStatus.denied || AppPermissionStatus.unknown =>
        'Status: Permission not yet granted. Allow Physical Activity to count steps automatically.',
      AppPermissionStatus.unavailable =>
        'Status: Unavailable on this device.',
    };
  }
}
