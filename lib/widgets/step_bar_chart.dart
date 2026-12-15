import 'dart:math' as math;

import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/date_key.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/motion_config.dart';

/// Custom-painted bar chart for Week (7 days) and Month (30 days) step
/// series with animated bar growth, sweeping goal line, and tap selection.
class StepBarChart extends StatefulWidget {
  const StepBarChart({
    super.key,
    required this.series,
    this.height = 210,
    this.onBarSelected,
  });

  final ChartSeries series;
  final double height;
  final ValueChanged<ChartBarPoint>? onBarSelected;

  @override
  State<StepBarChart> createState() => _StepBarChartState();
}

class _StepBarChartState extends State<StepBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _selectedIndex;

  static final DateFormat _shortDay = DateFormat('E');
  static final DateFormat _tooltipDate = DateFormat('EEE, MMM d');
  static final NumberFormat _numberFormat = NumberFormat('#,##0');

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MotionConfig.chartSweep,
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
  void didUpdateWidget(StepBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.series.range != widget.series.range ||
        oldWidget.series.startDateKey != widget.series.startDateKey) {
      _selectedIndex = null;
      if (MotionConfig.isReducedMotion(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details, double chartWidth) {
    final count = widget.series.points.length;
    if (count == 0 || chartWidth <= 0) return;
    final slotWidth = chartWidth / count;
    final index = (details.localPosition.dx / slotWidth).floor().clamp(0, count - 1);
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
    if (_selectedIndex != null) {
      widget.onBarSelected?.call(widget.series.points[_selectedIndex!]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StepUpColors.of(context);
    final points = widget.series.points;
    final selectedPoint =
        (_selectedIndex != null && _selectedIndex! < points.length)
            ? points[_selectedIndex!]
            : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: MotionConfig.duration(context, MotionConfig.fast),
          child: selectedPoint != null
              ? Padding(
                  key: ValueKey(selectedPoint.dateKey),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _tooltipDate.format(
                              DateKey.parse(selectedPoint.dateKey),
                            ),
                            style: theme.textTheme.labelMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${_numberFormat.format(selectedPoint.steps)} steps'
                            '${selectedPoint.goalMet ? ' · Goal met' : ''}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: selectedPoint.goalMet
                                  ? colors.success
                                  : theme.colorScheme.primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Padding(
                  key: const ValueKey('chart-legend'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tap any bar for details',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 14,
                            height: 2,
                            color: theme.colorScheme.secondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Goal ${_numberFormat.format(widget.series.goalLine)}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Semantics(
                container: true,
                label: '${widget.series.range.label} step bar chart',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _handleTapDown(d, constraints.maxWidth),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final t =
                          Curves.easeOutCubic.transform(_controller.value);
                      return CustomPaint(
                        size: Size(constraints.maxWidth, widget.height),
                        painter: _StepBarChartPainter(
                          series: widget.series,
                          progress: t,
                          selectedIndex: _selectedIndex,
                          barColor: theme.colorScheme.primary,
                          goalMetColor: colors.success,
                          emptyBarColor: colors.ringTrack,
                          goalLineColor: theme.colorScheme.secondary,
                          gridColor: theme.colorScheme.outlineVariant,
                          labelStyle: theme.textTheme.labelSmall!,
                          axisFormatter: (i) {
                            final pt = points[i];
                            final date = DateKey.parse(pt.dateKey);
                            if (widget.series.range == ChartRange.week) {
                              return _shortDay.format(date).substring(0, 2);
                            }
                            if (i == 0 ||
                                i == 9 ||
                                i == 19 ||
                                i == points.length - 1) {
                              return '${date.month}/${date.day}';
                            }
                            return '';
                          },
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StepBarChartPainter extends CustomPainter {
  const _StepBarChartPainter({
    required this.series,
    required this.progress,
    required this.selectedIndex,
    required this.barColor,
    required this.goalMetColor,
    required this.emptyBarColor,
    required this.goalLineColor,
    required this.gridColor,
    required this.labelStyle,
    required this.axisFormatter,
  });

  final ChartSeries series;
  final double progress;
  final int? selectedIndex;
  final Color barColor;
  final Color goalMetColor;
  final Color emptyBarColor;
  final Color goalLineColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final String Function(int index) axisFormatter;

  @override
  void paint(Canvas canvas, Size size) {
    const bottomLabelHeight = 22.0;
    const topPadding = 8.0;
    final chartHeight = size.height - bottomLabelHeight - topPadding;
    final points = series.points;
    if (points.isEmpty || chartHeight <= 0) return;

    // Baseline and midpoint horizontal guides.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final baselineY = topPadding + chartHeight;
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, topPadding + chartHeight * 0.5),
      Offset(size.width, topPadding + chartHeight * 0.5),
      gridPaint,
    );

    final slotWidth = size.width / points.length;
    final barWidth = series.range == ChartRange.week
        ? math.min(24.0, slotWidth * 0.54)
        : math.max(4.0, slotWidth * 0.62);

    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      final staggerStart = (i / points.length) * 0.35;
      final localT =
          ((progress - staggerStart) / (1.0 - staggerStart)).clamp(0.0, 1.0);
      final valueRatio =
          (pt.steps / series.maxY).clamp(0.0, 1.0) * localT;
      final barHeight = pt.steps == 0 ? 4.0 : math.max(5.0, chartHeight * valueRatio);
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final top = baselineY - barHeight;

      final isSelected = selectedIndex == i;
      Color color;
      if (pt.steps == 0) {
        color = emptyBarColor;
      } else if (pt.goalMet) {
        color = goalMetColor;
      } else {
        color = barColor;
      }
      if (selectedIndex != null && !isSelected) {
        color = color.withValues(alpha: 0.45);
      }

      final rrect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        topLeft: Radius.circular(barWidth / 2),
        topRight: Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(rrect, Paint()..color = color);

      final label = axisFormatter(i);
      if (label.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: labelStyle.copyWith(
              fontWeight: pt.isToday ? FontWeight.w800 : FontWeight.w500,
              color: pt.isToday ? barColor : labelStyle.color,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            i * slotWidth + (slotWidth - tp.width) / 2,
            baselineY + 5,
          ),
        );
      }
    }

    // Sweeping dashed goal line.
    if (series.goalLine > 0 && series.maxY > 0) {
      final goalRatio = (series.goalLine / series.maxY).clamp(0.0, 1.0);
      final goalY = baselineY - chartHeight * goalRatio;
      final linePaint = Paint()
        ..color = goalLineColor
        ..strokeWidth = 1.6;
      final maxX = size.width * progress;
      const dashWidth = 6.0;
      const dashGap = 4.0;
      var x = 0.0;
      while (x < maxX) {
        final endX = math.min(x + dashWidth, maxX);
        canvas.drawLine(Offset(x, goalY), Offset(endX, goalY), linePaint);
        x += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(_StepBarChartPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.progress != progress ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.barColor != barColor ||
        oldDelegate.goalMetColor != goalMetColor;
  }
}
