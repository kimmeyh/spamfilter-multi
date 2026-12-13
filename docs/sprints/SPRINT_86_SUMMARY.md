# Sprint 86 Summary

**Dates**: 2026-11-22 to 2026-11-29
**Branch**: `feature/20261122_Sprint_86` | **PR**: #577 -> develop
**Version**: 0.26.0+24 (bumped at plan approval; MINOR, Harold q10 = 2)
**Suite**: 3,699 passed, 15 skipped, 3 failed (at 0a2c3235; the 3 are the known F349 `windows_task_scheduler_service_test`
timeouts, register q15, local only) | Analyzer clean (2026-11-29) | Hook cases 237/237 | Hook unit tests 200 OK |
Script tests 499 OK (2 skipped) | CI run 1 (46324048900, workflow_dispatch on 1fe5dbb4): Analyze and Test, Windows
Build and Android Build green. CI run 2 (46332227860, `ready_for_review` on 03d69fea, 2026-11-29): all three jobs green. Details: `SPRINT_86_PLAN.md` "Phase 7 evidence"
**Merged**: 2026-11-29 by Harold -- develop 3a6870a7 (PR #577), main c5786cab (PR #589)

## What this sprint was for

Make every task's minutes measured, not remembered (F363). Keep every question, decision and improvement in one
file, in full (F362). Remove the Create-rule page (F307, moved from Sprint 85 by Harold q1). Add the Android
diagnostics the Sprint 84 Fold findings asked for (F346 device state, F347 connect-failure phase) and an emulator
test for the paths only a phone had found (F359). Port the Android helper scripts to Python (F336). Analyze the
Google Play policy changes for this repo (F364). Every card named its Windows, Android and iPhone paths (ADR-0042,
ADR-0049, ADR-0050).

## Delivered

- **F363 (#587)** -- task clock: `scripts/task-clock.py start/stop/finish` and the `task-clock-gate.py` hook record
  every task's segments in `SPRINT_86_TASK_CLOCK.json`; an edit with no task open and a `Closes #` of an unfinished
  task are blocked in Phases 4-5; close-out 3d-3 checks every card against the ledger. Tasks 1-11 clocked 910 min
  against 785-1245 estimated, the first sprint with a measured number on every card.
- **F362 (#579)** -- `docs/DECISION_REGISTER.md`: ids q/d/i that run across sprints, an Open and Closed index, and
  every item in full with Harold's verbatim answer. In use from its first day (q11-q17, i1-i6).
- **F307 (#568)** -- the Create-rule page (`RuleQuickAddScreen`) removed, with its routes and tests.
- **F346 (#582)** -- a WorkManager stop line ends with `powerSave`, `deviceIdle` and `thermal` (local plugin
  `spamfilter_device_state`); read beside the row close; not read with the diagnostic log off.
- **F347 (#583)** -- a failed IMAP connect writes one diagnostic line with the in-flight phase, network type and a
  DNS recheck; flushed before the background process exits.
- **F359 (#584)** -- `integration_test/android_phone_paths_test.dart` on the emulator: the worker stop, the device
  state and (Task 15) the F347 line. MV-2 passed there instead of waiting for the Fold.
- **F336 (#580)** -- the emulator, adb and Android helper scripts ported to Python; F369 retires two of them.
- **F340 (#585)** -- the `.claude/scripts/` memory scripts and the retired `memory-restore` skill audited.
- **F344 (#586)** -- `scripts/subagent-brief.py` prints the review file list and the Progress and restart block.
- **F361 (#581)** -- an improvement's Effort states the time it adds to the local suite and CI.
- **F364 (#588)** -- `docs/GOOGLE_PLAY_POLICY_2026-10-29_ANALYSIS.md`; cards F365-F368 to the backlog (q12); the
  account stays NON-TRADER (q11).
- **Task 14** -- a default account set during a session is used at once (q14; ADR-0052 decision 3 amended).
- **Version (#578)** 0.26.0+24 and its release notes.
- **7.7.1 review fixes (8f73ddd5)** -- the hook test runners and the startup check stop with a reason when
  `py -3.14` cannot start; the task-clock gates block on an empty card map, zero cards or a ledger orphan; the F347 line is not lost at exit; the default-account read failure is shown on screen; six stale doc
  statements corrected.

## Not delivered, and why

- **F349** -- the 3 local Task Scheduler test timeouts stay in the backlog (Harold q15: "skip for this sprint").
- **F67a (#509), F304 (#510), F67b (#523)** -- still wait on Apple's approval of enrollment `R6QG2A9SHS`.
- **Fold check of 0.26.0** -- after the closed-test release, as planned.

## What went right

- The task clock gave every card a measured number; Tasks 1-11 landed inside the estimate range.
- Every new test and fix was mutation-checked (7.7.1: 14 of 14 KILLED, one after a missing case was added).
- F359 moved the phone-only checks to the emulator, so MV-2 needed no Fold.
- Existing suites caught two of my own regressions before commit.

## What cost time

- Four parallel Sonnet agents shared one machine; Task 6 spent much of its 208 min waiting on the others' Flutter
  runs.
- Gates that passed with empty input (7.7.1 class A, 5 findings): i1.
- Diagnostic lines lost at exit or read with the log off (class B, 5 findings): i2.
- L9 came through Task 14, written after 5.1.2 ran (class C): i3.
- Stale docs after the ports (class D, 6 findings): i4.
- Two Phase 7 cycles lost to my own heredoc-guard breaks.
- The 7.7.1 fix work was not timed (the clock covered Phases 4-5): i6.

## Manual Validation

Windows DEV 0.26.0+24 and the Android emulator, handed over 2026-11-24 (q11-q13 were asked at the handover). MV-1 PASS ("OK / ok / OK"); MV-2 PASS on the
emulator (the Fold check follows the closed-test release); MV-3 none; MV-4 PASS ("working as expected in updated
0.26.0 [dev]"). Decisions q11-q14 recorded in the register. Complete per Harold (2026-11-25).

## Retrospective

Harold: all 14 categories Very Good; categories 13 and 14 none; q15 skip for this sprint, q16 a (F370), q17 a (F371).
- i1-i4 and i6 applied (a): empty-input DoD line; diagnostic-line NFR; own-diff check for fixes after 5.1.2;
  repo-wide old name and behavior search; the 7.7.1 fix work clocked.
- i5 tracked (e), in the register's new Tracked list.
- Improvement review: 0 H / 6 M / 6 L, all docs, fixed in Tasks 16 and 17; F372 found while testing them.

## Carry-forward

- **Next sprint**: the 0.26.0 store updates; the Fold check of 0.26.0; iOS Tasks when Apple approves.
- **Backlog**: F349, F365-F368, F369, F370 (Priority 46), F371 (Priority 46), F372 (Priority 46).
