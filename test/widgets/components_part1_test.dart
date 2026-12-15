import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/domain/weekly_trend.dart';
import 'package:stepup/services/permission_service.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/animated_counter_text.dart';
import 'package:stepup/widgets/empty_illustrations.dart';
import 'package:stepup/widgets/goal_celebration_banner.dart';
import 'package:stepup/widgets/goal_progress_ring.dart';
import 'package:stepup/widgets/metric_tile.dart';
import 'package:stepup/widgets/permission_banner.dart';
import 'package:stepup/widgets/pressable_scale.dart';
import 'package:stepup/widgets/shimmer_box.dart';
import 'package:stepup/widgets/streak_badge.dart';
import 'package:stepup/widgets/weekly_trend_chip.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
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
  group('PressableScale', () {
    testWidgets('invokes onTap and animates scale on press', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(_wrap(
        PressableScale(
          onTap: () => tapped++,
          child: const Text('Tap Target'),
        ),
      ));

      await tester.tap(find.text('Tap Target'));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });

    testWidgets('does not fire when onTap is null', (tester) async {
      await tester.pumpWidget(_wrap(
        const PressableScale(child: Text('Disabled Target')),
      ));
      await tester.tap(find.text('Disabled Target'));
      await tester.pumpAndSettle();
      expect(find.text('Disabled Target'), findsOneWidget);
    });
  });

  group('ShimmerBox & DashboardSkeleton', () {
    testWidgets('renders ShimmerBox cleanly with ambient loops disabled', (tester) async {
      await tester.pumpWidget(_wrap(const ShimmerBox(width: 120, height: 24)));
      await tester.pumpAndSettle();
      expect(find.byType(ShimmerBox), findsOneWidget);
    });

    testWidgets('renders DashboardSkeleton placeholder layout', (tester) async {
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            home: const Scaffold(body: DashboardSkeleton()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ShimmerBox), findsWidgets);
    });
  });

  group('AnimatedCounterText', () {
    testWidgets('formats numeric values with thousands separator', (tester) async {
      await tester.pumpWidget(_wrap(const AnimatedCounterText(value: 12345)));
      await tester.pumpAndSettle();
      expect(find.text('12,345'), findsOneWidget);
    });

    testWidgets('supports custom formatter and reduced motion', (tester) async {
      await tester.pumpWidget(_wrap(
        AnimatedCounterText(
          value: 42,
          formatter: (v) => '$v pts',
        ),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('42 pts'), findsOneWidget);
    });
  });

  group('GoalProgressRing', () {
    testWidgets('renders 0 percent and remaining steps when zero', (tester) async {
      await tester.pumpWidget(_wrap(
        const GoalProgressRing(steps: 0, goalSteps: 10000),
      ));
      await tester.pumpAndSettle();
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('of 10,000 steps'), findsOneWidget);
      expect(find.text('10,000 to go'), findsOneWidget);
    });

    testWidgets('renders partial progress percentage and remaining count', (tester) async {
      await tester.pumpWidget(_wrap(
        const GoalProgressRing(steps: 4500, goalSteps: 10000),
      ));
      await tester.pumpAndSettle();
      expect(find.text('45%'), findsOneWidget);
      expect(find.text('4,500'), findsOneWidget);
      expect(find.text('5,500 to go'), findsOneWidget);
    });

    testWidgets('renders GOAL MET state on exact match and surplus beyond goal', (tester) async {
      await tester.pumpWidget(_wrap(
        const GoalProgressRing(steps: 10000, goalSteps: 10000),
      ));
      await tester.pumpAndSettle();
      expect(find.text('GOAL MET'), findsOneWidget);
      expect(find.text('Right on target'), findsOneWidget);

      await tester.pumpWidget(_wrap(
        const GoalProgressRing(steps: 11850, goalSteps: 10000),
      ));
      await tester.pumpAndSettle();
      expect(find.text('GOAL MET'), findsOneWidget);
      expect(find.text('+1,850 extra'), findsOneWidget);
    });

    testWidgets('handles zero goal safely', (tester) async {
      await tester.pumpWidget(_wrap(
        const GoalProgressRing(steps: 500, goalSteps: 0),
      ));
      await tester.pumpAndSettle();
      expect(find.text('0%'), findsOneWidget);
    });
  });

  group('StreakBadge & MetricTile', () {
    testWidgets('StreakBadge shows 0 d streak and active streak days', (tester) async {
      await tester.pumpWidget(_wrap(const StreakBadge(streakDays: 0)));
      await tester.pumpAndSettle();
      expect(find.text('0 d streak'), findsOneWidget);

      await tester.pumpWidget(_wrap(
        const StreakBadge(streakDays: 7, todayGoalMet: true),
      ));
      await tester.pumpAndSettle();
      expect(find.text('7 d streak'), findsOneWidget);
    });

    testWidgets('MetricTile renders value, label, and optional subtitle', (tester) async {
      await tester.pumpWidget(_wrap(
        const MetricTile(
          icon: AppIcons.distance,
          iconColor: Colors.teal,
          iconBackground: Colors.white,
          value: '5.20 km',
          label: 'Distance',
          subtitle: '76 cm stride',
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('5.20 km'), findsOneWidget);
      expect(find.text('Distance'), findsOneWidget);
      expect(find.text('76 cm stride'), findsOneWidget);
    });
  });

  group('PermissionBanner', () {
    testWidgets('hides when granted and listening', (tester) async {
      await tester.pumpWidget(_wrap(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.granted,
          sensorState: SensorStreamState.listening,
          onRequestPermission: () {},
          onOpenSettings: () {},
          onAddManual: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Allow Step Sensor'), findsNothing);
      expect(find.text('Log Steps Manually'), findsNothing);
    });

    testWidgets('shows explain-then-request CTA when denied', (tester) async {
      var requested = false;
      var manual = false;
      await tester.pumpWidget(_wrap(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.denied,
          sensorState: SensorStreamState.permissionRequired,
          onRequestPermission: () => requested = true,
          onOpenSettings: () {},
          onAddManual: () => manual = true,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Enable automatic step counting'), findsOneWidget);
      await tester.tap(find.text('Allow Step Sensor'));
      await tester.tap(find.text('Log Steps Manually'));
      expect(requested, isTrue);
      expect(manual, isTrue);
    });

    testWidgets('shows Open Settings CTA when permanentlyDenied', (tester) async {
      var opened = false;
      await tester.pumpWidget(_wrap(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.permanentlyDenied,
          sensorState: SensorStreamState.permissionRequired,
          onRequestPermission: () {},
          onOpenSettings: () => opened = true,
          onAddManual: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Activity permission disabled'), findsOneWidget);
      await tester.tap(find.text('Open Settings'));
      expect(opened, isTrue);
    });

    testWidgets('shows manual mode fallback when sensor unavailable or error', (tester) async {
      await tester.pumpWidget(_wrap(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.unavailable,
          sensorState: SensorStreamState.unavailable,
          onRequestPermission: () {},
          onOpenSettings: () {},
          onAddManual: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Manual step tracking active'), findsOneWidget);

      await tester.pumpWidget(_wrap(
        PermissionBanner(
          permissionStatus: AppPermissionStatus.granted,
          sensorState: SensorStreamState.error,
          onRequestPermission: () {},
          onOpenSettings: () {},
          onAddManual: () {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Step sensor paused'), findsOneWidget);
    });
  });

  group('Empty illustrations, GoalCelebrationBanner & WeeklyTrendChip', () {
    testWidgets('EmptyStepsIllustration triggers onAddSteps and respects reduced motion', (tester) async {
      var added = false;
      await tester.pumpWidget(_wrap(
        EmptyStepsIllustration(onAddSteps: () => added = true),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Your day is a blank trail'), findsOneWidget);
      await tester.tap(find.text('Log First Steps'));
      expect(added, isTrue);
    });

    testWidgets('EmptyHistoryIllustration triggers onLogToday', (tester) async {
      var logged = false;
      await tester.pumpWidget(_wrap(
        EmptyHistoryIllustration(onLogToday: () => logged = true),
      ));
      await tester.pumpAndSettle();
      expect(find.text('No step history yet'), findsOneWidget);
      await tester.tap(find.text('Add Steps for Any Day'));
      expect(logged, isTrue);
    });

    testWidgets('GoalCelebrationBanner shows and dismisses cleanly', (tester) async {
      var dismissed = false;
      await tester.pumpWidget(_wrap(
        GoalCelebrationBanner(
          visible: true,
          goalSteps: 10000,
          onDismiss: () => dismissed = true,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Daily goal crushed!'), findsOneWidget);
      await tester.tap(find.byTooltip('Dismiss celebration'));
      expect(dismissed, isTrue);
    });

    testWidgets('WeeklyTrendChip renders positive/negative comparison or hides when empty', (tester) async {
      await tester.pumpWidget(_wrap(
        const WeeklyTrendChip(comparison: WeeklyTrendComparison.empty),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('vs prior 7d'), findsNothing);

      await tester.pumpWidget(_wrap(
        const WeeklyTrendChip(
          comparison: WeeklyTrendComparison(
            currentWindowTotal: 15000,
            previousWindowTotal: 10000,
            hasComparison: true,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('+5,000 vs prior 7d (+50%)'), findsOneWidget);
    });
  });
}
