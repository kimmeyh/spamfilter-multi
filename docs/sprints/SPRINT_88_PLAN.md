# Sprint 88 Plan -- STUB (carry-ins from Sprint 87)

**Status**: STUB, not approved. Scope is selected at Phase 8.4 (Backlog Refinement pass 2) and planned at
Phase 3; this stub only records what Sprint 87 carried in.

## Start of sprint

- **0.26.1 store updates** (Phase 8.3 of the Sprint 87 cycle) -- the Microsoft Store MSIX 0.26.1.0 and the Google
  Play closed-test AAB 0.26.1+26 (versionCode 26; 25 went only to the rejected TestFlight upload)
  (`docs/store-assets/RELEASE_NOTES_0.26.1_*.md`, derived 2026-12-12). Build both from HEAD of `main` after the
  merge (3d43d272). Serialize the Windows and Android builds. Store state before this sprint: 0.26.0 submitted to
  both stores (register q18 = 1, 2026-11-30).
- **The version bump for Sprint 88** happens at its Phase 3.7.0b, after Harold reports the 0.26.1 uploads, so
  `STORE_VERSION_STATUS.md` "Last uploaded to Play" moves to 0.26.1 (versionCode 26) in the same commit.

## Manual Validation carried from Sprint 87

- None. MV-1 to MV-5 closed (MV-4 iPad device check CLOSED 2026-12-12; step 8 N/A on that build, now F383).
- **F346 Fold stop line**: no worker stop happened in 7 days of Fold logs; closed by q21 = a with unit tests. If a
  stop happens on the Fold later, read its line then. Not a carry-in.

## Carry-ins from the Sprint 87 retrospective (Harold, 2026-12-12)

- Category 13: none (Harold). Claude's candidates became backlog cards F381-F385 (q30 = a).
- **i9 (live)**: the card template has `**Scan-mode reach**:` and `- Sibling sites left unchanged:` lines
  (`SPRINT_PLANNING.md`). Every Sprint 88 card fills them.
- **i10 (live)**: `pr-review-toolkit:comment-analyzer` is the fourth reviewer at 7.7.1, with Copilot,
  code-reviewer and silent-failure-hunter.
- **i11 (live)**: `task-clock.py finish` warns on a segment longer than 6 hours; correct it with `finish --note`.
  Waits and side work follow workflow 3.2.2.3.
- **i12 (live)**: every Manual Validation step carries `Reaches: <file:line> on <platform>` (workflow 5.1.9).
- **i8 (tracked)**: run the Python script tests in the local 5.2 suite if a `scripts/tests` failure is first seen at
  7.7.1 or in CI. Checked at 7.5 from the register's Tracked list. (i5 is still tracked too.)
- **i7**: backlog card F380.

## Carry-ins from Sprint 87 Phase 8

- **q31 = a (Harold, 2026-12-12)**: CodeQL advanced setup, PRs to develop only. Applied at Sprint 87 Phase 8
  (`.github/workflows/codeql.yml`, default setup off, main in its own ruleset without code scanning). **Check at
  Phase 3.3.1**: the Sprint 88 draft PR into develop is its first run; four Analyze jobs pass and upload, and the
  CodeQL ruleset check passes. If it fails, fix it before Task 1. Details: `docs/DECISION_REGISTER.md` q31.

## Backlog created in Sprint 87 (for Phase 8.4 scope selection)

F375 no PowerShell scripts in use; F376 prod start-up task clean-up can match DEV tasks; F377 remove the F373
Android build bridges; F378 GitHub Actions off Node.js 20; F379 seven icon buttons with no accessible name; F380
close-out check for post-5.1.2 fix tasks (i7); F381-F385 from q30 (pin text, "Unwanted" default folder, iOS
notifications, file_picker on iOS, Xcode 27 SDK). Remainders kept: F366 (vitals memory re-read when production
installs exist; deadline 2027-02-01), F370 (q28: match the segment by `tool_use_id`).
