# StepUp

A local-first, offline-only Flutter step counter and daily goal tracker built with Material 3. StepUp starts completely empty with zero demo, sample, or seed data and stores every step record, sensor checkpoint, and preference locally on your device.

## Features

- **Live Hardware Pedometer + Graceful Permission Flow**
  - Uses the device pedometer (`pedometer`) with an explain-then-request `ACTIVITY_RECOGNITION` flow (`permission_handler` 12.x).
  - Handles denied, permanently denied (direct link to Android App Settings), error, and unsupported-platform states cleanly with manual entry always available.
- **Reboot & Midnight Rollover Safe**
  - Tracks a persistent `SensorCheckpoint` (baseline raw boot counter, last raw counter, and pre-reboot accumulation) so mid-day device reboots and calendar midnight rollovers never lose or double-count steps.
- **Full Manual Logging & Past-Day Editing**
  - Log steps via quick-add chips (`+500`, `+1,000`, `+2,500`), add steps with optional activity notes, or set an exact total for today or any past day via the date picker or History list (tap or swipe end-to-start).
- **Daily Goal Ring & Milestones**
  - Animated circular progress ring with live step count, percentage badge / `GOAL MET` state, steps remaining or surplus, milestone messages (*Fresh start*, *Building momentum*, *Past halfway*, *Final push*, *Daily goal reached*, *Unstoppable stride*), and a dismissible celebration banner.
- **History, Bar Charts & Streaks**
  - Custom-painted 7-day (`Week`) and 30-day (`Month`) step bar charts with animated bar growth, a goal reference line, tap-to-inspect bar tooltips, previous/next window navigation, and a 7-day vs. prior 7-day trend delta chip.
  - 2×2 summary stats grid (Daily Average, Best Day, Total Steps, Goals Met) and current/longest streak tracking with a today-in-progress grace rule (an active streak from yesterday does not break until midnight).
- **Calibration, Units, Export & Reset**
  - Configurable daily step goal, stride length (with optional height-based estimator), body weight, Metric (`km`, `cm`, `kg`) / Imperial (`mi`, `in`, `lb`) units, System/Light/Dark themes, offline JSON/CSV export preview with clipboard copy, and two-tier data clearing.

## How Sensor & Manual Steps Combine

StepUp stores hardware sensor steps and manual adjustments in **separate columns** (`sensor_steps` and `manual_steps`) inside SQLite (`daily_steps` table):

- `total_steps = max(0, sensor_steps + manual_steps)`
- **Adding steps** (`+500`, `+1,000`, `Add Steps` sheet) adds `deltaSteps` to `manual_steps` while leaving `sensor_steps` untouched. Incoming live pedometer events continue updating `sensor_steps` normally without overwriting manual logs.
- **Setting an exact day total** (`Edit Today`, `Set Day Total`, or `EditDaySheet` on any history row) computes `manual_steps = targetTotalSteps - sensor_steps` (clamped at `0` minimum total), preserving the underlying hardware `sensor_steps` audit trail and allowing `Clear Manual` to revert back to raw sensor steps.
- **Boot-counter state machine** (`StepTrackerMath.processSensorReading`):
  1. **First reading ever:** Anchors `dayBaselineRawSteps = rawBootSteps` so steps walked before installing StepUp are not credited to today (`0` initial today steps).
  2. **Same day, monotonic tick (`rawBootSteps >= lastRawBootSteps`):** `currentDaySensorSteps = accumulatedBeforeReset + (rawBootSteps - dayBaselineRawSteps)`.
  3. **Same day reboot (`rawBootSteps < lastRawBootSteps`):** Preserves `accumulatedBeforeReset = previousCurrentDaySensorSteps` and resets `dayBaselineRawSteps = 0`, so post-reboot steps add cleanly.
  4. **Calendar rollover (`nowDateKey > prevDate`):** Finalizes the previous day's `sensor_steps` in SQLite, resets `accumulatedBeforeReset = 0`, and sets the new day's baseline to `prevRaw` (or `0` if an overnight reboot also occurred).

## Distance, Calorie & Stride Formulas

All biomechanical estimates live in [`lib/domain/step_math.dart`](lib/domain/step_math.dart) and use the user's configured stride length (default `0.762 m` / `76.2 cm` / `30.0 in`) and weight (default `70.0 kg` / `154.3 lb`):

