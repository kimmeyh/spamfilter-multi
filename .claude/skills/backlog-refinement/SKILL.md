---
name: backlog-refinement
description: Run Phase 1 Backlog Refinement deterministically -- read the authoritative format, present candidates in EXACTLY the prescribed template, capture the PO selection, document and commit
user-invocable: true
---

# Backlog Refinement Skill (deterministic -- zero improvisation)

Phase 1 Backlog Refinement is a DETERMINISTIC process (Harold, Sprint 50): there is
nothing to figure out, only a template to follow exactly, every time. This skill
encodes it so the presentation can never drift again.

## WHICH PASS ARE YOU IN? (F170, Sprint 61 -- decide this FIRST)

Refinement runs TWICE per cycle, as Phase 8.2 and Phase 8.4. The steps below are shared, but
**step 5 applies to pass 2 only**:

- **Pass 1 -- COMPLETENESS SWEEP (Phase 8.2)**, immediately after the sprint PR merges to `develop`:
  confirm every sprint-close step was captured and completed (cards closed, docs triad present,
  master plan rolled, status file current, shipped items pruned). Then **present the slate (steps
  1-4), with the recommendation for the next sprint FIRST** (`## Recommendation for Sprint <N>`), so
  Harold reads it while the releases run (register q32 = b, 2026-12-13). **SKIP step 5 -- this pass
  does NOT select scope.** Selecting here is premature: the Store release has not happened and
  close-out gaps may still be open.
- **Pass 2 -- SCOPE SELECTION (Phase 8.4)**, once the store submissions are in process: capture the
  selection from the slate already shown; do not present it again unless asked, and name any item
  added or changed since pass 1. **Step 5 applies.**

If you cannot tell which pass you are in, read `.claude/sprint_status.json`
`current_sprint.status`, and see `SPRINT_EXECUTION_WORKFLOW.md` "Phase 8: The Release Cycle".

## Steps (in order, no substitutions)

1. **READ THE FORMAT FIRST -- IN THIS TURN**: Read `docs/BACKLOG_REFINEMENT.md`
   section "Backlog Presentation Format" (near the bottom, under Quick Reference).
   A read from an earlier turn does NOT count. The chat presentation IS the
   refinement output and mirrors that template exactly.

2. **Prepare** (BACKLOG_REFINEMENT.md Step 1): read
   `docs/ALL_SPRINTS_MASTER_PLAN.md` "Next Sprint Candidates" + "Last Completed
   Sprint" carry-ins; run `gh issue list --state open` ; note stale items
   (3+ sprints unreviewed).

3. **Assign real identifiers** (Step 5.3): every candidate gets a registered id --
   F# (next available; check the master plan for conflicts), WS-*, GP-#, or
   Issue #N. NEVER present an unregistered slug (AMBIG-ROWS-style names are the
   Sprint 50 violation).

4. **Present in the EXACT template** -- opening with the REQUIRED Summary Index
   ("## Candidates at a glance": the header line only of EVERY open active
   item in priority order, no cutoff), then a SEPARATE list "## ON HOLD Candidates"
   with EVERY HOLD item one line in full `<ID>. <Title> (~<effort>) Priority HOLD`
   form (Harold, 2026-10-23), then the details of EVERY ITEM IN BOTH LISTS IN
   THE SAME ORDER: "## Details" (active), then "## ON HOLD Details" (F293,
   Sprint 79; all items, Harold 2026-11-23). Before sending, check that index
   lines = detail cards = open items in the master plan, per group. Per item:

   ```markdown
   **<ID>. <Title> (~<effort>) Priority <N>**
   - Phase: <phase name>
   - Platform: <Windows Desktop | Android | All | N/A>
   - <description bullet>
   - Depends on: <dependencies, if any>
   ```

   - NO phase-group headers in the presentation: one priority order, each card
     keeps its `- Phase:` bullet (the master plan's storage stays grouped by
     phase, Sprint 79 Q5 = 1)
   - Priorities NUMERIC: increments of 10; sprint-together items increments of 2
   - HOLD items: `Priority HOLD`, one line each in the index, and their full
     cards under "## ON HOLD Details"
   - NO grid tables, NO selection-numbering prefixes, NO ad-hoc groupings
   - Include observations / alternative sprint compositions AFTER the formatted
     list, not woven into it

5. **Capture the Product Owner's selection** for the Phase 3 plan doc.
   **PASS 2 ONLY** -- in pass 1 (the completeness sweep) skip this step entirely; there is no
   selection to make yet (F170, Sprint 61).

6. **Document + commit** (Step 6): update ALL_SPRINTS_MASTER_PLAN.md (new items
   in the same format, re-prioritized order, obsolete items removed with reason);
   commit `docs: Backlog refinement - [date] - [summary]`.

## Hard rules

- Producing the presentation without executing step 1 in the same turn is a
  process violation -- stop and do step 1.
- If the master plan and this skill ever disagree on format,
  `docs/BACKLOG_REFINEMENT.md` "Backlog Presentation Format" wins; flag the
  discrepancy to Harold.
