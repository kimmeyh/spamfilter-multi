# Sprint 87 Summary

**Dates**: 2026-11-29 to 2026-12-12
**Branch**: `feature/20261129_Sprint_87` | **PR**: #590 -> develop
**Version**: 0.26.1+26 (0.26.1+25 at plan approval; the build number rose to 26 for the TestFlight re-upload, q22)
**Suite**: 3,757 passed, 15 skipped, 0 failed locally (2026-12-12) | Analyzer no issues (2026-12-12, Task 21) | Hook
cases 239/239 | Hook unit tests 218 | Script tests 479 passed | CI run 1 (49056628931): Analyze and Test (Linux, 3,749
passed, 23 skipped), Windows Build and Android Build green. Details: `SPRINT_87_PLAN.md` "Phase 5 evidence"
**Merged**: (filled at merge)

## What this sprint was for

Meet the two Google Play deadlines (trader status F365, memory vitals F366) and close the Play compliance group
(F367 permission gate, F373 build toolchain). Fix the silent IMAP greeting stall on all three platforms (F371). Make
the local test and hook suites give the same answer every run (F349, F372, F370). Retire two dead Android helper
scripts (F369). Finish the Apple prerequisites, sign the first iPhone-family build and check it on a real device
(F67a, F304, F67b). Make the Gmail App Password help readable in both themes (F374). Every card named its Windows,
Android and iPhone paths (ADR-0042, ADR-0049, ADR-0050).

## Delivered

- **F67a (#509)** -- Apple enrollment read from the console (approved 2026-11-24, Team ID recorded; `LC644S5URF` was
  not the Team ID), the iOS OAuth client, the App Store Connect API key (Admin role) and the six GitHub secrets, all
  recorded in `docs/IOS_SETUP.md` "Results" with no secret value.
- **F304 (#510)** -- first signed TestFlight build: 0.26.1 (25) was rejected by Apple (ITMS-90683, camera and photo
  library purpose strings from `file_picker`); 0.26.1 (26) was accepted after Harold's q22 = 1.
- **F67b (#523)** -- the device check ran on an iPad from that build. Steps 1-7 and 9 PASS, step 8 N/A (this build
  cannot show a notification prompt). Files app visibility and `drawsUnderSystemBars` verified; the browser fallback
  was observed. ADR-0050 has a dated note.
