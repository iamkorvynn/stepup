import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';

/// Animated streak flame pill showing consecutive goal-met days.
class StreakBadge extends StatelessWidget {
  const StreakBadge({
    super.key,
    required this.streakDays,
    this.todayGoalMet = false,
  });

  final int streakDays;
  final bool todayGoalMet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final isActive = streakDays > 0;

    return Semantics(
      label: isActive
          ? '$streakDays day streak${todayGoalMet ? ', today complete' : ''}'
          : 'No active streak yet',
      child: AnimatedContainer(
        duration: MotionConfig.duration(context, MotionConfig.fast),
        curve: MotionConfig.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isActive
              ? colors.streakContainer
              : theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? colors.streak.withValues(alpha: 0.35)
                : theme.colorScheme.outline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PhosphorIcon(
              isActive ? AppIcons.streak : AppIcons.streakOutline,
              size: 16,
              color: isActive ? colors.streak : colors.textMuted,
            ),
            const SizedBox(width: 6),
            AnimatedSwitcher(
              duration: MotionConfig.duration(context, MotionConfig.fast),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Text(
                key: ValueKey('$streakDays-$todayGoalMet'),
                isActive ? '$streakDays d streak' : '0 d streak',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isActive ? colors.onStreakContainer : colors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
