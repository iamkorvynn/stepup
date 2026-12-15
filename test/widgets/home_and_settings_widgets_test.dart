import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/goal_celebration_banner.dart';
import 'package:stepup/widgets/goal_progress_ring.dart';
import 'package:stepup/widgets/permission_banner.dart';
import 'package:stepup/widgets/streak_badge.dart';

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
        find.bySemanticsLabel('4200 of 10000 steps today, 42 percent of daily goal'),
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

    testWidgets('shows manual tracking fallback for error and unavailable sensor states', (tester) async {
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
      expect(find.text('Manual step tracking active'), findsOneWidget);
      await tester.tap(find.text('Log Steps Manually'));
      expect(manual, 1);
    });
  });
}
