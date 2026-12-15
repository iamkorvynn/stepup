import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/chart_series.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/history_stats.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/animated_bottom_nav.dart';
import 'package:stepup/widgets/chart_range_selector.dart';
import 'package:stepup/widgets/clear_data_dialog.dart';
import 'package:stepup/widgets/edit_day_sheet.dart';
import 'package:stepup/widgets/export_preview_sheet.dart';
import 'package:stepup/widgets/history_day_tile.dart';
import 'package:stepup/widgets/manual_entry_sheet.dart';
import 'package:stepup/widgets/number_setting_dialog.dart';
import 'package:stepup/widgets/reminder_settings_card.dart';
import 'package:stepup/widgets/staggered_entrance.dart';
import 'package:stepup/widgets/step_bar_chart.dart';
import 'package:stepup/widgets/summary_stats_grid.dart';
import 'package:stepup/widgets/theme_mode_selector.dart';

Widget _wrapScaffold(Widget child, {bool disableAnimations = false}) {
  return MotionConfig(
    enableAmbientLoops: false,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

void main() {
  group('ManualEntrySheet', () {
    testWidgets('validates empty/zero add input and applies quick chips', (tester) async {
      ManualEntryResult? result;
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await showModalBottomSheet<ManualEntryResult>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => const ManualEntrySheet(
                          todayKey: '2026-12-15',
                          currentDaySteps: 2000,
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a step count'), findsOneWidget);

      await tester.tap(find.text('+1,000'));
      await tester.tap(find.text('+500'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Activity note (optional)'),
        'Lunch walk',
      );
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();

      expect(result?.mode, ManualEntryMode.add);
      expect(result?.steps, 1500);
      expect(result?.note, 'Lunch walk');
      expect(result?.dateKey, '2026-12-15');
    });

    testWidgets('switches to Set Day Total mode and pre-fills current total', (tester) async {
      ManualEntryResult? result;
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await showModalBottomSheet<ManualEntryResult>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => const ManualEntrySheet(
                          todayKey: '2026-12-15',
                          currentDaySteps: 4200,
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Set Day Total'));
      await tester.pumpAndSettle();
      expect(find.text('4200'), findsOneWidget);

      await tester.tap(find.text('5,000'));
      await tester.tap(find.text('Update Day Total'));
      await tester.pumpAndSettle();

      expect(result?.mode, ManualEntryMode.setTotal);
      expect(result?.steps, 5000);
    });
  });

  group('EditDaySheet', () {
    testWidgets('displays sensor/manual breakdown and supports save or clear manual', (tester) async {
      EditDayResult? result;
      const record = DailyStepRecord(
        dateKey: '2026-12-14',
        sensorSteps: 6000,
        manualSteps: 1200,
        goalSteps: 10000,
        note: 'Park',
        updatedAtMillis: 100,
      );

      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await showModalBottomSheet<EditDayResult>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => const EditDaySheet(record: record),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('6,000'), findsOneWidget);
      expect(find.text('+1,200'), findsOneWidget);

      await tester.tap(find.text('Clear Manual'));
      await tester.pumpAndSettle();
      expect(result?.clearManual, isTrue);
      expect(result?.targetTotalSteps, 6000);
    });
  });

  group('StepBarChart & ChartRangeSelector', () {
    testWidgets('renders 7-day week chart, handles bar tap tooltip, and switches to 30-day month', (tester) async {
      final records = const [
        DailyStepRecord(
          dateKey: '2026-12-15',
          sensorSteps: 10500,
          goalSteps: 10000,
          updatedAtMillis: 100,
        ),
      ];
      final week = ChartSeriesBuilder.build(
        range: ChartRange.week,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: records,
      );
      ChartBarPoint? selected;

      await tester.pumpWidget(_wrapScaffold(
        SizedBox(
          width: 350,
          child: StepBarChart(
            series: week,
            onBarSelected: (pt) => selected = pt,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Tap any bar for details'), findsOneWidget);

      // Tap rightmost bar (today).
      final chartFinder = find.byType(CustomPaint).last;
      final topLeft = tester.getTopLeft(chartFinder);
      final size = tester.getSize(chartFinder);
      await tester.tapAt(
        Offset(topLeft.dx + size.width * 0.94, topLeft.dy + size.height * 0.5),
      );
      await tester.pumpAndSettle();

      expect(selected?.dateKey, '2026-12-15');
      expect(find.textContaining('10,500 steps'), findsOneWidget);

      // Switch to month series.
      final month = ChartSeriesBuilder.build(
        range: ChartRange.month,
        todayKey: '2026-12-15',
        defaultGoalSteps: 10000,
        records: records,
      );
      await tester.pumpWidget(_wrapScaffold(
        SizedBox(width: 350, child: StepBarChart(series: month)),
      ));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('30 Days step bar chart'), findsOneWidget);
    });

    testWidgets('ChartRangeSelector switches between 7 Days and 30 Days', (tester) async {
      var current = ChartRange.week;
      await tester.pumpWidget(_wrapScaffold(
        StatefulBuilder(
          builder: (context, setState) => ChartRangeSelector(
            selected: current,
            onChanged: (next) => setState(() => current = next),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('30 Days'));
      await tester.pumpAndSettle();
      expect(current, ChartRange.month);
    });
  });

  group('SummaryStatsGrid & HistoryDayTile', () {
    testWidgets('SummaryStatsGrid displays formatted statistics', (tester) async {
      await tester.pumpWidget(_wrapScaffold(
        const SummaryStatsGrid(
          stats: HistoryStats(
            totalSteps: 42500,
            dailyAverage: 8500,
            bestDaySteps: 13200,
            bestDayKey: '2026-12-14',
            goalsMetCount: 3,
            activeDaysCount: 5,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('8,500'), findsOneWidget);
      expect(find.text('13,200'), findsOneWidget);
      expect(find.text('42,500'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('HistoryDayTile renders Today/past label, goal badge, note, and edit callback', (tester) async {
      var edited = false;
      await tester.pumpWidget(_wrapScaffold(
        HistoryDayTile(
          record: const DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 10400,
            goalSteps: 10000,
            note: 'Trail hike',
            updatedAtMillis: 100,
          ),
          settings: const UserSettings(unitSystem: UnitSystem.imperial),
          isToday: true,
          onEdit: () => edited = true,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Goal met'), findsOneWidget);
      expect(find.text('Trail hike'), findsOneWidget);
      expect(find.textContaining('mi'), findsOneWidget);

      await tester.tap(find.byType(HistoryDayTile));
      await tester.pumpAndSettle();
      expect(edited, isTrue);
    });
  });

  group('Settings widgets & navigation bar', () {
    testWidgets('ThemeModeSelector selects Light and Dark themes', (tester) async {
      var mode = ThemeMode.system;
      await tester.pumpWidget(_wrapScaffold(
        StatefulBuilder(
          builder: (context, setState) => ThemeModeSelector(
            selected: mode,
            onChanged: (next) => setState(() => mode = next),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(mode, ThemeMode.dark);
    });

    testWidgets('ReminderSettingsCard expands time pickers and permission warning', (tester) async {
      var reminderEnabled = false;
      var requestedPerm = false;
      await tester.pumpWidget(_wrapScaffold(
        StatefulBuilder(
          builder: (context, setState) => ReminderSettingsCard(
            settings: UserSettings(
              reminderEnabled: reminderEnabled,
              eveningNudgeEnabled: true,
            ),
            notificationPermission: AppPermissionStatus.denied,
            todayGoalMet: false,
            onToggleReminder: (v) => setState(() => reminderEnabled = v),
            onPickReminderTime: () {},
            onToggleEveningNudge: (_) {},
            onPickEveningNudgeTime: () {},
            onRequestNotificationPermission: () => requestedPerm = true,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Allow'), findsOneWidget);
      await tester.tap(find.text('Allow'));
      expect(requestedPerm, isTrue);

      await tester.tap(find.text('Daily walk reminder'));
      await tester.pumpAndSettle();
      expect(reminderEnabled, isTrue);
      expect(find.text('9:00 AM'), findsOneWidget);
    });

    testWidgets('NumberSettingDialog validates range and estimates stride from height', (tester) async {
      double? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  saved = await showDialog<double>(
                    context: context,
                    builder: (_) => const NumberSettingDialog(
                      title: 'Stride length',
                      label: 'Average stride',
                      initialValue: 76.2,
                      min: 35,
                      max: 140,
                      allowDecimal: true,
                      unitSuffix: 'cm',
                      showHeightEstimator: true,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'e.g. 175'), '180');
      await tester.tap(find.text('Estimate'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saved, closeTo(74.7, 0.2));
    });

    testWidgets('ExportPreviewSheet toggles JSON and CSV and ClearDataDialog returns choice', (tester) async {
      await tester.pumpWidget(_wrapScaffold(
        const ExportPreviewSheet(
          jsonData: '{"app":"StepUp"}',
          csvData: 'date,total_steps',
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('{"app":"StepUp"}'), findsOneWidget);

      await tester.tap(find.text('CSV'));
      await tester.pumpAndSettle();
      expect(find.text('date,total_steps'), findsOneWidget);

      ClearDataChoice? choice;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(useGoogleFonts: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  choice = await showDialog<ClearDataChoice>(
                    context: context,
                    builder: (_) => const ClearDataDialog(),
                  );
                },
                child: const Text('Clear'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Also reset goals & preferences'));
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(choice?.resetSettings, isTrue);
    });

    testWidgets('AnimatedBottomNav and StaggeredEntrance render and switch tabs', (tester) async {
      var index = 0;
      await tester.pumpWidget(_wrapScaffold(
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              const StaggeredEntrance(index: 0, child: Text('Content')),
              AnimatedBottomNav(
                currentIndex: index,
                onTap: (next) => setState(() => index = next),
              ),
            ],
          ),
        ),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(index, 1);
    });
  });
}
