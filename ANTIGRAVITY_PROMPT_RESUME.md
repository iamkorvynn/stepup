# StepUp — RESUME from checkpoint (previous run interrupted by VM restart)

You are Antigravity finishing the StepUp Flutter app in this directory.
A previous run was killed by a VM/runtime restart mid-work ("error:
interrupted"). **Resume from the exact checkpoint — do NOT restart, do
NOT discard uncommitted work.**

First read `ANTIGRAVITY_PROMPT.md` in this folder — the full original
spec (features, animation standard, hard lessons, 400+ tests, exactly
200 commits dated 2026-12-15, release APK) still applies in full.

## Checkpoint state (verified)
- 99 commits on `main`, all authored/committed 2026-12-15 by
  Numaan Bin Husain <numaanbinhusain@gmail.com> (env dates already set
  for this run too — keep them, do not override).
- App code substantially built: domain layer, persistence (sqflite),
  services (pedometer/permissions/reminders), StepController, Today /
  History / Settings screens, widgets. ~80 Dart files in lib+test.
- Icon set: Material Rounded (phosphor_flutter 2.1.0 does not compile
  on Dart 3.14 — already switched; keep ONE icon set, disclose in
  README).
- `flutter_local_notifications` 19.x + timezone added; desugaring
  handled in Android build (verify it still is).
- Uncommitted work from the interrupted run — KEEP and finish it:
  modified `lib/app.dart`, `lib/screens/today_screen.dart`,
  `lib/widgets/step_bar_chart.dart`, `test/support/test_harness.dart`,
  generated plugin registrants (linux/macos/windows); new untracked
  `test/screens/` and `test/widgets/` suites.
- Test status at interruption: domain tests + `components_part1`
  passed; widget/screen tests were being run after fixing a
  StepBarChart flex overflow and reduced-motion injection. Widget test
  harness uses in-memory repositories (FFI deadlocks in FakeAsync —
  keep that pattern).

## Your job — finish to the original finish line
1. Review uncommitted work, run `flutter analyze` (must reach 0
   issues) and the full `flutter test` (must reach 400+ tests, all
   green; expand tests if under 400). Never delete/weaken tests.
2. Commit everything in small real incremental commits, planning the
   budget so the TOTAL is **exactly 200 commits** (99 already exist,
   so exactly 101 more). Check `git rev-list --count HEAD` often.
   No junk/padding commits. Working tree clean at the end.
3. Verify no demo/sample/seed data anywhere; app starts empty.
4. README.md per original spec (features, sensor+manual combine rule,
   formulas, reminder status, Material Rounded fallback disclosure,
   animations per screen, build/run/test).
5. `flutter build apk --release` (slow on this VM, ~20+ min — wait,
   don't kill Gradle). APK: package `dev.numaan.stepup`, versionName
   1.0.0, INTERNET permission present. Env already set (JAVA_HOME jdk17,
   JAVA_TOOL_OPTIONS IPv4, GRADLE_USER_HOME, TMPDIR=.tmp, CI=true).
   Keep gradle.properties exactly as-is.
6. Do NOT create a GitHub repo or push — handled after you finish.
7. Final summary: commit count, test count, APK path/size, icon set,
   animations per screen, honest gaps (pedometer sensor + on-device
   runtime unverifiable on this VM).

If you hit a 429/quota error: stop cleanly, preserve everything, print
exact checkpoint + error, exit. Do not retry in a loop.
