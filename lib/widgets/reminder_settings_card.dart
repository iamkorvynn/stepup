import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/domain/reminder_schedule.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';

/// Settings card configuring daily reminders, evening goal nudges, and
/// Android notification permissions.
class ReminderSettingsCard extends StatelessWidget {
  const ReminderSettingsCard({
    super.key,
    required this.settings,
    required this.notificationPermission,
    required this.todayGoalMet,
    required this.onToggleReminder,
    required this.onPickReminderTime,
    required this.onToggleEveningNudge,
    required this.onPickEveningNudgeTime,
    required this.onRequestNotificationPermission,
  });

  final UserSettings settings;
  final AppPermissionStatus notificationPermission;
  final bool todayGoalMet;
  final ValueChanged<bool> onToggleReminder;
  final VoidCallback onPickReminderTime;
  final ValueChanged<bool> onToggleEveningNudge;
  final VoidCallback onPickEveningNudgeTime;
  final VoidCallback onRequestNotificationPermission;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final anyEnabled = settings.reminderEnabled || settings.eveningNudgeEnabled;
    final needsPermission = anyEnabled &&
        notificationPermission != AppPermissionStatus.granted &&
        notificationPermission != AppPermissionStatus.unavailable;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PhosphorIcon(
                  anyEnabled ? AppIcons.bellActive : AppIcons.bell,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Reminders', style: theme.textTheme.titleMedium),
                      Text(
                        ReminderSchedule.describeStatus(
                          settings: settings,
                          todayGoalMet: todayGoalMet,
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: settings.reminderEnabled,
              onChanged: onToggleReminder,
              title: const Text('Daily walk reminder'),
              subtitle: const Text('Gentle daily check-in at your chosen time'),
            ),
            AnimatedSize(
              duration: MotionConfig.duration(context, MotionConfig.fast),
              curve: MotionConfig.easeOut,
              child: settings.reminderEnabled
                  ? ListTile(
                      contentPadding: const EdgeInsets.only(left: 4),
                      leading: const PhosphorIcon(AppIcons.clock, size: 18),
                      title: const Text('Reminder time'),
                      trailing: FilledButton.tonal(
                        onPressed: onPickReminderTime,
                        child: Text(
                          ReminderSchedule.formatTime24Or12(
                            settings.reminderHour,
                            settings.reminderMinute,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const Divider(height: 20),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: settings.eveningNudgeEnabled,
              onChanged: onToggleEveningNudge,
              title: const Text('Evening goal-not-met nudge'),
              subtitle: const Text(
                'Skips automatically if you already reached today\'s goal',
              ),
            ),
            AnimatedSize(
              duration: MotionConfig.duration(context, MotionConfig.fast),
              curve: MotionConfig.easeOut,
              child: settings.eveningNudgeEnabled
                  ? ListTile(
                      contentPadding: const EdgeInsets.only(left: 4),
                      leading: const PhosphorIcon(AppIcons.moonStars, size: 18),
                      title: const Text('Evening nudge time'),
                      trailing: FilledButton.tonal(
                        onPressed: onPickEveningNudgeTime,
                        child: Text(
                          ReminderSchedule.formatTime24Or12(
                            settings.eveningNudgeHour,
                            settings.eveningNudgeMinute,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            if (needsPermission) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.streakContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    PhosphorIcon(
                      AppIcons.warning,
                      size: 18,
                      color: colors.streak,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Notification permission is needed to show scheduled reminders.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onStreakContainer,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onRequestNotificationPermission,
                      child: const Text('Allow'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
