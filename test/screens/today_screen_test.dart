import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/widgets/goal_progress_ring.dart';
import 'package:stepup/widgets/shimmer_box.dart';

import '../support/test_harness.dart';

void _usePhoneViewport(WidgetTester tester, [Size size = const Size(412, 915)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('TodayScreen empty & loading states', () {
    testWidgets('shows DashboardSkeleton while controller is still loading', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(initializeController: false);
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pump();
      expect(find.byType(DashboardSkeleton), findsOneWidget);
    });

    testWidgets('starts completely empty with zero steps and designed empty state', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      expect(find.text('0'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('10,000 to go'), findsOneWidget);
      expect(find.text('Fresh start'), findsOneWidget);
      expect(find.text('0 d streak'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Your day is a blank trail'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Your day is a blank trail'), findsOneWidget);
    });
  });

  group('TodayScreen permissions & sensor states', () {
    testWidgets('explains permission first and starts live sensor on Allow', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.denied,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Enable automatic step counting'), findsOneWidget);
      expect(find.text('Sensor paused'), findsOneWidget);

      await tester.tap(find.text('Allow Step Sensor'));
      await tester.pumpAndSettle();

      expect(find.text('Sensor live'), findsOneWidget);
      expect(find.text('Enable automatic step counting'), findsNothing);

      // Simulate live pedometer events: anchor baseline at 1000, then +650 steps.
      harness.pedometer.stepController.add(1000);
      await tester.pump(const Duration(milliseconds: 30));
      harness.pedometer.stepController.add(1650);
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(GoalProgressRing),
          matching: find.text('650'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows Open Settings and manual fallback when permanently denied', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.permanentlyDenied,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Activity permission disabled'), findsOneWidget);
      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();
      expect(harness.permissions.openedSettings, isTrue);

      await tester.tap(find.text('Log Steps Manually'));
      await tester.pumpAndSettle();
      expect(find.text('Log steps manually'), findsOneWidget);
    });

    testWidgets('falls back cleanly to manual mode when pedometer is unavailable', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(pedometerSupported: false);
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Manual mode'), findsOneWidget);
      expect(find.text('Manual step tracking active'), findsOneWidget);
    });
  });

  group('TodayScreen manual entry, goal celebrations & metrics', () {
    testWidgets('logs steps via quick chips and modal sheet, triggers goal celebration, and shows breakdown', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.granted,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      // Quick-add +2,500 twice -> 5,000 steps.
      await tester.tap(find.widgetWithText(ActionChip, '+2,500'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, '+2,500'));
      await tester.pumpAndSettle();

      expect(find.text('5,000'), findsWidgets);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Past halfway'), findsOneWidget);

      // Open Add Steps sheet and add 5,500 -> reaches 10,500 (goal met!).
      await tester.tap(find.text('Add Steps'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Steps to add'),
        '5500',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Activity note (optional)'),
        'Evening bridge walk',
      );
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();

      expect(find.text('GOAL MET'), findsOneWidget);
      expect(find.text('Daily goal crushed!'), findsOneWidget);
      expect(find.text('+500 extra'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Step Source Breakdown'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Step Source Breakdown'), findsOneWidget);
      expect(find.text('Evening bridge walk'), findsOneWidget);

      // Dismiss celebration banner.
      await tester.scrollUntilVisible(
        find.byTooltip('Dismiss celebration'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byTooltip('Dismiss celebration'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Dismiss celebration'));
      await tester.pumpAndSettle();
      expect(find.text('Daily goal crushed!'), findsNothing);
    });

    testWidgets('displays imperial units and renders without overflow on 320px narrow screen', (tester) async {
      _usePhoneViewport(tester, const Size(320, 640));

      final harness = await StepUpTestHarness.create(
        initialSettings: const UserSettings(unitSystem: UnitSystem.imperial),
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 4000,
            manualSteps: 1000,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(disableAnimations: true));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.textContaining(RegExp(r'\d+\.\d+ mi\b')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining(RegExp(r'\d+\.\d+ mi\b')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sets today total via Edit Today button while keeping sensor steps intact', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.granted,
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 4000,
            manualSteps: 500,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit Today'));
      await tester.pumpAndSettle();
      expect(find.text('Update Day Total'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Target total steps'),
        '6500',
      );
      await tester.tap(find.text('Update Day Total'));
      await tester.pumpAndSettle();

      expect(harness.controller.todayRecord.sensorSteps, 4000);
      expect(harness.controller.todayRecord.manualSteps, 2500);
      expect(harness.controller.todaySteps, 6500);
    });

    testWidgets('shows Walking chip when pedestrianStatus emits walking and Step sensor paused on error', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.granted,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      harness.pedometer.statusController.add('walking');
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      expect(find.text('Walking'), findsOneWidget);

      harness.pedometer.stepController.addError(StateError('hardware disconnected'));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      expect(find.text('Sensor error'), findsOneWidget);
      expect(find.text('Step sensor paused'), findsOneWidget);
    });

    testWidgets('supports dark mode and quick-add +500 and +1,000 chips', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialSettings: const UserSettings(themeMode: ThemeMode.dark),
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ActionChip, '+500'));
      await tester.pumpAndSettle();
      // Wait for SnackBar to dismiss before tapping the chip underneath it.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, '+1,000'));
      await tester.pumpAndSettle();

      expect(harness.controller.todaySteps, 1500);
      expect(find.text('1,500'), findsWidgets);
    });

    testWidgets('logs first steps from EmptyStepsIllustration CTA when today has zero steps', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Log First Steps'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Log First Steps'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log First Steps'));
      await tester.pumpAndSettle();

      expect(find.text('Log steps manually'), findsOneWidget);
      await tester.tap(find.text('+2,500').last);
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();

      expect(harness.controller.todaySteps, 2500);
    });

    testWidgets('shows warning snackbar when requesting activity permission results in permanentlyDenied', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.denied,
      );
      harness.permissions.activityRequestResult =
          AppPermissionStatus.permanentlyDenied;
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Allow Step Sensor'));
      await tester.pumpAndSettle();

      expect(
        find.text('Permission blocked — open system settings to allow'),
        findsOneWidget,
      );
      expect(find.text('Activity permission disabled'), findsOneWidget);
    });

    testWidgets('displays negative manual offset cleanly in Step Source Breakdown', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.granted,
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 6000,
            manualSteps: -1500,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Step Source Breakdown'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('6,000'), findsOneWidget);
      expect(find.text('-1,500'), findsOneWidget);
      expect(find.text('4,500'), findsWidgets);
    });

    testWidgets('updates live distance and calories cards as pedometer steps stream in', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.granted,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      harness.pedometer.stepController.add(2000);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();
      harness.pedometer.stepController.add(7000);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Distance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('3.81 km'), findsOneWidget);
      expect(find.text('152 kcal'), findsOneWidget);
      expect(find.text('50 min active'), findsOneWidget);
    });

    testWidgets('opens ManualEntrySheet from sensor error banner and saves steps', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.granted,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      harness.pedometer.stepController.addError(StateError('sensor unavailable'));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log Steps Manually'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+1,000').last);
      await tester.tap(find.text('Save Added Steps'));
      await tester.pumpAndSettle();

      expect(harness.controller.todaySteps, 1000);
    });
  });
}