- **Distance (meters):** `steps * strideLengthMeters` (converted to `km` by `/ 1000` or `mi` by `/ 1609.344`).
- **Calories (kcal):** `distanceKm * weightKg * 0.57` (standard walking expenditure factor ~`0.57 kcal/kg/km`; e.g., `10,000` steps at `0.762 m` stride and `70 kg` = `~304 kcal`).
- **Active minutes estimate:** `(steps / 100.0).round()`.
- **Height-to-stride estimator:** `(heightCm * 0.415 / 100.0).clamp(0.35, 1.40)`.

## Reminders & Notification Status

Reminders are **fully wired and scheduled** via `LocalNotificationScheduler` ([`lib/services/notification_scheduler.dart`](lib/services/notification_scheduler.dart)) using `flutter_local_notifications` `19.5.0` and `timezone`:

- Android build includes `isCoreLibraryDesugaringEnabled = true` (`com.android.tools:desugar_jdk_libs:2.1.4`) and `POST_NOTIFICATIONS` + `RECEIVE_BOOT_COMPLETED` permissions plus scheduled/boot receivers in `AndroidManifest.xml`.
- **Daily walk reminder:** Schedules a recurring local notification at the user's chosen time (`AndroidScheduleMode.inexactAllowWhileIdle`, `DateTimeComponents.time`).
- **Evening goal-not-met nudge:** Schedules an evening reminder at the user's chosen time and passes `skipToday: todayGoalMet` to `ReminderSchedule.nextOccurrence` whenever steps cross or drop below the daily goal, skipping today's nudge once the goal is reached.
- On unsupported desktop/test hosts, `LocalNotificationScheduler` degrades safely to a no-op while persisting reminder preferences in `SharedPreferences`.

## Design, Icons & Typography

- **Palette:** Material 3 warm athletic terracotta primary (`#E05224` light / `#FF784F` dark) paired with forest teal secondary (`#0F766E` / `#2DD4BF`) and streak amber (`#D97706` / `#FBBF24`) via `StepUpColors` `ThemeExtension` ([`lib/theme/app_colors.dart`](lib/theme/app_colors.dart)).
- **Typography:** `Plus Jakarta Sans` via `google_fonts` (`AppTypography`, [`lib/theme/app_typography.dart`](lib/theme/app_typography.dart)) with `FontFeature.tabularFigures()` on step counters, metrics, and chart readouts.
- **Icon Set (Material Rounded Fallback Disclosure):**
  - The asset stack defaults to Phosphor Icons, **however `phosphor_flutter` `2.1.0` fails to compile on Dart `3.14` (`IconData` is `final` and marked `@RecordUse`, which `PhosphorIconData` extends)**.
  - Accordingly, StepUp uses **Material Rounded (`Icons.*_rounded`) uniformly across the entire app** via [`lib/theme/app_icons.dart`](lib/theme/app_icons.dart), with zero mixed icon sets.
- **Empty States:** Coded `CustomPainter` animated illustrations (`EmptyStepsIllustration` and `EmptyHistoryIllustration` in [`lib/widgets/empty_illustrations.dart`](lib/widgets/empty_illustrations.dart)) rather than external Lottie/Rive downloads.

## Animations Per Screen

All motion timings and reduced-motion rules are centralized in `MotionConfig` ([`lib/theme/motion_config.dart`](lib/theme/motion_config.dart)), honoring `MediaQuery.disableAnimationsOf` (shortening durations to `Duration.zero` when reduced motion is enabled) and gating ambient loops behind `MotionConfig.enableAmbientLoops` so widget tests settle cleanly:

- **Navigation Shell & App Root (`StepUpApp`, `StepUpShell`, `AnimatedBottomNav`):**
  - `AnimatedPositioned` sliding pill indicator, `AnimatedScale` active icon pop (`1.08x`), and `AnimatedDefaultTextStyle` label transition in `AnimatedBottomNav`.
  - Directional `FadeTransition` + `SlideTransition` (`±0.04` X offset, `340ms` `easeOutCubic`) on tab switches in `StepUpShell`.
  - `MaterialApp` theme cross-fade (`340ms` `easeOutCubic`) when toggling System/Light/Dark mode.
- **Today Screen (`TodayScreen`):**
  - `DashboardSkeleton` with `ShimmerBox` gradient sweep while loading.
  - `StaggeredEntrance` (`50ms` stagger steps, fade + subtle upward slide via `flutter_animate`) across header, hero card, metrics, and source breakdown.
  - `GoalProgressRing`: `620ms` `TweenAnimationBuilder` arc sweep (`_GoalRingPainter` with `SweepGradient`), `AnimatedCounterText` (`520ms` count-up/down), `AnimatedSwitcher` badge cross-fade (`%` ↔ `GOAL MET`), and `AnimatedContainer` glow when goal is met.
  - `GoalCelebrationBanner`: spring `SizeTransition` + `FadeTransition` reveal/dismiss (`Curves.easeOutBack`).
  - `StreakBadge` & `_SensorStatusChip`: `AnimatedContainer` color/border morph + `AnimatedSwitcher` scale/fade label updates.
  - `PressableScale` (`180ms`, `0.96` scale with `Curves.easeOutBack`) on primary action buttons, `MetricTile` `AnimatedSwitcher` value cross-fades, coded `_TrailStepsPainter` path-drawing animation on empty state, and `RefreshIndicator` pull-to-refresh.
