import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/goal_progress_ring.dart';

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
}
