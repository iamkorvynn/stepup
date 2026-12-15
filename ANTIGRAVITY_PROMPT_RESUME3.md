# StepUp — RESUME from checkpoint 181/200 (run interrupted by VM restart)

You are Antigravity finishing the StepUp Flutter app in this directory.
The previous run was killed by a VM/runtime restart ("error:
interrupted") at 181 commits with a clean working tree (only the
untracked resume prompt/launcher files). **Resume from the exact
checkpoint — do NOT restart, do NOT discard anything.**

First read `ANTIGRAVITY_PROMPT.md` — the full original spec still
applies. (`ANTIGRAVITY_PROMPT_RESUME.md` / `..._RESUME2.md` describe
earlier checkpoints; this file supersedes their numbers.)

## Checkpoint state (verified)
- **181 commits** on `main`, all authored+committed 2026-12-15 by
  Numaan Bin Husain <numaanbinhusain@gmail.com>. Env dates for this run
  are set to 2026-12-15 — keep exactly; every new commit same
  author/committer/date.
- Exactly **19 more commits** to reach **exactly 200 total**. Plan the
  budget now, check `git rev-list --count HEAD` often, no junk/padding,
  working tree clean at the end (untracked `ANTIGRAVITY_PROMPT_RESUME2.md`,
  `run-agy-resume2.py`, this file and `run-agy-resume3.py` must be
  committed within the budget — e.g. one commit for the build-record
  files).
- App complete: domain/data/services/StepController, Today / History /
  Settings / Formulas screens, ~25 widgets, Material Rounded icons
  (phosphor_flutter 2.1.0 doesn't compile on Dart 3.14 — disclose),
  flutter_local_notifications 19.x reminders, animations throughout.
- ~359 test declarations so far; last suites being expanded were
  screen/app widget tests. **Final `flutter test` must report 400+
  tests, all green** — expand real tests within the commit budget if
  under 400. Never delete/weaken tests.
- README.md is still the Flutter template — rewrite it fully (features,
  sensor+manual combine rule, distance/calorie formulas, reminder
  status, Material Rounded fallback disclosure, animations per screen,
  build/run/test instructions).
- No release APK built yet.

## Finish line (all must be true before you stop)
1. `flutter analyze` → 0 issues.
2. `flutter test` → 400+ tests, all passing.
3. Exactly 200 commits, all 2026-12-15 / Numaan Bin Husain
   <numaanbinhusain@gmail.com>, working tree clean.
4. No demo/sample/seed data; app starts empty.
5. `flutter build apk --release` succeeds (slow, ~20+ min on this VM —
   wait, don't kill Gradle; env already set: JAVA_HOME jdk17,
   JAVA_TOOL_OPTIONS IPv4, GRADLE_USER_HOME, TMPDIR=.tmp, CI=true;
   keep gradle.properties exactly). APK package `dev.numaan.stepup`,
   versionName 1.0.0, INTERNET permission present.
6. Do NOT create a GitHub repo or push — handled after you finish.
7. Final summary: commit count, exact test count, APK path/size, icon
   set, animations per screen, honest gaps (pedometer sensor +
   on-device runtime unverifiable on this VM).

Suggested budget for the 19: remaining test expansions (~8-10), README
(1-2), build-record files (1), any fixes analyze/test surface (keep
reserve), final polish/docs. If you reach 200 before the APK build,
that is fine — build after the last commit; do not commit build
outputs.

If you hit a 429/quota error: stop cleanly, preserve everything, print
exact checkpoint + error + reset time, exit. Do not retry in a loop.
