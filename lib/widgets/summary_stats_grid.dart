import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/domain/history_stats.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/widgets/metric_tile.dart';

/// 2x2 summary statistics grid for the History screen.
class SummaryStatsGrid extends StatelessWidget {
  const SummaryStatsGrid({
    super.key,
    required this.stats,
  });

  final HistoryStats stats;

  static final NumberFormat _numberFormat = NumberFormat('#,##0');
  static final DateFormat _shortDate = DateFormat('MMM d');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final bestSubtitle = stats.bestDayKey != null
        ? _shortDate.format(DateKey.parse(stats.bestDayKey!))
        : 'No days yet';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: MetricTile(
                icon: AppIcons.walking,
                iconColor: theme.colorScheme.primary,
                iconBackground: theme.colorScheme.primaryContainer,
                value: _numberFormat.format(stats.dailyAverage),
                label: 'Daily Average',
                subtitle: stats.activeDaysCount == 0
                    ? '0 active days'
                    : '${stats.activeDaysCount} active d',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricTile(
                icon: AppIcons.trophy,
                iconColor: colors.streak,
                iconBackground: colors.streakContainer,
                value: _numberFormat.format(stats.bestDaySteps),
                label: 'Best Day',
                subtitle: bestSubtitle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                icon: AppIcons.steps,
                iconColor: theme.colorScheme.secondary,
                iconBackground: theme.colorScheme.secondaryContainer,
                value: _numberFormat.format(stats.totalSteps),
                label: 'Total Steps',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricTile(
                icon: AppIcons.checkCircle,
                iconColor: colors.success,
                iconBackground: colors.successContainer,
                value: '${stats.goalsMetCount}',
                label: 'Goals Met',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
