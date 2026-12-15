import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/animated_counter_text.dart';
import 'package:stepup/widgets/empty_illustrations.dart';
import 'package:stepup/widgets/pressable_scale.dart';
import 'package:stepup/widgets/shimmer_box.dart';
import 'package:stepup/widgets/staggered_entrance.dart';

Widget _wrapMotion(
  Widget child, {
  bool dark = false,
  bool disableAnimations = false,
  bool enableAmbientLoops = false,
}) {
  return MotionConfig(
    enableAmbientLoops: enableAmbientLoops,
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
  group('StaggeredEntrance & PressableScale', () {
    testWidgets('StaggeredEntrance renders child cleanly in normal and reduced motion', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        const StaggeredEntrance(index: 0, child: Text('First Card')),
      ));
      await tester.pumpAndSettle();
      expect(find.text('First Card'), findsOneWidget);

      await tester.pumpWidget(_wrapMotion(
        const StaggeredEntrance(index: 20, child: Text('Clamped Delay Card')),
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Clamped Delay Card'), findsOneWidget);
    });

    testWidgets('PressableScale handles gesture cancel without invoking onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_wrapMotion(
        PressableScale(
          onTap: () => taps++,
          enableHaptics: true,
          child: const SizedBox(
            width: 120,
            height: 48,
            child: Center(child: Text('Hold Button')),
          ),
        ),
      ));

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Hold Button')),
      );
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.moveBy(const Offset(0, 120));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(taps, 0);
    });

    testWidgets('PressableScale triggers callback under reduced motion', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_wrapMotion(
        PressableScale(
          onTap: () => taps++,
          pressedScale: 0.94,
          child: const Text('Tap Reduced'),
        ),
        disableAnimations: true,
      ));
      await tester.tap(find.text('Tap Reduced'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });
  });

  group('EmptyStepsIllustration & EmptyHistoryIllustration', () {
    testWidgets('EmptyStepsIllustration animates trail and triggers onAddSteps CTA', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(_wrapMotion(
        EmptyStepsIllustration(onAddSteps: () => tapped++),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Your day is a blank trail'), findsOneWidget);
      await tester.tap(find.text('Log First Steps'));
      expect(tapped, 1);
    });

    testWidgets('EmptyStepsIllustration renders immediately under dark mode and reduced motion', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        EmptyStepsIllustration(onAddSteps: () {}),
        dark: true,
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Log First Steps'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('EmptyHistoryIllustration animates bars and triggers onLogToday CTA', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(_wrapMotion(
        EmptyHistoryIllustration(onLogToday: () => tapped++),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('No step history yet'), findsOneWidget);
      await tester.tap(find.text('Add Steps for Any Day'));
      expect(tapped, 1);
    });

    testWidgets('EmptyHistoryIllustration renders cleanly in dark mode with reduced motion', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        EmptyHistoryIllustration(onLogToday: () {}),
        dark: true,
        disableAnimations: true,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Add Steps for Any Day'), findsOneWidget);
    });
  });

  group('ShimmerBox, DashboardSkeleton & AnimatedCounterText', () {
    testWidgets('ShimmerBox renders in dark mode and animates when ambient loops enabled', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        const ShimmerBox(width: 140, height: 28),
        dark: true,
        enableAmbientLoops: true,
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ShimmerBox), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ShimmerBox stops loop cleanly when ambient loops toggled off', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        const ShimmerBox(width: 100, height: 20),
        enableAmbientLoops: true,
      ));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.pumpWidget(_wrapMotion(
        const ShimmerBox(width: 100, height: 20),
        enableAmbientLoops: false,
      ));
      await tester.pumpAndSettle();
      expect(find.byType(ShimmerBox), findsOneWidget);
    });

    testWidgets('DashboardSkeleton renders circular ring and metric placeholders in dark mode', (tester) async {
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.dark(useGoogleFonts: false),
            home: const Scaffold(body: DashboardSkeleton()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ShimmerBox), findsNWidgets(6));
    });

    testWidgets('AnimatedCounterText counts up from zero on mount and updates smoothly on value change', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        const AnimatedCounterText(value: 1000),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text('1,000'), findsOneWidget);

      await tester.pumpWidget(_wrapMotion(
        const AnimatedCounterText(value: 2500),
      ));
      await tester.pumpAndSettle();
      expect(find.text('2,500'), findsOneWidget);
    });

    testWidgets('AnimatedCounterText counts down smoothly when value decreases and jumps under reduced motion', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        const AnimatedCounterText(value: 5000),
      ));
      await tester.pumpAndSettle();
      expect(find.text('5,000'), findsOneWidget);

      await tester.pumpWidget(_wrapMotion(
        const AnimatedCounterText(value: 1200),
      ));
      await tester.pumpAndSettle();
      expect(find.text('1,200'), findsOneWidget);

      await tester.pumpWidget(_wrapMotion(
        const AnimatedCounterText(value: 8400),
        disableAnimations: true,
      ));
      await tester.pump();
      expect(find.text('8,400'), findsOneWidget);
    });

    testWidgets('EmptyStepsIllustration animates smoothly when ambient loops are enabled', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        EmptyStepsIllustration(onAddSteps: () {}),
        enableAmbientLoops: true,
      ));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Your day is a blank trail'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('EmptyHistoryIllustration animates smoothly when ambient loops are enabled', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        EmptyHistoryIllustration(onLogToday: () {}),
        enableAmbientLoops: true,
      ));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('No step history yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('StaggeredEntrance sequences higher stagger indices cleanly', (tester) async {
      await tester.pumpWidget(_wrapMotion(
        const Column(
          children: [
            StaggeredEntrance(index: 3, child: Text('Third Item')),
            StaggeredEntrance(index: 7, child: Text('Seventh Item')),
          ],
        ),
      ));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('Third Item'), findsOneWidget);
      expect(find.text('Seventh Item'), findsOneWidget);
    });
  });
}
