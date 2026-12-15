import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/motion_config.dart';

/// Animated skeleton shimmer placeholder rendered while local data loads.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionConfig.shouldLoopAmbient(context)) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = StepUpColors.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(-1.4 + (t * 2.8), -0.2),
              end: Alignment(-0.4 + (t * 2.8), 0.2),
              colors: [
                colors.shimmerBase,
                colors.shimmerHighlight,
                colors.shimmerBase,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton layout matching the Today dashboard proportions during initial load.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: const [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ShimmerBox(width: 140, height: 28),
            ShimmerBox(width: 92, height: 34, borderRadius: BorderRadius.all(Radius.circular(20))),
          ],
        ),
        SizedBox(height: 24),
        Center(
          child: ShimmerBox(
            width: 240,
            height: 240,
            borderRadius: BorderRadius.all(Radius.circular(120)),
          ),
        ),
        SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 92)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 92)),
          ],
        ),
        SizedBox(height: 12),
        ShimmerBox(height: 108),
      ],
    );
  }
}
