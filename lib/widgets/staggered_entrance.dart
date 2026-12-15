import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/motion_config.dart';

/// Staggered fade + slide entrance wrapper powered by `flutter_animate`.
///
/// Automatically bypasses animation when reduced motion is active.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MotionConfig.isReducedMotion(context)) {
      return child;
    }

    return child
        .animate()
        .fadeIn(
          delay: MotionConfig.staggerDelay(context, index),
          duration: MotionConfig.fast,
          curve: MotionConfig.easeOut,
        )
        .slideY(
          begin: 0.06,
          end: 0,
          delay: MotionConfig.staggerDelay(context, index),
          duration: MotionConfig.fast,
          curve: MotionConfig.easeOut,
        );
  }
}