- **History Screen (`HistoryScreen`):**
  - `DashboardSkeleton` shimmer while loading and `StaggeredEntrance` card/list entrances.
  - `ChartRangeSelector`: `AnimatedPositioned` sliding pill + `AnimatedDefaultTextStyle` between `7 Days` and `30 Days`.
  - `StepBarChart`: `480ms` bar-growth & goal-line sweep (`_StepBarChartPainter`) on mount/range/window changes, plus `AnimatedSwitcher` header tooltip when tapping bars.
  - `SummaryStatsGrid`: `AnimatedCounterText` numeric count-ups across Daily Average, Best Day, Total Steps, and Goals Met.
  - `HistoryDayTile`: `Dismissible` end-to-start swipe-to-edit gesture + `PressableScale` tap feedback; `_HorizonBarsPainter` staggered empty-state bar animation.
- **Settings & Formulas Screens (`SettingsScreen`, `FormulasInfoScreen`) & Sheets:**
  - `StaggeredEntrance` section reveals, `ThemeModeSelector` `AnimatedPositioned` 3-way sliding indicator, `ReminderSettingsCard` `AnimatedSize` expand/collapse for reminder time pickers, `AppPageRoute` fade + horizontal slide (`340ms`) to `FormulasInfoScreen`, spring-physics `showStepUpSheet` modal bottom sheets, and `ExportPreviewSheet` `AnimatedSwitcher` copy confirmation icon.

## Architecture & Persistence

```
lib/
├── main.dart                     # App wiring (SQLite, SharedPreferences, platform services)
├── app.dart                      # StepUpApp (MaterialApp, MotionConfig, theme cross-fade)
├── controllers/                  # StepController + StepControllerScope InheritedNotifier
├── data/                         # StepDatabase (SQLite v1→v2 migration), repositories
├── domain/                       # Pure models & math (StepTrackerMath, StepMath, StreakCalculator, etc.)
├── screens/                      # TodayScreen, HistoryScreen, SettingsScreen, FormulasInfoScreen, StepUpShell
├── services/                     # DevicePedometerClient, DevicePermissionService, LocalNotificationScheduler, SensorSyncService
├── theme/                        # AppColors, AppIcons, AppTheme, AppTypography, AppPageRoute, MotionConfig
└── widgets/                      # 25+ reusable animated widgets, charts, sheets & dialogs
```

- **SQLite (`sqflite`):** `stepup.db` (schema version `2`, with tested `v1 → v2` migration) containing `daily_steps` and `sensor_checkpoint` (`id = 1` singleton row). Starts completely empty.
- **Preferences (`shared_preferences`):** Persists `UserSettings` JSON with bounds sanitization and graceful fallback on malformed values.

## Build, Run & Test

```bash
# Static analysis (must report 0 issues)
flutter analyze

# Full unit, database (sqflite_common_ffi), widget & screen test suite
flutter test

# Run on a connected Android device or emulator
flutter run

# Build Android release APK (package: dev.numaan.stepup, versionName: 1.0.0)
flutter build apk --release
```

### Verification & Android Release Details

- **Release APK metadata:** Package `dev.numaan.stepup`, `versionName 1.0.0` (`versionCode 1`), label `StepUp`, output at `build/app/outputs/flutter-apk/app-release.apk`.
- **Declared permissions:** `INTERNET`, `ACTIVITY_RECOGNITION`, `POST_NOTIFICATIONS`, and `RECEIVE_BOOT_COMPLETED`.
- **Host test scope:** Unit, SQLite (`sqflite_common_ffi`), controller, widget, screen, and app integration tests run against `InMemoryStepRepository` / `sqflite_common_ffi` and fake/desktop-fallback platform clients (`TestPedometerClient`, `TestPermissionService`, `TestNotificationScheduler`).
- **On-device gaps:** Physical Android hardware pedometer sensor streams, OEM background scheduling, and on-device notification delivery cannot be verified in a headless Linux VM and should be smoke-tested on a physical Android device.
