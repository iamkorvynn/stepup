import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/weekly_trend.dart';
import 'package:stepup/theme/app_colors.dart';

/// Compact badge showing 7-day step comparison against the previous 7 days.
class WeeklyTrendChip extends StatelessWidget {
  const WeeklyTrendChip({
    super.key,
    required this.comparison,
  });

  final WeeklyTrendComparison comparison;

  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  @override
  Widget build(BuildContext context) {
    if (!comparison.hasComparison) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final delta = comparison.deltaSteps;
    final positive = delta >= 0;
    final pct = comparison.percentChange;
    final pctStr = pct == null ? '' : ' (${pct >= 0 ? '+' : ''}${pct.round()}%)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: positive ? colors.successContainer : theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '${positive ? '+' : ''}${_numberFormat.format(delta)} vs prior 7d$pctStr',
        style: theme.textTheme.labelSmall?.copyWith(
          color: positive ? colors.onSuccessContainer : colors.textMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
