import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/screens/formulas_info_screen.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/app_page_route.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';

Widget _wrapFormulas({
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
        home: const FormulasInfoScreen(),
      ),
    ),
  );
}

void main() {
  group('FormulasInfoScreen', () {
    testWidgets('renders all five calculation and privacy explanation sections', (tester) async {
      await tester.pumpWidget(_wrapFormulas());
      await tester.pumpAndSettle();

      expect(find.text('How StepUp Calculates'), findsOneWidget);
      expect(find.text('Sensor + Manual Combination'), findsOneWidget);
      expect(find.text('Distance Estimate'), findsOneWidget);
      expect(find.text('Calories Estimate'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('100% Local & Private'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Streak Grace Rule'), findsOneWidget);
      expect(find.text('100% Local & Private'), findsOneWidget);
    });

    testWidgets('documents exact distance, calorie, and local-storage details', (tester) async {
      await tester.pumpWidget(_wrapFormulas());
      await tester.pumpAndSettle();

      expect(find.textContaining('76.2 cm / 30.0 in'), findsOneWidget);
      expect(find.textContaining('0.57 kcal/kg/km'), findsOneWidget);
      expect(find.byIcon(AppIcons.steps), findsOneWidget);
      expect(find.byIcon(AppIcons.distance), findsOneWidget);
      expect(find.byIcon(AppIcons.calories), findsNWidgets(2));
    });

    testWidgets('renders cleanly in dark mode and reduced motion', (tester) async {
      await tester.pumpWidget(_wrapFormulas(dark: true, disableAnimations: true));
      await tester.pumpAndSettle();

      expect(find.text('How StepUp Calculates'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders without overflow on 320px narrow screen', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapFormulas());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('100% Local & Private'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('100% Local & Private'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pushes and pops cleanly via AppPageRoute', (tester) async {
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MaterialApp(
            theme: AppTheme.light(useGoogleFonts: false),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      AppPageRoute<void>(
                        builder: (_) => const FormulasInfoScreen(),
                      ),
                    ),
                    child: const Text('Open Formulas'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Formulas'));
      await tester.pumpAndSettle();
      expect(find.text('How StepUp Calculates'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Open Formulas'), findsOneWidget);
    });

    testWidgets('documents sensor+manual separation, streak grace rule, and local SQLite privacy', (tester) async {
      await tester.pumpWidget(_wrapFormulas());
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Hardware pedometer readings are stored separately'),
        findsOneWidget,
      );
      expect(find.byIcon(AppIcons.streak), findsNWidgets(2));

      await tester.scrollUntilVisible(
        find.text('100% Local & Private'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('stays intact until midnight'),
        findsOneWidget,
      );
      expect(
        find.textContaining('SQLite and SharedPreferences'),
        findsOneWidget,
      );
      expect(find.byIcon(AppIcons.shieldCheck), findsOneWidget);
    });

    testWidgets('navigates cleanly in dark mode with reduced motion via AppPageRoute', (tester) async {
      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: AppTheme.dark(useGoogleFonts: false),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        AppPageRoute<void>(
                          builder: (_) => const FormulasInfoScreen(),
                        ),
                      ),
                      child: const Text('Open Dark Formulas'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dark Formulas'));
      await tester.pumpAndSettle();
      expect(find.text('How StepUp Calculates'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Open Dark Formulas'), findsOneWidget);
    });
  });
}
