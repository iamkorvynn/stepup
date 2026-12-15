import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';

/// Animated celebration banner shown when the user reaches their daily goal.
class GoalCelebrationBanner extends StatelessWidget {
  const GoalCelebrationBanner({
    super.key,
    required this.visible,
    required this.goalSteps,
    required this.onDismiss,
  });

  final bool visible;
  final int goalSteps;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final duration = MotionConfig.duration(context, MotionConfig.transition);

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: MotionConfig.springCurve,
      switchOutCurve: MotionConfig.easeOut,
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: visible
          ? Padding(
              key: const ValueKey('goal-celebration-visible'),
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: colors.successContainer,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: colors.success.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.success.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: PhosphorIcon(
                          AppIcons.trophy,
                          size: 20,
                          color: colors.success,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily goal crushed!',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.onSuccessContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'You passed $goalSteps steps today. Keep the streak rolling!',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSuccessContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onDismiss,
                      tooltip: 'Dismiss celebration',
                      icon: PhosphorIcon(
                        AppIcons.close,
                        size: 18,
                        color: colors.onSuccessContainer,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : const SizedBox.shrink(key: ValueKey('goal-celebration-hidden')),
    );
  }
}
