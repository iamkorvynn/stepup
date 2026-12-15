import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/domain/step_math.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/pressable_scale.dart';

/// Card representing one day in the step history list with goal badge,
/// distance/calorie metrics, optional note, and tap-to-edit affordance.
class HistoryDayTile extends StatelessWidget {
  const HistoryDayTile({
    super.key,
    required this.record,
    required this.settings,
    required this.isToday,
    required this.onEdit,
  });

  final DailyStepRecord record;
  final UserSettings settings;
  final bool isToday;
  final VoidCallback onEdit;

  static final DateFormat _dayLabel = DateFormat('EEE, MMM d');
  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final date = DateKey.parse(record.dateKey);
    final distance = StepMath.distanceInUnit(
      steps: record.totalSteps,
      strideLengthMeters: settings.strideLengthMeters,
      unitSystem: settings.unitSystem,
    );
    final calories = StepMath.caloriesBurned(
      steps: record.totalSteps,
      strideLengthMeters: settings.strideLengthMeters,
      weightKg: settings.weightKg,
    );

    return Dismissible(
      key: ValueKey('history-tile-${record.dateKey}'),
      direction: DismissDirection.endToStart,
      movementDuration: MotionConfig.duration(context, MotionConfig.transition),
      dismissThresholds: const {DismissDirection.endToStart: 0.25},
      confirmDismiss: (_) async {
        onEdit();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.edit,
              size: 18,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 6),
            Text(
              'Edit',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      child: PressableScale(
        onTap: onEdit,
        pressedScale: 0.985,
        child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: record.goalMet
                      ? colors.successContainer
                      : theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Icon(
                    record.goalMet ? AppIcons.checkCircle : AppIcons.steps,
                    size: 20,
                    color: record.goalMet
                        ? colors.success
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isToday ? 'Today' : _dayLabel.format(date),
                          style: theme.textTheme.titleSmall,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: record.goalMet
                                ? colors.successContainer
                                : theme.colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            record.goalMet ? 'Goal met' : 'Missed',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: record.goalMet
                                  ? colors.onSuccessContainer
                                  : colors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${distance.toStringAsFixed(2)} ${settings.unitSystem.distanceUnit}'
                      ' · ${calories.round()} kcal',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (record.note != null && record.note!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        record.note!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _numberFormat.format(record.totalSteps),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    '/ ${_numberFormat.format(record.goalSteps)}',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
              const SizedBox(width: 4),
              Icon(
                AppIcons.edit,
                size: 16,
                color: colors.textMuted,
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
