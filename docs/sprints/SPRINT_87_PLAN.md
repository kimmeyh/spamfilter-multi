# Sprint 87 Plan -- STUB (carry-ins from Sprint 86)

**Status**: STUB, not approved. Scope is selected at Phase 8.4 (Backlog Refinement pass 2) and planned at
Phase 3; this stub only records what Sprint 86 carried in.

## Start of sprint

- **0.26.0 store updates** (Phase 8.3 of the Sprint 86 cycle) -- the Microsoft Store MSIX and the Google Play
  closed-test AAB for 0.26.0+24 (`docs/store-assets/RELEASE_NOTES_0.26.0_*.md`). Build both from HEAD of `main`
  after the merge. Serialize the Windows and Android builds. Store state before this sprint: 0.25.0 submitted and
  in rollout (Harold, 2026-11-23), not yet confirmed live.
- **Fold check of 0.26.0** (Sprint 86 MV-2, Harold 2026-11-24): after the closed-test release, a Fold log shows the
  F346 stop line with real device-state values and an F347 connect-failure line. MV-2 passed on the emulator.

## Manual Validation carried from Sprint 86

- **iPhone (F67a #509, F304 #510, F67b #523)**: waits on Apple's approval of enrollment `R6QG2A9SHS` (stopping
  criterion 2).
- The Fold check above. None else: MV-1 and MV-4 passed, MV-3 had no steps (Harold, 2026-11-25).

## Carry-ins from the Sprint 86 retrospective (Harold, 2026-11-29)

- Category 13: none (Harold); Claude: none.
- **i1 (live)**: a card that adds or changes a gate has the DoD line `Empty-input case: <test or hook case name>`.
- **i2 (live)**: a card that adds a log or diagnostic line has the NFR line `Diagnostic line:` (exit, log off, failed
  read).
- **i3 (live)**: a code fix added after 5.1.2 runs classes 6 and 3 on its own diff before the MV rebuild; 5.1.2
  records `precheck-head: <hash>`, and 5.4 lists the later commits from it.
- **i4 (live)**: 5.1.2 class 3 searches the whole repo for every old name and old behavior, one line per term, or
  `Old name/behavior search: N/A -- <reason>`.
- **i5 (tracked)**: if a 7.7.1 or 5.1.2 fix again edits 4 or more code files (callers included) without asking
  first, propose it again. Checked at 7.5 from the register's Tracked list.
- **i6 (live)**: the 7.7.1 fix work is a no-card task in the Task 12 shape, clocked with `task-clock.py`, `finish`
  before the fix commit; improvement-review fixes get their own number.

## Backlog created in Sprint 86 (for Phase 8.4 scope selection)

F365-F368 Google Play compliance cards (from F364); F369 retire two Android helper scripts; F370 task clock
robustness (ledger lock, failed-launch minutes; Priority 46); F371 IMAP greeting timeout (Priority 46); F372 hook
cases that read the live repo (Priority 46). Still open from before: F349 local Task Scheduler test timeouts (q15).
