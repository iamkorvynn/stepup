import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for StepUp across light and dark appearances.
///
/// Designed around a warm athletic terracotta primary paired with deep forest
/// teal and streak amber so energy and progress remain high-contrast without
/// neon glare.
@immutable
class StepUpColors extends ThemeExtension<StepUpColors> {
  const StepUpColors({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.streak,
    required this.streakContainer,
    required this.onStreakContainer,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.textMuted,
    required this.ringTrack,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color streak;
  final Color streakContainer;
  final Color onStreakContainer;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color textMuted;
  final Color ringTrack;
  final Color shimmerBase;
  final Color shimmerHighlight;

  static const Color lightPrimary = Color(0xFFE05224);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFFFE5DB);
  static const Color lightOnPrimaryContainer = Color(0xFF5C1904);
  static const Color lightSecondary = Color(0xFF0F766E);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFCCFBF1);
  static const Color lightOnSecondaryContainer = Color(0xFF083A36);
  static const Color lightTertiary = Color(0xFFD97706);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightTertiaryContainer = Color(0xFFFEF3C7);
  static const Color lightOnTertiaryContainer = Color(0xFF5A2E02);
  static const Color lightBackground = Color(0xFFFAF8F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainer = Color(0xFFF3EFEA);
  static const Color lightSurfaceContainerHigh = Color(0xFFEAE3DA);
  static const Color lightOnSurface = Color(0xFF18181B);
  static const Color lightOutline = Color(0xFFE2DCD3);
  static const Color lightError = Color(0xFFDC2626);
  static const Color lightErrorContainer = Color(0xFFFEE2E2);

  static const Color darkPrimary = Color(0xFFFF784F);
  static const Color darkOnPrimary = Color(0xFF2C0B00);
  static const Color darkPrimaryContainer = Color(0xFF592211);
  static const Color darkOnPrimaryContainer = Color(0xFFFFDBCF);
  static const Color darkSecondary = Color(0xFF2DD4BF);
  static const Color darkOnSecondary = Color(0xFF042F2E);
  static const Color darkSecondaryContainer = Color(0xFF134E4A);
  static const Color darkOnSecondaryContainer = Color(0xFFCCFBF1);
  static const Color darkTertiary = Color(0xFFFBBF24);
  static const Color darkOnTertiary = Color(0xFF3A2000);
  static const Color darkTertiaryContainer = Color(0xFF5C3A06);
  static const Color darkOnTertiaryContainer = Color(0xFFFEF3C7);
  static const Color darkBackground = Color(0xFF111315);
  static const Color darkSurface = Color(0xFF1A1D21);
  static const Color darkSurfaceContainer = Color(0xFF24282E);
  static const Color darkSurfaceContainerHigh = Color(0xFF2D3239);
  static const Color darkOnSurface = Color(0xFFF4F4F5);
  static const Color darkOutline = Color(0xFF323740);
  static const Color darkError = Color(0xFFF87171);
  static const Color darkErrorContainer = Color(0xFF5F1D1D);

  static const StepUpColors light = StepUpColors(
    success: Color(0xFF15803D),
    successContainer: Color(0xFFDCFCE7),
    onSuccessContainer: Color(0xFF0B3D1D),
    streak: Color(0xFFD97706),
    streakContainer: Color(0xFFFEF3C7),
    onStreakContainer: Color(0xFF5A2E02),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF3EFEA),
    textMuted: Color(0xFF57534E),
    ringTrack: Color(0xFFE9E2D8),
    shimmerBase: Color(0xFFEBE5DC),
    shimmerHighlight: Color(0xFFF7F4EE),
  );

  static const StepUpColors dark = StepUpColors(
    success: Color(0xFF4ADE80),
    successContainer: Color(0xFF14532D),
    onSuccessContainer: Color(0xFFDCFCE7),
    streak: Color(0xFFFBBF24),
    streakContainer: Color(0xFF452A04),
    onStreakContainer: Color(0xFFFEF3C7),
    surfaceElevated: Color(0xFF1A1D21),
    surfaceMuted: Color(0xFF24282E),
    textMuted: Color(0xFFA1A1AA),
    ringTrack: Color(0xFF2B3038),
    shimmerBase: Color(0xFF24282E),
    shimmerHighlight: Color(0xFF323740),
  );

  static StepUpColors of(BuildContext context) {
    return Theme.of(context).extension<StepUpColors>() ?? light;
  }

  @override
  StepUpColors copyWith({
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? streak,
    Color? streakContainer,
    Color? onStreakContainer,
    Color? surfaceElevated,
    Color? surfaceMuted,
    Color? textMuted,
    Color? ringTrack,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return StepUpColors(
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      streak: streak ?? this.streak,
      streakContainer: streakContainer ?? this.streakContainer,
      onStreakContainer: onStreakContainer ?? this.onStreakContainer,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textMuted: textMuted ?? this.textMuted,
      ringTrack: ringTrack ?? this.ringTrack,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  StepUpColors lerp(ThemeExtension<StepUpColors>? other, double t) {
    if (other is! StepUpColors) return this;
    return StepUpColors(
      success: Color.lerp(success, other.success, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      streak: Color.lerp(streak, other.streak, t)!,
      streakContainer: Color.lerp(streakContainer, other.streakContainer, t)!,
      onStreakContainer:
          Color.lerp(onStreakContainer, other.onStreakContainer, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      ringTrack: Color.lerp(ringTrack, other.ringTrack, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight:
          Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
    );
  }
}
