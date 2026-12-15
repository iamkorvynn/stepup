import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/motion_config.dart';

/// Smoothly counts integer values up or down using tabular numeric glyphs.
class AnimatedCounterText extends StatelessWidget {
  const AnimatedCounterText({
    super.key,
    required this.value,
    this.style,
    this.formatter,
    this.duration = const Duration(milliseconds: 520),
  });

  final int value;
  final TextStyle? style;
  final String Function(int value)? formatter;
  final Duration duration;

  static final NumberFormat _defaultFormat = NumberFormat('#,##0');

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = MotionConfig.duration(context, duration);
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: value, end: value),
      duration: effectiveDuration,
      curve: MotionConfig.easeOut,
      builder: (context, animatedValue, _) {
        final text = formatter != null
            ? formatter!(animatedValue)
            : _defaultFormat.format(animatedValue);
        return Text(
          text,
          style: (style ?? Theme.of(context).textTheme.displayLarge)?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}
