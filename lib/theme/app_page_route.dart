import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/motion_config.dart';

/// Fade-through + subtle horizontal slide page route respecting reduced motion.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({
    required WidgetBuilder builder,
    super.settings,
  }) : super(
          transitionDuration: MotionConfig.transition,
          reverseTransitionDuration: MotionConfig.fast,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MotionConfig.isReducedMotion(context)) {
              return child;
            }
            final curved = CurvedAnimation(
              parent: animation,
              curve: MotionConfig.easeOut,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.05, 0),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
