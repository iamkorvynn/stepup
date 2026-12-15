import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_icons.dart';
import 'package:stepup/theme/app_page_route.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/app_typography.dart';
import 'package:stepup/theme/motion_config.dart';

void main() {
  group('StepUpColors ThemeExtension', () {
    test('light and dark palettes expose distinct semantic tokens', () {
      expect(StepUpColors.light.success, isNot(StepUpColors.dark.success));
      expect(StepUpColors.light.surfaceElevated, StepUpColors.lightSurface);
      expect(StepUpColors.dark.surfaceElevated, StepUpColors.darkSurface);
      expect(StepUpColors.light.ringTrack, isNot(StepUpColors.dark.ringTrack));
    });

    test('copyWith overrides selected tokens while keeping others', () {
      final copied = StepUpColors.light.copyWith(
        success: Colors.green,
        streak: Colors.amber,
      );
      expect(copied.success, Colors.green);
      expect(copied.streak, Colors.amber);
      expect(copied.ringTrack, StepUpColors.light.ringTrack);
    });

    test('lerp interpolates smoothly and ignores mismatched extension types', () {
      final mid = StepUpColors.light.lerp(StepUpColors.dark, 0.5);
      expect(
        mid.success,
        Color.lerp(StepUpColors.light.success, StepUpColors.dark.success, 0.5),
      );
      expect(
        mid.shimmerBase,
        Color.lerp(
          StepUpColors.light.shimmerBase,
          StepUpColors.dark.shimmerBase,
          0.5,
        ),
      );
      expect(StepUpColors.light.lerp(null, 0.5), StepUpColors.light);
    });

    testWidgets('StepUpColors.of resolves extension from Theme and falls back to light', (tester) async {
      late StepUpColors darkResolved;
      late StepUpColors fallbackResolved;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(useGoogleFonts: false),
          home: Builder(
            builder: (context) {
              darkResolved = StepUpColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(darkResolved.surfaceElevated, StepUpColors.darkSurface);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Builder(
            builder: (context) {
              fallbackResolved = StepUpColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fallbackResolved.surfaceElevated, StepUpColors.lightSurface);
    });
  });

  group('AppTheme & AppTypography', () {
    test('light and dark themes enable Material 3 and attach StepUpColors', () {
      final light = AppTheme.light(useGoogleFonts: false);
      final dark = AppTheme.dark(useGoogleFonts: false);

      expect(light.useMaterial3, isTrue);
      expect(dark.useMaterial3, isTrue);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.extension<StepUpColors>(), StepUpColors.light);
      expect(dark.extension<StepUpColors>(), StepUpColors.dark);
      expect(light.bottomSheetTheme.showDragHandle, isTrue);
      expect(dark.bottomSheetTheme.showDragHandle, isTrue);
    });

    test('AppTypography applies tabular figures on displayLarge and displayMedium', () {
      final textTheme = AppTypography.buildTextTheme(
        onSurface: Colors.black,
        muted: Colors.grey,
        useGoogleFonts: false,
      );
      expect(
        textTheme.displayLarge?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(
        textTheme.displayMedium?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(textTheme.bodySmall?.color, Colors.grey);
    });
  });

  group('AppIcons consistency', () {
    test('all AppIcons belong to Material Rounded icon family', () {
      final icons = <IconData>[
        AppIcons.today,
        AppIcons.history,
        AppIcons.settings,
        AppIcons.steps,
        AppIcons.distance,
        AppIcons.calories,
        AppIcons.target,
        AppIcons.trophy,
        AppIcons.streak,
        AppIcons.checkCircle,
        AppIcons.add,
        AppIcons.edit,
        AppIcons.refresh,
        AppIcons.chevronLeft,
        AppIcons.chevronRight,
        AppIcons.close,
        AppIcons.note,
        AppIcons.ruler,
        AppIcons.weight,
        AppIcons.sliders,
        AppIcons.bell,
        AppIcons.bellActive,
        AppIcons.clock,
        AppIcons.sun,
        AppIcons.moon,
        AppIcons.moonStars,
        AppIcons.shieldCheck,
        AppIcons.warning,
        AppIcons.exportData,
        AppIcons.trash,
        AppIcons.calendar,
      ];
      for (final icon in icons) {
        expect(icon.fontFamily, 'MaterialIcons');
      }
    });
  });

  group('MotionConfig & AppPageRoute', () {
    testWidgets('MotionConfig respects disableAnimations and enableAmbientLoops', (tester) async {
      late Duration normalDuration;
      late Duration reducedDuration;
      late Duration normalStagger;
      late Duration reducedStagger;
      late bool ambientEnabled;
      late bool ambientDisabledByConfig;
      late bool ambientDisabledByReducedMotion;

      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: true,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: false),
            child: Builder(
              builder: (context) {
                normalDuration = MotionConfig.duration(context, MotionConfig.fast);
                normalStagger = MotionConfig.staggerDelay(context, 12);
                ambientEnabled = MotionConfig.shouldLoopAmbient(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: false,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: false),
            child: Builder(
              builder: (context) {
                ambientDisabledByConfig = MotionConfig.shouldLoopAmbient(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        MotionConfig(
          enableAmbientLoops: true,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Builder(
              builder: (context) {
                reducedDuration = MotionConfig.duration(context, MotionConfig.fast);
                reducedStagger = MotionConfig.staggerDelay(context, 4);
                ambientDisabledByReducedMotion =
                    MotionConfig.shouldLoopAmbient(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(normalDuration, MotionConfig.fast);
      expect(normalStagger, MotionConfig.staggerStep * 8);
      expect(ambientEnabled, isTrue);
      expect(ambientDisabledByConfig, isFalse);
      expect(reducedDuration, Duration.zero);
      expect(reducedStagger, Duration.zero);
      expect(ambientDisabledByReducedMotion, isFalse);
    });

    testWidgets('AppPageRoute pushes destination cleanly in normal and reduced motion', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    AppPageRoute<void>(
                      builder: (_) => const Scaffold(body: Text('Next Page')),
                    ),
                  );
                },
                child: const Text('Go'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      expect(find.text('Next Page'), findsOneWidget);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      AppPageRoute<void>(
                        builder: (_) => const Scaffold(body: Text('Instant Page')),
                      ),
                    );
                  },
                  child: const Text('Go Instant'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Go Instant'));
      await tester.pumpAndSettle();
      expect(find.text('Instant Page'), findsOneWidget);
    });

    test('StepUpColors.lerp returns same color at t=0 and target at t=1', () {
      expect(
        StepUpColors.light.lerp(StepUpColors.dark, 0.0).success,
        StepUpColors.light.success,
      );
      expect(
        StepUpColors.light.lerp(StepUpColors.dark, 1.0).success,
        StepUpColors.dark.success,
      );
    });

    test('AppTheme dark and light define CardThemeData, InputDecorationTheme, and OutlinedButtonTheme', () {
      final light = AppTheme.light(useGoogleFonts: false);
      final dark = AppTheme.dark(useGoogleFonts: false);
      expect(light.cardTheme.elevation, 0);
      expect(dark.cardTheme.elevation, 0);
      expect(light.inputDecorationTheme.filled, isTrue);
      expect(dark.inputDecorationTheme.filled, isTrue);
      expect(light.filledButtonTheme.style, isNotNull);
      expect(dark.outlinedButtonTheme.style, isNotNull);
    });

    test('MotionConfig constants stay within spec animation timing bounds', () {
      expect(MotionConfig.micro.inMilliseconds, inInclusiveRange(150, 250));
      expect(MotionConfig.fast.inMilliseconds, inInclusiveRange(150, 250));
      expect(MotionConfig.transition.inMilliseconds, inInclusiveRange(300, 450));
      expect(MotionConfig.staggerStep.inMilliseconds, inInclusiveRange(40, 80));
    });

    testWidgets('MotionConfig.updateShouldNotify only triggers when enableAmbientLoops changes', (tester) async {
      const a = MotionConfig(enableAmbientLoops: true, child: SizedBox.shrink());
      const b = MotionConfig(enableAmbientLoops: true, child: SizedBox.shrink());
      const c = MotionConfig(enableAmbientLoops: false, child: SizedBox.shrink());
      expect(a.updateShouldNotify(b), isFalse);
      expect(a.updateShouldNotify(c), isTrue);
    });

    test('all AppIcons active/variant aliases use MaterialIcons consistently', () {
      const aliases = <IconData>[
        AppIcons.todayActive,
        AppIcons.historyActive,
        AppIcons.settingsActive,
        AppIcons.streakOutline,
        AppIcons.walking,
      ];
      for (final icon in aliases) {
        expect(icon.fontFamily, 'MaterialIcons');
      }
    });

    test('AppTheme configures flat AppBarTheme, floating SnackBarTheme, and rounded DialogTheme', () {
      for (final theme in [
        AppTheme.light(useGoogleFonts: false),
        AppTheme.dark(useGoogleFonts: false),
      ]) {
        expect(theme.appBarTheme.elevation, 0);
        expect(theme.appBarTheme.scrolledUnderElevation, 0);
        expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
        expect(theme.dialogTheme.shape, isA<RoundedRectangleBorder>());
      }
    });
  });
}
