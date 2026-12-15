import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/motion_config.dart';

/// Opens a modal bottom sheet configured with spring-physics curves and
/// reduced-motion awareness.
Future<T?> showStepUpSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final reduced = MotionConfig.isReducedMotion(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: AnimationStyle(
      duration: reduced ? Duration.zero : MotionConfig.transition,
      reverseDuration: reduced ? Duration.zero : MotionConfig.fast,
      curve: MotionConfig.springCurve,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: builder,
  );
}
