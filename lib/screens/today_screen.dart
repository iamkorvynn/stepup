import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/controllers/step_controller_scope.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/domain/step_milestone.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/empty_illustrations.dart';
import 'package:stepup/widgets/goal_celebration_banner.dart';
import 'package:stepup/widgets/goal_progress_ring.dart';
import 'package:stepup/widgets/manual_entry_sheet.dart';
import 'package:stepup/widgets/metric_tile.dart';
import 'package:stepup/widgets/permission_banner.dart';
import 'package:stepup/widgets/pressable_scale.dart';
import 'package:stepup/widgets/shimmer_box.dart';
import 'package:stepup/widgets/staggered_entrance.dart';
import 'package:stepup/widgets/stepup_sheet.dart';
import 'package:stepup/widgets/stepup_snackbar.dart';
import 'package:stepup/widgets/streak_badge.dart';

/// Home dashboard displaying today's animated step goal ring, live sensor
/// status, quick manual logging, and distance/calorie/streak metrics.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  int _dismissedGoalEvents = 0;

  static final DateFormat _headerDate = DateFormat('EEEE, MMM d');
  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  Future<void> _openManualSheet(
    BuildContext context,
    StepController controller, {
    ManualEntryMode initialMode = ManualEntryMode.add,
  }) async {
    final result = await showStepUpSheet<ManualEntryResult>(
      context: context,
      builder: (_) => ManualEntrySheet(
        todayKey: controller.todayKey,
        currentDaySteps: controller.todaySteps,
        stepsLookup: (key) => controller.records
            .where((r) => r.dateKey == key)
            .fold<int>(0, (_, r) => r.totalSteps),
        initialMode: initialMode,
      ),
    );
    if (result == null || !context.mounted) return;

    if (result.mode == ManualEntryMode.add) {
      await controller.addManualSteps(
        result.steps,
        dateKey: result.dateKey,
        note: result.note,
      );
      if (context.mounted) {
        showStepUpSnackBar(
          context,
          message: 'Added ${_numberFormat.format(result.steps)} steps',
        );
      }
    } else {
      await controller.setDayTotalSteps(
        result.dateKey,
        result.steps,
        note: result.note,
      );
      if (context.mounted) {
        showStepUpSnackBar(
          context,
          message: 'Updated total to ${_numberFormat.format(result.steps)} steps',
        );
      }
    }
  }

  Future<void> _quickAdd(
    BuildContext context,
    StepController controller,
    int amount,
  ) async {
    HapticFeedback.lightImpact();
    await controller.addManualSteps(amount);
    if (context.mounted) {
      showStepUpSnackBar(
        context,
        message: '+${_numberFormat.format(amount)} steps logged',
      );
    }
  }

  Future<void> _handlePermissionRequest(
    BuildContext context,
    StepController controller,
  ) async {
    final status = await controller.requestActivityPermission();
    if (!context.mounted) return;
    if (status == AppPermissionStatus.granted) {
      showStepUpSnackBar(context, message: 'Step sensor enabled');
    } else if (status == AppPermissionStatus.permanentlyDenied) {
      showStepUpSnackBar(
        context,
        message: 'Permission blocked — open system settings to allow',
        icon: AppIcons.warning,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = StepControllerScope.of(context);
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);

    if (controller.isLoading) {
      return const DashboardSkeleton();
    }

    final record = controller.todayRecord;
    final settings = controller.settings;
    final streak = controller.streakSummary;
    final milestone = StepMilestone.evaluate(
      steps: record.totalSteps,
      goalSteps: record.goalSteps,
    );
    final showCelebration = record.goalMet &&
        controller.goalReachedEvents > _dismissedGoalEvents;
    final todayDate = DateKey.parse(controller.todayKey);

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          StaggeredEntrance(
            index: 0,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today', style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _headerDate.format(todayDate),
                            style: theme.textTheme.bodySmall,
                          ),
                          _SensorStatusChip(
                            sensorState: controller.sensorState,
                            pedestrianStatus: controller.pedestrianStatus,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                StreakBadge(
                  streakDays: streak.currentStreak,
                  todayGoalMet: streak.todayGoalMet,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GoalCelebrationBanner(
            visible: showCelebration,
            goalSteps: record.goalSteps,
            onDismiss: () {
              setState(() {
                _dismissedGoalEvents = controller.goalReachedEvents;
              });
            },
          ),
          PermissionBanner(
            permissionStatus: controller.activityPermission,
            sensorState: controller.sensorState,
            onRequestPermission: () =>
                _handlePermissionRequest(context, controller),
            onOpenSettings: controller.openSystemSettings,
            onAddManual: () => _openManualSheet(context, controller),
          ),
          if (controller.sensorState != SensorStreamState.listening ||
              !controller.activityPermission.isGranted)
            const SizedBox(height: 14),
          StaggeredEntrance(
            index: 1,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                child: Column(
                  children: [
                    GoalProgressRing(
                      steps: record.totalSteps,
                      goalSteps: record.goalSteps,
                    ),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: MotionConfig.duration(
                        context,
                        MotionConfig.fast,
                      ),
                      child: Column(
                        key: ValueKey(milestone.title),
                        children: [
                          Text(
                            milestone.title,
                            style: theme.textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            milestone.subtitle,
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: PressableScale(
                            enableHaptics: true,
                            onTap: () => _openManualSheet(context, controller),
                            child: FilledButton.icon(
                              onPressed: () =>
                                  _openManualSheet(context, controller),
                              icon: const Icon(AppIcons.add, size: 18),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Add Steps'),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PressableScale(
                            onTap: () => _openManualSheet(
                              context,
                              controller,
                              initialMode: ManualEntryMode.setTotal,
                            ),
                            child: OutlinedButton.icon(
                              onPressed: () => _openManualSheet(
                                context,
                                controller,
                                initialMode: ManualEntryMode.setTotal,
                              ),
                              icon: const Icon(AppIcons.edit, size: 18),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Edit Today'),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [500, 1000, 2500]
                          .map(
                            (amount) => ActionChip(
                              avatar: const Icon(
                                AppIcons.add,
                                size: 14,
                              ),
                              label: Text(
                                '+${_numberFormat.format(amount)}',
                              ),
                              onPressed: () =>
                                  _quickAdd(context, controller, amount),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (record.totalSteps == 0)
            StaggeredEntrance(
              index: 2,
              child: EmptyStepsIllustration(
                onAddSteps: () => _openManualSheet(context, controller),
              ),
            )
          else ...[
            StaggeredEntrance(
              index: 2,
              child: Row(
                children: [
                  Expanded(
                    child: MetricTile(
                      icon: AppIcons.distance,
                      iconColor: theme.colorScheme.secondary,
                      iconBackground: theme.colorScheme.secondaryContainer,
                      value:
                          '${controller.todayDistanceInUnit.toStringAsFixed(2)} ${settings.unitSystem.distanceUnit}',
                      label: 'Distance',
                      subtitle:
                          '${settings.unitSystem.strideDisplayFromMeters(settings.strideLengthMeters).toStringAsFixed(0)} ${settings.unitSystem.strideUnit} stride',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MetricTile(
                      icon: AppIcons.calories,
                      iconColor: theme.colorScheme.primary,
                      iconBackground: theme.colorScheme.primaryContainer,
                      value: '${controller.todayCalories.round()} kcal',
                      label: 'Calories Est.',
                      subtitle: '${controller.todayActiveMinutes} min active',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StaggeredEntrance(
              index: 3,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            AppIcons.target,
                            size: 18,
                            color: colors.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Step Source Breakdown',
                            style: theme.textTheme.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          _SourceStat(
                            label: 'Device sensor',
                            value: _numberFormat.format(record.safeSensorSteps),
                          ),
                          _SourceStat(
                            label: 'Manual adj.',
                            value: record.manualSteps >= 0
                                ? '+${_numberFormat.format(record.manualSteps)}'
                                : _numberFormat.format(record.manualSteps),
                          ),
                          _SourceStat(
                            label: 'Combined',
                            value: _numberFormat.format(record.totalSteps),
                          ),
                        ],
                      ),
                      if (record.note != null && record.note!.isNotEmpty) ...[
                        const Divider(height: 20),
                        Row(
                          children: [
                            Icon(
                              AppIcons.note,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                record.note!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SensorStatusChip extends StatelessWidget {
  const _SensorStatusChip({
    required this.sensorState,
    required this.pedestrianStatus,
  });

  final SensorStreamState sensorState;
  final String pedestrianStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);

    final (String label, Color bg, Color fg) = switch (sensorState) {
      SensorStreamState.listening => pedestrianStatus == 'walking'
          ? ('Walking', colors.successContainer, colors.onSuccessContainer)
          : ('Sensor live', colors.successContainer, colors.onSuccessContainer),
      SensorStreamState.permissionRequired => (
          'Sensor paused',
          colors.streakContainer,
          colors.onStreakContainer,
        ),
      SensorStreamState.unavailable => (
          'Manual mode',
          theme.colorScheme.secondaryContainer,
          theme.colorScheme.onSecondaryContainer,
        ),
      SensorStreamState.error => (
          'Sensor error',
          theme.colorScheme.errorContainer,
          theme.colorScheme.onErrorContainer,
        ),
      SensorStreamState.idle => (
          'Initializing',
          theme.colorScheme.surfaceContainer,
          colors.textMuted,
        ),
    };

    return AnimatedContainer(
      duration: MotionConfig.duration(context, MotionConfig.fast),
      curve: MotionConfig.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: AnimatedSwitcher(
        duration: MotionConfig.duration(context, MotionConfig.fast),
        child: Text(
          key: ValueKey(label),
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: fg,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SourceStat extends StatelessWidget {
  const _SourceStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 2),
        AnimatedSwitcher(
          duration: MotionConfig.duration(context, MotionConfig.fast),
          child: Text(
            key: ValueKey(value),
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
