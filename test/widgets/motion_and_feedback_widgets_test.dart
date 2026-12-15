import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/empty_illustrations.dart';
import 'package:stepup/widgets/pressable_scale.dart';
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
}
