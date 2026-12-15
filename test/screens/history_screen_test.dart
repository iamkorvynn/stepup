import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/widgets/history_day_tile.dart';
import 'package:stepup/widgets/shimmer_box.dart';

import '../support/test_harness.dart';

void _usePhoneViewport(WidgetTester tester, [Size size = const Size(412, 915)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('HistoryScreen empty state', () {
    testWidgets('shows zero streaks, empty chart, and EmptyHistoryIllustration', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      expect(find.text('0 days'), findsNWidgets(2));
      expect(find.text('7 Days'), findsOneWidget);
      expect(find.text('30 Days'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('No step history yet'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('No step history yet'), findsOneWidget);
    });
  });

  group('HistoryScreen charts, streaks & stats', () {
    testWidgets('renders active streak with today-grace note, chart toggles, window shift & trend chip', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-06',
            sensorSteps: 6000,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
          DailyStepRecord(
            dateKey: '2026-12-13',
            sensorSteps: 11200,
            goalSteps: 10000,
            updatedAtMillis: 200,
          ),
          DailyStepRecord(
            dateKey: '2026-12-14',
            sensorSteps: 10400,
            goalSteps: 10000,
            updatedAtMillis: 300,
          ),
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 3000,
            goalSteps: 10000,
            updatedAtMillis: 400,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      expect(find.text('2 days'), findsNWidgets(2));
      expect(
        find.textContaining('streak stays alive until midnight'),
        findsOneWidget,
      );
      expect(find.textContaining('vs prior 7d'), findsOneWidget);

      // Browse previous week window and jump back with Latest.
      await tester.tap(find.byTooltip('Previous 7 Days'));
      await tester.pumpAndSettle();
      expect(find.text('Latest'), findsOneWidget);

      await tester.tap(find.text('Latest'));
      await tester.pumpAndSettle();
      expect(find.text('Latest'), findsNothing);

      // Switch to 30 Days chart.
      await tester.tap(find.text('30 Days'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('30 Days step bar chart'), findsOneWidget);
    });

    testWidgets('lists days and edits a past day total from History', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-14',
            sensorSteps: 6000,
            manualSteps: 500,
            goalSteps: 10000,
            updatedAtMillis: 200,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(HistoryDayTile),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(HistoryDayTile), findsOneWidget);
      expect(find.text('Missed'), findsOneWidget);

      await tester.tap(find.byType(HistoryDayTile));
      await tester.pumpAndSettle();
      expect(find.text('Edit day steps'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Total steps for this day'),
        '10800',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('10,800'), findsWidgets);
      expect(find.text('Goal met'), findsOneWidget);
    });

    testWidgets('shows DashboardSkeleton while controller is still loading', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(initializeController: false);
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pump();
      expect(find.byType(DashboardSkeleton), findsOneWidget);
    });

    testWidgets('logs steps for any day via Log Day button and clears manual adjustment via EditDaySheet', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 5000,
            manualSteps: 2000,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log Day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+1,000'));
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();
      expect(harness.controller.todaySteps, 8000);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(HistoryDayTile),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byType(HistoryDayTile).first);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(HistoryDayTile).first, const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(find.text('Edit day steps'), findsOneWidget);

      await tester.tap(find.text('Clear Manual'));
      await tester.pumpAndSettle();
      expect(harness.controller.todaySteps, 5000);
    });

    testWidgets('renders HistoryScreen without overflow on 320px dark-mode screen', (tester) async {
      _usePhoneViewport(tester, const Size(320, 640));
      final harness = await StepUpTestHarness.create(
        initialSettings: const UserSettings(themeMode: ThemeMode.dark),
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-14',
            sensorSteps: 10500,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 4200,
            goalSteps: 10000,
            updatedAtMillis: 200,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1, disableAnimations: true));
      await tester.pumpAndSettle();
      expect(find.text('History'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('browses 30 Days windows forward/backward and resets offset when switching range', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      await tester.tap(find.text('30 Days'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Previous 30 Days'));
      await tester.pumpAndSettle();
      expect(find.text('Latest'), findsOneWidget);

      await tester.tap(find.byTooltip('Next 30 Days'));
      await tester.pumpAndSettle();
      expect(find.text('Latest'), findsNothing);

      await tester.tap(find.byTooltip('Previous 30 Days'));
      await tester.pumpAndSettle();
      expect(find.text('Latest'), findsOneWidget);

      await tester.tap(find.text('7 Days'));
      await tester.pumpAndSettle();
      expect(find.text('Latest'), findsNothing);
    });

    testWidgets('logs first entry via EmptyHistoryIllustration CTA and renders HistoryDayTile', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Add Steps for Any Day'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Add Steps for Any Day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Steps for Any Day'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+2,500'));
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(HistoryDayTile),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(HistoryDayTile), findsOneWidget);
      expect(find.text('2,500'), findsWidgets);
    });

    testWidgets('sets exact day total from Log Day sheet in Set Day Total mode', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log Day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set Day Total'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Target total steps'),
        '11400',
      );
      await tester.tap(find.text('Update Day Total'));
      await tester.pumpAndSettle();

      expect(harness.controller.todaySteps, 11400);
      expect(harness.controller.streakSummary.currentStreak, 1);
    });

    testWidgets('hides today-open grace note once today goal is met', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-14',
            sensorSteps: 10200,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 10500,
            goalSteps: 10000,
            updatedAtMillis: 200,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 1));
      await tester.pumpAndSettle();

      expect(find.text('2 days'), findsNWidgets(2));
      expect(
        find.textContaining('streak stays alive until midnight'),
        findsNothing,
      );
    });
  });
}
