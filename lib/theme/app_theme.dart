import 'package:material_ui/material_ui.dart';
import 'package:stepup/theme/app_colors.dart';
import 'package:stepup/theme/app_typography.dart';

/// Builds Material 3 light and dark [ThemeData] for StepUp.
class AppTheme {
  const AppTheme._();

  static ThemeData light({bool useGoogleFonts = true}) {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: StepUpColors.lightPrimary,
      onPrimary: StepUpColors.lightOnPrimary,
      primaryContainer: StepUpColors.lightPrimaryContainer,
      onPrimaryContainer: StepUpColors.lightOnPrimaryContainer,
      secondary: StepUpColors.lightSecondary,
      onSecondary: StepUpColors.lightOnSecondary,
      secondaryContainer: StepUpColors.lightSecondaryContainer,
      onSecondaryContainer: StepUpColors.lightOnSecondaryContainer,
      tertiary: StepUpColors.lightTertiary,
      onTertiary: StepUpColors.lightOnTertiary,
      tertiaryContainer: StepUpColors.lightTertiaryContainer,
      onTertiaryContainer: StepUpColors.lightOnTertiaryContainer,
      error: StepUpColors.lightError,
      onError: Colors.white,
      errorContainer: StepUpColors.lightErrorContainer,
      onErrorContainer: Color(0xFF7F1D1D),
      surface: StepUpColors.lightSurface,
      onSurface: StepUpColors.lightOnSurface,
      surfaceContainerHighest: StepUpColors.lightSurfaceContainerHigh,
      surfaceContainerLow: StepUpColors.lightBackground,
      surfaceContainer: StepUpColors.lightSurfaceContainer,
      onSurfaceVariant: Color(0xFF57534E),
      outline: StepUpColors.lightOutline,
      outlineVariant: Color(0xFFEDE7DF),
      shadow: Color(0x14000000),
      scrim: Color(0x66000000),
      inverseSurface: Color(0xFF1E2024),
      onInverseSurface: Color(0xFFF4F4F5),
      inversePrimary: StepUpColors.darkPrimary,
    );

    final textTheme = AppTypography.buildTextTheme(
      onSurface: StepUpColors.lightOnSurface,
      muted: StepUpColors.light.textMuted,
      useGoogleFonts: useGoogleFonts,
    );

    return _baseTheme(
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: StepUpColors.lightBackground,
      extension: StepUpColors.light,
    );
  }

  static ThemeData dark({bool useGoogleFonts = true}) {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: StepUpColors.darkPrimary,
      onPrimary: StepUpColors.darkOnPrimary,
      primaryContainer: StepUpColors.darkPrimaryContainer,
      onPrimaryContainer: StepUpColors.darkOnPrimaryContainer,
      secondary: StepUpColors.darkSecondary,
      onSecondary: StepUpColors.darkOnSecondary,
      secondaryContainer: StepUpColors.darkSecondaryContainer,
      onSecondaryContainer: StepUpColors.darkOnSecondaryContainer,
      tertiary: StepUpColors.darkTertiary,
      onTertiary: StepUpColors.darkOnTertiary,
      tertiaryContainer: StepUpColors.darkTertiaryContainer,
      onTertiaryContainer: StepUpColors.darkOnTertiaryContainer,
      error: StepUpColors.darkError,
      onError: Color(0xFF450A0A),
      errorContainer: StepUpColors.darkErrorContainer,
      onErrorContainer: Color(0xFFFECACA),
      surface: StepUpColors.darkSurface,
      onSurface: StepUpColors.darkOnSurface,
      surfaceContainerHighest: StepUpColors.darkSurfaceContainerHigh,
      surfaceContainerLow: StepUpColors.darkBackground,
      surfaceContainer: StepUpColors.darkSurfaceContainer,
      onSurfaceVariant: Color(0xFFA1A1AA),
      outline: StepUpColors.darkOutline,
      outlineVariant: Color(0xFF282C33),
      shadow: Color(0x40000000),
      scrim: Color(0x99000000),
      inverseSurface: Color(0xFFF4F4F5),
      onInverseSurface: Color(0xFF18181B),
      inversePrimary: StepUpColors.lightPrimary,
    );

    final textTheme = AppTypography.buildTextTheme(
      onSurface: StepUpColors.darkOnSurface,
      muted: StepUpColors.dark.textMuted,
      useGoogleFonts: useGoogleFonts,
    );

    return _baseTheme(
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: StepUpColors.darkBackground,
      extension: StepUpColors.dark,
    );
  }

  static ThemeData _baseTheme({
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required Color scaffoldBackgroundColor,
    required StepUpColors extension,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      extensions: [extension],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
