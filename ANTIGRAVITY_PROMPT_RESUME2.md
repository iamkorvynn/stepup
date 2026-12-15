# StepUp — RESUME from checkpoint 148/200 (agy exited on 429)

You are Antigravity finishing the StepUp Flutter app in this directory.
The previous resume run reached 148 commits then exited on a 429 quota
error. Quota has reset. **Resume from the exact checkpoint — do NOT
restart, do NOT discard uncommitted work.**

First read `ANTIGRAVITY_PROMPT.md` in this folder — the full original
spec still applies in full. (The older `ANTIGRAVITY_PROMPT_RESUME.md`
describes the earlier 99-commit checkpoint; this file supersedes its
numbers.)

## Checkpoint state (verified 2026-12-16 before this run)
- **148 commits** on `main`, ALL authored+committed 2026-12-15 by
  Numaan Bin Husain <numaanbinhusain@gmail.com>. Env dates for this run
  are already set to 2026-12-15 (`GIT_AUTHOR_DATE`/`GIT_COMMITTER_DATE`)
  — keep them exactly, do not unset or override; every new commit must
  also be dated 2026-12-15 with that author/committer.
- Exactly **52 more commits** to reach **exactly 200 total**. Plan the
  budget, check `git rev-list --count HEAD` often, no junk/padding
  commits, working tree clean at the end.
- One uncommitted file from the interrupted run — KEEP and finish it:
  modified `test/widgets/motion_and_feedback_widgets_test.dart`
  (+48 lines). Commit it as part of your plan.
- App code substantially built: domain (step math, streaks, chart
  series, milestones, units, export), data (sqflite repository,
  settings), services (pedometer client, permissions, sensor sync,
  notification scheduler), StepController, Today / History / Settings /
  Formulas screens, ~25 widgets. Recent commits were widget test
  suites.
- Icon set: **Material Rounded** everywhere (phosphor_flutter 2.1.0
  does not compile on Dart 3.14 — already switched; keep ONE icon set,
  disclose in README).
- README.md is still the Flutter template — writing the real README
  (per original spec) is part of your remaining work.
- No release APK yet (`build/app/outputs/flutter-apk/` does not exist).
- `flutter_local_notifications` 19.x + timezone; desugaring in Android
  build (verify still present). permission_handler 12.x only.
- Widget test harness uses in-memory repositories (FFI deadlocks in
  FakeAsync — keep that pattern). Never delete/weaken tests.

## Your job — finish to the original finish line
1. Features complete per original spec: step counter + daily goals,
   pedometer with graceful fallback + manual entry (combine rule
   documented), animated goal ring, history + week/month charts,
   streaks, distance/calories from stride/weight, reminders, settings
   (goal/stride/weight/units/theme/permission/data), local SQLite
   starting completely empty — NO demo/sample/seed data anywhere.
2. Animations everywhere per original spec (transitions, staggered
   entrances, press micro-interactions, animated nav indicator, ring
   sweep, counting counters, chart growth, skeleton shimmer, animated
   empty states, goal-reached feedback, spring sheets, theme
   cross-fade; reduced-motion respected; no infinite animations
   hanging `pumpAndSettle`).
3. `flutter analyze` → 0 issues. `flutter test` → **400+ tests, all
   green** (expand if under 400; never delete/weaken).
4. README.md per original spec: features, sensor+manual combine rule,
   distance/calorie formulas, reminder implementation status, Material
   Rounded fallback disclosure, animations per screen, build/run/test.
5. `flutter build apk --release` (slow on this VM, ~20+ min — wait,
   don't kill Gradle, no parallel Gradle builds). APK at
   `build/app/outputs/flutter-apk/app-release.apk`, package
   `dev.numaan.stepup`, versionName 1.0.0, INTERNET permission present.
   Env already set (JAVA_HOME jdk17, JAVA_TOOL_OPTIONS IPv4,
   GRADLE_USER_HOME, TMPDIR=.tmp, CI=true, flutter on PATH). Keep
   `android/gradle.properties` exactly as-is.
6. Commit `ANTIGRAVITY_PROMPT_RESUME2.md` and `run-agy-resume2.py` too
   (project record), within the 52-commit budget.
7. Do NOT create a GitHub repo or push — handled after you finish.
8. Final summary printed: commit count (must be exactly 200, all dated
   2026-12-15), test count, APK path/size, icon set, animations per
   screen, honest gaps (pedometer sensor + on-device runtime
   unverifiable on this VM).

If you hit a 429/quota error: stop cleanly, preserve everything exactly
as-is, print exact checkpoint (commits so far, done, remaining, exact
error), exit. Do not retry in a loop.
