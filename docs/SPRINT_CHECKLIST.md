# Sprint Checklist

Single-page reference for sprint execution. Copy to sprint plan and check off during execution.

**[WARNING] PHASE TRANSITION PROTOCOL**: Before starting ANY new phase, re-read this checklist to verify all items for the current phase are complete and review the next phase requirements. This prevents skipping steps.

**[CRITICAL -- Sprint 45 retro IMP-1] Read the format doc before producing its output**: whenever a step is governed by a named doc containing an authoritative format/template (`BACKLOG_REFINEMENT.md`'s presentation format, `SPRINT_RETROSPECTIVE.md`'s feedback template, `STORE_RELEASE_PROCESS.md`'s checklists, the ADR template, etc.), read that doc's format/template section FIRST and match it verbatim. Never generate the format from memory or paraphrase, even if confident you remember it.

---

## Sprint Documents (Required)

These documents MUST be created/updated during each sprint:

| Document | When Created | Location |
|----------|-------------|----------|
| `SPRINT_N_PLAN.md` | Phase 3 (Sprint Start) | `docs/sprints/` |
| `SPRINT_N_RETROSPECTIVE.md` | Phase 7 (Sprint End) | `docs/sprints/` |
| `SPRINT_N_SUMMARY.md` | Phase 7 or Phase 3.2.1 of next sprint | `docs/sprints/` |
| CHANGELOG.md | Phase 4+ (ongoing) | Project root |
| ALL_SPRINTS_MASTER_PLAN.md | Phase 7 (completion metadata) | `docs/` |
| ARCHITECTURE.md | Phase 7 (if architecture changed) | `docs/` |

**Naming Convention**: Always uppercase `SPRINT_N_*.md` (e.g., `SPRINT_17_PLAN.md`)

---

## Phase 1: Backlog Refinement (MANDATORY -- every sprint, no PO request needed)

- [ ] **1.2 FORMAT GATE (Sprint 50)**: READ `BACKLOG_REFINEMENT.md` section "Backlog Presentation Format" in the SAME TURN before presenting candidates; mirror the template exactly (`**<ID>. <Title> (~effort) Priority <N>**` + Phase/Platform bullets; ALL open items: every active item in one priority order, then every HOLD item one line each, and details for every item in both lists in the same order, NO phase-group headers (F293; all items, Harold 2026-11-23); real F#/WS/GP ids only)

**Sprint 36 policy change (2026-04-20)**: Phase 1 is MANDATORY on every sprint. Do NOT ask the user "should we do backlog refinement?" -- just run it. Skipping or asking is a process violation.

- [ ] Read current `docs/ALL_SPRINTS_MASTER_PLAN.md` "Next Sprint Candidates" section
- [ ] Scan for stale items (>3 sprints old without review)
- [ ] Re-prioritize if needed (value, effort, risk)
- [ ] Update estimates with velocity from recent sprints
- [ ] Capture newly identified work items
- [ ] Remove obsolete items
- [ ] **[CRITICAL -- Sprint 45 retro IMP-1] Read `BACKLOG_REFINEMENT.md` "Backlog Presentation Format" section RIGHT BEFORE presenting candidates -- do not paraphrase from memory.** Required format verbatim: `**<ID>. <Title> (~<effort>) Priority <N>**` with `- Phase:` / `- Platform:` / bullet details per item, ALL open active items in ONE priority order, then ALL HOLD items one line each, with details for every item in both lists in the same order (no phase-group headers -- F293, Sprint 79; all items, Harold 2026-11-23), NOT grid tables, no invented separators/editorializing. Sprint 45 lost a round-trip generating this from memory instead of reading the doc first.
- [ ] User selects items for Sprint N; record selection for Phase 3 plan doc
- [ ] Commit refinement changes if ALL_SPRINTS_MASTER_PLAN.md was updated: `git commit -m "docs: Backlog refinement - [date] - [summary]"`

**Detailed Process**: See `BACKLOG_REFINEMENT.md`.

**[CHECKPOINT]** Review Phase 2 checklist before proceeding.

## Phase 2: Pre-Kickoff

- [ ] Previous sprint PR merged to `develop`
- [ ] Previous sprint cards closed
- [ ] Working directory clean (`git status`)
- [ ] Local develop branch current (`git pull origin develop`)
- [ ] Dependency vulnerability check (`cd mobile-app && dart pub outdated`) -- flag discontinued or vulnerable packages

**[CHECKPOINT]** Review Phase 3 checklist before proceeding.

## Phase 3: Kickoff & Planning

- [ ] **Verify active model is the top tier (Fable/Opus)** (sprint planning requires it per SPRINT_PLANNING.md "Activities Requiring Fable/Opus")
- [ ] Sprint number determined (N = previous + 1)
- [ ] **Phase 1 Backlog Refinement complete** (candidates presented in BACKLOG_REFINEMENT.md format, user selected items) -- if Phase 1 was skipped, STOP and return to Phase 1 first
- [ ] **Verify** `docs/sprints/SPRINT_(N-1)_SUMMARY.md` exists for previous sprint (created in Phase 7)
- [ ] **Created `docs/sprints/SPRINT_N_PLAN.md`** for current sprint (3.2.2 - MANDATORY) using items selected in Phase 1.2
- [ ] Created feature branch: `feature/YYYYMMDD_Sprint_N`
- [ ] Created GitHub issues for all tasks
- [ ] Verified all issues are OPEN
- [ ] **Architecture Impact Check** (3.6.1): Review planned changes against ARCHITECTURE.md, ARSD.md, and ADRs. Include doc updates in sprint scope if needed.
- [ ] **3.3.1 Sprint PR created as DRAFT after the plan is drafted** (MANDATORY) -- one PR per sprint, updated at 4 checkpoints (3.3.1 create / 3.7.1 approved-plan / Phase 5 end-of-dev / 7.7.5 final). Stays DRAFT until the 7.7.5 final gate.
  - **[CRITICAL] NEVER mark the PR "Ready for Review" except at the single 7.7.5 step** (after the 7.7.1 reviews, the retrospective, its improvements and the one improvement review -- Harold 2026-10-23, Q4 = 1). Do not run `gh pr ready` at create / approval / end-of-dev / Phase 6 / the 7.7.1 reviews (Copilot can be requested by hand on a draft). (Sprint 43 retro IMP-2: marking ready early once triggered a Copilot review on every commit. The ruleset rule that did that was removed 2026-10-06; Copilot is now requested by hand at 7.7.1.) If you find it not-draft before 7.7.5, set it back (`gh pr ready --undo`).
- [ ] Sprint plan reviewed and approved by user
- [ ] **3.7.1 PR updated to the APPROVED plan** (create if missing); **[keep DRAFT -- do not mark ready]**.

**[CHECKPOINT]** Review Phase 4 checklist before proceeding. **[CONTEXT CHECK]** Verify context < 85% before starting Phase 4.

## Phase 4: Execution

- [ ] **[CONTEXT CHECK]** Verify context < 85% (estimate task cost; `/compact` if next task would exceed 95%)
- [ ] Tasks assigned to appropriate models (Haiku/Sonnet/Fable-Opus); record Executed-by at completion (Sprint 49 IMP-3)
- [ ] Each task: **[CONTEXT CHECK]** -> Code -> Build -> Test -> Analyze -> Commit
- [ ] Each task, at START: read the clock (`Get-Date`) and add its CODING_VELOCITY row with `Started <date HH:MM>` (Sprint 85 retro i7); completion fills in the end time and actual minutes
- [ ] Commits reference GitHub issues (`feat: ... (Issue #N)`)
- [ ] CHANGELOG.md updated with each user-facing change
- [ ] Progress tracked in GitHub issue comments
- [ ] Pushed to remote at least once during session

**[CHECKPOINT]** Review Phase 5 checklist before proceeding. **[CONTEXT CHECK]** Verify context < 85% before starting Phase 5.

## Phase 5: Review & Testing

- [ ] Local code review complete
- [ ] **Android JVM unit tests** (Sprint 76 review L-7): when the sprint touched `mobile-app/android/app/src/`, run `gradlew.bat :app:testDevDebugUnitTest` from `mobile-app/android` and confirm the report under `build/app/test-results/testDevDebugUnitTest/` shows 0 failures -- CI runs `flutter test` only, so these are otherwise never run
- [ ] **No automated code review here** -- 5.1.1 was REMOVED from Phase 5 (Harold, 2026-10-06). The pr-review-toolkit review runs at **Phase 7.7.1** with Copilot, on the final diff.
- [ ] **5.1.2 Pre-PR Self-Review Checklist (F-PRECHECK, Sprint 49 -- MANDATORY)**: run the seven recurring-review-class detection ACTIONS against the sprint diff (mirror-site sync, helper-wired-to-production, doc-vs-code drift, fragile parsing, API scope, silent failure -- including, for every catch and skip, "where does the USER learn of this?", where the log alone is a finding (Sprint 81 retro IMP-1), found by the listed search over changed files in EVERY language (Sprint 82 retro IMP-1) -- and test "does NOT catch" notes checked against the card, ARCHITECTURE and CHANGELOG promises (Sprint 82 retro IMP-2)) and record the outcome in the PR description (see SPRINT_EXECUTION_WORKFLOW.md § 5.1.2). **Sprint 85 retro**: (i1) findings are FIXED here under the 7.7.1 rule (no "Not fixed, LOW"; a decision-class or 4+ file / 600+ line finding becomes a numbered question at the MV handover); (i2) every CHANGELOG line added and the Help page of every changed screen is re-read and each behavior claim is recorded as `<claim>: <file:line>`; (i3) a failure that changes what the user sees shows its reason on that screen -- the "need not know" exception covers only failures with no visible effect. **Sprint 86 retro i4**: for every file ported, renamed or removed and every behavior changed, search `*.md`, comments and console text repo-wide for the old name and old behavior, and record `<term>: grep -rn '<pattern>' <paths> -> N hits (fixed: file:line) | 0 hits`, or `Old name/behavior search: N/A -- <reason>` when nothing applies
- [ ] **5.1.5 WinWright UI Test Sweep** (MANDATORY -- Sprint 38 retro): update WinWright scripts for sprint UI changes; run all scripts that exercise sprint-touched screens; fix in-sprint or backlog (see SPRINT_EXECUTION_WORKFLOW.md § 5.1.5). If no WinWright coverage exists for sprint's UI surface, file a Sprint N+1 carry-in. **ARTIFACT REQUIRED (Sprint 59 retro IMP-5; extended Sprint 62 retro IMP-2)**: record the sweep's date, script count, pass/fail summary, AND a `sweep-head: <hash>` line naming the commit the sweep ran at in the sprint plan's completion notes -- a checked box with no recorded evidence is how this step silently went unrun from Sprint 52 through Sprint 58, and a sweep without its hash is how Sprint 61 shipped F169 with every script selector rotten (the close-out hook verifies no lib/ui commit is newer than sweep-head).
- [ ] **5.1.9 Manual Validation rehearsal** (Sprint 77 retro IMP-1, from Sprint 78): run EVERY MV step you will hand Harold, as written, on his build, before handover -- UI steps through Flutter tests (no screen takeover), data/IMAP steps through the test servers and a dev-DB copy, WinWright only when a Flutter test cannot prove it and then in the SAME session as the 5.1.5 sweep. Every number, interval, path or count a step states is read from the live system and its source named (Sprint 79 retro IMP-1). A step whose result is a native OS surface (tray icon or menu, window, notification, toast, native dialog) is rehearsed by LOOKING: its `Rehearsed:` line names the UIA element found or the screenshot path, never a test or a code read (Sprint 80 retro IMP-1; tray icon: `run-winwright-tests.ps1 -TrayCheckOnly`). Each step records `Rehearsed: <date>, <how>, <result>`; each new guard test is listed with its mutation verdict (Sprint 84 retro i5; a manual check: the F193 gate checks only that the marker exists); a step Claude cannot rehearse lists its preconditions and each one Claude can read is checked and recorded as `Precondition: <what>: <how checked>` (starting screen named and reached, data inside its retention window, setting state; Sprint 85 retro i6); the plan records `- **5.1.9 MV rehearsal**: <evidence>`, which the F193 gate requires at the MV boundary. See SPRINT_EXECUTION_WORKFLOW.md 5.1.9. **Each step names the code it reaches** (`Reaches: <file:line> on <platform>`), including a step marked not rehearsable; a step with no code on that platform is removed or rewritten (Sprint 87 retro i12).
- [ ] **Phase 5 evidence gate (Sprint 62 retro IMP-1)**: 5.1.2 + 5.1.5 evidence must EXIST (F-PRECHECK on the PR, sweep artifact in the plan) BEFORE Phase 5.3 Manual Validation is declared started -- Sprint 62 reached MV with all three silently unrun, and the late review then found a real bug (C-2) after Harold had already validated. Enforced from Sprint 63 by `verify-closeout-complete` checks 3d/3e at any close-out claim, **and from Sprint 67 (F193) by `sprint-auto-advance` Gate 1c AT THE MANUAL-VALIDATION BOUNDARY** -- the moment `.claude/sprint_status.json` `current_sprint.status` first names Manual Validation / Phase 5.3+, the markers must be RECORDED in `SPRINT_N_PLAN.md`, not left as `PENDING`. (5.1.1 was dropped from both gates 2026-10-06 when the review moved to 7.7.1; the history below explains why the gate exists.) **Why both**: the close-out check fires far too late. Sprint 66 declared MV, Harold validated on real devices, the sprint closed out, the retrospective was written and four improvements were applied -- and only THEN did the close-out hook report that 5.1.1 had never run. The review, once run, found three policy gates that passed while catching nothing (one completely inert). Sprint 62 was the same shape and its late review found a real user-affecting bug. A marker reading `PENDING`/`TBD`/`TODO` does not count -- that placeholder exists to say NOT DONE, and the plan template seeds it. `N/A` counts only **with a reason attached** (`N/A -- no lib/ui change this sprint`); a bare `N/A` is a shrug, not a decision.
- [ ] Full test suite passing (`flutter test`)
- [ ] Code analysis clean (`flutter analyze` - target <50 warnings)
- [ ] **5.1.7 Logging-redaction gate clean** (F102, narrowed by F110, ADR-0030 §5): run `mobile-app/scripts/check-log-redaction.py` (or it runs as part of the suite via `test/policy/log_redaction_test.dart`) -- no `Logger`/`_bgLog` call may interpolate a raw **account id / token / secret** without `Redact.*`. **Post-F110**: third-party sender/recipient email addresses ARE allowed in the clear (the gate no longer flags the email-address family); use `Redact.senderForLog` for the user's own address. Fix any violation before the manual-validation handoff.
- [ ] **5.1.8 Version-consistency gate clean** (Sprint 44 retro IMP-1): `test/policy/version_consistency_test.dart` (runs in the suite; CLI `scripts/check-version-consistency.py`) asserts every app-version literal (`_v<X.Y.Z>.log` log tokens, `Version <X.Y.Z>` display) in `lib/` + `windows/runner/` + `scripts/` matches `pubspec.yaml`. ESPECIALLY relevant on any version-bump sprint -- it catches a stale literal (e.g. the F105/main.cpp miss) that the build cannot.
- [ ] Risk mitigations validated
- [ ] **5.1.6 Architecture docs current BEFORE manual-validation handoff** (Sprint 42 retro IMP-5; `feedback_architecture_docs_no_defer`): for every flow, table, ADR, or platform-status line in `ARCHITECTURE.md` / `ARSD.md` touched by this sprint, update it NOW -- do NOT defer to Phase 7. Quick check: `grep -niE "<sprint-touched-feature>" docs/ARCHITECTURE.md docs/ARSD.md` and reconcile each hit. Verify the ADR index (`docs/adr/README.md`) status/date for any ADR touched. (Sprint 42 surfaced a stale ARCHITECTURE.md bg-scan flow at retro -- this line prevents recurrence.)
- [ ] **App built for user testing** (Windows: `build-windows.ps1`)
- [ ] **Platform-specific UI verified** at native level (Win32 window title, system tray, notifications) -- Flutter UI layer may not control platform-level behavior (learned Sprint 21)
- [ ] **Manual integration testing complete (Lead Developer)** -- this is a LOOP, not a single step. Each round of testing feedback can produce in-sprint fixes OR backlog additions; do not move to Code Review until the Lead Developer explicitly notes testing complete (see SPRINT_EXECUTION_WORKFLOW.md "Canonical Next Steps progression")
- [ ] Issues from testing fixed (in-sprint) or filed (backlog)
- [ ] **A code fix added after 5.1.2 runs classes 6 and 3 on its own diff before the rebuild** (Sprint 86 retro i3): every new catch and skip answers "where does the USER learn of this?", and every user-visible text it adds is traced to file:line. List the commits with `git log --oneline <precheck-head>..HEAD -- <code paths>` (5.1.2 records `precheck-head: <hash>`) and record `**Own-diff check (5.1.2 classes 6 and 3)**: <commit>: ...` on each task's card (the card also carries `**Added after 5.1.2**: yes`), or in the plan's Manual Validation section for a fix with no card (SPRINT_EXECUTION_WORKFLOW.md 5.4). Close-out check 3d-5 blocks a marked card without a result (F380, Sprint 88). (Sprint 86 L9 came from Task 14, which 5.1.2 never saw.)
- [ ] **PR lifecycle checkpoint #3**: UPDATE the existing draft sprint PR for anything that changed during development (create if missing). **[keep DRAFT -- do NOT run `gh pr ready`]** -- the draft->ready conversion is the single 7.7.5 step (IMP-2; Harold 2026-10-23, Q4 = 1).

**[CHECKPOINT]** Review Phase 6 checklist before proceeding. **[CONTEXT CHECK]** Verify context < 85% before starting Phase 6.

## Phase 6: Push & Finalize PR (still DRAFT)

- [ ] All changes committed and clean
- [ ] Risk review gate passed
- [ ] Pushed to remote: `git push origin feature/YYYYMMDD_Sprint_N`
- [ ] **PR UPDATED** (the sprint PR already exists from 3.3.1): `feature/...` -> `develop` (NOT main), description complete with task summary, references issues with ONE keyword per card (`Closes #XX` / `Closes #YY` -- never `Closes #XX, #YY`, which closes only #XX; Sprint 80). **Kept DRAFT.**
- [ ] **No Copilot review here** -- it MOVED to Phase 7.7.1 with the final pr-review-toolkit pass (2026-10-06). Do not request it in Phase 6.
- [ ] **6.5 Interim status to user -- NOT "ready for approval"** (the readiness announcement is Phase 7 step 7.7.5, after both 7.7.1 final reviews dispositioned + retro + retro improvements + the improvement review)
- [ ] **6.6 ON MERGE: open the NEXT sprint branch FROM THE CURRENT FEATURE BRANCH IMMEDIATELY** (MANDATORY, Sprint 42 retro; recipe corrected Sprint 49 retro IMP-6) -- the moment the PR is merged/approved, run `git checkout -b feature/<date>_Sprint_<N+1>` **while still on the current sprint branch**, commit any carried-forward changes on the new branch, then `git push -u origin feature/<date>_Sprint_<N+1>` -- all BEFORE any further commits (next-sprint backlog refinement, issue cleanup, deferred IMPs). **Do NOT check out and pull `develop` first**: branching from `develop` LOSES uncommitted work and forces error-prone cherry-picks (the Sprint 48->49 recovery). **Never stash to carry forward** -- a PreToolUse hook hard-blocks it (Sprint 47 retro IMP-3); uncommitted changes already follow the working tree across `checkout -b`. Phase 7 (incl. retro improvements) completes before merge, so post-merge work belongs to the NEXT sprint; commits on the merged branch get stranded off `develop`. See SPRINT_EXECUTION_WORKFLOW.md § 6.6 (incl. cherry-pick recovery if work already landed on the merged branch).

**[CHECKPOINT]** Review Phase 7 checklist before proceeding. Phase 7 is MANDATORY. **[CONTEXT CHECK]** Verify context < 85% before starting Phase 7.

## Phase 7: Sprint Review (MANDATORY - DO NOT SKIP)

[CRITICAL] **A Sprint Retrospective follows the 7-Step Retrospective Protocol in `docs/SPRINT_EXECUTION_WORKFLOW.md` Phase 7.3-7.7. All 14 categories must be addressed by all 4 roles. Steps must run in order; do NOT collapse, reorder, or skip steps. Missing roles, missing categories, skipped steps = retrospective is INCOMPLETE = sprint is NOT complete.**

- [ ] **Verify active model is the top available tier** -- Fable 5 when enabled, otherwise Opus (retrospective analysis per SPRINT_PLANNING.md "Activities Requiring Fable/Opus"). _(F130-S51: this line still said "must be Opus" after the Sprint 49 Fable/Opus rename, so it would have failed verification against the Fable 5 session that actually ran the Sprint 50 retrospective.)_
- [ ] **7.1** Windows desktop build verified
- [ ] **7.2** Sprint review offered to user
- [ ] **FIRST: 7.7.1 FINAL CODE REVIEWS on the DRAFT PR** (Harold 2026-10-06; moved BEFORE the retrospective 2026-10-23, Sprint 80 Q3 = 1; PR stays draft, Q4 = 1) -- the moment Manual Validation is complete, in ONE turn: start all four reviews and send the Step 1 retro prompt. Do NOT run `gh pr ready`. Each toolkit prompt names the excluded files: the `0*` files at the repo root and `archive/`. **Each toolkit prompt lists every changed file** (`git diff --name-only origin/develop...HEAD` minus `0*` and `archive/`, as "Files to review (N)"); each report ends "Files read: M of N" and names any file not read (F318, Sprint 82); the evidence line records `files given N / confirmed read M`. **Copilot requested by hand** (GraphQL `requestReviews`, `copilot-pr-review` skill; automatic Copilot review is OFF in the ruleset), **`pr-review-toolkit:code-reviewer`**, **`pr-review-toolkit:silent-failure-hunter`** and **`pr-review-toolkit:comment-analyzer`** (changed code files, comments only; Sprint 87 i10) on `origin/develop...HEAD`. Fix every finding WITHOUT asking (Harold, 2026-10-08); ask Harold (numbered list) ONLY for a decision-class change, a recommended backlog / N/A disposition, or a fix that needs **4 or more code files or 600 or more lines** (size limit, Harold 2026-10-09: estimate before writing; tests, fixtures and docs do not count; stop and ask if a fix grows past it), and report the rest afterwards with each fix's file / line count -- **every Fix now names its PREVENTION first** (the class made impossible or caught automatically, extending the existing connected gate/hook/helper/test before creating a new one), then the instance fix, then any additional control only if absolutely necessary (Harold 2026-10-06; applies to ALL PR reviewer comments) -- apply + test + push the fixes, resolve Copilot threads, and record `- **7.7.1 final code reviews**: <evidence>` in SPRINT_N_PLAN.md (enforced by `verify-closeout-complete.py` check 3d-2 from Sprint 77). **Then list the findings by CLASS in the Step 2 Claude draft**; every RECURRING class (2+ findings this sprint, or seen in an earlier sprint's 7.7.1 line) gets a Step 5 prevention proposal; a single finding of a new class gets its root cause written down, improvement optional. See SPRINT_EXECUTION_WORKFLOW.md "Phase 7 order" and 7.7.1.

**7-Step Retrospective Protocol (Steps 1-7)**:

- [ ] **Step 1 (7.3)**: Send the verbatim Phase 7.3 prompt to Harold asking for his Product Owner / Scrum Master / Lead Developer feedback across all 14 categories
- [ ] **Step 2 (7.3)**: While waiting for Harold, draft Claude Code Development Team feedback for all 14 categories into `docs/sprints/drafts/SPRINT_N_RETROSPECTIVE_claude_draft.md` (header marks it Claude-authored)
- [ ] **Step 3 (7.4)**: Once Harold replies, paste 14-category template into `docs/sprints/SPRINT_N_RETROSPECTIVE.md`, record his words verbatim per category, copy Claude's lines from Step 2 draft
- [ ] **Phase 7.3/7.4 EXIT GATE -- Completeness Validation passed**:
  - [ ] All 14 categories present in retrospective doc
  - [ ] All 4 roles addressed in each category (Harold's combined PO/SM/Lead line counts as 3 roles)
  - [ ] No `[feedback]` placeholder text remaining
  - [ ] Harold's feedback recorded verbatim, not paraphrased
- [ ] **7.4.1 Architecture Compliance Check**: Verify code changes match documented architecture. Flag gaps for doc update or code revert.
- [ ] **Step 4 (7.4.5)**: Combine and display the retrospective in chat using the no-borders format (header line OK, fields OK, wrapping within fields OK, spacing between fields OK)
- [ ] **Step 5 (7.5)**: Propose improvements from combined feedback AND the 7.7.1 findings by class (every recurring class -- 2+ findings this sprint, or seen in an earlier sprint -- gets a prevention proposal). Any type (process, code, tests, architecture, docs, tooling). Format: numbered `i1`-`i<n>` with the fields and lettered options a.-z. in `SPRINT_EXECUTION_WORKFLOW.md` Phase 7.3 STEP 5 (Harold, 2026-11-07). Display in chat -- do NOT auto-apply. First check each item in the register's "Tracked" list against its trigger (fired -> new proposal; else `<id>: trigger not met` in the draft).
- [ ] **Step 6 (7.6)**: Ask Harold for the option letter of each proposal: `i1. a i2. c ...` or `all as recommended`. Default expectation: most improvements faster to do now before next sprint. Record decisions in retrospective "Improvement Decisions" section.
- [ ] **Step 7 (7.7)**: Apply "apply now" improvements as additional commits on the existing sprint branch. Add "backlog" items to `ALL_SPRINTS_MASTER_PLAN.md`. Note "skip" items in retrospective.
- [ ] **7.7.1 fix work clocked** (Sprint 86 retro i6): a no-card task `### Task <N> -- Phase 7.7.1 final review fixes` in the plan in the Task 12 shape (scope line, Model, Executed-by, Est-Effort), `python scripts/task-clock.py start <N>` before the first fix edit, `finish <N> --model "<model>"` after the last fix edit and BEFORE the fix commit; improvement-review fixes get a new number <N+1> (SPRINT_EXECUTION_WORKFLOW.md 3.2.2.3).
- [ ] **7.7.1 improvement review -- ONE pass** (Harold 2026-10-23, Q4 = 1, Q5 = 2): once the "apply now" improvements are pushed, run `pr-review-toolkit:code-reviewer` and `silent-failure-hunter` on ONLY the improvement commits (excluded files named; changed files listed from `git diff --name-only <last 7.7.1 fix commit>..HEAD`, F318). Fix a finding now if its fix is under 4 code files AND under 600 lines; otherwise file it for the next sprint's Phase 1 refinement (do not ask). No second pass: these fixes are not reviewed again. In the same turn start **CI run 1** on the draft branch (`gh workflow run ci.yml --ref <sprint-branch>`; Harold 2026-10-23, Q6) and fix any failure with the findings. Add `improvement review <result>` (or "no improvement commits") and `CI run 1 <result>` to the 7.7.1 evidence line.

**Mandatory sprint completion updates (Phase 7.7 continued)**:
  - [ ] CHANGELOG.md updated (all sprint entries present, including any Step 7 improvements)
  - [ ] **RE-DERIVE the per-store release notes** (Sprint 69 IMP-5). The F190 bump happens at Phase 3.7.0b, so the F196 gate makes release notes due at PLAN APPROVAL -- they necessarily describe a sprint that has not happened yet. Sprint 69's 0.15.1 notes were written after task 2 of 5 and omitted F203 and F209 entirely. Re-derive BOTH `docs/store-assets/RELEASE_NOTES_<version>_windows.md` and `_play.md` from the finished CHANGELOG per STORE_RELEASE_PROCESS.md Step 1b, and drop the PROVISIONAL marker. Then re-run `flutter test test/policy/release_notes_test.dart` -- the Play file has a MEASURED 500-character limit and adding the rest of the sprint is exactly what pushes it over.
  - [ ] ALL_SPRINTS_MASTER_PLAN.md updated (per Maintenance Guide rules) -- includes Category 14 backlog additions and Step 6 backlog dispositions
  - [ ] Next Sprint Plan stub created/updated with Category 13 carry-ins
  - [ ] `docs/sprints/SPRINT_N_RETROSPECTIVE.md` created/finalized (MANDATORY -- with all 14 categories x 4 roles filled + "Improvement Decisions" section from Step 6)
  - [ ] `docs/sprints/SPRINT_N_SUMMARY.md` created (MANDATORY - do not defer)
  - [ ] ARCHITECTURE.md updated (if architecture changed)
  - [ ] **Decision register open items listed (F362, register q9 = 2 "and track", Sprint 86+)**: read the Open list of `docs/DECISION_REGISTER.md` and write it into the close-out report (`Register open: none` or each id with its title). Not a block. Each question asked THIS sprint that is still Open is counted in the retrospective's Category 9 (Process Issues) as "questions reaching close-out unanswered: N"; if N is above zero, propose the close-out gate again (register q9 option 1).
  - [ ] **Card-line results recorded (Sprint 85 retro i5; close-out check 3d-4, Sprint 86+)**: every `**Port of existing code**` and `**Old name search**` line in SPRINT_N_PLAN.md holds its RESULT on the line itself (file:line with "updated" / "kept because ...", "none found", "no hits", or "N/A -- <reason>"); each "- Error paths:" sub-line names its test in backticks; no `<...>` template text or "at completion" / "TBD" wording is left. The hook also blocks a label written in another shape.
  - [ ] `.claude/sprint_status.json` updated -- **VERIFY BY READING IT, not by recalling** (Sprint 50 escape: it had drifted 15 sprints). This is the file that restores sprint state after context compaction, so a stale copy actively misleads the next session. Update: `current_sprint` (number/branch/status/approval flags), `previous_sprint` (number/PR/deliverables), `github_issues` (with closed status), `test_metrics` (actual counts from the last full run), `store_release` if a submission is in flight, and `next_actions`.
- [ ] **7.7.5 FINAL GATE + announce readiness** (PR lifecycle checkpoint #4, MANDATORY): ONLY after manual validation AND both 7.7.1 final code reviews (Copilot + pr-review-toolkit) with every finding dispositioned (any fix over the 7.7.1 size limit asked of Harold first) AND retrospective (recurring finding classes proposed) AND retro improvements AND the one 7.7.1 improvement review are ALL complete -- `gh pr ready <PR#>` (the ONE draft->ready conversion); `gh pr checks <PR#> --watch` until **CI run 2** is green on that HEAD (it fires on `ready_for_review`; fix any failure on the branch, never re-draft); final PR update IF anything needs it (no-op if nothing changed); THEN notify Product Owner / Scrum Master the PR is ready for FINAL APPROVAL. This PO/SM notification is the ONE readiness announcement of the sprint.
- [ ] **7.8** Review results summarized
- [ ] **7.9** Next steps offered to user

## Post-Merge Cleanup

- [ ] PR merged to develop
- [ ] **6.6 NEXT sprint branch opened FROM THE CURRENT FEATURE BRANCH IMMEDIATELY on merge** (see Phase 6.6 -- before any post-merge commits; NOT from develop, never via stash)
- [ ] **Review and close all resolved GitHub issues** -- run `gh issue list --state open` and close each one this sprint resolved. Since 2026-10-14 (Sprint 79, F288) `develop` is the GitHub default branch, so `Closes #N` in the sprint PR body closes the card when the PR merges into develop. Still VERIFY: assuming auto-close without checking is the Sprint 50 escape (five issues left open). Close any card that did not close by hand. Verify with `gh issue list --label sprint --state open` returning empty.
- [ ] GitHub issues auto-closed (verify Closes #N references worked; close any that did not by hand)
- [ ] **Feature branch NEVER deleted** (sprint branches are retained permanently, local + remote -- see SPRINT_EXECUTION_WORKFLOW.md "Feature branch retention"; do not offer to clean up)

## Phase 8: The Release Cycle (MANDATORY after every merge to `develop`)

**[REWRITTEN F170, Sprint 61]** This section was previously "Post-Merge: Store Submission (if
applicable)" -- conditional, with `Merge develop to main` buried as a Store sub-step and NO
refinement step at all. The cycle below is the real sequence. Authoritative definition:
`SPRINT_EXECUTION_WORKFLOW.md` "Phase 8: The Release Cycle". Do not restate it here -- follow it.

- [ ] **8.1 `develop` merged to `main`** (Harold). **Does NOT block the next step** -- proceed to 8.2
      while it happens. It IS a hard precondition of 8.3 (the MSIX build).
- [ ] **8.3.0 PULL THE PROD WORKTREE to current `main` BEFORE building the MSIX** -- `cd
      D:\Data\Harold\github\spamfilter-multi-prod; git checkout main; git pull origin main`.
      It is a SEPARATE checkout that nothing in the sprint updates, so it is stale by default
      EVERY release. Found behind by 33 / 52 / 47 commits in Sprints 60 / 66 / 68. A stale
      worktree BUILDS SUCCESSFULLY and packages the previous sprint's code under the new
      version number -- and every Step 4 check still passes, because they verify the build is
      a real prod build, not that it came from the right commit. See
      `STORE_RELEASE_PROCESS.md` Step 3.0.
- [ ] **8.2 Backlog Refinement pass 1 -- COMPLETENESS SWEEP**: walk the close-out items and confirm
      each was actually captured and completed. **This pass does NOT select scope.** It ENDS by
      showing the full slate (`BACKLOG_REFINEMENT.md` "Backlog Presentation Format"), with Claude's
      recommendation for the next sprint placed BEFORE the slate, so Harold reads it while the releases
      run (register q32 = b).
- [ ] **8.3 Microsoft Store release** -- follow `docs/STORE_RELEASE_PROCESS.md` in full (it is the
      authority; do NOT use an abbreviated build command from memory, and do not skip its mandatory
      prod-verification step).
  - [ ] **PRECONDITION: confirm `main` contains this sprint's merge before building.** The MSIX is
        built from the prod worktree on `main`. In Sprint 60 that worktree sat 33 commits behind
        `origin/main` and it was caught only by checking.
  - [ ] **Notify Harold** when the build is verified and ready for upload.
- [ ] **8.3b Google Play release** -- follow `docs/GOOGLE_PLAY_RELEASE_PROCESS.md`. Start the AAB build only
      AFTER the MSIX build finishes (shared `mobile-app/build/`; never in parallel). Run
      `verify-aab-play-requirements.py`, give Harold the full AAB path, and record it in
      `STORE_VERSION_STATUS.md`.
- [ ] **8.3c iOS TestFlight upload from `main`** (register q33 = a) --
      `gh workflow run ios.yml --ref main -f testflight=true`, about 16 min in CI. Harold installs it on the iPad.
      No `build_number` input: `ios.yml` uploads `<N>.1` from the pubspec `+N` (mid-sprint uploads pass
      `<N>.0.<k>`, register q36 and q41 = d). Skip, with the reason recorded, if TestFlight already holds `<N>.1`. App Store submission
      joins this step when F67d is done.
- [ ] **8.4 Backlog Refinement pass 2 -- SCOPE SELECTION**, once the submissions are in process. Selection
      only: the slate was shown at the end of 8.2.
- [ ] **8.5** Then Phase 3 planning for the next sprint.

## Ready for Next Sprint

- [ ] All Phase 8 Release Cycle steps complete (or explicitly N/A with a stated reason)
- [ ] Scope selected in pass 2 (8.4) -- NOT in pass 1
- [ ] Ready for next sprint

---

## Quick Commands Reference

```powershell
# Branch
git checkout -b feature/YYYYMMDD_Sprint_N

# Push
git push -u origin feature/YYYYMMDD_Sprint_N

# PR (draft)
gh pr create --draft --title "Sprint N: Title" --base develop

# Tests
cd mobile-app && flutter test

# Analyze
flutter analyze

# Build Windows
cd mobile-app/scripts && .\build-windows.ps1

# Close issues
gh issue close #N --reason "completed"
```

---

## Stopping Criteria (ONLY stop for these)

1. All tasks complete
2. Blocked on external dependency
3. User requests scope change
4. Critical bug found
4a. User-found gap in sprint theme (same category, <2h, no new design, user-reported) -- extend scope without stopping
5. User requests early review
6. Sprint review complete
7. Fundamental design failure
8. Context > 85%: `/compact` first; > 95%: STOP and prompt user
9. Time limit reached

**NOT valid**: Implementation choices, approach uncertainty, code style, single test failure

---

**Version**: 2.4
**Updated**: April 18, 2026 (Sprint 34 retrospective improvement: Phase 7.3-7.7 now follows the 7-Step Retrospective Protocol -- Step 1 send prompt, Step 2 draft Claude feedback in parallel, Step 3 record Harold verbatim, Step 4 combine and display, Step 5 propose improvements from combined feedback, Step 6 Harold decides now-vs-backlog, Step 7 apply approved improvements + sprint completion docs. See SPRINT_EXECUTION_WORKFLOW.md Phase 7.3 for the authoritative protocol.)
**Reference**: SPRINT_EXECUTION_WORKFLOW.md for detailed explanations