- **F373 (#594)** -- Android toolchain to Gradle 9.1.0, AGP 9.0.1 and Kotlin 2.3.20; the release build log has no
  "soon be dropped" line. Built-in Kotlin and the new DSL stay off for six plugins (backlog F377).
- **F367 (#595)** -- the Play bundle check fails on a Play-restricted permission or an accessibility service, and
  `test/policy/platform_permissions_test.dart` guards the MSIX capabilities and iPhone usage-description keys (q20 = 1).
  Task 19 removed `CALL_PHONE` and made `SCHEDULE_EXACT_ALARM` a warning (q25 = 1).
- **F371 (#596)** -- a 20 s limit on the IMAP server greeting for AOL, Gmail (IMAP), Yahoo and iCloud, with
  `phase=greeting` in the F347 line; a stall shows its own message (q26 = 2).
- **F374 (#601)** -- the Gmail App Password help panel takes its colors from the theme (dark-mode step text 1.18:1,
  now 9.47:1); the F210 text-contrast gate follows same-file helper methods.
- **F365 (#592)** and **F366 (#593)** -- trader status declarations and country lists recorded for Play, Apple and
  Microsoft; Android vitals memory recorded as "Not enough data" with the thresholds; the Play country-change
  procedure written.
- **F349 (#597)** -- the Task Scheduler logic tests use a runner seam and no longer touch real tasks; the real-trigger
  test has a 4 minute timeout sized from a measurement.
- **F372 (#598)** -- 15 hook cases moved to fixtures; the runner fails a state-reading case outside the fixtures.
- **F370 (#599)** -- task-clock ledger lock (20 of 20 segments in the stress test, 8 of 20 without it) and a
  `PostToolUseFailure` close for a failed Agent launch.
- **F369 (#600)** -- `setup-android-oauth.py` and `export-tokens-for-android.py` retired.
- **Version (#591)** 0.26.1+25 and its release notes.
- **Tasks 14-17 (no card)** -- 5.1.2 fix; MV-5 fixes (Setup dialog step text, provider page scroll bar); q23 the
  account's platform stored when it is saved; q24 only the latest Results confirmation shows.
- **Tasks 18-21 (no card)** -- 7.7.1 fixes (11 findings), the answers q25-q29, retrospective improvements i7-i12 and
  q30, and the improvement-review fixes (greeting stall on the mid-scan reconnect, task-clock warning).

## Not delivered, and why

- **F366 re-read** -- the Memory values read "Not enough data" (closed test only). The card stays with a remainder:
  re-read when production installs exist, before 2027-02-01.
- **F370 q28** -- matching a failure to its launch by `tool_use_id` is a backlog remainder (Harold q28 = 1).
- **F346 Fold check** -- no worker stop happened in 7 days of Fold logs, so the line had no event to record (q21 = a).
  F347 was proved on the Fold.
- **q27** -- the dead IMAP client after a greeting timeout: not applicable (q27 = 1).

## What went right

- The first TestFlight build and the first device check landed, and settled three ADR-0050 UNVERIFIED items.
- Every fix carried a test and a mutation check (Task 16 3 of 3, Task 17 2 of 2, 7.7.1 8 of 8, Task 19 5 of 5,
  Task 21 3 of 3 KILLED).
- Questions q21-q29 were each answered in one round, and 7.7.1 caught the q24 live-mode gap before merge.
- The 7.7.1 improvement review found 0 H findings; all were fixed in Task 21.

## What cost time

- Manual Validation ran 11 days, mostly waiting on Apple console steps and the TestFlight build.
- The q24 fix went to Harold's re-check incomplete (it held in read-only mode and failed in live mode): i9.
- Class B, failures the user does not see (4 findings): i7 to F380. Class D, docs that overstate the code (5
  findings): i10.
- Agent segments stayed open after hand-back, so the ledger overstates minutes: i11.
- The CI Windows image dropped `unzip`; `ci.yml` now installs it when missing.
- A Python script test was red from Task 4 to 7.7.1 because Phase 5.2 does not run `scripts/tests`: i8 tracked.

## Estimated vs actual

Task-clock minutes against the plan estimate (from each `Executed-by` line):

- Task 0 (version): 3 min against 10-20.
- Task 1 (F365): 21 against 30-45. Task 2 (F366): 7 against 20-30.
- Task 5 (F371): 57 against 60-90. Task 7 (F372): 82 against 45-75. Task 8 (F370): 52 against 60-90.
- Task 9 (F369): 33 against 20-40. Task 11 (F374): 108 against 60-90.
- Task 10 (F67a): 3 against 45-90 plus Harold's console time (the clock does not count his time).
- Task 6 (F349): 310 against 60-90; the agent segment stayed open until `finish`, so the figure includes idle time.
- Tasks 14-21 (no card): 46, 29, 12, 8, 27, 14, 7 and 13 min.
- **Not usable** (retrospective Category 3): Task 3 (1004 min) and Task 4 (929 min) include an overnight idle span;
  Task 12 (131 min) spans 10 days of waiting; Task 13 (1 min) was clocked while other tasks were open.
- Retrospective i11 makes `task-clock.py finish` warn on a segment longer than 6 hours.

## Manual Validation

Windows DEV build with Tasks 15-17, the Android emulator and the iPad (TestFlight 0.26.1 (26)). MV-1 PASS
("working as expected", 2026-12-09). MV-2: F347 PASS on the Fold (two `phase=tcp+tls` lines); F346 not observed in 7
days, so q21 = a closed it, with F346 covered by unit tests (2026-12-09). MV-3 none (emulator integration tests
passed). MV-4 CLOSED 2026-12-12: steps 1-7 and 9 PASS, step 8 N/A on this build. MV-5 PASS (2026-12-12: provider page
scroll bar, white Setup dialog steps, readable App Password panel, light mode OK). Decisions q18-q24 recorded in the
register. Complete per Harold (2026-12-12).

## Retrospective

Harold: all 14 categories Very Good; categories 13 and 14 none; questions "none".
- q25 = 1, q26 = 2, q27 = 1, q28 = 1, q29 = 3 (7.7.1 findings, 2026-12-12); q30 = a (backlog cards F381-F385).
- i9 (a), i10 (c, `comment-analyzer` as a third toolkit reviewer at 7.7.1), i11 (a) and i12 (a) applied (Task 20).
- i7 (b) became backlog card F380. i8 (e) skipped and tracked in the register's Tracked list.
- Improvement review: code-reviewer 0 C / 0 H / 2 M / 2 L, silent-failure-hunter 0 C / 0 H / 1 M / 3 L, all fixed in
  Task 21.

## Carry-forward

- **Next sprint**: the 0.26.1 store updates; the F366 re-read before 2027-02-01; F67c and F67d (the Apple
  prerequisite is met); the Fold check for an F346 stop line.
- **Backlog**: F366 (remainder), F370 (q28), F375-F376, F377 (plugin upgrades), F378, F379, F380, F381-F385.
