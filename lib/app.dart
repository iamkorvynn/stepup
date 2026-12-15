import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';
import 'package:stepup/controllers/step_controller_scope.dart';
import 'package:stepup/screens/stepup_shell.dart';
import 'package:stepup/theme/app_theme.dart';
import 'package:stepup/theme/motion_config.dart';

/// Root Material 3 application widget for StepUp.
class StepUpApp extends StatelessWidget {
  const StepUpApp({
    super.key,
    required this.controller,
    this.useGoogleFonts = true,
    this.enableAmbientLoops = true,
    this.forceReducedMotion = false,
    this.initialTabIndex = 0,
  });

  final StepController controller;
  final bool useGoogleFonts;
  final bool enableAmbientLoops;
  final bool forceReducedMotion;
  final int initialTabIndex;

  @override
  Widget build(BuildContext context) {
    return MotionConfig(
      enableAmbientLoops: enableAmbientLoops,
      child: StepControllerScope(
        controller: controller,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            return MaterialApp(
              title: 'StepUp',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(useGoogleFonts: useGoogleFonts),
              darkTheme: AppTheme.dark(useGoogleFonts: useGoogleFonts),
              themeMode: controller.settings.themeMode,
              themeAnimationDuration: MotionConfig.duration(
                context,
                MotionConfig.transition,
              ),
              themeAnimationCurve: MotionConfig.easeOut,
              builder: forceReducedMotion
                  ? (context, child) => MediaQuery(
                        data: MediaQuery.of(context)
                            .copyWith(disableAnimations: true),
                        child: child!,
                      )
                  : null,
              home: StepUpShell(initialTabIndex: initialTabIndex),
            );
          },
        ),
      ),
    );
  }
}
