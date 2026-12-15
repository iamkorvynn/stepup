import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';

/// Explain-then-request sensor permission banner with graceful manual-entry
/// fallback when permission is denied or hardware pedometer is unavailable.
class PermissionBanner extends StatelessWidget {
  const PermissionBanner({
    super.key,
    required this.permissionStatus,
    required this.sensorState,
    required this.onRequestPermission,
    required this.onOpenSettings,
    required this.onAddManual,
  });

  final AppPermissionStatus permissionStatus;
  final SensorStreamState sensorState;
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenSettings;
  final VoidCallback onAddManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);

    if (sensorState == SensorStreamState.listening &&
        permissionStatus.isGranted) {
      return const SizedBox.shrink();
    }

    final isUnavailable = sensorState == SensorStreamState.unavailable ||
        permissionStatus == AppPermissionStatus.unavailable;
    final isPermanentlyDenied =
        permissionStatus == AppPermissionStatus.permanentlyDenied;
    final isError = sensorState == SensorStreamState.error;

    final String title;
    final String description;
    final IconData icon;
    final Color accent;
    final Color container;

    if (isUnavailable) {
      title = 'Manual step tracking active';
      description =
          'No hardware pedometer detected here. Log your daily steps manually anytime — all charts, goals, and streaks work offline.';
      icon = AppIcons.walking;
      accent = theme.colorScheme.secondary;
      container = theme.colorScheme.secondaryContainer;
    } else if (isPermanentlyDenied) {
      title = 'Activity permission disabled';
      description =
          'Enable Physical Activity in system settings for automatic counting, or continue logging steps manually.';
      icon = AppIcons.warning;
      accent = colors.streak;
      container = colors.streakContainer;
    } else if (isError) {
      title = 'Step sensor paused';
      description =
          'The pedometer stream reported an error. You can retry sensor access or add your steps manually.';
      icon = AppIcons.warning;
      accent = theme.colorScheme.error;
      container = theme.colorScheme.errorContainer;
    } else {
      title = 'Enable automatic step counting';
      description =
          'StepUp uses your device\'s motion sensor to track steps locally on your phone. Nothing leaves your device.';
      icon = AppIcons.shieldCheck;
      accent = theme.colorScheme.primary;
      container = theme.colorScheme.primaryContainer;
    }

    return AnimatedSize(
      duration: MotionConfig.duration(context, MotionConfig.fast),
      curve: MotionConfig.easeOut,
      child: Card(
        color: theme.colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: container,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: PhosphorIcon(icon, size: 20, color: accent),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!isUnavailable && !isPermanentlyDenied)
                    FilledButton.tonalIcon(
                      onPressed: onRequestPermission,
                      icon: const PhosphorIcon(AppIcons.shieldCheck, size: 16),
                      label: const Text('Allow Step Sensor'),
                    ),
                  if (isPermanentlyDenied)
                    FilledButton.tonalIcon(
                      onPressed: onOpenSettings,
                      icon: const PhosphorIcon(AppIcons.settings, size: 16),
                      label: const Text('Open Settings'),
                    ),
                  OutlinedButton.icon(
                    onPressed: onAddManual,
                    icon: const PhosphorIcon(AppIcons.add, size: 16),
                    label: const Text('Log Steps Manually'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
