import 'package:material_ui/material_ui.dart';

/// Centralized motion timings and reduced-motion helpers for StepUp.
///
/// Honors [MediaQuery.disableAnimationsOf] so users with reduced motion
/// enabled get instant state transitions without long sweeps or loops.
class MotionConfig extends InheritedWidget {
  const MotionConfig({
    super.key,
    this.enableAmbientLoops = true,
    required super.child,
  });

  /// Whether subtle ambient animations (such as empty-state pulses) may loop.
  ///
  /// Widget tests can set this to `false` so `pumpAndSettle` completes cleanly.
  final bool enableAmbientLoops;

  static const Duration micro = Duration(milliseconds: 180);
  static const Duration fast = Duration(milliseconds: 240);
  static const Duration transition = Duration(milliseconds: 340);
  static const Duration heroSweep = Duration(milliseconds: 620);
  static const Duration chartSweep = Duration(milliseconds: 480);
  static const Duration staggerStep = Duration(milliseconds: 50);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve springCurve = Curves.easeOutBack;

  static bool shouldLoopAmbient(BuildContext context) {
    if (isReducedMotion(context)) return false;
    final config = context.dependOnInheritedWidgetOfExactType<MotionConfig>();
    return config?.enableAmbientLoops ?? true;
  }

  static bool isReducedMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  static Duration duration(BuildContext context, Duration normal) {
    return isReducedMotion(context) ? Duration.zero : normal;
  }

  static Duration staggerDelay(BuildContext context, int index) {
    if (isReducedMotion(context)) return Duration.zero;
    return staggerStep * index.clamp(0, 8);
  }

  @override
  bool updateShouldNotify(MotionConfig oldWidget) {
    return enableAmbientLoops != oldWidget.enableAmbientLoops;
  }
}
