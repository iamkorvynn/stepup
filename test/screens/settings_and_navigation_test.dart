import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/domain/daily_step_record.dart';
import 'package:stepup/domain/unit_system.dart';
import 'package:stepup/services/permission_service.dart';

import '../support/test_harness.dart';

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('SettingsScreen calibration, units & theme', () {
    testWidgets('updates daily step goal, stride length, and body weight via dialogs', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      // Edit daily step goal.
      await tester.tap(find.text('Daily step goal'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Target steps per day'),
        '12000',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.dailyStepGoal, 12000);
      expect(find.text('12,000 steps'), findsOneWidget);

      // Edit stride length using height estimator.
      await tester.tap(find.text('Stride length'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'e.g. 175'), '180');
      await tester.tap(find.text('Estimate'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.strideLengthMeters, closeTo(0.747, 0.01));

      // Edit body weight.
      await tester.tap(find.text('Body weight'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Weight'),
        '65.0',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.weightKg, 65.0);
    });

    testWidgets('switches metric/imperial units and light/dark theme modes', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Imperial (mi, in, lb)'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.unitSystem, UnitSystem.imperial);
      expect(find.text('30.0 in'), findsOneWidget);
      expect(find.text('154.3 lb'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.themeMode, ThemeMode.dark);
    });
  });

  group('SettingsScreen reminders, permissions, info & data management', () {
    testWidgets('toggles daily reminder and evening nudge and requests notification permission', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialNotificationPermission: AppPermissionStatus.denied,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Daily walk reminder'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Daily walk reminder'));
      await tester.pumpAndSettle();

      expect(harness.controller.settings.reminderEnabled, isTrue);
      expect(harness.notifications.lastSettings?.reminderEnabled, isTrue);

      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();
      expect(
        harness.controller.notificationPermission,
        AppPermissionStatus.granted,
      );

      await tester.scrollUntilVisible(
        find.text('Evening goal-not-met nudge'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Evening goal-not-met nudge'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.eveningNudgeEnabled, isTrue);
    });

    testWidgets('navigates to FormulasInfoScreen, opens ExportPreviewSheet, and clears data', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 7200,
            goalSteps: 10000,
            updatedAtMillis: 100,
          ),
        ],
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('How StepUp calculates'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('How StepUp calculates'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('How StepUp calculates'));
      await tester.pumpAndSettle();
      expect(find.text('Sensor + Manual Combination'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Export step history'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Export step history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export step history'));
      await tester.pumpAndSettle();
      expect(find.textContaining('"totalSteps": 7200'), findsOneWidget);
      await tester.tap(find.text('CSV'));
      await tester.pumpAndSettle();
      expect(find.textContaining('2026-12-15,7200,0,7200'), findsOneWidget);
      Navigator.of(tester.element(find.text('Export step data'))).pop();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Clear all local data'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Clear all local data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear all local data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();

      expect(harness.controller.records, isEmpty);
      expect(harness.controller.todaySteps, 0);
    });
  });

  group('End-to-end user journey across all tabs', () {
    testWidgets('logs steps on Today, verifies History stats & chart, and updates Settings', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('+1,000'));
      await tester.pumpAndSettle();
      expect(find.text('1,000'), findsOneWidget);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('1,000'), findsWidgets);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daily step goal'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Target steps per day'),
        '1000',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('GOAL MET'), findsOneWidget);
    });

    testWidgets('shows Open App Settings CTA when activity permission is permanentlyDenied', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.permanentlyDenied,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Open App Settings'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Open App Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open App Settings'));
      await tester.pumpAndSettle();

      expect(harness.permissions.openedSettings, isTrue);
    });

    testWidgets('shows Request Permission CTA when denied and switches to Refresh Status on allow', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.denied,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Request Permission'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Request Permission'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Request Permission'));
      await tester.pumpAndSettle();

      expect(harness.controller.activityPermission, AppPermissionStatus.granted);
      expect(find.text('Request Permission'), findsNothing);
    });

    testWidgets('picks daily reminder time via TimePickerDialog and persists selection', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Daily walk reminder'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Daily walk reminder'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('9:00 AM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('9:00 AM'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.reminderEnabled, isTrue);
    });

    testWidgets('renders SettingsScreen cleanly on 320px narrow screen in dark mode', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2, disableAnimations: true));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Dark'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.themeMode, ThemeMode.dark);
      expect(tester.takeException(), isNull);
    });

    testWidgets('picks evening nudge time via TimePickerDialog when enabled', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create();
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Evening goal-not-met nudge'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Evening goal-not-met nudge'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('8:00 PM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('8:00 PM'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.eveningNudgeEnabled, isTrue);
    });

    testWidgets('clears both records and settings when Also reset goals & preferences is checked', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialRecords: const [
          DailyStepRecord(
            dateKey: '2026-12-15',
            sensorSteps: 5000,
            goalSteps: 12000,
            updatedAtMillis: 100,
          ),
        ],
      );
      await harness.controller.updateSettings(
        harness.controller.settings.copyWith(
          dailyStepGoal: 12000,
          unitSystem: UnitSystem.imperial,
          themeMode: ThemeMode.dark,
        ),
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Clear all local data'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Clear all local data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear all local data'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Also reset goals & preferences'));
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();

      expect(harness.controller.records, isEmpty);
      expect(harness.controller.settings.dailyStepGoal, 10000);
      expect(harness.controller.settings.unitSystem, UnitSystem.metric);
      expect(harness.controller.settings.themeMode, ThemeMode.system);
    });

    testWidgets('shows hardware unavailable description when pedometer is unsupported', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(pedometerSupported: false);
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Step Sensor & Permissions'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Hardware pedometer unavailable on this platform'),
        findsOneWidget,
      );
    });

    testWidgets('Refresh Status button reloads permission status and starts listening', (tester) async {
      _usePhoneViewport(tester);
      final harness = await StepUpTestHarness.create(
        initialActivityPermission: AppPermissionStatus.denied,
      );
      addTearDown(harness.dispose);

      await tester.pumpWidget(harness.buildApp(initialTabIndex: 2));
      await tester.pumpAndSettle();

      harness.permissions.activityStatus = AppPermissionStatus.granted;
      await tester.scrollUntilVisible(
        find.text('Refresh Status'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Refresh Status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refresh Status'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Physical Activity permission granted'), findsOneWidget);
    });
  });
}
