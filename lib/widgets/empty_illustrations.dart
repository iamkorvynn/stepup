import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/motion_config.dart';

/// Coded animated empty state for Today when zero steps have been logged yet.
class EmptyStepsIllustration extends StatefulWidget {
  const EmptyStepsIllustration({
    super.key,
    required this.onAddSteps,
  });

  final VoidCallback onAddSteps;

  @override
  State<EmptyStepsIllustration> createState() => _EmptyStepsIllustrationState();
}

class _EmptyStepsIllustrationState extends State<EmptyStepsIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionConfig.isReducedMotion(context)) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            SizedBox(
              width: 156,
              height: 84,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _TrailStepsPainter(
                      progress: Curves.easeOutCubic.transform(_controller.value),
                      primary: theme.colorScheme.primary,
                      secondary: theme.colorScheme.secondary,
                      track: colors.ringTrack,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your day is a blank trail',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Take a walk with your phone or log your first steps manually to start today\'s ring.',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.onAddSteps,
              icon: const PhosphorIcon(AppIcons.add, size: 18),
              label: const Text('Log First Steps'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Coded animated empty state for History when no days have been recorded yet.
class EmptyHistoryIllustration extends StatefulWidget {
  const EmptyHistoryIllustration({
    super.key,
    required this.onLogToday,
  });

  final VoidCallback onLogToday;

  @override
  State<EmptyHistoryIllustration> createState() =>
      _EmptyHistoryIllustrationState();
}

class _EmptyHistoryIllustrationState extends State<EmptyHistoryIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionConfig.isReducedMotion(context)) {
      _controller.value = 1.0;
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          children: [
            SizedBox(
              width: 170,
              height: 94,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _HorizonBarsPainter(
                      progress: Curves.easeOutCubic.transform(_controller.value),
                      primary: theme.colorScheme.primary,
                      secondary: theme.colorScheme.secondary,
                      muted: colors.ringTrack,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No step history yet',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'As you walk or log steps each day, your weekly trends, best days, and streaks will appear here.',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: widget.onLogToday,
              icon: const PhosphorIcon(AppIcons.add, size: 18),
              label: const Text('Add Steps for Any Day'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailStepsPainter extends CustomPainter {
  const _TrailStepsPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.track,
  });

  final double progress;
  final Color primary;
  final Color secondary;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(12, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.32,
        size.height * 0.22,
        size.width * 0.54,
        size.height * 0.56,
      )
      ..quadraticBezierTo(
        size.width * 0.76,
        size.height * 0.88,
        size.width - 14,
        size.height * 0.28,
      );

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, trackPaint);

    final metrics = path.computeMetrics().toList();
    if (metrics.isNotEmpty && progress > 0) {
      final metric = metrics.first;
      final activePath = metric.extractPath(0, metric.length * progress);
      final activePaint = Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(activePath, activePaint);

      final tangent = metric.getTangentForOffset(metric.length * progress);
      if (tangent != null) {
        final dotPaint = Paint()..color = secondary;
        canvas.drawCircle(tangent.position, 6, dotPaint);
        canvas.drawCircle(
          tangent.position,
          11,
          Paint()..color = secondary.withValues(alpha: 0.2),
        );
      }
    }

    // Milestone markers along the path.
    final stepDots = [0.22, 0.52, 0.82];
    for (final stop in stepDots) {
      if (progress >= stop && metrics.isNotEmpty) {
        final t = metrics.first.getTangentForOffset(metrics.first.length * stop);
        if (t != null) {
          canvas.drawCircle(t.position, 3.2, Paint()..color = primary);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_TrailStepsPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.track != track;
}

class _HorizonBarsPainter extends CustomPainter {
  const _HorizonBarsPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.muted,
  });

  final double progress;
  final Color primary;
  final Color secondary;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final baselineY = size.height - 14;
    canvas.drawLine(
      Offset(10, baselineY),
      Offset(size.width - 10, baselineY),
      Paint()
        ..color = muted
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    const heights = [0.35, 0.58, 0.44, 0.78, 0.62, 0.90, 0.52];
    final barWidth = 12.0;
    final totalSpacing = size.width - 28 - (heights.length * barWidth);
    final gap = totalSpacing / (heights.length - 1);

    for (var i = 0; i < heights.length; i++) {
      final localT = ((progress - i * 0.06) / 0.58).clamp(0.0, 1.0);
      final h = (size.height - 26) * heights[i] * math.max(0.08, localT);
      final x = 14 + i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, baselineY - h, barWidth, h),
        const Radius.circular(6),
      );
      final paint = Paint()
        ..color = (i == 3 || i == 5)
            ? primary.withValues(alpha: 0.72)
            : secondary.withValues(alpha: 0.28);
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_HorizonBarsPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.muted != muted;
}
