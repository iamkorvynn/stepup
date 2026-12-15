import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/animated_counter_text.dart';

/// Animated circular progress ring displaying today's step count, goal
/// percentage, and goal-reached celebration state.
class GoalProgressRing extends StatelessWidget {
  const GoalProgressRing({
    super.key,
    required this.steps,
    required this.goalSteps,
    this.size = 248,
    this.strokeWidth = 18,
  });

  final int steps;
  final int goalSteps;
  final double size;
  final double strokeWidth;

  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final ratio = goalSteps <= 0 ? 0.0 : (steps / goalSteps).clamp(0.0, 1.0);
    final goalMet = goalSteps > 0 && steps >= goalSteps;
    final remaining = goalSteps > steps ? goalSteps - steps : 0;
    final surplus = steps > goalSteps ? steps - goalSteps : 0;
    final percent = goalSteps <= 0 ? 0 : ((steps / goalSteps) * 100).round();

    final progressColor =
        goalMet ? colors.success : theme.colorScheme.primary;
    final secondaryArcColor =
        goalMet ? theme.colorScheme.secondary : theme.colorScheme.tertiary;

    final duration = MotionConfig.duration(context, MotionConfig.heroSweep);

    return Semantics(
      label:
          '$steps of $goalSteps steps today, $percent percent of daily goal',
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: ratio, end: ratio),
        duration: duration,
        curve: MotionConfig.easeOut,
        builder: (context, animatedRatio, _) {
          return AnimatedContainer(
            duration: MotionConfig.duration(context, MotionConfig.transition),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: goalMet
                  ? [
                      BoxShadow(
                        color: colors.success.withValues(alpha: 0.16),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: CustomPaint(
              painter: _GoalRingPainter(
                progress: animatedRatio,
                trackColor: colors.ringTrack,
                startColor: progressColor,
                endColor: secondaryArcColor,
                strokeWidth: strokeWidth,
              ),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(strokeWidth + 16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                      AnimatedSwitcher(
                        duration: MotionConfig.duration(
                          context,
                          MotionConfig.fast,
                        ),
                        child: Container(
                          key: ValueKey(goalMet),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: goalMet
                                ? colors.successContainer
                                : theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                goalMet ? AppIcons.checkCircle : AppIcons.steps,
                                size: 14,
                                color: goalMet
                                    ? colors.onSuccessContainer
                                    : theme.colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                goalMet ? 'GOAL MET' : '$percent%',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: goalMet
                                      ? colors.onSuccessContainer
                                      : theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedCounterText(
                          value: steps,
                          style: theme.textTheme.displayLarge,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'of ${_numberFormat.format(goalSteps)} steps',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        goalMet
                            ? (surplus == 0
                                ? 'Right on target'
                                : '+${_numberFormat.format(surplus)} extra')
                            : '${_numberFormat.format(remaining)} to go',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: goalMet
                              ? colors.success
                              : theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          );
        },
      ),
    );
  }
}

class _GoalRingPainter extends CustomPainter {
  const _GoalRingPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    const startAngle = -math.pi / 2;
    final sweepAngle = (2 * math.pi) * progress.clamp(0.0, 1.0);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        colors: [startColor, endColor, startColor],
        stops: const [0.0, 0.55, 1.0],
        transform: const GradientRotation(startAngle),
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);

    // Subtle terminal dot on active arc for crisp visual anchor.
    final tipAngle = startAngle + sweepAngle;
    final tip = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(tip, strokeWidth * 0.22, dotPaint);
  }

  @override
  bool shouldRepaint(_GoalRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
