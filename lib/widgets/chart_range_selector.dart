import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/theme/motion_config.dart';

/// Animated sliding pill toggle between Week (7 Days) and Month (30 Days).
class ChartRangeSelector extends StatelessWidget {
  const ChartRangeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ChartRange selected;
  final ValueChanged<ChartRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = MotionConfig.duration(context, MotionConfig.fast);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / 2;
          return SizedBox(
            height: 40,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: duration,
                  curve: MotionConfig.easeOut,
                  left: selected == ChartRange.week ? 0 : itemWidth,
                  top: 0,
                  bottom: 0,
                  width: itemWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: theme.colorScheme.shadow,
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: ChartRange.values.map((range) {
                    final active = range == selected;
                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: active,
                        label: range.label,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(range),
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: duration,
                              style: theme.textTheme.labelLarge!.copyWith(
                                color: active
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              child: Text(range.label),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
