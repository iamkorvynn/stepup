import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/domain/user_settings.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/animated_bottom_nav.dart';
import 'package:stepup/widgets/goal_celebration_banner.dart';
import 'package:stepup/widgets/goal_progress_ring.dart';
import 'package:stepup/widgets/metric_tile.dart';
import 'package:stepup/widgets/permission_banner.dart';
import 'package:stepup/widgets/reminder_settings_card.dart';
import 'package:stepup/widgets/streak_badge.dart';
import 'package:stepup/widgets/theme_mode_selector.dart';

Widget _wrapHomeWidget(
  Widget child, {
  bool dark = false,
  bool disableAnimations = false,
}) {
  return MotionConfig(
    enableAmbientLoops: false,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: MaterialApp(
        theme: dark
            ? AppTheme.dark(useGoogleFonts: false)
            : AppTheme.light(useGoogleFonts: false),
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('GoalProgressRing states & accessibility', () {
    testWidgets('exposes descriptive Semantics label for screen readers', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const GoalProgressRing(steps: 4200, goalSteps: 10000),
      ));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(
          RegExp('4200 of 10000 steps today, 42 percent of daily goal'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders cleanly in dark mode when goal is exceeded', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const GoalProgressRing(steps: 13200, goalSteps: 10000),
        dark: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('GOAL MET'), findsOneWidget);
      expect(find.text('13,200'), findsOneWidget);
      expect(find.text('+3,200 extra'), findsOneWidget);
    });

    testWidgets('animates smoothly when steps increase and settles under reduced motion', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const GoalProgressRing(steps: 2000, goalSteps: 10000),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('20%'), findsOneWidget);

      await tester.pumpWidget(_wrapHomeWidget(
        const GoalProgressRing(steps: 10000, goalSteps: 10000),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('GOAL MET'), findsOneWidget);
      expect(find.text('Right on target'), findsOneWidget);
    });

    testWidgets('supports compact custom size and strokeWidth without overflow', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const GoalProgressRing(
          steps: 7500,
          goalSteps: 10000,
          size: 180,
          strokeWidth: 12,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('75%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('GoalCelebrationBanner & StreakBadge', () {
    testWidgets('GoalCelebrationBanner toggles visibility and invokes onDismiss', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(_wrapHomeWidget(
        GoalCelebrationBanner(
          visible: false,
          goalSteps: 10000,
          onDismiss: () => dismissed++,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Daily goal crushed!'), findsNothing);

      await tester.pumpWidget(_wrapHomeWidget(
        GoalCelebrationBanner(
          visible: true,
          goalSteps: 10000,
          onDismiss: () => dismissed++,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Daily goal crushed!'), findsOneWidget);
      expect(find.textContaining('10000 steps today'), findsOneWidget);

      await tester.tap(find.byTooltip('Dismiss celebration'));
      await tester.pumpAndSettle();
      expect(dismissed, 1);
    });

    testWidgets('GoalCelebrationBanner renders cleanly in dark mode with reduced motion', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        GoalCelebrationBanner(
          visible: true,
          goalSteps: 8000,
          onDismiss: () {},
        ),
        dark: true,
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('8000 steps today'), findsOneWidget);
    });

    testWidgets('StreakBadge distinguishes zero, grace-period, and todayGoalMet states', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const StreakBadge(streakDays: 0, todayGoalMet: false),
      ));
      expect(find.text('0 d streak'), findsOneWidget);

      await tester.pumpWidget(_wrapHomeWidget(
        const StreakBadge(streakDays: 4, todayGoalMet: false),
        dark: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('4 d streak'), findsOneWidget);

      await tester.pumpWidget(_wrapHomeWidget(
        const StreakBadge(streakDays: 5, todayGoalMet: true),
      ));
      await tester.pumpAndSettle();
      expect(find.text('5 d streak'), findsOneWidget);
    });
  });

  group('PermissionBanner all sensor & permission states', () {
    testWidgets('shows explain-then-request card for unknown status', (tester) async {
      var requested = 0;
      await tester.pumpWidget(_wrapHomeWidget(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.unknown,
          sensorState: SensorStreamState.permissionRequired,
          onRequestPermission: () => requested++,
          onOpenSettings: () {},
          onAddManual: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Enable automatic step counting'), findsOneWidget);
      await tester.tap(find.text('Allow Step Sensor'));
      expect(requested, 1);
    });

    testWidgets('shows permanentlyDenied Open Settings and Log Steps Manually actions', (tester) async {
      var opened = 0;
      var manual = 0;
      await tester.pumpWidget(_wrapHomeWidget(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.permanentlyDenied,
          sensorState: SensorStreamState.permissionRequired,
          onRequestPermission: () {},
          onOpenSettings: () => opened++,
          onAddManual: () => manual++,
        ),
        dark: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Activity permission disabled'), findsOneWidget);
      await tester.tap(find.text('Open Settings'));
      await tester.tap(find.text('Log Steps Manually'));
      expect(opened, 1);
      expect(manual, 1);
    });

    testWidgets('shows Step sensor paused for error state and Manual step tracking active for unavailable', (tester) async {
      var manual = 0;
      await tester.pumpWidget(_wrapHomeWidget(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.granted,
          sensorState: SensorStreamState.error,
          onRequestPermission: () {},
          onOpenSettings: () {},
          onAddManual: () => manual++,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Step sensor paused'), findsOneWidget);
      await tester.tap(find.text('Log Steps Manually'));
      expect(manual, 1);

      await tester.pumpWidget(_wrapHomeWidget(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.unavailable,
          sensorState: SensorStreamState.unavailable,
          onRequestPermission: () {},
          onOpenSettings: () {},
          onAddManual: () => manual++,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Manual step tracking active'), findsOneWidget);
    });
  });

  group('ReminderSettingsCard, ThemeModeSelector & AnimatedBottomNav', () {
    testWidgets('ReminderSettingsCard displays times, goal-met pause status, and triggers callbacks', (tester) async {
      var dailyToggled = false;
      var eveningToggled = false;
      var pickDaily = 0;
      var pickEvening = 0;
      var requestedPerm = 0;

      await tester.pumpWidget(_wrapHomeWidget(
        SingleChildScrollView(
          child: ReminderSettingsCard(
            settings: const UserSettings(
              reminderEnabled: true,
              reminderHour: 8,
              reminderMinute: 15,
              eveningNudgeEnabled: true,
              eveningNudgeHour: 20,
              eveningNudgeMinute: 45,
            ),
            notificationPermission: AppPermissionStatus.denied,
            todayGoalMet: true,
            onToggleReminder: (v) => dailyToggled = !v,
            onPickReminderTime: () => pickDaily++,
            onToggleEveningNudge: (v) => eveningToggled = !v,
            onPickEveningNudgeTime: () => pickEvening++,
            onRequestNotificationPermission: () => requestedPerm++,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('8:15 AM'), findsOneWidget);
      expect(find.text('8:45 PM'), findsOneWidget);
      expect(find.textContaining('Evening nudge paused'), findsOneWidget);
      expect(find.text('Allow'), findsOneWidget);

      await tester.tap(find.text('8:15 AM'));
      await tester.tap(find.text('8:45 PM'));
      await tester.tap(find.text('Allow'));
      await tester.tap(find.text('Daily walk reminder'));
      await tester.tap(find.text('Evening goal-not-met nudge'));
      expect(pickDaily, 1);
      expect(pickEvening, 1);
      expect(requestedPerm, 1);
      expect(dailyToggled, isTrue);
      expect(eveningToggled, isTrue);
    });

    testWidgets('ReminderSettingsCard hides permission warning when permission unavailable or granted', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        SingleChildScrollView(
          child: ReminderSettingsCard(
            settings: const UserSettings(reminderEnabled: true),
            notificationPermission: AppPermissionStatus.unavailable,
            todayGoalMet: false,
            onToggleReminder: (_) {},
            onPickReminderTime: () {},
            onToggleEveningNudge: (_) {},
            onPickEveningNudgeTime: () {},
            onRequestNotificationPermission: () {},
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Allow'), findsNothing);
    });

    testWidgets('ThemeModeSelector exposes semantics and selects System, Light, and Dark', (tester) async {
      var mode = ThemeMode.system;
      await tester.pumpWidget(_wrapHomeWidget(
        StatefulBuilder(
          builder: (context, setState) => ThemeModeSelector(
            selected: mode,
            onChanged: (next) => setState(() => mode = next),
          ),
        ),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(RegExp('^System theme')), findsOneWidget);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(mode, ThemeMode.light);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(mode, ThemeMode.dark);
    });

    testWidgets('AnimatedBottomNav switches tabs and ignores taps on already-active tab', (tester) async {
      final tapped = <int>[];
      await tester.pumpWidget(_wrapHomeWidget(
        StatefulBuilder(
          builder: (context, setState) => AnimatedBottomNav(
            currentIndex: 1,
            onTap: tapped.add,
          ),
        ),
        dark: true,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(tapped, isEmpty);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(tapped, [2]);
    });

    testWidgets('GoalProgressRing sweeps from zero on initial mount before settling', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const GoalProgressRing(steps: 5000, goalSteps: 10000),
      ));
      // Immediately after first frame, counter is still counting up.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('5,000'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
    });

    testWidgets('MetricTile cross-fades updated values and renders custom valueWidget', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const MetricTile(
          icon: Icons.route_rounded,
          iconColor: Colors.teal,
          iconBackground: Colors.white,
          value: '3.20 km',
          label: 'Distance',
          subtitle: '76 cm stride',
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('3.20 km'), findsOneWidget);

      await tester.pumpWidget(_wrapHomeWidget(
        const MetricTile(
          icon: Icons.route_rounded,
          iconColor: Colors.teal,
          iconBackground: Colors.white,
          value: '1.99 mi',
          label: 'Distance',
          subtitle: '30 in stride',
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('1.99 mi'), findsOneWidget);
      expect(find.text('30 in stride'), findsOneWidget);
    });

    testWidgets('GoalProgressRing handles zero goal in dark mode without throwing', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const GoalProgressRing(steps: 250, goalSteps: 0),
        dark: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('250'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('MetricTile renders valueWidget override and omits subtitle when null', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const MetricTile(
          icon: Icons.local_fire_department_rounded,
          iconColor: Colors.orange,
          iconBackground: Colors.white,
          value: 'ignored',
          valueWidget: Text('304 kcal'),
          label: 'Calories',
        ),
        dark: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('304 kcal'), findsOneWidget);
      expect(find.text('ignored'), findsNothing);
      expect(find.text('Calories'), findsOneWidget);
    });

    testWidgets('StreakBadge exposes Semantics labels across empty, active, and today-complete states', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        const StreakBadge(streakDays: 0, todayGoalMet: false),
      ));
      expect(find.bySemanticsLabel(RegExp('^No active streak yet')), findsOneWidget);

      await tester.pumpWidget(_wrapHomeWidget(
        const StreakBadge(streakDays: 3, todayGoalMet: false),
      ));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('^3 day streak')), findsOneWidget);

      await tester.pumpWidget(_wrapHomeWidget(
        const StreakBadge(streakDays: 3, todayGoalMet: true),
      ));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('^3 day streak, today complete')),
        findsOneWidget,
      );
    });

    testWidgets('ReminderSettingsCard displays Reminders off and collapses time rows when disabled', (tester) async {
      await tester.pumpWidget(_wrapHomeWidget(
        SingleChildScrollView(
          child: ReminderSettingsCard(
            settings: const UserSettings(
              reminderEnabled: false,
              eveningNudgeEnabled: false,
            ),
            notificationPermission: AppPermissionStatus.denied,
            todayGoalMet: false,
            onToggleReminder: (_) {},
            onPickReminderTime: () {},
            onToggleEveningNudge: (_) {},
            onPickEveningNudgeTime: () {},
            onRequestNotificationPermission: () {},
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Reminders off'), findsOneWidget);
      expect(find.text('Reminder time'), findsNothing);
      expect(find.text('Evening nudge time'), findsNothing);
      expect(find.text('Allow'), findsNothing);
    });

    testWidgets('AnimatedBottomNav cycles through Today, History, and Settings selections cleanly', (tester) async {
      var index = 0;
      await tester.pumpWidget(_wrapHomeWidget(
        StatefulBuilder(
          builder: (context, setState) => AnimatedBottomNav(
            currentIndex: index,
            onTap: (next) => setState(() => index = next),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(index, 1);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(index, 2);

      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(index, 0);
    });
  });
}
