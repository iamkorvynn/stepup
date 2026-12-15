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
