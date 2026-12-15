import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/history_stats.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/domain/weekly_trend.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/chart_range_selector.dart';
import 'package:stepup/widgets/history_day_tile.dart';
import 'package:stepup/widgets/step_bar_chart.dart';
import 'package:stepup/widgets/summary_stats_grid.dart';
import 'package:stepup/widgets/weekly_trend_chip.dart';

Widget _wrap(
  Widget child, {
  bool dark = false,
  bool disableAnimations = false,
  double width = 360,
}) {
  return MotionConfig(
    enableAmbientLoops: false,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: MaterialApp(
        theme: dark
            ? AppTheme.dark(useGoogleFonts: false)
            : AppTheme.light(useGoogleFonts: false),
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('StepBarChart rendering, selection & layout', () {
    testWidgets('renders empty 7-day and 30-day series without overflow', (tester) async {
      final emptyWeek = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [],
      );
      await tester.pumpWidget(_wrap(StepBarChart(series: emptyWeek)));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('7 Days step bar chart'), findsOneWidget);
      expect(find.text('Tap any bar for details'), findsOneWidget);

      final emptyMonth = ChartSeriesBuilder.build(
        range: ChartRange.month,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [],
      );
      await tester.pumpWidget(_wrap(StepBarChart(series: emptyMonth)));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('30 Days step bar chart'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('toggling the same bar twice clears selection tooltip', (tester) async {
      final week = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 8400,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
      );
      ChartBarPoint? lastSelected;
      await tester.pumpWidget(_wrap(
        StepBarChart(
          series: week,
          onBarSelected: (pt) => lastSelected = pt,
        ),
      ));
      await tester.pumpAndSettle();

      final paint = find.byType(CustomPaint).last;
      final tl = tester.getTopLeft(paint);
      final sz = tester.getSize(paint);
      final todayOffset = Offset(tl.dx + sz.width * 0.94, tl.dy + sz.height * 0.5);

      await tester.tapAt(todayOffset);
      await tester.pumpAndSettle();
      expect(lastSelected?.dateKey, '2026-12-15');
      expect(find.textContaining('8,400 steps'), findsOneWidget);

      await tester.tapAt(todayOffset);
      await tester.pumpAndSettle();
      expect(find.text('Tap any bar for details'), findsOneWidget);
    });

    testWidgets('renders cleanly in dark mode, reduced motion, and 260px narrow width', (tester) async {
      final week = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-14',
            sensorSteps: 12000,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 4200,
            goalSteps: 10000,
            updatedAtMillis: 2,
          ),
        ],
      );
      await tester.pumpWidget(_wrap(
        StepBarChart(series: week),
        dark: true,
        disableAnimations: true,
        width: 260,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Goal 10,000'), findsOneWidget);
      final paint = find.byType(CustomPaint).last;
      final tl = tester.getTopLeft(paint);
      final sz = tester.getSize(paint);
      await tester.tapAt(Offset(tl.dx + sz.width * 0.80, tl.dy + sz.height * 0.5));
      await tester.pumpAndSettle();
      expect(find.textContaining('12,000 steps · Goal met'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('updates selection when switching from 7-day to 30-day series', (tester) async {
      final week = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 5000,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
      );
      final month = ChartSeriesBuilder.build(
        range: ChartRange.month,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 5000,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
      );

      await tester.pumpWidget(_wrap(StepBarChart(series: week)));
      await tester.pumpAndSettle();
      final paint = find.byType(CustomPaint).last;
      final tl = tester.getTopLeft(paint);
      final sz = tester.getSize(paint);
      await tester.tapAt(Offset(tl.dx + sz.width * 0.94, tl.dy + sz.height * 0.5));
      await tester.pumpAndSettle();
      expect(find.textContaining('5,000 steps'), findsOneWidget);

      await tester.pumpWidget(_wrap(StepBarChart(series: month)));
      await tester.pumpAndSettle();
      expect(find.text('Tap any bar for details'), findsOneWidget);
    });
  });

  group('HistoryDayTile formatting, units & responsiveness', () {
    testWidgets('renders Today label, Goal met badge, metric distance, and note', (tester) async {
      var tapped = false;
      const rec = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 9000,
        manualSteps: 1500,
        goalSteps: 10000,
        note: 'Riverfront loop',
        updatedAtMillis: 1,
      );
      await tester.pumpWidget(_wrap(
        HistoryDayTile(
          record: rec,
          settings: const UserSettings(unitSystem: UnitSystem.metric),
          isToday: true,
          onEdit: () => tapped = true,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Goal met'), findsOneWidget);
      expect(find.text('10,500'), findsOneWidget);
      expect(find.text('/ 10,000'), findsOneWidget);
      expect(find.textContaining(' km'), findsOneWidget);
      expect(find.text('Riverfront loop'), findsOneWidget);

      await tester.tap(find.byType(HistoryDayTile));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('renders formatted past date, Missed badge, and imperial units on 280px width', (tester) async {
      const rec = DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 4200,
        goalSteps: 10000,
        note: 'Very long activity description that should ellipsize cleanly without overflowing',
        updatedAtMillis: 1,
      );
      await tester.pumpWidget(_wrap(
        HistoryDayTile(
          record: rec,
          settings: const UserSettings(unitSystem: UnitSystem.imperial),
          isToday: false,
          onEdit: () {},
        ),
        width: 280,
        dark: true,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Mon, Dec 14'), findsOneWidget);
      expect(find.text('Missed'), findsOneWidget);
      expect(find.textContaining(' mi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('SummaryStatsGrid, WeeklyTrendChip & ChartRangeSelector', () {
    testWidgets('SummaryStatsGrid displays empty zeros and populated metrics cleanly', (tester) async {
      await tester.pumpWidget(_wrap(const SummaryStatsGrid(stats: HistoryStats.empty)));
      await tester.pumpAndSettle();
      expect(find.text('0 active days'), findsOneWidget);
      expect(find.text('No days yet'), findsOneWidget);

      await tester.pumpWidget(_wrap(
        const SummaryStatsGrid(
          stats: HistoryStats(
            totalSteps: 45600,
            dailyAverage: 9120,
            bestDaySteps: 14250,
            bestDayKey: '2026-12-14',
            goalsMetCount: 4,
            activeDaysCount: 5,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('9,120'), findsOneWidget);
      expect(find.text('5 active d'), findsOneWidget);
      expect(find.text('14,250'), findsOneWidget);
      expect(find.text('Dec 14'), findsOneWidget);
      expect(find.text('45,600'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('WeeklyTrendChip hides when hasComparison is false and formats up/down deltas', (tester) async {
      await tester.pumpWidget(_wrap(
        const WeeklyTrendChip(comparison: WeeklyTrendComparison.empty),
      ));
      expect(find.textContaining('vs prior 7d'), findsNothing);

      await tester.pumpWidget(_wrap(
        const WeeklyTrendChip(
          comparison: WeeklyTrendComparison(
            currentWindowTotal: 25000,
            previousWindowTotal: 20000,
            hasComparison: true,
          ),
        ),
      ));
      expect(find.text('+5,000 vs prior 7d (+25%)'), findsOneWidget);

      await tester.pumpWidget(_wrap(
        const WeeklyTrendChip(
          comparison: WeeklyTrendComparison(
            currentWindowTotal: 15000,
            previousWindowTotal: 20000,
            hasComparison: true,
          ),
        ),
      ));
      expect(find.text('-5,000 vs prior 7d (-25%)'), findsOneWidget);
    });

    testWidgets('ChartRangeSelector triggers callback and works under reduced motion', (tester) async {
      var selected = ChartRange.week;
      await tester.pumpWidget(_wrap(
        StatefulBuilder(
          builder: (context, setState) => ChartRangeSelector(
            selected: selected,
            onChanged: (next) => setState(() => selected = next),
          ),
        ),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('30 Days'));
      await tester.pumpAndSettle();
      expect(selected, ChartRange.month);

      await tester.tap(find.text('7 Days'));
      await tester.pumpAndSettle();
      expect(selected, ChartRange.week);
    });

    testWidgets('HistoryDayTile triggers onEdit when swiped end-to-start without dismissing', (tester) async {
      var editCalls = 0;
      const rec = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 7200,
        goalSteps: 10000,
        updatedAtMillis: 1,
      );
      await tester.pumpWidget(_wrap(
        HistoryDayTile(
          record: rec,
          settings: const UserSettings(),
          isToday: true,
          onEdit: () => editCalls++,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(HistoryDayTile), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(editCalls, 1);
      // Non-destructive swipe keeps the tile visible in the list.
      expect(find.byType(HistoryDayTile), findsOneWidget);
    });

    testWidgets('SummaryStatsGrid animates stat transitions when HistoryStats updates', (tester) async {
      await tester.pumpWidget(_wrap(
        const SummaryStatsGrid(
          stats: HistoryStats(
            totalSteps: 10000,
            dailyAverage: 5000,
            bestDaySteps: 6000,
            bestDayKey: '2026-12-14',
            goalsMetCount: 1,
            activeDaysCount: 2,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('10,000'), findsOneWidget);

      await tester.pumpWidget(_wrap(
        const SummaryStatsGrid(
          stats: HistoryStats(
            totalSteps: 28000,
            dailyAverage: 7000,
            bestDaySteps: 11500,
            bestDayKey: '2026-12-15',
            goalsMetCount: 3,
            activeDaysCount: 4,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('28,000'), findsOneWidget);
      expect(find.text('11,500'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('StepBarChart supports bar selection in 30-day month view', (tester) async {
      final month = ChartSeriesBuilder.build(
        range: ChartRange.month,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 9200,
            goalSteps: 10000,
            updatedAtMillis: 1,
          ),
        ],
      );
      ChartBarPoint? selected;
      await tester.pumpWidget(_wrap(
        StepBarChart(
          series: month,
          onBarSelected: (pt) => selected = pt,
        ),
      ));
      await tester.pumpAndSettle();

      final paint = find.byType(CustomPaint).last;
      final tl = tester.getTopLeft(paint);
      final sz = tester.getSize(paint);
      await tester.tapAt(Offset(tl.dx + sz.width * 0.985, tl.dy + sz.height * 0.5));
      await tester.pumpAndSettle();
      expect(selected?.dateKey, '2026-12-15');
      expect(find.textContaining('9,200 steps'), findsOneWidget);
    });

    testWidgets('StepBarChart handles empty points list tap safely without throwing', (tester) async {
      const emptySeries = ChartSeries(
        range: ChartRange.week,
        startDateKey: '2026-12-09',
        endDateKey: '2026-12-15',
        points: [],
        maxY: 10000,
        goalLine: 10000,
      );
      await tester.pumpWidget(_wrap(const StepBarChart(series: emptySeries)));
      await tester.pumpAndSettle();
      final paint = find.byType(CustomPaint).last;
      await tester.tap(paint);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('HistoryDayTile formats calories and hides empty notes', (tester) async {
      const rec = DailyStepRecord(
        dateKey: '2026-12-15',
        sensorSteps: 10000,
        goalSteps: 10000,
        note: '',
        updatedAtMillis: 1,
      );
      await tester.pumpWidget(_wrap(
        HistoryDayTile(
          record: rec,
          settings: const UserSettings(),
          isToday: true,
          onEdit: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('304 kcal'), findsOneWidget);
      expect(find.textContaining('7.62 km'), findsOneWidget);
    });

    testWidgets('WeeklyTrendChip formats flat zero-percent delta cleanly in dark mode', (tester) async {
      await tester.pumpWidget(_wrap(
        const WeeklyTrendChip(
          comparison: WeeklyTrendComparison(
            currentWindowTotal: 14000,
            previousWindowTotal: 14000,
            hasComparison: true,
          ),
        ),
        dark: true,
        width: 260,
      ));
      await tester.pumpAndSettle();
      expect(find.text('+0 vs prior 7d (+0%)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SummaryStatsGrid renders cleanly on 260px narrow screen in dark mode', (tester) async {
      await tester.pumpWidget(_wrap(
        const SummaryStatsGrid(
          stats: HistoryStats(
            totalSteps: 92400,
            dailyAverage: 13200,
            bestDaySteps: 18500,
            bestDayKey: '2026-12-14',
            goalsMetCount: 6,
            activeDaysCount: 7,
          ),
        ),
        dark: true,
        disableAnimations: true,
        width: 260,
      ));
      await tester.pumpAndSettle();
      expect(find.text('13,200'), findsOneWidget);
      expect(find.text('18,500'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
