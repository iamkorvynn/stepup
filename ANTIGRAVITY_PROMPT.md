# StepUp — build the complete Flutter app in this directory

You are building **StepUp**, a step counter + daily goals app, in this
already-scaffolded Flutter project (org `dev.numaan`, package
`dev.numaan.stepup`, version 1.0.0+1). Build the ENTIRE app yourself:
code, tests, commits, release APK. Work autonomously to completion; do
not stop to ask questions.

## Environment (already set for you — do not change these mechanics)
- Flutter SDK: `~/workspace/flutter-sdk/flutter/bin` (put it on PATH).
- `JAVA_HOME=~/workspace/android-sdk/jdk17`,
  `JAVA_TOOL_OPTIONS=-Djava.net.preferIPv4Stack=true`,
  `GRADLE_USER_HOME=~/workspace/overnight-8-apps/.gradle-home`,
  `TMPDIR=<this dir>/.tmp`, `CI=true`.
- `android/gradle.properties` already has
  `org.gradle.jvmargs=-Xmx1536m -Djava.net.preferIPv4Stack=true` and
  `org.gradle.daemon=false`. KEEP them exactly (this VM hangs otherwise).
- AndroidManifest already declares INTERNET + ACTIVITY_RECOGNITION and
  label "StepUp". Keep them; add POST_NOTIFICATIONS only if you actually
  implement scheduled reminder notifications.
- Release builds on this VM are SLOW (~20+ min). Wait for them; do not
  assume a build is stuck, do not kill Gradle, do not start parallel
  Gradle builds.

## Product spec — real features, no fakes
StepUp is a personal step counter with daily goals. Local-only, offline
first. **Starts completely empty: NO demo/sample/seed/fake data anywhere**
(no pre-filled steps, no fake history, no placeholder rows). Empty states
must be real, designed empty states. No AI features, no hardcoded API
keys, no backend, no accounts.

Required features:
1. **Step counting**
   - Use the device pedometer (e.g. `pedometer` package) with the
     ACTIVITY_RECOGNITION runtime permission requested gracefully
     (explain-then-request flow, clear denied state with a path to
     settings / manual entry — never a dead end, never a crash).
   - Handle the pedometer's since-boot counter correctly: store a
     baseline per day, handle device reboot (counter reset) and day
     rollover without losing or double-counting steps.
   - **Graceful fallback + manual entry:** if the sensor/permission is
     unavailable (or on any platform without it), the app is fully
     usable via manual step entry (add steps / set today's total, edit
     a past day). Manual and sensor steps must combine coherently —
     document the rule in code/README (e.g. manual entries are additive
     adjustments stored separately from sensor counts).
   - Live today count updates while the app is open.
2. **Daily goal ring** — home screen hero: animated progress ring toward
   the daily step goal, steps remaining / goal reached state, today's
   distance + calories estimates, current streak flame/count.
3. **History + charts** — day-by-day history list (date, steps, goal
   met/missed, distance, calories) and charts: week view and month
   view (bar chart of steps per day with goal line), plus summary stats
   (daily average, best day, total steps, goals met count). Charts may
   be hand-drawn with CustomPainter or a small chart package — keep
   dependencies minimal and licence-clean.
4. **Streaks** — current streak and longest streak of consecutive
   goal-met days, computed from real stored data, shown on home and/or
   history. Handle "today not yet met" correctly (streak doesn't break
   until the day ends).
5. **Distance / calories estimates** — from steps using user stride
   length and weight from settings, with sensible defaults; formulas
   documented in code, unit-tested.
6. **Reminders** — user-configurable daily reminder (time picker,
   enable/disable) plus an optional "goal not yet met" evening nudge if
   feasible. If you use `flutter_local_notifications`: it needs core
   library desugaring enabled in the Android build and you must AVOID
   the 23.x line (use a version known to build here, e.g. 18/19/20.x
   compatible with the SDK) — only add it if you can make it build and
   test cleanly; otherwise implement reminders as in-app scheduling
   state with the setting persisted and clearly wired, and say so in
   the README. Never ship a reminder toggle that silently does nothing
   without disclosing it.
7. **Settings** — daily step goal, stride length, weight (and unit
   preference metric/imperial if feasible), theme (system/light/dark),
   reminder settings, permission status + re-request, data management
   (export or clear-all with confirmation if feasible). All persisted.
8. **Persistence** — local SQLite (sqflite) for daily records +
   settings (shared_preferences acceptable for settings only). Schema
   with proper migrations/versioning, repository layer, no data loss on
   restart. Database starts empty.

