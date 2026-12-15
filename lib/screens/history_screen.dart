import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/controllers/step_controller_scope.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/chart_range_selector.dart';
import 'package:stepup/widgets/edit_day_sheet.dart';
import 'package:stepup/widgets/empty_illustrations.dart';
import 'package:stepup/widgets/history_day_tile.dart';
import 'package:stepup/widgets/manual_entry_sheet.dart';
import 'package:stepup/widgets/shimmer_box.dart';
import 'package:stepup/widgets/staggered_entrance.dart';
import 'package:stepup/widgets/step_bar_chart.dart';
import 'package:stepup/widgets/stepup_sheet.dart';
import 'package:stepup/widgets/stepup_snackbar.dart';
import 'package:stepup/widgets/summary_stats_grid.dart';
import 'package:stepup/widgets/weekly_trend_chip.dart';

/// History and analytics screen showing streaks, week/month bar charts,
/// summary stats, and editable day-by-day step records.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  ChartRange _range = ChartRange.week;
  int _windowOffset = 0;

  static final DateFormat _rangeLabel = DateFormat('MMM d');
  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  Future<void> _openEditDay(
    BuildContext context,
    StepController controller,
    DailyStepRecord record,
  ) async {
    final result = await showStepUpSheet<EditDayResult>(
      context: context,
      builder: (_) => EditDaySheet(record: record),
    );
    if (result == null || !context.mounted) return;

    if (result.clearManual) {
      await controller.clearManualSteps(record.dateKey);
      if (context.mounted) {
        showStepUpSnackBar(context, message: 'Manual adjustment cleared');
      }
    } else {
      await controller.setDayTotalSteps(
        record.dateKey,
        result.targetTotalSteps,
        note: result.note,
      );
      if (context.mounted) {
        showStepUpSnackBar(
          context,
          message:
              'Saved ${_numberFormat.format(result.targetTotalSteps)} steps',
        );
      }
    }
  }

  Future<void> _openLogAnyDay(
    BuildContext context,
    StepController controller,
  ) async {
    final result = await showStepUpSheet<ManualEntryResult>(
      context: context,
      builder: (_) => ManualEntrySheet(
        todayKey: controller.todayKey,
        currentDaySteps: controller.todaySteps,
        stepsLookup: (key) => controller.records
            .where((r) => r.dateKey == key)
            .fold<int>(0, (_, r) => r.totalSteps),
      ),
    );
    if (result == null || !context.mounted) return;

    if (result.mode == ManualEntryMode.add) {
      await controller.addManualSteps(
        result.steps,
        dateKey: result.dateKey,
        note: result.note,
      );
    } else {
      await controller.setDayTotalSteps(
        result.dateKey,
        result.steps,
        note: result.note,
      );
    }
    if (context.mounted) {
      showStepUpSnackBar(
        context,
        message: 'Saved steps for ${result.dateKey}',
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

    final series = controller.buildChartSeries(
      range: _range,
      windowOffset: _windowOffset,
    );
    final stats = controller.computeStats(
      range: _range,
      windowOffset: _windowOffset,
    );
    final streak = controller.streakSummary;
    final historyRecords = controller.activeHistoryRecords;

    final startStr = _rangeLabel.format(DateKey.parse(series.startDateKey));
    final endStr = _rangeLabel.format(DateKey.parse(series.endDateKey));

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          StaggeredEntrance(
            index: 0,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('History', style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Trends, streaks & daily records',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _openLogAnyDay(context, controller),
                  icon: const Icon(AppIcons.add, size: 16),
                  label: const Text('Log Day'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StaggeredEntrance(
            index: 1,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _StreakColumn(
                            icon: AppIcons.streak,
                            iconColor: colors.streak,
                            label: 'Current Streak',
                            value: '${streak.currentStreak} days',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: theme.colorScheme.outlineVariant,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _StreakColumn(
                            icon: AppIcons.trophy,
                            iconColor: theme.colorScheme.primary,
                            label: 'Longest Streak',
                            value: '${streak.longestStreak} days',
                          ),
                        ),
                      ],
                    ),
                    if (streak.currentStreak > 0 && !streak.todayGoalMet) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Today\'s goal is still open — your streak stays alive until midnight.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          StaggeredEntrance(
            index: 2,
            child: ChartRangeSelector(
              selected: _range,
              onChanged: (next) {
                setState(() {
                  _range = next;
                  _windowOffset = 0;
                });
              },
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 3,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous ${_range.label}',
                          onPressed: () =>
                              setState(() => _windowOffset++),
                          icon: const Icon(
                            AppIcons.chevronLeft,
                            size: 18,
                          ),
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: MotionConfig.duration(
                              context,
                              MotionConfig.fast,
                            ),
                            child: Text(
                              key: ValueKey('$startStr-$endStr'),
                              '$startStr – $endStr',
                              style: theme.textTheme.titleSmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        if (_windowOffset > 0)
                          TextButton(
                            onPressed: () => setState(() => _windowOffset = 0),
                            child: const Text('Latest'),
                          ),
                        IconButton(
                          tooltip: 'Next ${_range.label}',
                          onPressed: _windowOffset > 0
                              ? () => setState(() => _windowOffset--)
                              : null,
                          icon: const Icon(
                            AppIcons.chevronRight,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    StepBarChart(series: series),
                    if (_range == ChartRange.week) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: WeeklyTrendChip(
                          comparison: controller.computeWeeklyTrend(
                            windowOffset: _windowOffset,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          StaggeredEntrance(
            index: 4,
            child: SummaryStatsGrid(stats: stats),
          ),
          const SizedBox(height: 18),
          Text('Daily Log', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          if (historyRecords.isEmpty)
            StaggeredEntrance(
              index: 5,
              child: EmptyHistoryIllustration(
                onLogToday: () => _openLogAnyDay(context, controller),
              ),
            )
          else
            ...List.generate(historyRecords.length, (i) {
              final rec = historyRecords[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StaggeredEntrance(
                  index: i < 6 ? i : 6,
                  child: HistoryDayTile(
                    record: rec,
                    settings: controller.settings,
                    isToday: rec.dateKey == controller.todayKey,
                    onEdit: () => _openEditDay(context, controller, rec),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _StreakColumn extends StatelessWidget {
  const _StreakColumn({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 22, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              AnimatedSwitcher(
                duration: MotionConfig.duration(context, MotionConfig.fast),
                child: Align(
                  key: ValueKey(value),
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: theme.textTheme.titleMedium),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