## Design + animation standard (mandatory, not polish)
Follow `~/workspace/daily-apps/UI-UX-ASSET-STACK.md` (read it). In short:
- Material 3, own palette (energetic but not neon/generic), Fontshare or
  Google Fonts type, ONE icon set for the whole app. Default Phosphor:
  **check whether `phosphor_flutter` 2.1.0 compiles on this Dart SDK
  (3.14) first** — if it does not compile, fall back to Material Rounded
  icons everywhere and disclose that in the README + final summary.
  Never mix icon sets.
- Licence-check every asset/package you add; prefer coded animation
  over downloaded assets. Lottie/Rive empty-state animation where
  feasible with a licence-clean asset (Lottie Simple License); if no
  clean asset is available offline, build an animated coded empty state
  instead and disclose.
- **Animations everywhere:** screen/tab transitions (fade-through/slide,
  no hard cuts), staggered card/list entrances, button press
  micro-interactions, animated bottom-nav indicator, goal ring sweeping
  to value, counters counting up, chart bars growing / line sweeping
  in, skeleton shimmer while loading (never a bare spinner alone),
  animated empty states, success feedback when goal is reached,
  spring-physics gestures (sheet drags, swipe actions), theme change
  cross-fade. Timing: micro 150–250ms, transitions 300–450ms, stagger
  40–80ms. Prefer Flutter built-ins; `flutter_animate` is the approved
  helper. Dispose every controller.
- Respect `MediaQuery.disableAnimations` (reduced motion): shorten/skip
  non-essential motion.
- **No infinite/looping animations that hang `pumpAndSettle`** on
  test-covered screens unless gated behind a flag tests disable.

## Hard lessons from previous builds (violating these breaks the build)
- **Never put a `Form` inside a `ListView`** (or other unbounded-height
  scrollable) — it throws at runtime. Structure forms safely.
- `permission_handler`: **12.x only** (other majors break here).
- `flutter_local_notifications`: needs desugaring; avoid 23.x; only if
  needed (see Reminders).
- Tests are never deleted or weakened to make the suite pass. Fix the
  code, not the test, unless the test itself is demonstrably wrong —
  and then keep equivalent coverage.
- No demo data to make screenshots/tests look alive. Tests may use
  in-memory fixtures inside test code only.

## Tests — 400+ real tests, all green
Write **at least 400 tests** total (`flutter test` must report 400+
passing, 0 failing): unit tests for step math (baseline/reboot/rollover,
distance/calories, streaks, goal logic, date handling), repository/DB
tests (sqflite_common_ffi for host tests), and widget tests for every
screen and key interaction (home ring states, manual entry, history,
charts ranges, settings persistence, permission-denied state, empty
states). `flutter analyze` must report **0 issues**.

## Git — exactly 200 commits
- Initialise git here if not already a repo. Author AND committer:
  `Numaan Bin Husain <numaanbinhusain@gmail.com>` for every commit.
  `GIT_AUTHOR_DATE`/`GIT_COMMITTER_DATE` are already set in your
  environment to 2026-12-15 — every commit must carry that date; do not
  unset or override them.
- **Exactly 200 commits** total on the default branch (`main`), small
  real incremental commits as you build (scaffold, theme, models, DB,
  each feature, each screen, tests, fixes, polish, README...).
  No junk/empty/padding commits, no commit that only touches a counter
  file. If you are approaching the end under 200, split remaining real
  work finer (per-widget, per-test-file, per-fix); if over, you have
  miscounted — plan the commit budget from the start and check
  `git rev-list --count HEAD` regularly. Final count must be exactly
  200.
- `.tmp/` and build outputs stay gitignored; never commit APKs, keys,
  or local config. Commit `ANTIGRAVITY_PROMPT.md` and `run-agy.py` too
  (they are part of the project record).
- Do NOT create the GitHub repo or push — that is handled after you
  finish. Local commits only.

## Finish line (all must be true before you stop)
1. `flutter analyze` → 0 issues.
2. `flutter test` → 400+ tests, all passing.
3. `flutter build apk --release` succeeds; APK at
   `build/app/outputs/flutter-apk/app-release.apk`, package
   `dev.numaan.stepup`, versionName 1.0.0, INTERNET permission present.
4. Exactly 200 git commits, all authored/committed 2026-12-15 by
   Numaan Bin Husain <numaanbinhusain@gmail.com>, working tree clean.
5. README.md documents: features, how sensor+manual steps combine,
   distance/calorie formulas, reminder implementation status, icon set
   used (and Phosphor fallback if taken), animations per screen, how
   to build/run/test.
6. Final summary printed: commit count, test count, APK path/size,
   icon set, animations per screen, and honest gaps (e.g. pedometer
   sensor behaviour is unverifiable on this VM — say so).

If you hit a rate limit (429) or quota error: stop cleanly, leave the
working tree and commits exactly as they are, print a checkpoint summary
(commits so far, what is done, what remains, exact error), and exit. Do
not retry in a loop.
