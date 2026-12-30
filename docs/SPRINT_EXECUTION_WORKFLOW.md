# Sprint Execution Workflow

This document describes the step-by-step process for executing sprints in the spamfilter-multi project, based on actual experience from Sprint 1.

## SPRINT EXECUTION Documentation

**This is part of the SPRINT EXECUTION docs** - the authoritative set of sprint process documentation. Reference these documents throughout sprint work:

| Document | Purpose | When to Use |
|----------|---------|-------------|
| **ALL_SPRINTS_MASTER_PLAN.md** | Master plan for all sprints | Before starting any sprint, after completing a sprint |
| **SPRINT_PLANNING.md** | Sprint planning methodology | When planning a new sprint |
| **SPRINT_EXECUTION_WORKFLOW.md** (this doc) | Step-by-step execution checklist | During sprint execution (Phases 1-7) |
| **SPRINT_STOPPING_CRITERIA.md** | When/why to stop working | When uncertain if blocked or should continue |
| **SPRINT_RETROSPECTIVE.md** | Sprint review and retrospective guide | After PR submission (Phase 7) |
| **BACKLOG_REFINEMENT.md** | Backlog refinement process | When requested by Product Owner |
| **TESTING_STRATEGY.md** | Testing approach and requirements | When writing or reviewing tests |
| **QUALITY_STANDARDS.md** | Quality standards for code and documentation | When writing code or documentation |
| **TROUBLESHOOTING.md** | Common issues and solutions | When encountering errors or debugging |
| **PERFORMANCE_BENCHMARKS.md** | Performance metrics and tracking | When measuring performance or comparing to baseline |
| **ARCHITECTURE.md** | System architecture and design | When making architectural decisions or understanding codebase |
| **CHANGELOG.md** | Project change history | When documenting sprint changes (mandatory sprint completion) |

---

## [WARNING] CRITICAL REMINDER: Phase 7 Sprint Review is MANDATORY

**IMPORTANT**: Phase 7 (Sprint Review) is a REQUIRED step for all sprints. It is not optional.

**What to Remember**:
1. Do NOT skip Phase 7 - it must be conducted after PR is submitted
2. Phase 7 provides critical feedback for continuous improvement
3. User can provide quick feedback - it does not take long
4. Phase 7 must complete BEFORE merging PR to develop
5. Documentation improvements from Phase 7 are applied to feature branch

**Location**: See Phase 7 section below (after Phase 6: Push to Remote & Create PR)

---

## Phase Numbering Reference

| Phase | Name | Purpose |
|-------|------|---------|
| **Phase 1** | Backlog Refinement | **MANDATORY** -- every sprint; no PO request needed (Sprint 36 policy change) |
| **Phase 2** | Sprint Pre-Kickoff | Verify prerequisites before starting |
| **Phase 3** | Sprint Kickoff & Planning | Plan sprint, create branch and issues |
| **Phase 4** | Sprint Execution (Development) | Implement tasks, test, commit |
| **Phase 5** | Code Review & Testing | Final review, full test suite, manual validation |
| **Phase 6** | Push to Remote & Create PR | Finalize, push, create PR |
| **Phase 7** | Sprint Review & Retrospective | Mandatory review, feedback, documentation |
| **Phase 8** | **Release Cycle** | **MANDATORY after every merge to `develop`** -- `main` merge, completeness sweep, Store release, scope selection. See "Phase 8: The Release Cycle" below. |

---

## Phase Cheat Sheet (F80)

One-line-per-phase quick reference. Use this at the start of a sprint and at every phase boundary instead of re-reading the detail sections below. Click a phase name to jump to its detail.

| Phase | Top-3 Actions | Auto-Advance Trigger (when phase is "done") |
|-------|---------------|---------------------------------------------|
| [**1. Backlog Refinement**](#phase-1-backlog-refinement-mandatory----every-sprint-no-po-request-needed) | Read master plan + ISSUE_BACKLOG; present candidates as bullet list (not grid) grouped by priority; capture user selections | User has picked items for the sprint (can be "same as proposed"), no scope questions open |
| [**2. Sprint Pre-Kickoff**](#phase-2-sprint-pre-kickoff-warning-critical-prerequisite) | Verify develop green (tests, analyze); verify previous retro done; check dependency vulnerabilities | All prerequisite gates green; no blockers to planning |
| [**3. Sprint Kickoff & Planning**](#phase-3-sprint-kickoff--planning) | Draft `docs/sprints/SPRINT_N_PLAN.md`; open Issue #N + create draft PR (3.3.1); **get explicit Phase 3.7 approval** | User says "plan approved" (or equivalent) -- this authorizes Phases 4-7 (durable) |
| [**4. Sprint Execution (Development)**](#phase-4-sprint-execution-development) | Implement tasks in plan order; run tests + analyze after each; commit with issue number | All acceptance criteria in plan met; test suite green |
| [**5. Code Review & Testing**](#phase-5-code-review--testing) | F-PRECHECK (5.1.2); full test suite; WinWright sweep (5.1.5); build + launch Windows app for manual test | Manual test golden-path + edge cases verified; no regressions |
| [**6. Push to Remote & Finalize PR**](#phase-6-push-to-remote--create-pr) | Push branch; **UPDATE** the existing sprint PR (created 3.3.1, kept DRAFT); interim status to user -- NOT "ready" (6.5); **on merge, immediately open the NEXT sprint branch FROM THE CURRENT FEATURE BRANCH -- not from develop (6.6)**. The draft->ready conversion and the PO/SM readiness announcement both happen at the 7.7.5 final gate (Harold, 2026-10-23, Q4 = 1); the 7.7.1 reviews run on the draft. | PR updated + still DRAFT; NO Copilot review here (it runs at 7.7.1); next sprint branch created FROM the current feature branch as soon as the PR merges (no post-merge commits stranded, no uncommitted work lost) |
| [**7. Sprint Review & Retrospective**](#phase-7-sprint-review--retrospective-after-pr-submitted---mandatory-for-all-sprints) | **FIRST (Harold, 2026-10-23): Manual Validation complete -> IMMEDIATELY start BOTH final code reviews on the DRAFT PR -- Copilot + pr-review-toolkit (7.7.1)**, and send the retro prompt in the same turn; fix the findings (prevention first) while Harold writes his feedback; draft Claude feedback; combine, with the 7.7.1 findings as retro input (every RECURRING finding class gets an improvement proposal); apply now-vs-backlog decisions; **review the improvement commits ONCE (7.7.1 improvement review)**; with **CI run 1 started by hand on the draft**; **FINAL GATE (7.7.5)** -> `gh pr ready` -> CI run 2 green on that HEAD -> final PR update if needed -> notify PO/SM ready for final approval | Retrospective doc committed (4 roles x 14 categories); Cat 13 -> Sprint N+1 plan; Cat 14 -> backlog; **PR set Ready-for-Review at 7.7.5, after the improvement review; PO/SM notified for final approval once CI is green on that HEAD (the one readiness announcement)** |

**Invariants** (apply to all phases):

- Phase 3.7 approval is durable through the START of Manual Validation -- do not re-ask permission at phase boundaries within that window (Phase Auto-Advance Rule, CLAUDE.md §7).
- **AUTO-ADVANCE ENFORCEMENT WINDOW (Harold, 2026-07-30, Sprint 51 retro IMP-7)**: the don't-stop / don't-ask rule applies **ONLY between Phase 3.7 sprint-plan approval and the beginning of Manual Validation (Phase 5.3)**. Rationale, in Harold's words: *"all questions for the sprint should have been asked by then"* -- so before approval, asking is REQUIRED (Phase 1 refinement, the 3.7 approval request itself), and from Manual Validation onward the work is Harold-driven (validation feedback, retrospective input, improvement dispositions), so asking is CORRECT. Outside the window a question is never an auto-advance violation. `.claude/hooks/sprint-auto-advance.py` enforces both bounds: Gate 1b (lower -- pre-approval) and Gate 1c (upper -- Manual Validation onward, detected from `sprint_status.json` `current_sprint.status` or the existence of this sprint's retrospective file). **Keep `current_sprint.status` current at phase transitions** -- it is what tells the hook which side of the window you are on, and it is already a Phase 7.7 checklist item.
- Standing Approval Inventory (Phase 3.7): commits, pushes, PR-description updates, test/analyze runs do NOT need permission.
- Stop only for the 9 reasons in `docs/SPRINT_STOPPING_CRITERIA.md` -- not for implementation choices, approach uncertainty, or "confirming the next step".
- If Phase 1 was skipped for a given sprint, STOP and return to Phase 1 before any Phase 4 work (Sprint 36 gate).
- **Phase-boundary checklist gate (Sprint 39 retro S39-IMP-3)**: before declaring ANY phase complete, run that phase's Phase Cheat Sheet line (top of this doc) and explicitly state which steps were done. Crossing a boundary by "just doing the next work" is how steps get missed -- Sprint 39 skipped the Phase 3.7 draft-PR creation this way. The cheat sheet is a gate to consult, not a reference to skip. (Efficiency-via-speed is not effectiveness-via-process.)
- **[WARNING] MANDATORY -- OPEN-THE-FILE VERIFICATION (Sprint 50 retro, Harold 2026-07-27)**: "I believe I did that" is NOT verification, and neither is a summary written from memory of the turn. Before reporting ANY checklist section, phase, or close-out as complete, you MUST:
  1. **Open `docs/SPRINT_CHECKLIST.md`** (Read tool, this turn -- a read from an earlier turn does not count) and walk the relevant section **line by line**.
  2. For EACH line, state its status explicitly: `DONE (<evidence>)`, `N/A (<why>)`, or `NOT DONE -> doing it now`. Evidence means a command output, a file path, or an artifact -- not a recollection.
  3. Only after every line has a status may you report the section complete.

  **The failure this closes (Sprint 50 close-out)**: three Post-Merge items were skipped while the turn reported close-out complete -- five GitHub issues still open (`Closes #N` did not fire then, because `main` was the default branch; since 2026-10-14 `develop` is the default and it does fire), `.claude/sprint_status.json` stale by 15 sprints, and no next-sprint plan stub. None were noticed because the checklist was never opened; the report was assembled from what the turn remembered doing. Enforced by the `verify-closeout-complete` Stop hook, which blocks a completion claim contradicted by the artifacts.

- **[WARNING] MANDATORY -- USER-REQUEST INVENTORY (Sprint 50 retro, Harold 2026-07-27)**: a user message containing multiple asks is a CHECKLIST, not a theme. When a request contains more than one instruction (including a compound sentence, a list, or "do X ... until Y"):
  1. **Enumerate every discrete ask** before starting work -- ideally as harness tasks (TaskCreate), otherwise written out explicitly in your first response.
  2. **Before ending the turn, restate each ask with its status.** An ask that was not done needs either completion or a named `SPRINT_STOPPING_CRITERIA.md` criterion.
  3. A request with a terminal condition ("continue until backlog refinement", "through Phase 7") is NOT satisfied by doing the first part well. The terminal condition is itself an ask.

  **The failure this closes**: Harold asked to "continue following the sprint checklist and SPRINT_EXECUTION_WORKFLOW.md until backlog refinement". The summary/master-plan portion was done and reported as if the whole instruction had been carried out; the Post-Merge section was never reached. Related: Phase 4.1.0 covers approved sprint TASKS -- this rule covers USER ASKS and CHECKLIST ITEMS, which 4.1.0 does not reach.
- **Read the format doc before producing its output (Sprint 45 retro IMP-1)**: when a process step is governed by a named doc that contains an authoritative format/template -- `BACKLOG_REFINEMENT.md` "Backlog Presentation Format", `SPRINT_RETROSPECTIVE.md`'s feedback template, `STORE_RELEASE_PROCESS.md`'s checklists, the ADR template -- READ that doc's format/template section FIRST, then produce the deliverable to match it verbatim. Do NOT generate the format from memory/paraphrase, even if you believe you remember it. Sprint 45 lost a round-trip when a backlog-refinement presentation was paraphrased from memory instead of matching `BACKLOG_REFINEMENT.md`'s spec.
- **Decision-Class Checkpoint Protocol (Sprint 38 retro)**: Architecture, development, and sprint-execution decisions in the three classes below ALWAYS require explicit user approval; sprint-plan approval is NOT durable for these. See "Decision-Class Checkpoint Protocol" section below for the full surfacing template and per-phase application matrix.

---

## Decision-Class Checkpoint Protocol (Sprint 38 retrospective, 2026-05-18)

Harold wears three distinct roles -- Chief Architect, Chief Developer, and Scrum Master. Claude is **not** authorized to make unilateral decisions in any of the three classes below. Sprint-plan approval at Phase 3 is durable authorization for tasks AS PLANNED -- it is NOT authorization to change architecture, change prior development decisions, or change the approved sprint scope.

### The Three Decision Classes

| Class | Role | Examples |
|-------|------|----------|
| **1. Architecture** | Chief Architect | Data-model changes; control-flow inversions; persistence semantic shifts; removal of an ADR-documented pattern; semantic changes to a stored value (e.g., Sprint 38 Round 4 inverted IMAP cursor from "max UID seen" to "oldest unaddressed UID") |
| **2. Development** | Chief Developer | Function signature changes that affect callers; removed abstractions; ordering changes that affect downstream callers; semantic shifts in a field's meaning at runtime (e.g., Sprint 38 Round 8 changed `_initialNoRuleCount` from "snapshot at scan-completion" to "snapshot at re-entry") |
| **3. Sprint Execution** | Scrum Master | Shortening the sprint; de-scoping an approved task; deferring an approved task to a future sprint -- UNLESS a `SPRINT_STOPPING_CRITERIA.md` criterion (1-9) is genuinely met AND the Scrum Master has approved |

### Surfacing Template

When a candidate change falls into one of these three classes, STOP, surface the decision to the user with the explicit phrasing pattern below, and WAIT for approval before implementing:

- **Class 1**: "This would change a prior architectural decision: [describe the prior decision and the proposed change]. Should I proceed?"
- **Class 2**: "This would change a prior development decision: [describe the prior decision and the proposed change]. Should I proceed?"
- **Class 3**: "This would change the approved sprint scope: [describe what is being deferred / de-scoped]. Should I proceed?"

### Per-Phase Application Matrix

Surface decisions AT the natural break or BEFORE it if implementation is blocked. Natural breaks are:

| Phase | What's Happening | What to Surface |
|-------|------------------|-----------------|
| Phase 1 → Phase 3 approval | Backlog refinement & sprint planning | Any architecture/development/scope item identified during planning that would change a prior decision |
| Phase 5.3 Manual Validation | User tests, gives feedback | Any proposed fix that involves changing a prior decision (do NOT just apply it -- surface, get approval, then apply) |
| Phase 7 Retrospective | Sprint review and improvements | Any decision that was made mid-sprint without surfacing -- declare it in Claude's feedback so it can be reviewed |

### Anti-Pattern Signals

If you catch yourself thinking any of the following, STOP and surface:

- "This is just a small change, the user will be fine with it."
- "I'll mention this in the retrospective."
- "The sprint plan said X but Y is clearly better, I'll just do Y."
- "We're running out of time, I'll defer Z to next sprint."

Sprint 38 had 10 rounds of fixes; multiple rounds contained class-1, class-2, or class-3 decisions that were not surfaced. The 400-hour stopping-criterion clarification in `docs/SPRINT_STOPPING_CRITERIA.md` Criterion 9 specifically addresses class-3 violations rooted in time anxiety.

### Source

CLAUDE.md "Decision-Class Taxonomy: STOP, Surface, Wait" section is the durable trigger; this section is the where-to-apply.

---

## Sprint Execution Checklist

### **Phase 1: Backlog Refinement** (MANDATORY -- every sprint, no PO request needed)

**Policy change (Sprint 36, 2026-04-20)**: Phase 1 Backlog Refinement is now **MANDATORY** for every sprint. It does NOT require an explicit Product Owner request. Do NOT ask the user "should we do backlog refinement?" -- just run it. Skipping or asking is a process violation.

This change was introduced after Sprint 36 kickoff skipped Phase 1 (prior "OPTIONAL - On-Demand" language) and also skipped the Phase 3 sub-step that presents candidates in BACKLOG_REFINEMENT.md format. The user did not get a chance to redirect scope before the plan doc was drafted. Making Phase 1 mandatory forces the candidate-presentation step every sprint.

- [ ] **1.1 Refinement Session** (30-60 minutes, timeboxed)
  - **Prepare**: Read current backlog state from ALL_SPRINTS_MASTER_PLAN.md and ISSUE_BACKLOG.md (if present)
  - **Review**: Scan all items, identify stale entries (over 3 sprints old)
  - **Prioritize**: Re-order based on value, effort, and risk
  - **Estimate**: Update estimates with velocity calibration from recent sprints
  - **Add**: Capture newly identified work items
  - **Cleanup**: Remove obsolete items, update dependencies

- [ ] **1.2 Present Candidates to User in BACKLOG_REFINEMENT.md Format**
  - **MANDATORY FIRST ACTION (Sprint 50, Harold): READ `BACKLOG_REFINEMENT.md` section "Backlog Presentation Format" IN THE SAME TURN, immediately before producing the presentation.** This is a deterministic deliverable -- mirror the template EXACTLY; do not produce it from memory. (This rule exists because the format drifted twice, Sprints 49-50, despite the Sprint 45 read-format-doc-first memory.)
  - **Summary Index first**: open with a "Candidates at a glance" list of the header lines of ALL open active items in priority order, then a SEPARATE "ON HOLD Candidates" list with ALL HOLD items one line each (Harold, Sprint 50; F293, Sprint 79; separate list Harold 2026-10-23), then the details of every item in both lists in the same order ("Details", then "ON HOLD Details"; all items, Harold 2026-11-23), with NO phase-group headers (each card keeps its `- Phase:` bullet)
  - Required per-item format (verbatim from the spec): `**<ID>. <Title> (~<effort>) Priority <N>**` header, then bullets `- Phase:`, `- Platform:`, description bullets, `- Depends on:` (if any)
  - Section structure: `### <Phase Name>` group headers; HOLD items use `Priority HOLD` in a separate `### HOLD Items (<reason>)` section at the bottom
  - Priorities are NUMERIC (increments of 10; sprint-together items use increments of 2). NEVER invent ad-hoc groupings (tiers, selection numbers) in place of phase headers + priorities
  - Every item needs a REAL registered identifier (F#/WS-*/GP-#/Issue #N); new items get the next available F# (check ALL_SPRINTS_MASTER_PLAN.md) -- never invent unregistered slugs
  - Do NOT use grid tables (explicit convention violation)
  - Include observations/alternative composition options when scope is tight
  - Record user's selection for Phase 3 plan doc
  - **This step is what Phase 3.2.1 used to reference ambiguously. It is now clearly owned by Phase 1.2.**

- [ ] **1.3 Document Refinement Results**
  - Update ALL_SPRINTS_MASTER_PLAN.md "Next Sprint Candidates" section per the Maintenance Guide at top of that document
  - Update ISSUE_BACKLOG.md if issues changed
  - Commit changes: `git commit -m "docs: Backlog refinement - [date] - [summary]"`

**Detailed Process**: See `BACKLOG_REFINEMENT.md` for complete step-by-step guide.

**Triggers that expand refinement scope beyond the baseline** (still mandatory baseline regardless):
- Significant new features need scoping
- Priorities have shifted due to business changes
- Backlog items over 3 sprints old without review
- Major sprint completed that opens new possibilities
- Technical debt needs prioritization

---

### **Phase 2: Sprint Pre-Kickoff** [WARNING] CRITICAL PREREQUISITE

- [ ] **2.1 Cache Sprint Context** (Optimization)
  - Read ALL_SPRINTS_MASTER_PLAN.md ONCE
  - Verify "Last Completed Sprint" section reflects the most recent sprint (update if stale)
  - Review "Next Sprint Candidates" table for prioritized work items
  - Cache in memory:
    - Next Sprint Candidates: prioritized table of features, bugs, and tasks
    - Last Completed Sprint details: For summary creation in Phase 3.2.1
  - No re-reading needed until Phase 7.6 (updates)
  - **Efficiency Gain**: Reduces file reads from 3 to 1 per sprint
  - **Reference**: See "Maintenance Guide" at top of ALL_SPRINTS_MASTER_PLAN.md for update rules

---

- [ ] **2.2 Verify Previous Sprint is Merged**
  - Confirm previous sprint PR is merged to `develop`
  - Command: `git log develop --oneline -1` should show last sprint commits
  - **Branch retention policy**: Do NOT delete previous feature branches (local or remote). Harold preserves all sprint branches for historical reference. Branches are kept indefinitely. (Sprint 38 policy clarification, 2026-05-05)

- [ ] **2.3 Verify All Sprint Cards Are Closed**
  - Run: `gh issue list --label sprint --state open`
  - All issues from previous sprint should be CLOSED
  - If any open, manually close them: `gh issue close #N --reason "completed"`

- [ ] **2.4 Ensure Working Directory is Clean**
  - Command: `git status` should show "nothing to commit, working tree clean"
  - No uncommitted changes left over from previous sprint
  - All work is pushed to remote (see 6.2)

- [ ] **2.5 Verify Develop Branch is Current**
  - Command: `git checkout develop`
  - Command: `git pull origin develop`
  - Local develop branch matches remote
  - Ready to create new sprint feature branch

- [ ] **2.6 Dependency Vulnerability Check** (SEC-16)
  - Command: `cd mobile-app && dart pub outdated`
  - Review output for:
    - Discontinued packages (replace or plan migration)
    - Major version bumps with known security fixes
    - Any packages flagged with security advisories
  - If critical vulnerabilities found: add to sprint scope or create backlog item
  - If only minor/major version drift: document in sprint plan, no action needed
  - Consider running `dart pub audit` if available in current Dart SDK

- [ ] **2.7 Now Proceed to Phase 3: Sprint Kickoff & Planning**
  - Create new feature branch for next sprint
  - Create sprint cards
  - Begin execution

**[CHECKPOINT]** Before proceeding to Phase 3, re-read Phase 3 items in `docs/SPRINT_CHECKLIST.md`.

---

### **Phase 3: Sprint Kickoff & Planning**

- [ ] **3.1 Determine Next Sprint Number**
  - Last completed sprint: Sprint 1
  - Next sprint: Sprint 2
  - Pattern: Increment by 1

- [ ] **3.2 Review Sprint Plan**
  - Read ALL_SPRINTS_MASTER_PLAN.md (if not cached in Phase 2.1)
  - Review "Next Sprint Candidates" table for prioritized work items
  - **Present candidates to user in sprint refinement format** (see BACKLOG_REFINEMENT.md "Backlog Presentation Format" section). Use the item format: `**<ID>. <Title> (~<effort>) Priority <N>**` with bullet point details. Do NOT use grid tables.
  - Select items for Sprint N based on priority, dependencies, and capacity
  - Review "Feature and Bug Details" section for selected items
  - Verify scope, tasks, and acceptance criteria
  - Note any changes needed based on previous sprint learnings

- [ ] **3.2.1 Create Sprint Summary for Previous Sprint** (Background Process - MANDATORY, NO EXCEPTIONS)
  - **[CRITICAL, Harold 2026-08-14]: every completed sprint gets ALL THREE of `SPRINT_N_PLAN.md`, `SPRINT_N_RETROSPECTIVE.md`, AND `SPRINT_N_SUMMARY.md` -- always, no exceptions.** "The plan and retrospective already cover it" is NOT a valid reason to skip the summary; it is a distinct deliverable (the retrospective is 14-category feedback, the summary is the archival record ALL_SPRINTS_MASTER_PLAN.md's "Past Sprint Summary" table links to). A retroactive audit at Sprint 57 close-out found 25 of 57 sprints missing at least one of the three -- almost entirely missing SUMMARY -- because this step was repeatedly treated as optional/satisfied-by-precedent. It is not optional. Verify all three exist for the JUST-COMPLETED sprint before considering that sprint's close-out done, not only during the NEXT sprint's Phase 3.2.1 (do both -- create it here per the normal cadence below, but also treat "SUMMARY exists for sprint N" as part of sprint N's own Phase 7.7 exit checklist, not deferred).
  - **When**: During planning for Sprint N+1, create `docs/sprints/SPRINT_<N>_SUMMARY.md` for completed Sprint N
  - **Purpose**: Archive historical sprint details from ALL_SPRINTS_MASTER_PLAN.md
  - **Template**: Use structure from SPRINT_RETROSPECTIVE.md or previous `docs/sprints/SPRINT_<N>_SUMMARY.md` files
  - **Content Sources** (in priority order):
    1. `docs/sprints/SPRINT_<N-1>_RETROSPECTIVE.md` (if exists from Phase 7.7)
    2. CHANGELOG.md (Sprint N-1 entries)
    3. Git history (PR description, commit messages)
    4. GitHub issues (closed sprint issues)

    **Do NOT extract from ALL_SPRINTS_MASTER_PLAN.md** - it was already cleaned up in previous sprint.
  - **Content to Include**:
    - Sprint objective and scope
    - Tasks completed (A, B, C, etc.)
    - Deliverables produced
    - Estimated vs actual duration
    - Key decisions made
    - Lessons learned
    - Process improvements implemented
    - Link to PR and GitHub issues
  - **Update ALL_SPRINTS_MASTER_PLAN.md**: Add entry to "Past Sprint Summary" table
  - **Example Entry**:
    ```markdown
    | N | docs/sprints/SPRINT_N_SUMMARY.md | [OK] Complete | ~Xh (MMM DD-DD, 2026) |
    ```
  - This keeps ALL_SPRINTS_MASTER_PLAN.md focused on current/future work while preserving history

- [ ] **3.2.2 Create Sprint Plan Document** (MANDATORY)
  - Create `docs/sprints/SPRINT_N_PLAN.md` for the current sprint
  - **Content**: Sprint objective, tasks (A, B, C...), acceptance criteria, risk assessment, model assignments
  - **Source**: Copy from ALL_SPRINTS_MASTER_PLAN.md Sprint N section and expand with implementation details
  - **Why**: Provides a durable, self-contained record of what was planned for this sprint
  - **Naming Convention**: Uppercase `SPRINT_N_PLAN.md` (e.g., `SPRINT_17_PLAN.md`)

- [ ] **3.2.2.1 Plan-to-Branch-State Verification Gate** (MANDATORY -- Sprint 36 retro IMP-1)
  - **Before committing** `SPRINT_N_PLAN.md`, verify each task in the plan against current branch state. The plan describes work to be done; if any task has already shipped (sprint kickoff commits, prior-session work, or upstream merges), the plan must be corrected.
  - **For each task in the plan**:
    1. **Identify the task's tangible artifact**: file path, function name, config key, doc section, etc.
    2. **Check repo state**: `git log --oneline -20`, `Read` the referenced file, or `Grep` for the acceptance-criteria keyword.
    3. **If the work is already done** (file exists, function has expected body, config key is present, etc.): mark the task as DONE in the plan, attribute to the prior commit (e.g., "Already shipped in 46e7b6d"), and remove from active scope.
    4. **If the plan cites a specific file path or line number** (e.g., "fix mobile-app/.gitignore line 120"), verify the path/line still exists and matches the description. Plans that cite stale line numbers slow execution.
  - **Why**: Sprint 36 escape -- Task 1.3 (`build_windows_args` in dev pubspec) was listed as pending but had already shipped in kickoff commit `46e7b6d`. Sprint 36 plan also cited `mobile-app/.gitignore line 120` for the `*.manifest` rule, but the actual rule was in root `.gitignore` line 120 (PyInstaller legacy). Both surfaced at Phase 4 execution and cost inspection time. Catching them at plan-write time is cheaper.
  - **Cost**: ~30-45 min added to Phase 3.2.2 per sprint.
  - **Enforcement**: A plan that has not been verified against branch state should not be committed. If you find this step skipped at session resume, return to it before any Phase 4 work (same gate as Phase 1).

- [ ] **3.2.2.2 Re-Estimate After Dependency Findings** (MANDATORY -- Sprint 37 retro Imp-7)
  - **Trigger**: 3.2.2.1 produced findings that change task scope. Examples:
    - Task is partially or fully already shipped (subtract that effort from the estimate).
    - Task scaffolding turned out to be already in place from a prior sprint (subtract setup effort).
    - Task target file/function has been refactored or renamed since the master-plan entry was written (re-scope the task).
    - Task depends on an external precondition discovered during 3.2.2.1 (Firebase Console SHA-1, OAuth client setup, vendor config) that must move to "deferred / blocked" with a new owner action item.
  - **Action**: Update the per-task effort line in `SPRINT_N_PLAN.md` BEFORE committing the plan. Each affected task gets a one-line rationale: `Estimate: X-Yh -> A-Bh (Phase 3.2.2.1 found <fact>)`. Update the sprint-total line at the top of the plan.
  - **Why**: Sprint 37 retro Effort Accuracy category found 2-4x over-estimation across BUG-S36-1 / F6 / F52 Phase 1 because the original estimates assumed scaffolding that prior sprints had already shipped. The 3.2.2.1 gate caught the scaffolding state but the plan was committed with stale effort numbers. Re-estimating after gate findings is the corrective step.
  - **Cost**: ~5-15 min per sprint, only fires when 3.2.2.1 produces findings.
  - **Skip condition**: If 3.2.2.1 surfaced no scope-changing findings, this step is a no-op. State that explicitly in the commit message ("Phase 3.2.2.2 N/A -- no Phase 3.2.2.1 findings") so future-you can audit.

- [ ] **3.2.2.3 Estimate in MINUTES from velocity history** (MANDATORY -- Sprint 39 retro S39-IMP-1)
  - **Rule**: Every task estimate is in MINUTES (not hours, no 1-hour floor), matched by step-type against the Estimate Table in `docs/CODING_VELOCITY.md`.
  - **Why**: Sprint 39 Effort Accuracy -- hour-floored estimates ran 4-14x too high; actuals were single-digit minutes. Estimating from recorded medians (not anchors) is the fix Harold asked for ("use data from this sprint to improve").
  - **Action**: for each task, pick the step-type(s) from the CODING_VELOCITY taxonomy and set the estimate from that row's current median/range. If a step-type has no history yet, estimate conservatively in minutes and tag `[no-history]`.
  - **Companion at Phase 7**: record each task's ACTUAL wall-clock in the CODING_VELOCITY Actuals Log on completion, and recompute the Estimate Table medians at the retrospective (Category 3). The loop is: estimate-from-history (here) -> record-actuals (Phase 4-5) -> recompute-medians (Phase 7).
  - **The task clock (F363, Sprint 86; replaces the Sprint 85 retro i7 hand-written start line)**: every Phase 4-5 task is clocked by `scripts/task-clock.py`, which reads the clock itself -- Claude never types a time.
    - Main-session task: `python scripts/task-clock.py start <task>` BEFORE the first edit; `stop <task>` to pause it when switching to another task; `finish <task> --model "<model that ran it>" [--note "<text>"]` at completion. `finish` writes the card's `**Executed-by**` line, the CODING_VELOCITY Coverage Ledger row and `task_status` from the ledger, and prints the end-of-task checklist (each line OK or FAIL).
    - Subagent task: name `Task <N>` (or `Sprint <S> Task <N>`) in the Agent description. When the description names no task, the hook uses the FIRST `Task <N>` in the prompt (Sprint 86 7.7.1 L-1), so a prompt that lists several tasks charges the first one. The `task-clock-gate.py` hook starts the clock at launch and stops it when a foreground agent returns or a background agent's SubagentStop fires. Run `finish` at handback.
    - Ledger: `docs/sprints/SPRINT_<N>_TASK_CLOCK.json`, committed with the sprint. A task's minutes are the union of its segments.
    - **Waits and side work (Sprint 87 retro i11, Harold 2026-12-12)**: `stop <task>` (or `finish`) when a task starts WAITING -- on Harold, on a vendor such as Apple or Google, or overnight -- and `start` it again when work resumes. When you work on task A while task B's clock is open, `start A` too; the clock counts each task's own segments. `finish` prints `WARN segment N ran X h` for any segment longer than 6 hours: correct the record then, while the work is fresh. (Sprint 87: Task 13 recorded 1 min because its analysis ran while Tasks 15-17 were open; Task 12 recorded 131 min across 10 days of waiting on Apple; Tasks 3 and 4 recorded 1004 and 929 min with an overnight idle span.)
    - Gates (Phases 4-5 of an approved plan only): an Edit/Write to a repo file with NO task clock open is BLOCKED (exempt: the plan, the ledger, CODING_VELOCITY.md, DECISION_REGISTER.md, sprint_status.json, git-ignored files); a commit with `Closes #<card>` of an unfinished task, or naming `Task <N>` never started, is BLOCKED; close-out check 3d-3 refuses a card whose Executed-by line does not name the ledger minutes, and "0 min" / "not recorded" unless the line names a register decision `d<n>` accepting the gap. An unreadable ledger or status file BLOCKS ("the check did not run").
    - **The 7.7.1 fix work is clocked too (Sprint 86 retro i6, Harold 2026-11-29)**: the gates above do not cover Phase 7, so this is a step, not a gate. When the 7.7.1 findings are dispositioned, add a no-card task to the plan in the Sprint 86 Task 12 shape: the heading `### Task <N> -- Phase 7.7.1 final review fixes`, a one-line scope, `**Model**:`, `**Executed-by**: (filled at completion)` and `**Est-Effort**: <min-max>m` (`finish` refuses a card with no Executed-by line, and a missing Est-Effort line writes `--` in the velocity row). Run `python scripts/task-clock.py start <N>` before the first fix edit, and `finish <N> --model "<model>"` after the last fix edit and BEFORE the fix commit, so the ledger, plan, CODING_VELOCITY and sprint_status writes go into that commit (close-out 3d-3 reads the working tree, so writes left out of a commit would still pass). The 7.7.1 improvement-review fixes, if any, get a NEW task number (`### Task <N+1> -- Phase 7.7.1 improvement-review fixes`): the clock does not reopen a finished task. (Sprint 86: the 7.7.1 fixes, the largest Phase 7 effort, were "time not recorded".)
    - (Sprint 85: six of sixteen cards closed with "actual minutes not recorded, 0 min logged", and the i7 line written to prevent it was not followed, because nothing ran at the moment the task started.)
  - Companion memory: `feedback_estimating_minutes.md`.

- [ ] **3.3 Branch Management**
  - Check if repository is in a PR branch
  - If yes: Wait for PR approval/merge, then switch to main/develop
  - Create new feature branch: `feature/<YYYYMMDD>_Sprint_<N><optional_suffix>`
  - Example: `feature/20260124_Sprint_2` or `feature/20260124_Sprint_2_Rule_Migration`
  - Switch repository to new branch: `git checkout -b <branch-name>`

- [ ] **3.3.1 Create the sprint PR (DRAFT) immediately after the plan is drafted** (MANDATORY)
  - **When**: as soon as `SPRINT_N_PLAN.md` is **drafted** -- this is BEFORE Phase 3.7 approval. (Do not wait for approval to create the PR.)
  - **[CRITICAL] THE PR STAYS DRAFT THROUGH PHASES 3-7. It is converted to "Ready for Review" at EXACTLY ONE point: the 7.7.5 final gate, after the 7.7.1 final code reviews, the retrospective, the retrospective improvements and the 7.7.1 improvement review are complete.** (Sprint 43 retro IMP-2, Harold 2026-06-25. Harold 2026-10-23, Sprint 80 Q3 = 1, moved the 7.7.1 reviews BEFORE the retrospective; Q4 = 1 the same day kept the PR draft until 7.7.5, because the reviews do not need it ready: **Copilot can be requested by hand on a draft PR** -- standing fact, Harold 2026-10-23.)
    - **NEVER** run `gh pr ready`, nor click "Ready for review" in the GitHub UI, at ANY other step -- not at create, not at plan-approval, not at end-of-dev, not during Phase 6, not for the 7.7.1 reviews, not during the retrospective.
    - **Why this matters (the concrete failure)**: in Sprint 43 the PR was marked "Ready for Review" early (before the plan was even approved), which triggered a **GitHub Copilot review on every subsequent commit** -- dozens of unwanted reviews. That trigger was the repository ruleset's "Automatically request Copilot code review" rule, which was **REMOVED on 2026-10-06** (Harold, Sprint 76 close-out; the ruleset is now "PR Rules (All Branches)"). Copilot no longer reviews on its own; it is requested by hand at 7.7.1. Draft status still matters: it signals work-in-progress, and it still suppresses Copilot if anyone's PERSONAL "Automatic Copilot code review" setting is on (a source the repo cannot turn off -- GitHub: "A pull request can qualify for automatic review from several independent sources: your user settings, repository rulesets, or organization rulesets").
    - **CI runs TWICE per sprint** (Harold, 2026-10-23, Sprint 80 Q6). Draft pushes do not run it: every job in `.github/workflows/ci.yml` skips a draft `pull_request` event (Sprint 62 decision). **Run 1** is started by hand on the draft branch (`gh workflow run ci.yml --ref <sprint-branch>`) at the start of the 7.7.1 improvement review, so failures are fixed before the PR is set ready. **Run 2** fires on `ready_for_review` at the 7.7.5 gate and must be green before the readiness announcement.
    - Every PR-touch step below carries a `[keep DRAFT]` reminder. If you ever find the PR is not in draft before the 7.7.5 gate, set it back to draft (`gh pr ready --undo`) and note it.
  - **THE PR LIFECYCLE** (one PR per sprint, updated at four checkpoints -- Sprint 42 retro, Harold's spec):
    1. **3.3.1 (here)** -- CREATE the PR as a **draft**, body = the drafted sprint plan. **[keep DRAFT -- do not mark ready (see 7.7.1)]**
    2. **3.7 (plan approved)** -- UPDATE the PR body to reflect the **approved** plan (if for some reason the PR does not exist yet, create it now). **[keep DRAFT -- do not mark ready (see 7.7.1)]**
    3. **End of sprint-plan development** (Phase 5, when all planned + manual-validation-feedback dev is complete) -- UPDATE the PR for anything that changed during the sprint (if it does not exist yet, create it). **[keep DRAFT -- do not mark ready (see 7.7.1)]**
    4. **Manual Validation complete (start of Phase 7)** -- **[keep DRAFT]** start BOTH final code reviews on the draft PR (**7.7.1**: Copilot requested by hand + pr-review-toolkit), in the same turn as the retrospective prompt. The findings are fixed and then feed the retrospective; the retrospective improvement commits get ONE 7.7.1 improvement review. THEN at the **7.7.5 final gate** (after manual validation AND both 7.7.1 reviews with every finding dispositioned AND retro AND retro improvements AND the improvement review): set the PR to **"Ready for Review"** (`gh pr ready` -- the draft->ready STATE change; **this is the ONE and ONLY place the PR is marked ready**), confirm CI is green on that HEAD, give a final update if anything needs it (no-op if nothing changed), and **notify Product Owner / Scrum Master ready for final approval** (the human signal). (See Phase 7 steps 7.7.1 and 7.7.5.)
  - **Important**: create a NEW draft PR for each sprint (do not reuse planning/architecture PRs).
  - **How**:
    ```powershell
    git push -u origin feature/YYYYMMDD_Sprint_N
    gh pr create --draft --title "Sprint N: [Title]" --body "Sprint plan: [link or summary]"
    ```
  - **Why draft until the final gate**: the PR is NOT announced "ready for final approval" until the very end (gate #4 above). Draft status signals work-in-progress through coding, manual validation and the retrospective. This replaces the old "convert to ready when Phase 5.2 tests pass" guidance (which announced readiness too early -- before retro and Copilot).
  - **PR Body Template**:
    ```markdown
    ## Sprint N: [Title]

    **Status**: [DRAFT] In Progress

    ### Sprint Plan
    - [ ] Task A: [description]
    - [ ] Task B: [description]
    - [ ] Task C: [description]

    ### GitHub Issues
    - Closes #XX
    - Closes #YY
    - Closes #ZZ

    <!-- ONE keyword per issue. GitHub: "Use full syntax for each issue". "Closes #XX, #YY" closes only #XX (Sprint 80: 18 of 19 cards stayed open after the merge). -->


    ---
    *Draft until the 7.7.5 final gate: final code reviews (Copilot + pr-review-toolkit) and the retrospective run on the draft; then marked ready, CI checked, and the PR announced ready for final approval.*
    ```

- [ ] **3.4 Create GitHub Sprint Cards** (MANDATORY - Never Skip)
  - **CRITICAL**: GitHub issues MUST be created for ALL sprint tasks, even if sprint plan is pre-approved
  - Create one GitHub issue per task (Task A, Task B, Task C, etc.)
  - Use sprint_card.yml template from `.github/ISSUE_TEMPLATE/`
  - Fill in:
    - **Sprint**: Sprint N
    - **Description**: What needs to be done and why
    - **Acceptance Criteria**: Specific, measurable criteria
    - **Model Assignment**: Task breakdown with Haiku/Sonnet/Opus assignments
    - **Complexity Score**: Cognitive load (Low/Medium/High)
  - Apply labels: `sprint`, `card`, `priority:high/medium/low`
  - Link to related issues (dependencies, related features)
  - **Rationale**: GitHub issues provide traceability, can be referenced in commits/PRs, and close automatically when PR merges

- [ ] **3.4.1 Verify Issue Accuracy** (before finalizing sprint cards)
  - For bug/fix issues: Verify the issue still exists (may have been fixed in previous sprint)
  - For test-related issues: Run `flutter test` to confirm current test state
  - For feature issues: Verify feature does not already exist in codebase
  - **If issue is already resolved**: Close the issue, do not include in sprint
  - **If issue description is outdated**: Update description to reflect current state
  - **Rationale**: Prevents wasted effort on already-resolved issues (learned from Sprint 12: Issue #119)

- [ ] **3.5 Verify All Sprint Cards Are OPEN**
  - Before execution, verify all sprint cards exist and are in OPEN state
  - Command: `gh issue list --label sprint --state closed`
  - If any closed cards exist for this sprint: Re-open them
  - Reason: Closed cards block execution (from Sprint 1 learning: Issue #52)
  - Update: Switch all closed sprint cards to OPEN state

- [ ] **3.6 Verify Sprint Readiness**
  - All sprint cards created, linked, and in OPEN state
  - No blocking issues or dependencies unresolved
  - Model assignments reviewed and finalized
  - Acceptance criteria clear, testable, and QUANTIFIABLE (see SPRINT_PLANNING.md Best Practices)
  - **VERIFY**: Sprint plan acceptance criteria match GitHub issue criteria EXACTLY (copy from issues)
  - **VERIFY**: All acceptance criteria are quantifiable and measurable (no subjective terms)
  - Dependencies on previous sprints verified as complete
  - Risk assessments documented for all tasks (even if "Low - maintenance work")
  - Effort estimates included for all tasks (with 20% buffer for manual validation tasks)

- [ ] **3.6.1 Architecture Impact Check** (MANDATORY - Added Sprint 30)
  - **Purpose**: Prevent architecture drift by catching documentation gaps BEFORE sprint approval
  - **Check**: Review planned sprint tasks against documented architecture:
    - `docs/ARCHITECTURE.md` -- Do planned changes affect documented components, patterns, or data flows?
    - `docs/ARSD.md` -- Do planned changes affect architecture requirements or design specifications?
    - `docs/adr/*.md` -- Do planned changes conflict with or extend any ADR decisions?
  - **Determine if sprint scope needs**:
    - New ADR (for new architectural decisions)
    - ADR update (for changes to existing decisions)
    - ARCHITECTURE.md update (for new services, screens, patterns, database tables)
    - ARSD.md update (for requirements or design spec changes)
  - **If updates needed**: Include architecture documentation tasks in the sprint plan
  - **If no impact**: Note "No architecture impact" in sprint plan and proceed
  - **Rationale**: Architecture drift accumulated over Sprints 20-29 because docs were not checked during planning. This step prevents recurrence. (Learned Sprint 30)

- [ ] **3.7 CRITICAL: Plan Approval = Task Execution Pre-Approval**
  - **SUGGESTION**: User may optionally run `/compact` before approving plan to refresh context for execution
    - **When Helpful**: After long planning discussions (>30K tokens used)
    - **Benefits**: Fresh context for Phases 4-7, all plan details preserved in ALL_SPRINTS_MASTER_PLAN.md + GitHub issues
    - **Not Required**: Optional optimization, not mandatory
  - User reviews complete sprint plan (Tasks A, B, C, etc.)
  - User approves Phase 3 sprint plan
  - **Plan Approval = Pre-Approval for ALL Tasks A-Z through Phase 7 (Sprint Review)**
  - Claude should NOT ask for approval on individual tasks
  - Claude should NOT ask before starting each task
  - Claude should work autonomously and continuously until:
    - (a) Blocked/escalated (Criterion 2 in SPRINT_STOPPING_CRITERIA.md)
    - (b) All tasks complete (Criterion 1 in SPRINT_STOPPING_CRITERIA.md)
    - (c) Sprint review requested (Criterion 5 in SPRINT_STOPPING_CRITERIA.md)
    - (d) Code review needed (Phase 7 checkpoint)
  - If user requests mid-sprint changes: Document scope change, get re-approval, resume
  - **Reference**: Approval Gates section below
  - **Additional Reference**: `docs/SPRINT_STOPPING_CRITERIA.md` for when to stop

  **CRITICAL CLARIFICATION - When to Ask vs When to Execute**:

  [OK] **Execute WITHOUT asking** (plan-approved):
  - Implementing tasks exactly as described in sprint plan
  - Making implementation decisions within scope (method signatures, class names, file structure)
  - Refactoring code to support task requirements
  - Adding tests to validate implementation
  - Fixing bugs discovered during task execution
  - Architectural decisions that were implied by task acceptance criteria

  [FAIL] **STOP and ask** (not plan-approved):
  - New requirements not in sprint plan
  - Scope change expanding beyond task definition
  - Blocked on external dependency or missing information
  - Design decision with multiple equally-valid approaches AND task does not specify which

  **Decision Rule**: If task acceptance criteria can be met with this decision, execute it. Only ask if acceptance criteria do not provide enough guidance.

  **Standing Approval Inventory (Sprint 35+)**: Sprint plan approval at Phase 3 grants the following standing authorizations until sprint close. None of these require a per-occurrence permission prompt.

  **[OK] Plan-approved actions (execute without asking)**:
  - All file edits implementing approved tasks
  - `git add` / `git commit` (single logical commits per task or task batch)
  - `git push` to the sprint feature branch (`feature/YYYYMMDD_Sprint_N`)
  - PR creation against `develop` and PR description / body updates on the sprint PR
  - Build commands: `build-windows.ps1`, `flutter test`, `flutter analyze`, `build-with-secrets.py` (for sprint-relevant build types)
  - Launching the desktop app for manual validation (Phase 5.3)
  - WinWright MCP interactions per the conditional + state-restoration rule (`docs/TESTING_STRATEGY.md` Desktop E2E section)
  - SQLite reads against the dev DB for diagnostic purposes
  - Sprint doc updates: `CHANGELOG.md`, `docs/sprints/SPRINT_N_PLAN.md`, `docs/sprints/SPRINT_N_RETROSPECTIVE.md`, `docs/sprints/SPRINT_N_SUMMARY.md`, `docs/ALL_SPRINTS_MASTER_PLAN.md`
  - GitHub issue creation for backlog items / bugs surfaced by sprint work (BUG-S##-#, F## entries)
  - Memory file writes under `.claude/memory/` per the auto-memory protocol
  - `gh pr view`, `gh issue view`, `gh issue list`, `gh pr list` (read-only GitHub CLI)

  **[FAIL] Always-confirm actions (ask each time, regardless of plan approval)**:
  - `git push --force` or `git push --force-with-lease`
  - `git reset --hard`, `git checkout --` against tracked files, `git branch -D`
  - Branch deletion (local or remote)
  - `git rebase -i` or any interactive git command
  - SQLite `DELETE` / `UPDATE` against the dev DB (Sprint 35 used this for cleanup; should have asked first)
  - Modifications to secrets files (`secrets.dev.json`, `secrets.prod.json`, `google-services.json`)
  - `flutter pub upgrade` or any dependency version change not explicitly in the plan
  - `git push` to `develop` or `main` (only Harold pushes to these)
  - Creating a PR against `main` (Claude PRs target `develop` only -- per CLAUDE.md branch policy)
  - Hooks: `--no-verify`, `--no-gpg-sign`, or any commit/push that bypasses configured hooks
  - Any action against shared infrastructure (CI configs, GitHub Actions workflows) outside the sprint plan

  **Rationale**: Per Sprint 35 retro Process Issues, Opus 4.7 has a higher tendency to confirm before visible/persistent actions than prior models. This inventory makes the autonomy boundary explicit: if the action is in the [OK] list, execute it; if it's in the [FAIL] list, confirm. Anything not enumerated falls back to the Decision Rule above.

- [ ] **3.7.0 Create GitHub issue cards for the approved plan -- FIRST action after approval, before touching any task's first file** (MANDATORY, Sprint 55 retro IMP-1)
  - **When**: in the SAME turn as acknowledging "plan approved" -- before Phase 3.7.1's PR update, and before any code/doc/test file for Task A is opened or edited.
  - **Why this exists**: `require-sprint-cards.py` blocks the FIRST commit attempt if cards are missing, but a blocking hook is a downstream catch, not a prevention -- Sprint 55 discovered this the hard way when the hook fired only after all 3 approved tasks were ALREADY fully implemented (code, tests, docs all written), forcing a retroactive backfill of cards #305-#307 that describe work already done rather than work about to be done. This is the SECOND recurrence of this exact failure class (Sprint 52 retro IMP-2/IMP-6 built the hook for the first one). A branch that already exists from a Phase 6.6 carry-forward is the classic trigger -- it feels like execution is already underway, so the explicit Phase 3 sequence (3.3.1 draft PR -> 3.4 cards -> ... -> 3.7 approval) gets skipped or walked out of order.
  - **Action**: for every task in the approved plan, `gh issue create` per Phase 3.4's template (sprint_card.yml fields, `sprint` label), then record every issue number in `.claude/sprint_status.json` `github_issues` immediately -- do not wait for a later checklist pass.
  - **If Phase 3.4 already ran normally** (cards created before 3.7 approval, the standard-flow case): this step is a no-op verification -- confirm the cards exist and are open, do not create duplicates.
  - Do NOT proceed to 3.7.1 or any Phase 4 task work until this step's cards exist.

- [ ] **3.7.0b Bump the version -- FIRST thing, so testers can tell this build from production** (MANDATORY, F190, Sprint 66)
  - **When**: same turn as plan approval, alongside 3.7.0's card creation.
  - **Why this exists (Harold, 2026-09-07)**: if production is at n.n.n and the dev build contains changes, a tester has NO WAY to tell the two apart unless the version moves. The bump used to happen at Store-release Step 1 -- the very END -- so for an entire sprint the dev build reported the SAME version as production. That is backwards: the window where the distinction matters most is while the changes are being tested. Sprint 66 MV produced the symptom -- Harold saw "0.13.0 [DEV] while production is showing 0.14.0" and reasonably asked whether the repo was wrong.
  - **Which digit**: if the approved plan contains a `feat`, bump MINOR (reset PATCH to 0). Otherwise bump PATCH. **When in doubt, take PATCH** -- a bump later found to be the wrong KIND is cheap to correct at 7.7; a MISSING bump is invisible until a tester is already confused.
  - **Action**: update BOTH `version:` and `msix_config.msix_version` in `mobile-app/pubspec.yaml`, then run `flutter test test/policy/version_consistency_test.dart` -- that gate asserts every version literal in `lib/`, `windows/runner/` and `scripts/` matches pubspec, so it is what proves the bump was complete rather than partial.
  - **Action (same commit)**: write PROVISIONAL per-store notes `docs/store-assets/RELEASE_NOTES_<new version>_windows.md` and `_play.md` (shape: the previous version's files; re-derived at Phase 8.3 per `STORE_RELEASE_PROCESS.md` Step 1b), and move "Last uploaded to Play" in `STORE_VERSION_STATUS.md` if an upload was reported. Then run `flutter test test/policy/version_consistency_test.dart test/policy/dev_version_ahead_test.dart test/policy/release_notes_test.dart` -- all three are version-bump gates. (Sprint 79: the notes were skipped because this step did not name them, and `release_notes_test` fired only in the full suite, an hour later.)
  - **Verified by**: `test/policy/dev_version_ahead_test.dart` (F190) asserts the dev version is STRICTLY GREATER than the last released version in CHANGELOG.md -- the invariant "a tester can tell", expressed mechanically instead of remembered.
  - Re-verified at **7.7** (below) once retrospective improvements have landed, and again at Store-release Step 1 as a last cheap check.

- [ ] **3.7.1 Update the PR to the APPROVED plan** (PR lifecycle checkpoint #2 -- Sprint 42, Harold's spec)
  - **When**: immediately after Phase 3.7 approval ("plan approved").
  - **Action**: update the draft PR body (created at 3.3.1) to reflect the **approved** sprint plan -- final task list, scope, issues (reference the Phase 3.7.0 issue numbers). (If the PR does not exist yet -- e.g. 3.3.1 was skipped -- create it now as a draft.)
  - Keep the PR in DRAFT; it is not marked ready until the Phase 7 final-update gate.

**[CHECKPOINT]** Before proceeding to Phase 4, re-read Phase 4 items in `docs/SPRINT_CHECKLIST.md`.

---

### **Phase 4: Sprint Execution (Development)**

- [ ] **4.1 Start Task Execution**
  - Assign tasks to appropriate Claude Code models
  - Haiku starts with straightforward tasks
  - Sonnet available for escalation if needed
  - Opus available for complex issues
  - **Track every approved task in the harness task list** (TaskCreate at Phase 3.7 approval; TaskUpdate as statuses change) so the not-done inventory is mechanical, not recalled (Sprint 49 retro IMP-1).
  - **Record "Executed-by" per task at completion** (Sprint 49 retro IMP-3): the model that actually executed vs the plan's assignment, with a one-line why on any deviation. Delegate genuinely mechanical tasks to cheaper-tier subagents when not tightly coupled to in-flight context. Every delegated prompt carries the Progress and restart block (F317).
  - **Recorded justification when NOT completed by the planned model** [WARNING] MANDATORY (Sprint 50 retro IMP-7, Harold 2026-07-26): assignment is cheapest-first at plan time, but the session model frequently executes everything (Sprint 50: 10/10 items assigned Haiku/Sonnet, 10/10 executed by the session model). That is ACCEPTABLE -- what is not acceptable is leaving it unexplained. Whenever `Executed-by` differs from the plan's `Model:` assignment, the same line MUST carry a concrete reason, not a restatement. Use one of these shapes:
    - `in-session -- tightly coupled to in-flight context (<what context>)` (e.g. mid-debug state, an open live-DB apply window, a decision just made with Harold)
    - `in-session -- delegation round-trip exceeds the task itself (<N>m task)` (genuinely mechanical but sub-round-trip work)
    - `escalated -- scope grew beyond the assignment (<what changed>)` (e.g. Sprint 50 F123: assigned Sonnet as a display fix, became a 350-row live data repair)
    - `delegated to <tier> -- <why it was safely separable>` (the assignment held or moved DOWN a tier)
  - **Retro linkage**: Category 5 (Model Assignments) reads these lines. A sprint where every task says "in-session" with no distinguishing reason is a signal that the assignment step has become ritual -- surface that in the retrospective rather than letting it pass silently.

- [ ] **4.1.0 ANTI-STOP TASK-INVENTORY RULE** [WARNING] MANDATORY (Sprint 49 retro IMP-1 -- Harold Category 1)
  - **A batch-completion commit/report is a narration beat, NOT a stopping point.** Before ending ANY turn mid-sprint: enumerate every approved task and its status. If any task is not DONE and not blocked by a specifically NAMED `SPRINT_STOPPING_CRITERIA.md` criterion (1-9), the turn CONTINUES with the next executable task.
  - **A blocked SUB-STEP blocks only itself**: name the criterion, park that sub-step, and continue every other executable task. (Sprint 49 escape: "Criterion 2: blocked on Harold" was declared for a DB-apply sub-step while four whole approved tasks sat executable -- Harold returned to an incomplete sprint.)
  - The stop test: "Is every approved task DONE, or does a numbered criterion apply to EACH remaining one?" If no -> continue.

- [ ] **4.1.1 Review Architecture Guidance** (For Complex Tasks)
  - For tasks involving new components or architectural changes:
    - Read `docs/ARCHITECTURE.md` for system design patterns
    - Follow existing architectural principles
    - Document significant deviations in PR description

- [ ] **4.1.2 Review Performance Benchmarks** (For Performance-Sensitive Tasks)
  - For tasks affecting performance (database, scanning, UI rendering):
    - Read `docs/PERFORMANCE_BENCHMARKS.md` for baseline metrics
    - Benchmark before and after changes
    - Document performance impact in PR description

- [ ] **4.2 Testing Cycle (Per Task)**
  - **Compile**: Build the code
    - Command: `flutter build windows` or `flutter build apk` (as needed)
  - **Run Tests**: the changed files' tests and the tests that import the changed files, plus the high risk tier
    (Sprint 85 q4 and q6, F350 R-4 and R-6: `python scripts/test-inventory.py --out <file>` lists each test's
    `tier`; the high tier is high impact AND 40 or more commits in 60 days). A change to a shared file (a widely
    imported model, `main.dart`, a provider) runs the full suite. Policy tests are fast and run on every change.
    Phase 5.2 then confirms rather than discovers; CI keeps the full suite.
    - Command: `flutter test <the files above>`
    - Expected: All tests pass
    - **Strategic Test Runs** (Efficiency Tip): Only run tests AFTER fixing identified issue, not speculatively during investigation
      - Example: Run analyzer -> identify 5 warnings -> fix all 5 -> THEN run tests (not after each fix)
      - Saves time and reduces context switching
  - **Code Analysis**: Check for issues
    - Command: `flutter analyze`
    - Expected: Zero errors, acceptable warnings
    - **Batch Similar Operations** (Efficiency Tip): Collect all warnings of same type first, then fix in one pass
      - Example: Collect all "unused import" warnings -> fix all imports in one commit
      - Example: Collect all "unused field" warnings -> remove all unused fields in one commit
      - Reduces context switching and ensures consistency
  - **Fix Bugs**: Address any failures
    - Fix code issues
    - Update or add tests as needed
  - **Repeat**: Re-run compile/test cycle until all pass

- [ ] **4.2.1 Create Test Files**
  - For each new feature, create corresponding test file
  - Unit tests: `test/unit/<feature>_test.dart`
  - Integration tests: `test/integration/<feature>_integration_test.dart`
  - Widget tests: `test/widgets/<screen>_test.dart`
  - Minimum coverage: 80% for new code

- [ ] **4.3 Commit During Development**
  - Make focused commits per logical change
  - Commit messages should reference related GitHub issues
  - Format: `<type>: <description> (Issue #N)`
  - Example: `feat: Implement RuleDatabaseStore (Issue #56)`
  - **IMPORTANT: Commit after each task completes** (do not batch all commits to sprint end)
    - Provides intermediate save points for rollback
    - Enables better traceability of when changes were made
    - Smaller commits are easier to review
    - Reduces risk of losing work
  - **Push to remote at least once per session** to backup work
  - **Rationale**: Learned from Sprint 12 - all commits at end creates risk and reduces traceability

- [ ] **4.4 Track Progress**
  - Update GitHub issue comments with task progress
  - Note blockers immediately
  - Document decisions made during implementation
  - **Record actual time spent** (estimate vs. actual):
    - Note start time for each task
    - Note end time for each task
    - Calculate actual duration
    - Compare to estimated duration for calibration
    - Track Claude Code effort time (visible in usage stats)
  - **Document Risk Mitigations**:
    - For each task with Medium or High risk, note mitigation actions taken
    - Example: "Task B risk mitigation: Reviewed API design, validated with existing patterns"
    - Example: "Task C risk mitigation: Benchmarked performance before changes (baseline: 45ms avg)"
  - **Narrate Investigations**:
    - When running diagnostic commands (analyze, tests), explain what you are checking and why
    - Share findings immediately rather than silently making fixes
    - Example: "I'm checking git status to see which files are tracked... Interesting - the lib/ files are not showing up."
  - **Mid-Sprint Checkpoints**:
    - After ~50% task completion, offer brief summary of progress
    - Do NOT ask questions unless critical design or execution clarifications are essential
    - Example: "Completed Tasks A-B (3/5 tasks). Task C in progress. ETA: 1h remaining."
    - Keep user informed without interrupting flow

**[CHECKPOINT]** Before proceeding to Phase 5, re-read Phase 5 items in `docs/SPRINT_CHECKLIST.md`.

---

### **Phase 5: Code Review & Testing**

- [ ] **5.1 Local Code Review**
  - Review all changes for quality and correctness
  - Verify code follows project patterns
  - Check test coverage is adequate
  - Ensure documentation is updated

- [ ] **5.1.1 Automated Code Review -- REMOVED from Phase 5 (Harold, 2026-10-06). DO NOT RUN IT HERE.**
  - **It now runs at Phase 7.7.1**, after the retrospective improvements, together with the Copilot review, on the final sprint diff. The procedure below (agents, related-patterns grep, test-assertion sibling sweep, two-phase cross-cutting review) is what 7.7.1 applies. No 5.1.1 marker is required before Manual Validation any more (the `sprint-auto-advance.py` F193 gate and `verify-closeout-complete.py` 3d no longer look for it).
  - **Purpose**: Second-pass review by specialized agents catches issues that implementation-mode thinking can miss (convention adherence, subtle bugs, missing tests, silent failures, type design issues)
  - **Required agent**: `pr-review-toolkit:code-reviewer`
    - Runs on current sprint's git diff vs develop
    - Produces categorized findings (HIGH / MEDIUM / LOW)
  - **Optional agents** (run if sprint scope suggests):
    - `pr-review-toolkit:silent-failure-hunter` - when sprint includes error handling, catch blocks, or fallback logic
    - `pr-review-toolkit:comment-analyzer` - when sprint adds significant comments or docstrings
    - `pr-review-toolkit:type-design-analyzer` - when sprint introduces or refactors types
    - `pr-review-toolkit:pr-test-analyzer` - when sprint adds new functionality (test coverage analysis)
  - **Process**:
    1. Run `pr-review-toolkit:code-reviewer` agent with git diff as input (the prompt carries the Progress and restart block)
    2. **Related-patterns grep (MECHANICAL - always run)**: Instruct the reviewer to grep the codebase for patterns adjacent to the sprint changes. This is not optional -- it catches cross-cutting gaps that look file-scoped during implementation. Examples:
       - If sprint changes logging in file X, grep for similar `_logger.` sites in other files
       - If sprint adds validation in method Y, grep for other call sites that lack the same validation
       - If sprint changes error handling in class Z, grep for other catch blocks that might need the same treatment
       - If sprint redacts sensitive data in file A, grep for other places the same sensitive variable is logged
       - Include findings in the review output tagged as `POTENTIAL_MISS: similar pattern at <file:line>`
    2a. **Test-assertion sibling sweep for structural-data changes (MECHANICAL - run when applicable)**: When a sprint task changes a piece of structural data that tests assert against (seed count, default rule list size, default settings count, bundled YAML row count, schema field count, etc.), grep `test/` for ALL assertions that reference the old value or the data-producing function and verify each was updated. Do not rely on review judgment alone -- this is a 5-minute mechanical check.
       - Trigger: any sprint task that modifies a function whose return value is asserted by tests with a literal expected value (e.g., `expect(x.length, 5)`, `expect(rules.count, 1638)`)
       - Steps: (1) identify the changed data-producer (function, constant, bundled file); (2) `grep -rn "<producer-name>" test/`; (3) for each match, verify the literal expected value still holds; (4) if the change is structural (count, size, shape), prefer `greaterThan(N)` / `lessThan(N)` assertions over exact literals to make future structural changes non-breaking
       - Why: Sprint 34 F73 changed bundled YAML from 5 monolithic blobs to 1638 individual rows. Three of four sibling assertions in `default_rule_set_service_test.dart` were updated to `greaterThan(100)`; the fourth at line 422 was missed because the reviewer focused on the diff, not on every sibling. Result: post-merge develop test suite went red. Sprint 35 BUG-S34-1 fix.
       - Does not apply to: bug fixes that don't change data shape, refactors with no data change, doc-only updates
    3. **Two-phase review for cross-cutting policies (CONDITIONAL)**: When the sprint delivers a codebase-wide policy (not just a file-scoped change), run the code reviewer a second time with a feature-sweep prompt:
       - Applies when: feature is a cross-cutting policy (logging redaction, error handling pattern, input validation rule, accessibility attribute, etc.)
       - Does not apply when: feature is a single-screen UI change, a single-service implementation, or a bug fix
       - Prompt the reviewer: "The sprint applied <policy> in <files>. Search all of `lib/` for places where the same policy should apply but does not. Produce a list of gaps to fix or backlog."
       - Fix gaps that are <15 min each; backlog larger ones
    4. Address HIGH / CRITICAL findings before PR creation (fix or document why not)
    5. MEDIUM / LOW findings: fix if quick (<15 min), otherwise add to backlog
    6. Record findings and disposition in sprint retrospective
  - **Model**: Requires Fable/Opus (top tier; review analysis -- see SPRINT_PLANNING.md "Activities Requiring Fable/Opus")
  - **Learning (Sprint 32)**: Code reviewer focused on sprint diff missed SEC-17 gaps in adjacent files (background scan worker, UI screens). User manual validation of logs surfaced the gap. Step 2 (mechanical grep) and step 3 (two-phase review) were added to prevent recurrence.

- [ ] **5.1.2 Pre-PR Self-Review Checklist -- the seven recurring review-finding classes** (F-PRECHECK, Sprint 49 -- MANDATORY)
  - **Purpose**: catch the finding classes that external review (Copilot) has surfaced repeatedly across sprints (23 comments over 6 rounds in Sprint 46; 4 real findings in Sprint 47; the F119 family) BEFORE the PR exists. Each class has a concrete detection ACTION -- run it against the sprint diff, do not just read the list.
  - **The seven classes + detection actions**:
    1. **Mirror/parallel-site sync**: did the diff touch one of a known twin pair? (Dart gate + its Python CLI mirror; manual + background scan paths; two call sites of one helper; dev + prod worktree configs; **local Windows host + CI Linux host**.) ACTION: for each changed file, name its sibling and `grep` it for the same change; update or state why not. (Sprint 47: `check-version-consistency.py` header claimed a sweep its `$dirs` did not do.)
       - **Platform-gated widgets are a parallel-site pair (Sprint 50 retro IMP-3)**: the local suite runs on Windows, CI runs on `ubuntu-latest`. Any assertion about a widget behind `if (Platform.isWindows)` (or any other `Platform.is*` gate) MUST be platform-aware -- `expect(finder, Platform.isWindows ? findsOneWidget : findsNothing)` -- or it passes locally and fails CI. ACTION: after writing a widget test, grep the widget's build site for `Platform.is` and make the expectation match. (Sprint 50: the MT-3 entry-point assertion passed on Windows and failed the ubuntu job; caught at the Phase 6.1.1 gate, fixed in `3405a40`.)
       - **Call it, do not copy it (Sprint 83 retro IMP-1)**: ACTION: for each card's "Existing code reused" line, `grep` the named function or constant and confirm the new code CALLS it. Then search the diff for code the card did not foresee: a new caller of an existing user action, a new list of ids, platforms or keys, a new regex shape. For each, name the existing code and change the new code to call it, or write why none exists. (Sprint 83: three 7.7.1 findings were copies that drifted -- "Turn on" from the account list, the IMAP id list, the safe-sender pattern.)
       - **Nested forms of a shape (Sprint 84 retro i6)**: a search for a code shape (for example `Center` around `Column`) also finds it with wrappers between the two (`Center(child: Padding(child: Column(`). ACTION: search the outer and inner names with any text between them, multiline (Grep `Center\([\s\S]{0,300}?Column\(` with `multiline: true`), and read each hit. Not gated; the 7.7.1 review is the backstop. (Sprint 84: the 5.1.2 search found 4 empty states; the 7.7.1 review found 6 more (CR L2), now in F353.)
    2. **Helper wired into the PRODUCTION path**: does a new/changed resolver or helper actually get CALLED by the runtime path, not just the settings/display path? ACTION: `grep -rn "<helperName>" lib/` and confirm at least one call site is on the scan/runtime path. (Sprint 47: `getEffectiveFolders` was display-only; scans still used the raw getter.)
    3. **Doc-comment-vs-code drift**: did a changed default/behavior leave a stale doc comment? ACTION: for every changed constant/default, read the doc comment ABOVE it and any comment that names its value. (Sprint 47: `defaultLiveScanDebugCsv` comment said `false` after the value became `true`.)
       - **User-visible text traced to code, with evidence (Sprint 85 retro i2; Sprint 84 i1 re-proposed)**: ACTION: list every CHANGELOG line added this sprint (`git diff origin/develop...HEAD -- CHANGELOG.md`) and the Help page (`mobile-app/assets/content/`) of every screen whose code changed. Re-read each of those Help pages in full. For every behavior claim in them, write `<claim>: <file:line>` in the 5.1.2 record (the F-PRECHECK section of the PR description, see the Dogfood rule below); a claim with no file:line is a finding: fix the code, or fix the text in the same commit. (Sprint 85 7.7.1 class D: the CHANGELOG said the app "opens on" the default account, which it does not (ADR-0052); the Help page still said "swipe to delete" for a trash-can icon. Recurred in Sprints 81-85; the CLAUDE.md rule from Sprint 74 IMP-2 existed but left no trace.)
       - **Old name and old behavior search, repo-wide (Sprint 86 retro i4, Harold 2026-11-29)**: ACTION: for every file the sprint ported, renamed or removed, and every behavior a card changed, search `*.md`, code comments and console or help text across the repo (not only the files the card names) for the old name and for words that describe the old behavior. Record one line per term in the 5.1.2 record, naming the search that ran (the 5.4 `Swept:` format): `<term>: grep -rn '<pattern>' <paths> -> N hits (fixed: file:line, ...) | 0 hits`. When nothing applies, write the line anyway: `Old name/behavior search: N/A -- no file ported, renamed or removed, no behavior changed`, so a skipped search does not look like an empty one. Not gated; the 7.7.1 review is the backstop. This extends the card's "Old name search" line (old NAMES, whole repo, at task completion) to old-BEHAVIOR wording, and runs it again on the whole sprint diff at 5.1.2. (Sprint 86 7.7.1 class D, 6 findings: L-3 `DIAGNOSTIC_CHECKLIST.md` setup lines after the Task 3 ports, L11 export-tokens console text naming Credential Manager, L-1 agent clocking in CLAUDE.md and this workflow, L-2 and L8 doc comments, L-4. Same class in Sprints 84 and 85.)
    4. **Fragile input parsing**: does new parsing split on a positional delimiter where the input format varies? ACTION: list each new `split`/`indexOf`/`substring` on user- or id-shaped input; prefer domain/content matching. (Sprint 47: accountId dash-split broke on dashed local-parts.)
    5. **API scope matches caller intent**: does an API call operate on a broader scope than the caller assumes (mailbox-wide vs folder; all-accounts vs account)? ACTION: for each new external/API call, state its scope in one sentence and check the caller wants exactly that. (Sprint 37: `history.list` was mailbox-wide; Sprint 46: test-scan scoped all accounts.)
    6. **Silent failure**: does any new `catch` swallow, empty, or DELETE on error instead of reporting? ACTION: read every catch block in the diff; each must log at `Logger.w()`+ AND must not convert an unreadable input into a destructive classification. (Sprint 46/49 BUG-DECODE: a decode failure classified a rule as deletable.) **Then ask, for every catch and every skip (Sprint 81 retro IMP-1): where does the USER learn of this?** "The diagnostic log" or "the console" is a finding, unless the card states the user need not know. (Sprint 81: six 7.7.1 findings were failures or skips that reached only the log, after 5.1.2 had reported the class.) **That exception does not apply to a failure that changes what the user sees (Sprint 85 retro i3)**: an empty or short list, a missing account, a setting that does not stay, a count that is wrong. Such a failure shows its reason on that screen; write the screen and the exact text in the 5.1.2 record (the F-PRECHECK section of the PR description). "Need not know" is allowed only for a failure with no visible effect. (Sprint 85: a failed F354 copy showed an empty DEV account list with no reason; the 5.1.2 fix used the exception and sent the reason to the opt-in log only, and 7.7.1 found it again as SF M4 / CR M-1.) **For every script, hook and tool in the diff (Sprint 83 retro IMP-3), ask: what does it print, and what exit code does it return, when its input matched nothing, the call it made did nothing, or the thing it runs crashed?** A crash or a no-op is never reported as success; every verdict mapping has a default branch that reports an error (model: `scripts/test-hook.py`, which exits 1 when the hook it runs crashes). (Sprint 83: five 7.7.1 findings were tools reporting success when they did nothing.)
       - **Every language in the diff, by a listed search (Sprint 82 retro IMP-1)**: reading the Dart catches is not enough. Run this search over the sprint's changed files of EVERY type (`.dart`, `.ps1`, `.py`, `.cpp`, `.h`, `.kt`, `.swift`, `.yml`, `.sh`) and answer each hit in the card as "the user learns of it from <screen and text>" or "need not know, because <reason>": `git diff --name-only origin/develop...HEAD` then, on those files, the Grep pattern `catch\b|SilentlyContinue|2>\s*\$null|2>/dev/null|\|\|\s*true|continue-on-error|except\b|-ErrorAction\s+Ignore|RegSetKeyValue|RegCreateKey|CoRegister|HRESULT|LSTATUS`. A Win32 or COM call whose return value is not read counts as a hit. (Sprint 82: four of the six class-A findings were in PowerShell and C++ -- a registry write result ignored, a process listing that failed quietly -- which the Dart-only reading did not reach.)
    7. **A test's "does NOT catch" note against a promise (Sprint 82 retro IMP-2)**: ACTION: list every "what this test does NOT catch" note written this sprint (`git diff origin/develop...HEAD -- '*test*'`, search `NOT catch`). Compare each with the card's ACs, its ARCHITECTURE row and its CHANGELOG line. A note that names a behavior those texts PROMISE is a finding: fix the gap, or narrow the promise in the same commit. A named gap is a finding, not a disclaimer. (Sprint 82: the F314 test header named "a failed store still moves the cursor" while the doc comment, ARCHITECTURE row and release notes promised "results stored first"; 7.7.1 H-1.)
       - **The test NAME against its checks (Sprint 83 retro IMP-1)**: ACTION: for every new or renamed test, read its name as a claim and point to the `expect` that proves each word of it. A word with no check is a finding: add the check, or shorten the name. A test anchored on a comment or other text that does not run is a finding too. (Sprint 83: 3 7.7.1 findings were test names that claimed more than the test asserts, e.g. a sender-shape half no check covered, and a layout test anchored on a comment.)
  - **Findings are FIXED here, under the 7.7.1 rule (Sprint 85 retro i1)**: a 5.1.2 finding is fixed without asking, prevention first, with the Sprint 73 sibling grep -- unless it is decision-class or needs 4+ code files or 600+ lines (tests, fixtures and docs do not count). Do not record "Not fixed, LOW" as a disposition. A finding left unfixed for one of those reasons becomes a numbered question to Harold at the Manual Validation handover, with its evidence and options, and is recorded in the plan's Manual Validation section as `5.1.2 open findings: <id, file:line, question number> / none` (Harold's answer is written beside it). The line is written even when it is `none`. (Sprint 85: 5.1.2 recorded three silent-failure findings as "Not fixed, LOW"; 7.7.1 found the same class in the same files (`test-inventory.py`, MEDIUM M3), and two were still open until 48160d51.)
  - **Dogfood rule**: record in the PR description that the checklist ran and what it caught (or "clean"). Record the commit it ran at, `precheck-head: <hash>`, in the same place and in the plan's 5.1.2 evidence line (like `sweep-head`), so 5.4 can list the code added after it (Sprint 86 improvement review F3). Neither this label nor the 5.4 `Own-diff check` label starts with `5.1.2`: a plan bullet that does would satisfy the F193 5.1.2 evidence pattern in `sprint-auto-advance.py` while the real marker is still PENDING (Sprint 70 IMP-4 shape; improvement review L2). A checklist that is not exercised is decoration.
  - **Cross-reference**: `.github/copilot-instructions.md` "Cross-Cutting Pattern Sweep" asks Copilot to look for the same classes -- this step exists so WE find them first.

- [ ] **5.1.5 WinWright UI Test Sweep** (Sprint 38 retro - MANDATORY)
  - **Purpose**: Catch UI regressions BEFORE Phase 5.3 manual validation. Sprint 38 had 6+ rounds of post-Phase-5.3 manual UI fixes that WinWright coverage would have caught earlier.
  - **Trigger**: ALWAYS run this phase before proceeding to Phase 5.2. This supersedes the prior per-sprint conditional policy in `feedback_winwright_policy.md`.
  - **Steps**:
    1. Identify existing WinWright scripts under `mobile-app/test/winwright/` (or wherever the project stores them).
    2. For each script that exercises a screen touched by sprint work, update the script for any selector/title/structure changes.
    3. Run each updated script via `C:\Tools\WinWright\Civyk.WinWright.Mcp.exe run <script.json>`.
    4. Fix any breaks IN-SPRINT if the cause is sprint code; document as a known regression and add a backlog item if the cause is unrelated.
    5. For new screens / new flows added by the sprint that have NO existing script, add one of these to the Sprint N+1 carry-in list: "Add WinWright coverage for [screen/flow]".
    6. State restoration: every script must restore all state it modifies (Sprint 37 retro policy, retained).
  - **Exit criteria**: All WinWright scripts that exercise sprint-touched UI are green, OR a backlog entry is filed for any unfixable regressions.
  - **ARTIFACT (Sprint 59 retro IMP-5; extended Sprint 62 retro IMP-2)**: record in the sprint
    plan's completion notes the sweep's date, script count, pass/fail summary, AND the commit
    the sweep ran at as a `sweep-head: <hash>` line. Close-out (the
    `verify-closeout-complete` hook, check 3e) verifies no `mobile-app/lib/ui` commit is
    newer than the recorded hash -- if one is, the sweep proved an OLDER UI and must re-run.
    This is the check that would have caught Sprint 61 shipping F169 (account chips ->
    dropdown) with every script selector left silently rotten.
  - **If no WinWright scripts exist for the sprint's UI surface**: that itself is a finding -- add a Sprint N+1 carry-in for the missing coverage and document in the retrospective.

- [ ] **5.1.6 Runtime Launch Gate -- ONE launch per sprint** (Sprint 64 retro IMP-6)
  - **Purpose**: some Android configuration is parsed only by the OS AT RUNTIME, so it can pass
    every static gate and still crash the app at startup. Sprint 64 SEC-4:
    `network_security_config.xml` had a `domain-config` ROOT, which is well-formed XML, passed
    AAPT, and passed its own policy gate -- and the app died at launch with "Failed to parse XML
    configuration from network_security_config". No test in the suite could have caught it.
  - **Trigger (CONDITIONAL -- this gate is deliberately cheap)**: run it ONCE per sprint, only if
    the sprint touched any of: `android/app/src/main/res/xml/**`, `AndroidManifest.xml`,
    `build.gradle.kts` (buildTypes/signing/minify), or ProGuard/R8 rules. Skip entirely if none
    were touched, and record `N/A -- no Android config touched`.
  - **Efficiency rule (Harold, 2026-09-03)**: this is ONE integration-style launch immediately
    before Phase 5.3 Manual Validation -- NOT a per-change check and NOT a per-commit check.
    It is time- and token-expensive, so it runs on the FINAL build of the sprint, where it
    covers every config change at once.
  - **Steps** (about 2 minutes):
    1. Install the sprint's final release build on the emulator.
    2. `adb logcat -c`, launch the activity, wait 10 seconds.
    3. `adb shell pidof <package>` -- a live pid after 10s is the pass condition.
    4. `grep -cE "FATAL EXCEPTION|AndroidRuntime: "` the logcat -- must be 0.
  - **Exit criteria**: pid alive at 10s AND zero FATAL lines, recorded in the sprint plan as a
    one-line result. A dead pid with zero app log lines is the signature of a runtime config
    parse failure -- read the SYSTEM logcat lines, not the app's.

- [ ] **5.1.9 Manual Validation rehearsal** (MANDATORY from Sprint 78; Sprint 77 retro IMP-1, Harold 2026-10-08:
  *"it is more important that you have fully tested how it works before manual validation - including the Manual Validation example you would like me to run - they should Never (with very few and infrequent occurances) fail - this is prevention at the earliest possible step."* ... *"UI steps via flutter tests instead of winwright. Winwright if necessary, but should be done in the same set as any other Winwright tests - minimizing the laptop takeover time."*)
  - **Rule**: before Manual Validation is handed over, Claude runs EVERY Manual Validation step it will give Harold,
    exactly as written, on the build Harold will use, and confirms the step's expected result. A handed-over step should
    never fail. A failed step during MV is a rehearsal miss, not a normal validation round.
  - **How, cheapest first**:
    1. **UI steps through Flutter tests** (widget tests, or `integration_test` on Windows when a real engine is needed):
       the test performs the step's taps and entries and asserts what the step tells Harold he will see. These
       run headless or in-engine, with no mouse, keyboard or screen takeover. Keep the test when it guards a
       sprint change; otherwise it can live in `test/scratch/`.
    2. **Data, scanner and IMAP steps** through the local test servers (`scripts/start-test-imap-servers.py`),
       database queries on a COPY of the dev DB, and the diagnostic log.
    3. **WinWright ONLY when a Flutter test cannot prove the step** (the real Windows window, tray, notifications,
       native dialogs). Those rehearsal steps run in the SAME session as the 5.1.5 sweep, so the laptop is taken
       over once.
  - **Preconditions**: the rehearsal sets up the same preconditions the step states (which setting is on, the scan
    range, whether a backlog cursor exists, which account, app open or closed). A step whose preconditions cannot be
    reproduced is rewritten until they can.
  - **Facts in a step** (Sprint 79 retro IMP-1): every number, interval, path, name or count a step STATES is read
    from the live system during the rehearsal, not from memory, the plan or an earlier message, and the `Rehearsed:`
    line names where each was read (for example `interval PT5M: Get-ScheduledTask`, `count 119: dev-DB copy`).
    Rehearsing the behavior does not check the text around it. (Sprint 79: the MV-1 step said the DEV tasks run
    every 20 minutes; their trigger had read PT5M since 10-12, and the toast rehearsal passed without reading it.)
  - **Steps Claude cannot rehearse** (phone-only behavior, a real provider account Claude cannot reach): say so in
    the step, and name the closest rehearsal that was done (emulator, test server).
  - **Every step names the code it reaches (Sprint 87 retro i12, Harold 2026-12-12)**: each MV step, INCLUDING one
    marked not rehearsable, carries `Reaches: <file:line> on <platform>`, the code that produces the result the step
    tells Harold to expect, on the platform the step runs on. A step whose result has no code on that platform is
    removed or rewritten before handover. Not gated. (Sprint 87: MV-4 step 8 asked for a notification permission
    prompt on the iPad; the iPhone build has no notification code, so the step could not pass, and because it was
    "not rehearsable" it was never traced. Extends Sprint 75 retro IMP-5, trace every MV step.)
    - **Check the preconditions Claude can read (Sprint 85 retro i6)**: list the step's preconditions and check each
      one Claude can read before handover: the starting screen is named in the step and reached in the DEV build;
      any data the step needs is still inside its retention window (the row's date against the history window, the
      log against its rotation); the needed setting state. Record each as `Precondition: <what>: <how checked>` in that MV step in the plan, under its `Rehearsed:` line. Not gated; the 7.7.1 review is the backstop.
      (Sprint 85: MV-1(a) did not name its starting screen, so Harold got the picker; MV-4 asked for a Scan History
      row that had already aged out of the Fold's history. Each cost a validation round.)
  - **Native OS surfaces are rehearsed by looking** (Sprint 80 retro IMP-1): for a step whose expected result is a
    tray icon or menu, a window, a notification or toast, or a native dialog, the `Rehearsed:` line names the
    OBSERVATION: the UI Automation element found, or the screenshot path. A test, an unchanged code block or a
    reasoned argument is not accepted for that step. Tray icon: `run-winwright-tests.ps1 -TrayCheckOnly` (also run
    first in every 5.1.5 sweep); tray menu: a synthesized right-click and a screenshot of the open menu. (Sprint 80:
    the MV-4 rehearsal said the tray icon was present from tests and an unchanged code block; Harold's screenshots
    showed it missing, which cost one validation round and Task 16. Item 3 above already named the tray as a
    WinWright case; the record line accepted any "how", so a reasoned rehearsal read the same as an observed one.)
  - **Every rehearsal line cites its evidence (Sprint 82 retro IMP-2)**: a test name, a screenshot file, a command
    and its output, or a UI Automation element. A line that states a MECHANISM ("the click is handed to the running
    app") without evidence for it reads `NOT REHEARSED: <what is missing>`, never PASS, and the step is not handed
    over as rehearsed. (Sprint 82: the MV-1 rehearsal said the click reaches the app, reasoned from the plugin's API;
    the plugin registers only the process that called `initialize`, and the click failed in Harold's hands.)
  - **Guard tests carry their mutation verdict (Sprint 84 retro i5)**: the 5.1.9 evidence lists each NEW test that
    guards a fix or a gate, with its verdict: `KILLED (<spec or command>)`, or `not mutated: <reason>`. A guard test
    with no verdict is a finding before handover. Not gated: the F193 gate checks only that the 5.1.9 marker
    exists, so the 7.7.1 review is the backstop. (Sprint 84 7.7.1: a wiring test checked only source text and could
    not fail (CR L4); a layout test had no mutation record (SF L11; 2 of 2 KILLED when run afterwards).)
  - **Record**: each MV step in the plan carries `Rehearsed: <date>, <how>, <observed result>`, and the plan's
    Phase 5 evidence carries `- **5.1.9 MV rehearsal**: <date>, <N> steps rehearsed (<how>), <M> not rehearsable
    (<why>)`. `sprint-auto-advance.py` (F193 evidence gate) refuses to declare Manual Validation from Sprint 78
    while that marker is missing or PENDING.
  - **Why**: Sprint 77 handed over three steps that failed in Harold's hands (the GreenMail sign-in user, a 1-day
    rescan the backlog cursor ignores, an expected count of 5 that was 6), each costing a validation round, and
    Harold found the "No Results Yet" defect on screen. Each would have failed in a rehearsal. Sprint 75 IMP-5 had
    already said to trace preconditions; tracing by reading did not prevent it, so the step is now RUN, not read.

- [ ] **5.2 Run Complete Test Suite**
  - Execute full test suite through the evidence runner (F292, Sprint 79): `python scripts/run-full-suite.py --label <sprint>-5.2`. Run it ONCE, on an idle machine: no build, agent or other test run beside it (a loaded machine costs time and gives false F349 failures; Sprint 85 q6, F350 R-6). It refuses to start while `mobile-app/test/scratch/` holds a `_test.dart` file. It runs `flutter test --concurrency=6` (3 min 39 s idle) and records boot time, page file, DEV app state, commit charge every 30 s, TEST-RUNNER load failures, and STALLED after 10 minutes without output. Record its RESULT line in the plan's 5.2 entry. A run that loses test files or stalls is a finding with its machine state attached, never "flaky".
  - Verify all tests pass (not just new ones)
  - Check code analysis: `flutter analyze`
  - Ensure zero errors introduced
  - **(Optional) Efficiency Checkpoint**: If context usage > 60%, suggest user run `/compact` before Phase 6 to refresh context for final PR review phase

- [ ] **5.2.1 Validate Risk Mitigations** (MANDATORY - End-of-Sprint Test Gate)
  - **ALWAYS run full flutter test** before final commit, even for non-code tasks
  - For each high-impact task (Medium/High risk), verify mitigations were executed:
    - **Example - AppLogger migration**: Run app and check logs appear correctly
    - **Example - Testing task**: Generate coverage report to verify coverage metrics
    - **Example - Monitoring script**: Execute script on test suite to verify it works
    - **Example - API changes**: Verify all callers updated and tests cover new behavior
  - **Test New Tools** (MANDATORY when creating test tooling):
    - When creating scripts or tools (like monitor-tests.py, validation scripts), validate they work on actual data
    - Do NOT commit tools without running them on real test suite/data
    - Example: Run monitor-tests.py on full test suite to verify output format and accuracy
    - Example: Run YAML validation script on actual rules.yaml to verify it catches errors
  - **Tool Documentation Requirement** (MANDATORY for new scripts/tools):
    - Include example output or demo in comments/README for all new tools
    - Show what success looks like and what failure looks like
    - Example: monitor-tests.py should include sample output in file header comments
    - Example: YAML validation script should show example error messages in README
    - Makes tools self-documenting and easier to use
  - **Cross-Platform Validation** (MANDATORY for scripts/commands):
    - Test scripts/commands on both PowerShell and WSL before committing
    - Verify path separators work cross-platform (use `/` not `\\` in grep patterns)
    - Test PowerShell scripts on Windows PowerShell 5.1 AND PowerShell 7+
    - Document platform-specific requirements in script comments
    - Example: Test monitor-tests.py on both PowerShell versions
    - Example: Verify grep patterns work with forward slashes on Windows
  - Document validation results:
    - "[OK] Task B risk mitigation validated: App runs, logs appear in console with correct keywords"
    - "[OK] Task C risk mitigation validated: Coverage report generated, shows 85% coverage"
    - "[OK] Task D tool validation: monitor-tests.py executed on test suite, correctly identified 3 slow tests"
    - "[OK] Task D cross-platform validation: Script tested on PowerShell 5.1 and PowerShell 7, both work correctly"
  - If validation fails, fix issues before proceeding to Phase 6

- [ ] **5.2.2 Monitor Test Execution (Optional - For Debugging)**
  - Use parallel test monitoring to track long-running tests
  - Script: `mobile-app/scripts/monitor-tests.py`
  - Usage: `python monitor-tests.py --output test-output.txt`
  - Features:
    - Real-time test progress monitoring
    - Identifies slow tests
    - Logs test execution times
    - Useful for debugging test hangs or performance issues
  - When to use: Tests taking > 2 minutes, or investigating test failures

- [ ] **5.2.3 Architecture Documentation Gate** (Sprint 39 retro S39-IMP-2 - MANDATORY, NO DEFERRAL)
  - **Purpose**: Architecture documentation must NEVER lag the code. Sprint 39 made real architecture changes (DB v5->v6, new auth-results subsystem, new selection-controller widget, new adapter capabilities) -- all approved and applied -- but ARCHITECTURE.md was not updated, drifting behind reality.
  - **Rule (no deferral)**: If the sprint made ANY architecture change, its documentation (`docs/ARCHITECTURE.md`, ARSD.md, and/or relevant ADRs) MUST be updated **in-process or here at sprint-end, BEFORE Phase 5.3 manual validation**. It CANNOT be deferred to a future "architecture documentation refresh" backlog item.
  - **What counts as an architecture change** (any one triggers the gate):
    - DB schema change (new table/column/migration/version bump)
    - New service / subsystem / cross-cutting capability
    - New reusable widget added to the UI catalog
    - New or changed adapter capability (provider-interface method)
    - Anything that touches or contradicts an existing ADR
  - **Exception (the ONLY one)**: if documenting the change requires a decision / Q&A with the Chief Architect (Harold), it may be surfaced during Phase 5.3 Manual Validation rather than blocking here -- but it is still NOT deferred to a future sprint.
  - **Exit criteria**: every architecture change made this sprint is reflected in ARCHITECTURE.md (+ ADR/ARSD if relevant) in this PR, OR a Chief-Architect Q&A item is queued for Phase 5.3. Do NOT start manual validation with stale architecture docs.
  - Companion memory: `feedback_architecture_docs_no_defer.md`.

---

**COMPACT SUGGESTION (Optional for Efficiency)**

After Phase 5.2 all tests pass, context can be compacted for efficiency:
- **Savings**: ~10-15% of context budget (20K-30K tokens)
- **Timing**: Before Phase 6 (PR creation + Review)
- **User Command**: `/compact` (if available in Claude Code)
- **Effect**: Summarizes conversation history, preserves key context, fresh tokens for final phases
- **No Loss**: All sprint work is committed to git, can be easily reviewed

---

#### **PARALLEL TESTING WORKFLOW (Sprint 5+)**

**NEW IN SPRINT 5**: After Phase 5.2 tests pass, implement parallel workflow for efficiency:

1. **Notify User Immediately** (After 5.2 tests pass)
   - Message: "[OK] Code ready for testing in your VSCode repository"
   - Provide working branch name: `feature/YYYYMMDD_Sprint_N`
   - Give user VSCode workspace instructions
   - **Timing**: User can start testing RIGHT NOW

2. **Claude Proceeds to Phase 6 (In Parallel) - MANDATORY**
   - While user tests in VSCode, Claude:
     - **UPDATES the existing sprint PR (PR lifecycle checkpoint #3)** - **REQUIRED, DO NOT SKIP**
       - The PR already exists (created at 3.3.1, updated to the approved plan at 3.7.1). Here, UPDATE its body/description for anything that changed during development. (If for some reason it does not exist yet, create it now -- draft, target `develop` NOT main, title "Sprint N: <summary>".)
       - **[keep DRAFT -- do not mark ready (see 7.7.1)]** Do NOT run `gh pr ready` here. The PR stays DRAFT; it is converted to ready ONLY at the 7.7.5 final gate, never during Phase 6 (Sprint 43 retro IMP-2; see 3.3.1 for why draft still matters now that the ruleset's automatic Copilot review is off).
     - Writes documentation
     - Conducts code review analysis
     - Prepares Phase 7 review
   - **[WARNING] CRITICAL**: the PR update is NOT optional - must happen during manual validation
   - **No blocking**: User testing does not wait for the PR update

   **Why the PR update happens during testing**:
   - Maximizes parallelization (independent work streams)
   - The PR reflects current state when testing finishes
   - All documentation complete when testing finishes
   - No impact on quality (work is independent)

3. **Phase 7 Complete + Final PR Gate**
   - Do NOT announce "PR ready for approval" merely because Phase 6 work is done. The readiness announcement happens ONLY at the Phase 7 final-update gate (7.7.5): after manual validation AND both 7.7.1 final code reviews (Copilot + pr-review-toolkit) with every finding dispositioned AND retrospective AND retro improvements AND the 7.7.1 improvement review are ALL complete.
   - At that gate: final PR update if anything needs it (no-op if nothing changed; the PR is already ready, converted at the start of Phase 7), then notify Product Owner / Scrum Master the PR is ready for **final approval**.

4. **Efficiency Gain**
   - **Estimated Savings**: 1-2 hours per sprint
   - **Mechanism**: Parallel execution of independent tasks
   - **Quality**: No reduction - same rigor, better parallelization
   - **User Control**: User can test at own pace while PR is prepared

**Implementation Notes**:
- User can take their time testing (no time pressure)
- Claude work is fully independent (no interdependencies)
- PR includes all Phase 6-7 work when user is ready to review
- Both activities benefit from independence (faster iteration)

- [ ] **5.3 Build App and Prepare for Manual Validation - PARALLEL WITH PHASE 6**

  **CRITICAL**: Claude Code MUST build and run the Windows Desktop App (or target platform) BEFORE declaring the sprint ready for manual validation. User should NOT have to build app themselves. This step is MANDATORY - do NOT skip it.

  **CRITICAL -- RE-PRESENT THE VALIDATION PLAN IN FULL, EVERY TIME** (Harold, 2026-09-11).
  Manual Validation is handed over once and then the conversation keeps going -- code review,
  fixes, rebuilds, hook blocks, sometimes hours. By the time Harold is ready to validate, the
  steps are buried behind build logs and test output. Harold, verbatim: *"'the plan from earlier'
  could be 5, 20, 50 screens back and that isn't good. Can you always re-present them each time
  so they don't have to be chased down."*
  - **Every message that asks Harold to validate carries the WHOLE list**, not a pointer to it.
    That includes follow-ups: after a rebuild, after a fix, after a blocked turn.
  - Same rule for console steps he must perform himself, and for numbered questions he has not
    answered yet -- if you are asking him to act, the instructions ship in the same message.
  - The trade is deliberately asymmetric: repeating a checklist is cheap and slightly redundant;
    making him search scrollback is expensive and lands exactly when he is trying to start.
  - Also recorded in CLAUDE.md "Things Claude Should NOT Do", because it applies outside Phase
    5.3 as well.

  **Pre-Testing Checklist** (Claude Code completes BEFORE handing to user):
  - [ ] **5.3.a Build the application**
    - Windows: `cd mobile-app/scripts && .\build-windows.ps1`
    - Android: `cd mobile-app/scripts && python build-with-secrets.py --build-type debug --install-to-emulator`
    - Monitor build output for errors or warnings
    - If build fails: Fix errors, retry, document any issues
  - [ ] **5.3.b Verify build succeeded** without errors
    - Check build log for compilation errors
    - Note any warnings that may affect functionality
  - [ ] **5.3.c Launch the application**
    - Windows: App auto-launches from build script
    - Android: `adb shell am start -n com.myemailspamfilter/.MainActivity`
    - Verify app opens to expected screen
  - [ ] **5.3.d Sanity check** - quick verification before handing to user
    - App does not crash on launch
    - No database initialization errors in console
    - Key UI elements are visible
    - Console shows expected startup logging
  - [ ] **5.3.e Notify user app is ready**
    - Message: "[OK] App built and running, ready for manual validation"
    - Provide platform details (Windows desktop / Android emulator)
    - Note any warnings or known issues to watch for
  - [ ] **5.3.f Monitor app output** (Claude Code background task)
    - Watch console for errors during user testing
    - Report any crashes or exceptions immediately
    - Capture relevant logs for debugging if issues arise

  **User Manual Validation**:
  - Test on target platform (Android emulator, Windows desktop, etc.)
  - Verify user-facing changes work as expected
  - Check for regressions in existing features
  - Document any issues found

  **Phone Screenshots** (Android/iOS validation):
  - Save screenshots to `validation-screenshots/sprint-NN/` with descriptive names before discussing them
  - Use `scripts/pull-phone-screenshots.ps1 -Sprint N` to copy them from the device over MTP
  - Example: `scripts/pull-phone-screenshots.ps1 -Sprint 75` saves to `validation-screenshots/sprint-75/`
  - Include the folder path in your analysis comments so evidence is preserved after the session

  **Reference**: See `docs/MANUAL_INTEGRATION_TESTS.md` for comprehensive test scenarios

  **Conditional WinWright E2E (Sprint 35 policy)**: If sprint changes touch any UI surface covered by a WinWright script, run the matching script(s) only -- not the full suite. See the When-to-Run table in `docs/TESTING_STRATEGY.md` (Desktop E2E section). Every script must obey the state-restore rule: any rule, safe sender, or setting it creates or modifies must be reverted before the script ends. The full WinWright sweep (F79, HOLD, Issue #240) is on-demand only.

  **NOTE**: Starting Sprint 5, user tests in parallel while Claude completes Phase 6-7
  - **User Ready?**: Yes -> Begin manual validation on running app
  - **Claude Meanwhile**: Proceeds to Phase 6.3 (PR creation) while monitoring app

- [ ] **5.4 Fix Issues from Testing**
  - Address any test failures
  - Fix any regressions discovered
  - **Sweep the old text (Sprint 83 retro IMP-2(b))**: when an MV answer renames something or changes a behavior, grep the repo (code comments, docs, ADRs and their index, CHANGELOG, release notes, the sprint plan's cards) for the OLD name or wording before committing, and fix every hit. The MV answer line in the sprint plan records `Swept: grep '<old text>' -> N hits fixed` (N may be 0). (Sprint 83: 8 of the 7.7.1 findings were text still describing behavior an MV answer had changed, among them ADR-0051 still "Proposed" in three files after Harold accepted it.)
  - **A code fix added after 5.1.2 runs classes 6 and 3 on its own diff (Sprint 86 retro i3, Harold 2026-11-29)**: a task or fix written during Manual Validation is code that 5.1.2 never saw. List those commits, not from memory: `git log --oneline <precheck-head>..HEAD -- mobile-app/lib mobile-app/android mobile-app/windows scripts .claude` (`precheck-head` is recorded at 5.1.2, Dogfood rule). Every listed commit gets the check. Before the rebuild for Harold, run on each one's own diff (`git show <commit>`): the 5.1.2 class 6 question for every new catch and skip ("where does the USER learn of this?", with the listed search), and the class 3 claim trace for every user-visible text it adds or changes. A task card written after 5.1.2 carries `**Added after 5.1.2**: yes`, and the answers go on that card as `**Own-diff check (5.1.2 classes 6 and 3)**: <commit>: <catch or skip: screen and text / need not know, because ...>; <claim: file:line> / none` (one place: the card, F380 Sprint 88); a fix with no task card records its line in the plan's Manual Validation section. Gated at close-out by `verify-closeout-complete.py` check 3d-5: a marked card with no line, an empty line, template text or a bare N/A blocks (F380; Sprint 87: two 7.7.1 findings came through a late fix that skipped the check). The 7.7.1 review stays the backstop for the no-card fixes. A finding is fixed under the 5.1.2 rule before the rebuild. (Sprint 86 7.7.1 SF L9: the unreadable-default-account catch in `account_selection_screen.dart` came from Task 14 (0a2c3235), written after 5.1.2 ran, so only the final review saw it.)
  - Update code if needed
  - Re-run complete test cycle

- [ ] **5.5 Request Feedback (if important)**
  - Identify high-impact changes requiring review
  - Share with user for feedback if architectural decisions made
  - Document feedback received
  - Make any adjustments

**[CHECKPOINT]** Before proceeding to Phase 6, re-read Phase 6 items in `docs/SPRINT_CHECKLIST.md`.

---

## [OK] Approval Gates (Sprint 5+)

**User Approvals**: Only at these 4 points (NOT per-task):

1. **Sprint Plan Approval** (Phase 3)
   - User reviews and approves entire sprint plan
   - **Pre-approves all tasks** when plan is approved
   - No per-task approvals needed during execution
   - Confidence: HIGH (plan was detailed)

2. **Sprint Start** (Phase 3)
   - User confirms: "Ready to begin sprint"
   - Simple confirmation, not detailed approval
   - All task execution pre-approved

3. **Sprint Review Feedback** (Phase 7)
   - User provides feedback on effectiveness, efficiency, process
   - Claude adjusts based on feedback (documentation updates)
   - Not a blocker - more of a feedback collection point

4. **PR Approval** (Phase 6 - After Phase 7)
   - User reviews final PR and code
   - User approves for merge to develop
   - Last formal approval before merge

**Why NOT per-task?**
- All tasks are specified in the plan
- Plan approval means task approval
- Tasks are interdependent (can not skip/change without new plan)
- Per-task approval adds overhead without benefit
- Detailed plan provides sufficient control

**[WARNING] CRITICAL REMINDER FOR CLAUDE**:
- **DO NOT ask for approval between tasks** after sprint plan is approved
- **DO NOT ask "Should I proceed to Task B?"** - this is pre-approved
- **DO NOT ask "Ready for next task?"** - continue autonomously
- **ONLY STOP FOR**: Blockers, errors, scope changes, or Phase 7 review
- Sprint plan approval = approval for ALL tasks in sequence
- Asking for per-task approval violates this workflow and delays execution

**When to Stop Mid-Sprint**:
- Tests fail and cannot fix immediately
- Scope change discovered (requires re-planning)
- Blocked by external dependency
- User explicitly requests pause
- Phase 5.3 Manual Validation complete (proceed to Phase 6 in parallel)
- Phase 7 Sprint Review (REQUIRED)

**Reference**: See `docs/SPRINT_STOPPING_CRITERIA.md` for complete stopping criteria

---

### **Phase 6: Push to Remote & Create PR**

- [ ] **6.1 Finalize All Changes**
  - Ensure all commits are local and staged
  - Verify git status is clean
  - Double-check all tests pass
  - **Single PR Push** (Efficiency Tip for Maintenance Sprints):
    - For maintenance sprints (documentation, testing, cleanup), push all work at end
    - Do NOT push incrementally unless user explicitly requests interim review
    - Reduces PR update overhead and keeps git history clean
    - Exception: Feature sprints may benefit from incremental pushes for user testing
  - **Single-Pass Documentation Updates** (Efficiency Tip):
    - When updating workflow docs, read once and plan all changes before editing
    - Collect all required updates in a list
    - Make all edits in one pass
    - Reduces file reads and ensures consistency

- [ ] **6.1.1 Risk Review Gate** (MANDATORY before push to remote)
  - **Review all sprint risks** documented in sprint plan
  - **Confirm mitigations executed** for each risk:
    - Low risk tasks: Quick verification (tests passed, no regressions)
    - Medium risk tasks: Detailed validation (risk mitigation steps from Phase 5.2.1)
    - High risk tasks: Comprehensive validation (all acceptance criteria met, mitigations proven)
  - **Document risk review summary**:
    - Example: "Risk review complete: 3 tasks reviewed, all mitigations executed and validated"
    - Example: "Task A (Low risk): Tests passed. Task B (Medium risk): API design reviewed and validated. Task C (High risk): Performance benchmarked (45ms->38ms, target met)"
  - **No user approval needed** - this is a Claude-led review to ensure quality
  - If any risk mitigation failed or incomplete, fix before pushing to remote

- [ ] **6.2 Push to Remote**
  - Command: `git push origin feature/YYYYMMDD_Sprint_N`
  - Verify: All commits appear on GitHub branch
  - **CRITICAL**: This step must not be skipped - it ensures work is backed up

- [ ] **6.3 Create Pull Request**
  - Go to GitHub repository
  - **CRITICAL**: Create PR from `feature/YYYYMMDD_Sprint_N` -> `develop` branch (NOT main)
    - **Rule**: All Claude Code PRs target `develop` branch
    - **Why**: `develop` is integration branch; `main` is for user-approved releases only
    - **User Role**: Only user creates PRs to `main` after `develop` is stabilized
  - **PR Title**: `Sprint N: <Feature Name>`
  - **PR Description**: Include:
    - Summary of what is included
    - List of all tasks completed
    - Code quality metrics (lines added, test count, issues found)
    - Related GitHub issues closed
    - Files modified/created
    - Any blockers or concerns
  - Reference all sprint cards with ONE keyword per card: `Closes #XX`, `Closes #YY`, `Closes #ZZ` (never `Closes #XX, #YY` -- GitHub closes only the first; Sprint 80 left 18 of 19 cards open)

- [ ] **6.4 Assign Code Review**
  - **@kimmeyh** is auto-assigned via `.github/CODEOWNERS`.
  - **No Copilot review is requested here.** Copilot and the pr-review-toolkit final pass both run at **Phase 7.7.1**, as soon as Manual Validation is complete (Harold, 2026-10-06; moved before the retrospective 2026-10-23). The repository ruleset no longer requests Copilot automatically; see 7.7.1 for how to request it by hand and how to verify the request.

- [ ] **6.4.1 (MOVED to 7.7.1, 2026-10-06)** -- the Copilot review and its Fix now / Add to backlog / Not applicable response process now run at Phase 7.7.1 together with the pr-review-toolkit final review. Nothing happens at this step any more; the number is kept so older sprint records that cite "6.4.1" still resolve.

- [ ] **6.5 Interim status to user (NOT "ready for approval")**
  - Inform the user that development is complete and the sprint PR (draft) reflects the work; provide a summary of sprint results.
  - **Do NOT announce the PR is "ready for review / final approval" here.** That announcement is the Phase 7 final-update gate (7.7.5), after both 7.7.1 final code reviews with their findings dispositioned, the retrospective, retro improvements, and the 7.7.1 improvement review. (Sprint 42, Harold's spec: readiness is announced once, at the end -- not at the start of Phase 6.)
  - The PR stays in DRAFT until the 7.7.5 final gate.

- [ ] **6.6 Open the NEXT sprint branch immediately after merge** [WARNING] MANDATORY (Sprint 42 retro -- this was missed)
  - **Trigger**: the moment you are notified the sprint PR is **merged/approved** (e.g. user says "PR merged", or `gh pr view <N> --json state` shows `MERGED`). Do this **very soon** after the notice -- before ANY further commits.
  - **Why**: once the PR merges, the sprint feature branch is "done." Phase 7 (including retro improvements) completes BEFORE the merge -- so post-merge work is the NEXT sprint's: backlog refinement, GitHub issue cleanup, next-sprint planning, and any follow-up IMPs deferred to Sprint N+1. None of it may be committed onto the merged branch -- those commits get stranded (not on `develop`). They belong on the NEXT sprint branch, created **from the current feature branch** per the Steps below (this paragraph previously said "off the updated `develop`", contradicting its own Steps -- corrected 2026-07-27).
  - **Steps** (Sprint 49 retro IMP-6 -- Harold's directive, corrected 5x through Sprints 46-49; this text supersedes any older branch-off-develop recipe):
    ```powershell
    # Create the next sprint branch FROM THE CURRENT FEATURE BRANCH -- NOT from
    # develop. The current branch already holds any post-merge commits AND any
    # uncommitted working-tree changes; branching from it carries ALL of that
    # forward in one move. Then COMMIT the carried-forward changes on the new
    # branch (uncommitted changes follow the working tree across checkout -b).
    git checkout feature/<current_sprint_branch>              # usually already on it
    git checkout -b feature/<YYYYMMDD>_Sprint_<N+1>           # inherits everything
    # ...commit any carried-forward changes here...
    git push -u origin feature/<YYYYMMDD>_Sprint_<N+1>
    ```
    **NEVER stash to carry forward** -- a PreToolUse hook hard-blocks `git stash` (Sprint 47 retro IMP-3); create-branch-then-commit is the only sanctioned flow. Branching from `develop` instead LOSES uncommitted work and forces error-prone cherry-picks (the Sprint 48->49 recovery).
  - **Result**: all post-merge work (retro fixes, backlog refinement, issue reconciliation, next-sprint planning) is committed on the NEXT sprint branch and reaches `develop` via that branch's PR -- nothing is stranded on a merged branch.
  - **Naming note**: this is the same branch Phase 3.4 would create. If Phase 6.6 already created it, Phase 3.4 just verifies it exists (do not create a duplicate).
  - **Recovery (if work was already committed to the merged branch)**: create the next branch off `develop`, `git cherry-pick` the stranded commits onto it, reset the merged branch back to its pushed head, then PR the next branch. (Sprint 42 used exactly this recovery for PR #265.)

**[CHECKPOINT]** [WARNING] Phase 7 is MANDATORY. Re-read Phase 7 items in `docs/SPRINT_CHECKLIST.md` before proceeding. DO NOT declare sprint complete until Phase 7 is finished.

---

---

**EFFICIENCY CHECKPOINT: Context Refresh (Optional)**

Before Phase 7, if context usage is high (>70%), user can optionally run `/compact`:
- Summarizes prior phases while preserving sprint context
- Refreshes tokens for final review and documentation phases
- No impact on sprint quality (all work is in git)
- Recommended if proceeding to next sprint in same conversation

---

### **Phase 7: Sprint Review & Retrospective (After PR Submitted) - MANDATORY FOR ALL SPRINTS**

[WARNING] **IMPORTANT**: Phase 7 is **MANDATORY and REQUIRED** for all sprints. Do NOT skip this phase.

**Why Phase 7 is Critical**:
- Captures lessons learned for future sprint improvements
- Provides user feedback for process optimization
- Documents architectural decisions and tradeoffs
- Identifies potential issues early
- Builds team knowledge base

#### Progress and restart -- canonical block for every agent the sprint process starts (F317, Sprint 82)

Harold, 2026-10-30 (Sprint 82 Q5 = 1): *"every agent the sprint process starts writes its progress to files as it works and reads them when it starts, so a stop at a usage limit loses nothing and a restart skips finished work; an hourly wake-up resumes any agent that stopped; and a resumed agent never repeats a release or store action."*

**Rule**: every prompt that starts a subagent (7.7.1 toolkit reviews, the 7.7.1 improvement review, a background CI-fix agent, a delegated task from 4.1 or from the SPRINT_PLANNING.md delegation checklist) pastes the block below VERBATIM. Other places in this document refer to it as "the Progress and restart block". A policy test (`mobile-app/test/policy/progress_and_restart_block_test.dart`) fails when the block or one of those references is removed.

**Print the block with the script (F344, Sprint 86)**: `python scripts/subagent-brief.py block --task <task-name> --scratch <scratchpad path>` reads the fenced block below and prints it with `<task-name>` and `<SCRATCH>` filled in. Paste its output into the prompt. It exits 2 with a message when this document or a required rule of the block is missing, so a damaged block is never pasted.

```text
PROGRESS AND RESTART (apply to yourself)
1. Your progress folder is <SCRATCH>\<task-name>\ . <SCRATCH> is the session
   scratchpad, or the gitignored mobile-app/test/scratch/. Never use the tracked tree.
2. FIRST ACTION: read <SCRATCH>\<task-name>\progress.md and the other files in that
   folder. Skip every unit marked DONE. Do not redo finished work.
3. After EACH unit, save progress with the Write tool (not a shell redirect).
   Reviewer: save each file reviewed and each finding (file:line, severity, text).
   Edit task: save each file finished. Script task: save each step finished.
4. progress.md format. One line per unit: "UNIT <name>: DONE" or "UNIT <name>: STARTED".
   Then "LAST STEP: <one line>". The LAST line is "STATUS: FINISHED" and you write it
   only after everything else is saved.
   Run times: at the start of each run (the first one and every restart) add
   "RUN STARTED <yyyy-mm-dd HH:MM>"; just before "STATUS: FINISHED", and whenever you
   see a usage-limit stop coming, add "RUN STOPPED <yyyy-mm-dd HH:MM>". Read the clock
   (Get-Date); never estimate a time. python scripts/agent-work-status.py adds the runs up.
5. MUTATION LOCK: if you hold one (.claude\mutation-locks\), your first action on a
   restart is to restore the file (git diff, or your saved original), verify it is
   byte for byte restored, then release it (python .claude/hooks/lib/mutation_lock.py remove).
   Never commit while a lock is held. Check ages with
   python .claude/hooks/lib/mutation_lock.py info.
6. NEVER repeat a release or store action: Phase 8 develop merge, an MSIX build from
   spamfilter-multi-prod, a Google Play or Microsoft Store upload or submission, a
   tag. First check it is not already done (git log, git tag, the console) and
   record the check in progress.md. If it is done, skip it and say so.
7. Your final reply starts with "Resumed: <what was skipped and from which step>" or
   "Resumed: nothing (fresh start)".
```

**Usage limits (verified 2026-10-30, Claude Code 2.1.314 from `claude --version`)**. Source: https://code.claude.com/docs/en/interactive-mode#wait-for-a-usage-limit-to-reset
- VERIFIED: *"Claude Code waits in the open session and continues the task on its own after the limit resets. Automatic continue is on by default in interactive sessions signed in with a claude.ai subscription. Requires Claude Code v2.1.234 or later."*
- VERIFIED: re-arm is limited: *"re-arms the wait on its own at most twice in a row, then stops"*.
- VERIFIED: *"Claude Code doesn't start the wait on its own ... A reset more than 24 hours away: a weekly limit can reset days out."* In that case the options menu offers the wait by hand.
- VERIFIED: *"Claude Code doesn't offer the wait at all ... Background sessions and `-p` runs"*, and the wait ends when *"You exit Claude Code: the wait doesn't restart when you resume the session."*
- VERIFIED: the setting is named `autoContinueAtUsageLimit`. It is set in neither `~/.claude/settings.json`, `~/.claude/settings.local.json` nor the project settings files, so the default (on) applies. The settings-reference page lists the key but its default text was not reached in the fetch, so the default is taken from the interactive-mode page only.
- UNVERIFIED: that subagents stop with the session and keep context only for a SendMessage resume in the same session. None of the three pages says this. The block above does not depend on it.
- Scheduled tasks (https://code.claude.com/docs/en/scheduled-tasks): *"Recurring tasks automatically expire 7 days after creation. The task fires one final time, then deletes itself."* *"Tasks only fire while Claude Code is running and idle."* *"A scheduled prompt fires between your turns, not while Claude is mid-response."* A recurring hourly task runs 0 to 30 minutes late (jitter).

**Status script (R-3)**: `python scripts/agent-work-status.py` (read-only). It lists each agent task folder as not started, started with nothing saved, in progress (with the last step), or finished (`STATUS: FINISHED`), the held mutation locks with their age, and the sprint phase from `.claude/sprint_status.json`.

**Hourly wake-up prompt (R-4)**. The coordinating session starts it with CronCreate, recurring, cron `53 * * * *` (an off-minute), when it launches the first agent of a phase. It expires after 7 days; report the expiry date to Harold when you create it and re-create it if the sprint runs longer. Paste this text as the cron prompt:

```text
HOURLY WAKE-UP
1. If a turn is running, do nothing.
2. Run python scripts/agent-work-status.py.
3. For each agent that stopped without its final report (state "in progress" or
   "started with nothing saved"), send SendMessage: "Continue where you stopped.
   Read your progress files first; do not redo finished work."
4. Report any mutation lock older than one hour. Do not commit while a lock is held.
5. If nothing stalled, read current_sprint.status. Between Phase 3.7 approval and
   Phase 5.3 Manual Validation, continue the phase's next action per the Phase
   Auto-Advance Rule (state it in one sentence, then execute it). Outside that
   window (Manual Validation, the retrospective, Phase 8), only report: Harold
   drives those steps, and his input is never presumed. Never repeat a release or
   store action.
6. If nothing stalled and nothing is pending, reply with one line.
7. End the reply with the status-footer script line, and keep the closing convention
   sprint-auto-advance.py matches (no unfinished commitment as the last sentence).
```

**[CRITICAL] PHASE 7 ORDER -- the final code reviews come FIRST (Harold, 2026-10-23, Sprint 80 Q3 = 1; from Sprint 81 on)**:
1. Manual Validation (5.3) complete -> in ONE turn, with the PR still DRAFT: start BOTH 7.7.1 final code reviews (Copilot by hand + pr-review-toolkit code-reviewer, silent-failure-hunter and comment-analyzer), and send the retrospective prompt (7.3 Step 1). Each toolkit prompt carries the Progress and restart block.
2. While Harold writes his feedback, fix the 7.7.1 findings, prevention first (the 7.7.1 rules below are unchanged).
3. The retrospective uses the findings as input: list them by CLASS (silent failure, missing reload, wrong doc comment, ...) in the Claude draft. Every RECURRING class gets an improvement proposal at 7.5 (a card acceptance criterion, a stronger 5.1.2 F-PRECHECK class, a gate). **A class is recurring if two or more findings in this sprint share it, or if it appears in an earlier sprint's 7.7.1 evidence line.** A single finding of a new class gets its root cause written down; an improvement for it is optional.
4. Apply the approved improvements (7.7).
5. **7.7.1 improvement review -- ONE pass**: run pr-review-toolkit code-reviewer and silent-failure-hunter on ONLY the improvement commits. A finding whose fix is under the 7.7.1 size limit (under 4 code files AND under 600 lines) is fixed now; a larger one goes to the next sprint's Phase 1 refinement. The fixes from this pass are not reviewed again. Record the result on the 7.7.1 evidence line. Each toolkit prompt carries the Progress and restart block. **In the same turn, start CI run 1 on the draft branch** (`gh workflow run ci.yml --ref <sprint-branch>`) and fix any failure alongside the review findings.
6. `gh pr ready <PR#>`, then **CI run 2** green on that HEAD (it fires on `ready_for_review`).
7. 7.7.5 final gate and the readiness announcement.

**Why the bound in step 5 (Harold, 2026-10-23, Q4 = 1 and Q5 = 2)**: without it, review, retrospective and review could loop. **Why draft until step 6**: the PR is announced ready once, at the end; Copilot can be requested by hand on a draft PR (standing fact, Harold 2026-10-23), so the reviews do not need it ready.

**Why (Harold, 2026-10-23)**: *"retrospectives and suggested improvements should come after the PR reviews are completed - in order to find suggested improvements that would prevent them from occurring (improved sprint cards, checklist gates...)"*. Under the old order (reviews after the retrospective improvements) no retrospective ever saw a review finding. The 7.7.1 lines for Sprints 78-80 show 19, 17 and 24 findings, most of them from silent-failure-hunter (9, 15, 16) and most of the same class, and the 5.1.2 F-PRECHECK silent-failure class reported "clean" in Sprint 80 before the hunter found 16. Step 5 keeps what the old order gave: the retrospective's own hooks, scripts and docs are still reviewed before merge.

#### **Pre-Review: Windows Desktop Build & Test (REQUIRED)**

Before conducting sprint review, build and test the Windows desktop app:

- [ ] **7.1 Build and Run Windows Desktop App**
  - **Purpose**: Verify Windows desktop build succeeds before PR approval
  - **Reference**: Manual Integration Tests - `docs/MANUAL_INTEGRATION_TESTS.md`
  - **Build Command**:
    ```powershell
    cd mobile-app/scripts
    .\build-windows.ps1
    ```
  - **What Happens**:
    - Clean Flutter rebuild (removes old artifacts)
    - Secrets injected from `secrets.dev.json`
    - Windows app compiled for debug mode
    - App launches automatically
    - Console displays detailed logging
  - **Verification Checklist**:
    - [ ] Build completes without errors
    - [ ] App launches successfully
    - [ ] No database initialization errors
    - [ ] No console warnings (FFI, credentials, auth)
    - [ ] Key features work as expected (accounts, scanning, results)
  - **If Build Fails**:
    - Document the error with full console output
    - Fix the issue or create follow-up GitHub issue
    - Do NOT proceed to PR approval until build succeeds
  - **Next Step**: After successful build, proceed to 7.2

- [ ] **7.2 Offer Sprint Review (REQUIRED)**
  - Ask user: "Would you like to conduct a sprint review before approving the PR? (Recommended)"
  - Sprint review is MANDATORY (not optional) but can be conducted quickly
  - User can provide brief feedback or skip answers
  - Timing: Conduct while user reviews PR, before merge
  - **DO NOT PROCEED TO MERGE WITHOUT COMPLETING PHASE 7**

- [ ] **7.3 Gather Sprint Retrospective Feedback (MANDATORY -- 4 ROLES x 14 CATEGORIES)**

  [CRITICAL] **A Sprint Retrospective is NEVER considered complete unless all 14 categories are addressed by all 4 roles. Missing roles or categories = retrospective is INCOMPLETE = sprint is NOT complete.**

  **The 4 mandatory roles** (in this single-developer project, Harold wears 3 of the 4 hats; Claude Code provides the 4th):
  1. **Product Owner** -- business value, user-facing impact, scope/priority, backlog implications
  2. **Scrum Master** -- process adherence, ceremony quality, blockers, team health, workflow friction
  3. **Lead Developer** -- technical quality, code/architecture, engineering decisions, technical debt
  4. **Claude Code Development Team** -- execution-side observations: where prompts/instructions were ambiguous, where tooling helped or hurt, where automation could improve

  Even when one human person provides 3 of the 4 perspectives, each role MUST be addressed separately because each looks through a different lens. Empty/silent rows are NOT acceptable. If a role has nothing to say, that role must explicitly write `No issues -- expectations met.` -- but the role MUST be addressed.

  **The 14 mandatory categories** (gather feedback from all 4 roles for EACH):
  1. **Effective while as Efficient as Reasonably Possible** -- Did we deliver the right outcome with the least reasonable effort? (Combines former Effectiveness/Efficiency + Sprint Execution.)
  2. **Testing Approach**
  3. **Effort Accuracy**
  4. **Planning Quality**
  5. **Model Assignments**
  6. **Communication**
  7. **Requirements Clarity**
  8. **Documentation**
  9. **Process Issues**
  10. **Risk Management**
  11. **Next Sprint Readiness**
  12. **Architecture Maintenance**
  13. **Minor Function Updates for the Next Sprint Plan** -- Small enhancements/fixes uncovered this sprint that should be folded into the NEXT sprint's plan as inline scope additions.
  14. **Function Updates for the Future Backlog** -- Larger or non-urgent items that should be added to `ALL_SPRINTS_MASTER_PLAN.md` "Next Sprint Candidates".

  **Reference**: See `docs/SPRINT_RETROSPECTIVE.md` for full category definitions, per-role example feedback, and the verbatim feedback template to copy into `docs/sprints/SPRINT_N_RETROSPECTIVE.md`.

  **[CRITICAL] Phase 7.3 -- 7.6 Retrospective Protocol** (Updated Sprint 34, in response to a process violation):

  The retrospective is a 7-step protocol mapped onto Phases 7.3 through 7.7. Steps must run in order. Do NOT collapse, reorder, or skip steps to "save time" -- the velocity bias is exactly the trap that caused the Sprint 34 violation.

  **Roles**: Harold wears Product Owner / Scrum Master / Lead Developer (3 of 4). Claude is the Claude Code Development Team (4th). Harold's 3 roles produce one set of feedback (combined or separate, his choice). Claude produces the 4th separately.

  **Categories**: All 14, addressed by both feedback sets. Empty/silent rows NOT acceptable -- write `No issues -- expectations met.` if a role has nothing to say for a category. See `docs/SPRINT_RETROSPECTIVE.md` for category definitions.

  ---

  **STEP 1 (Phase 7.3) -- Send the prompt to Harold**

  Claude sends EXACTLY this message to Harold (substituting N) and then proceeds to Step 2. Do NOT write content into `docs/sprints/SPRINT_N_RETROSPECTIVE.md` yet.

  > Sprint N is ready for the Phase 7 retrospective. Per `docs/SPRINT_RETROSPECTIVE.md` Completeness Validation Gate, the Product Owner / Scrum Master / Lead Developer feedback for all 14 categories must come from you. While you write yours, I will draft my Claude Code Development Team feedback to `docs/sprints/drafts/SPRINT_N_RETROSPECTIVE_claude_draft.md`. After you reply I will combine both sets, display the combined retrospective for your review, propose improvements, and ask you for now-vs-backlog decisions per the Phase 7 protocol in `docs/SPRINT_EXECUTION_WORKFLOW.md`.
  >
  > Please provide your feedback for the 14 categories. You may answer one role at a time, one category at a time, in a single message, or however suits you. Combined PO/SM/Lead lines per category are acceptable. If a role has nothing to say for a category, write `No issues -- expectations met.` -- but every (role, category) pair must be addressed. Include any improvement suggestions you want considered for "apply now" or "add to backlog".
  >
  > The 14 categories: (1) Effective while as Efficient as Reasonably Possible; (2) Testing Approach; (3) Effort Accuracy; (4) Planning Quality; (5) Model Assignments; (6) Communication; (7) Requirements Clarity; (8) Documentation; (9) Process Issues; (10) Risk Management; (11) Next Sprint Readiness; (12) Architecture Maintenance; (13) Minor Function Updates for the Next Sprint Plan (carry-ins); (14) Function Updates for the Future Backlog.

  **STEP 2 (Phase 7.3 continued) -- Generate Claude's draft in parallel while Harold writes his**

  After sending the Step 1 prompt, Claude immediately drafts its Claude Code Development Team feedback for all 14 categories into `docs/sprints/drafts/SPRINT_N_RETROSPECTIVE_claude_draft.md`. The draft file has a header marking it as Claude-authored. The draft is for Step 3 use only -- it is never substituted for Harold's input and never written into the official retrospective file.

  This step runs in parallel with Harold's writing time. It does NOT proceed to Step 3 until Harold replies in Step 1.

  **STEP 3 (Phase 7.4) -- Record Harold's feedback verbatim**

  Once Harold replies:
  1. Open `docs/sprints/SPRINT_N_RETROSPECTIVE.md` and paste the 4-role x 14-category template from `docs/SPRINT_RETROSPECTIVE.md`.
  2. Write Harold's exact words into each (role, category) cell. Do NOT paraphrase. Do NOT "improve" wording. Combined PO/SM/Lead lines are acceptable if that is how Harold provided them -- record them as he wrote them.
  3. Copy the Claude Code Development Team lines for each category from the Step 2 draft into the official retrospective file.
  4. For Categories 13 and 14: if Harold answered "none", record that verbatim. Do NOT auto-add Claude's predicted items; if Claude has Category 14 candidates, surface them in Step 5 (improvement proposals) for Harold to decide on.

  **Phase 7.3/7.4 EXIT GATE -- Completeness Validation (MANDATORY)**:
  - [ ] All 14 categories present
  - [ ] All 4 roles addressed in each category (Harold's combined PO/SM/Lead line counts as 3 roles if he chose combined format)
  - [ ] No `[feedback]` placeholder text remaining
  - [ ] Harold's feedback recorded verbatim, not paraphrased

  If ANY box unchecked, Phase 7 is INCOMPLETE. Do NOT proceed to Step 4.

  **STEP 4 (Phase 7.4.5) -- Combine and display the retrospective**

  Display the combined retrospective in chat using this format (no border lines, header line OK, fields OK, wrapping within fields OK, spacing between fields OK):

  ```
  ## Sprint N Retrospective -- Combined Feedback

  ### 1. Effective while as Efficient as Reasonably Possible
  Product Owner / Scrum Master / Lead Developer (Harold): <verbatim>
  Claude Code Development Team: <verbatim>

  ### 2. Testing Approach
  Product Owner / Scrum Master / Lead Developer (Harold): <verbatim>
  Claude Code Development Team: <verbatim>

  ... (all 14 categories) ...
  ```

  Display in chat so Harold sees both sets together before reviewing improvement proposals. The official `docs/sprints/SPRINT_N_RETROSPECTIVE.md` already contains this same content from Step 3 -- the chat display is a presentation step, not a re-write.

  **STEP 5 (Phase 7.5) -- Propose improvements from the combined feedback**

  Claude reviews the combined retrospective and proposes specific improvements. Improvements may be of any type: process, code, tests, architecture, documentation, tooling.

  **Register (F362, Sprint 86)**: each proposal is written IN FULL to `docs/DECISION_REGISTER.md` as it is proposed, with its register id `i<n>` (the counter runs across sprints; read the highest `i<n>` in the register and continue), every field below and every option. Harold's answer is added to the entry, verbatim and dated, and the line moves from Open to Closed. A message that re-asks an unanswered item copies the full entry from the register.

  Sources for proposals:
  - Issues raised in any of the 14 categories by Harold's feedback
  - Issues raised by Claude's draft feedback
  - Any "proposed improvements" Harold included in his Step 1 reply
  - Cross-cutting themes that emerge when both feedback sets are read together

  **Format each proposal (Harold, 2026-11-07).** The long-term goal is to be effective over many sprints, while being as efficient as reasonably possible and aligned with the architecture, agile and software engineering practices of this repository, including risk-based and automated testing. Number the proposals `i1` to `i<n>`. Give each one these fields, in this order:

  ```
  i<n>. <brief title>
  - What it is: <the change, in one or two sentences>
  - Source: <the category and role, or the 7.7.1 finding class, that produced it>
  - What it prevents and/or catches: <the failure, with the concrete instance>
  - Prevention or control: <prevention | control | both>
  - Extends: <the existing gate, hook, checklist item, test or helper it extends, or "new">
  - Long-term value: <what improves in every later sprint>
  - Evidence: <how many times it occurred (sprints, counts), the time lost, and the efficiency gained and how>
  - Effort: <minutes, and the number of files>; plus **test time added** (F361, Sprint 86): the time the change adds to the LOCAL full suite (`flutter test`, the Python script tests, `python .claude/hooks/run-test-cases.py`) and to CI, each in seconds or minutes, with how it was found ("measured: <command>, before/after" or "estimated: N new cases at about M s each"). Write "+0" when the change adds no test or check. A recurring cost Harold pays on every run is part of the improvement's price, so it is stated before he decides.
  - Options:
    - a. (Recommendation) <option; now or backlog; effort>. Pro: <...>. Con: <...>.
    - b. <option>. Pro: <...>. Con: <...>.
  ```

  - **Prevention first, as early as possible.** "What it prevents" names the earliest stage that can stop the failure, in this order: sprint process, backlog item, sprint card, development, testing. A proposal that only catches the failure says so, and says why prevention is not practical.
  - **Options are letters a. to z.** Each option says whether it is done now or sent to the backlog, its effort, and its pros and cons. Exactly one option carries "(Recommendation)". The usual order, using only the options that apply:
    - a. the best option, done now (or in the backlog if its effort requires it)
    - b. the best option, sent to the backlog because of its time or the number of files it changes
    - c. the next best alternative
    - d. the alternative after c
    - e. skip for this sprint, but track it in case it repeats in future sprints
    - f. skip
  - **Retrospective questions and decisions** that are not improvements use the same layout, numbered `q1` to `q<n>`, with "What it decides" in place of "What it is" and the fields that apply (evidence, and lettered options with pros, cons and one recommendation).
  - Re-present every unanswered proposal in full in each later message (CLAUDE.md "RE-PRESENT them in full").
  - **Check the tracked items (Sprint 86 improvement review F7)**: before writing proposals, read the "Tracked" list in the `docs/DECISION_REGISTER.md` Index (improvements answered `e`). For each, compare its trigger with this sprint's findings and feedback. A trigger that fired becomes a new proposal citing the tracked id; otherwise write `<id>: trigger not met` in the Claude draft.

  **[WARNING] MANDATORY completeness gate before displaying (Sprint 50 retro IMP-2)**: proposals are generated MECHANICALLY from the feedback, not from memory of the sprint. Before displaying, walk Harold's feedback line-by-line, category 1 through 14, and for EACH category state one of:
  - the numbered proposal(s) that category produced, or
  - `no actionable item` explicitly.

  A request buried inside a category rating (e.g. a "Very Good" line that also asks for a rename) is an actionable item and MUST become a numbered proposal. **The failure this closes**: in Sprint 49, Harold's Documentation feedback read "Very Good" followed by a request to rename "manual testing" to "manual validation" -- the rating was recorded, the request was never converted into a proposal, and it silently disappeared until the Sprint 50 retrospective audit found 475 stale occurrences. A rating and a request in the same line are two separate things.

  Display all proposals in chat for Harold's review. Do NOT auto-apply any of them.

  **STEP 6 (Phase 7.6) -- Harold decides: apply now or add to backlog**

  Claude asks Harold for an explicit decision on each proposal. Default expectation (per Sprint 34 retro guidance): "almost all are faster to do now before the next sprint -- exceptions are directed to backlog."

  Prompt format (Harold, 2026-11-07):
  > Answer with one letter per proposal, for example `i1. a i2. c i3. b`, or `all as recommended`.

  The chosen option says whether the work is done now, sent to the backlog, tracked, or skipped; Step 7 acts on that. Wait for Harold's reply. Record his decisions inline in the retrospective document under a new "Improvement Decisions" section, one line per proposal (`i1: a -- <option text>`).

  **STEP 7 (Phase 7.7) -- Apply approved improvements as part of the current sprint**

  For each proposal Harold marked "apply now":
  - Implement it as additional commits on the existing sprint branch (not a follow-up PR)
  - This may include: doc updates, code changes, test additions, architecture doc updates, hookify rules, memory entries, etc.
  - Re-run analyzer + tests after code/test changes
  - Update CHANGELOG.md if user-facing
  - Push commits to the existing PR branch (PR #N still tracks the sprint)

  For each proposal Harold marked "add to backlog":
  - Add as a numbered F-item to `docs/ALL_SPRINTS_MASTER_PLAN.md` HOLD section (or appropriate priority tier)
  - Include detail section if non-trivial
  - Cross-reference the originating retrospective and category

  For each proposal Harold marked "skip":
  - Note in the retrospective "Improvement Decisions" section that it was reviewed and declined; no further action.

  **>>> The PR is still DRAFT here.** After the improvements are pushed, run the **7.7.1 improvement review** (below, one pass) on the improvement commits. The PR is set ready at 7.7.5 (Harold, 2026-10-23, Q4 = 1).
  - The GitHub STATE change (draft -> Ready for Review) and the PO/SM readiness NOTIFICATION both happen at 7.7.5, in that order, with the CI check between them.

- [ ] **7.7.1 FINAL CODE REVIEWS -- Copilot AND pr-review-toolkit** (MANDATORY, Harold 2026-10-06; moved BEFORE the retrospective 2026-10-23)
  - **Trigger**: the moment Manual Validation (5.3) is complete -- the first action of Phase 7. Start it in the same turn as the retrospective prompt (7.3 Step 1), with the PR still DRAFT (do NOT run `gh pr ready`; Copilot can be requested by hand on a draft -- standing fact, Harold 2026-10-23). Fix the findings while Harold writes his feedback, clocked as a no-card task (3.2.2.3, Sprint 86 retro i6); do the sprint-completion docs (7.7 Step 7b) while the reviews run.
  - **Feed the retrospective**: once the findings are dispositioned, list them by CLASS in the Claude Code Development Team draft (7.3 Step 2, Categories 2 Testing Approach and 9 Process Issues). At 7.5, every RECURRING class gets an improvement proposal aimed at PREVENTING it upstream: a card acceptance criterion, a stronger 5.1.2 F-PRECHECK class, a policy test, a hook. **A class is recurring if two or more findings in this sprint share it, or if it appears in an earlier sprint's 7.7.1 evidence line** (Harold, 2026-10-23, Q4 = 1). A single finding of a new class gets its root cause written down in the draft; an improvement for it is optional.
  - **7.7.1 improvement review -- ONE pass** (after 7.7 Step 7a): run `pr-review-toolkit:code-reviewer` and `pr-review-toolkit:silent-failure-hunter` on ONLY the retrospective improvement commits (`git diff <last 7.7.1 fix commit>..HEAD`), each prompt carrying the Progress and restart block. Copilot is not requested again unless Harold asks. Disposition as below, with two differences (Harold, 2026-10-23, Q4 = 1 and Q5 = 2):
    1. A finding whose fix is under the size limit below (under 4 code files AND under 600 lines) is fixed now, without asking. A finding at or over the limit is NOT asked and NOT fixed: it goes to the next sprint's Phase 1 refinement (a line in `SPRINT_<N+1>_PLAN.md` carry-ins and a master-plan backlog entry) and is named in the 7.7.5 message.
    2. **There is no second pass.** The fixes from the improvement review are tested and pushed, but not reviewed again. Without this bound, review, retrospective and review could loop.
    **CI run 1** (Harold, 2026-10-23, Q6): in the same turn as the improvement review, start CI on the draft branch -- `gh workflow run ci.yml --ref <sprint-branch>`, then `gh run watch <run-id>` (`gh run list --workflow ci.yml --branch <sprint-branch> --limit 1` gives the id). Fix any failure with the review findings, under the same rules. A background CI-fix agent carries the Progress and restart block. Record `CI run 1 <result>` on the evidence line.
    If there were no improvement commits, write "no improvement commits" on the evidence line and still run CI run 1. This keeps what the old order gave: the retrospective's own hooks, scripts and docs are reviewed before merge.
  - **Name the excluded files in every toolkit review prompt** (7.7.1 and the improvement review): the agent must not read or report on the `0*` files at the repo root (Harold's working documents) or anything under `archive/` -- the repository rule in CLAUDE.md "Documentation Structure". Copilot's scope cannot be set; a Copilot comment on those files is answered N/A with that reason.
  - **List every changed file in every toolkit review prompt** (F318, Sprint 82; Sprint 81 retro IMP-6). Paste the output of `git diff --name-only origin/develop...HEAD` (for the improvement review: `git diff --name-only <last 7.7.1 fix commit>..HEAD`), minus the `0*` files at the repo root and `archive/`, into the code-reviewer and silent-failure-hunter prompts as "Files to review (N)". **Generate that text with the script, do not assemble it by hand (F344, Sprint 86)**: `python scripts/subagent-brief.py files` (the 7.7.1 review; range `origin/develop...HEAD`) or `python scripts/subagent-brief.py files --range <last 7.7.1 fix commit>..HEAD` (the improvement review). It leaves out deleted files, lists the excluded `0*` and `archive/` files separately, prints the exclusion sentence and the "Files read: M of N" instruction, and exits 1 (nothing to review) or 2 (bad range) instead of printing an empty list. A prompt that names directories instead of files is how Sprint 81's `mobile-app/scripts/build-with-secrets.ps1` was reviewed by Copilot alone. Each reviewer's report must end with "Files read: M of N" and name every file it did not read, with the reason. Record both numbers on the evidence line (`files given N / confirmed read M`); a gap is a finding to close before 7.7.5, by reading the missing files or sending them to a second toolkit pass.
  - **Why first** (Harold, 2026-10-23): *"retrospectives and suggested improvements should come after the PR reviews are completed - in order to find suggested improvements that would prevent them from occurring (improved sprint cards, checklist gates...)"*. See the Phase 7 order block at the top of Phase 7.
  - **Why the reviews still see the final code**: Manual Validation fixes are all in before Phase 7 starts, and the improvement review covers what the retrospective adds. History (2026-10-06): before 7.7.1 existed Copilot reviewed automatically when the PR left draft, and Claude's only review was 5.1.1, before Manual Validation. In Sprint 76 that left ~500 lines of Manual Validation fixes (lib/ and android/) reviewed by Copilot only, and the retrospective's new hook and build gate reviewed by nobody. The late Claude pass then found 2 HIGH defects in that code. **5.1.1 was REMOVED the same day (Harold)**: there is no code review before Manual Validation any more; 7.7.1 reviews what will actually merge, using the 5.1.1 procedure (related-patterns grep, test-assertion sibling sweep, two-phase review for cross-cutting policies).
  - **Automatic Copilot review is OFF.** The repository ruleset's "Automatically request Copilot code review" rule was removed 2026-10-06 (ruleset now "PR Rules (All Branches)"). Do not re-enable it. If a Copilot review appears that nobody requested, someone's PERSONAL Copilot setting ("Automatic Copilot code review", github.com/settings/copilot) is on -- the repo cannot disable that source.
  - **Start all four in parallel**:
    1. **Copilot, requested by hand** with the GraphQL `requestReviews` mutation (bot id `BOT_kgDOCnlnWA`, `union: true`) -- the procedure and its verification are in the `copilot-pr-review` skill. Verify the request through GraphQL `reviewRequests` or the issue timeline, NEVER the REST `requested_reviewers` endpoint (it does not list bot reviewers). Wait by polling reviews with a `startswith("copilot")` match (the REST login carries a `[bot]` suffix).
    2. **`pr-review-toolkit:code-reviewer`** on the FULL sprint diff (`origin/develop...HEAD`), with the related-patterns / sibling grep and, for any new exception type, the catch-chain walk (CLAUDE.md, Sprint 73/75 rules).
    3. **`pr-review-toolkit:silent-failure-hunter`** on the same diff.
    4. **`pr-review-toolkit:comment-analyzer`** on the sprint's changed CODE files (comments and doc comments only: does each one state what the code does?). Added Sprint 87 retro i10 = c (Harold, 2026-12-12): comments and docs that stated what the code does not do reached 7.7.1 in Sprints 84, 85, 86 (6) and 87 (5: "Nothing is lost", "every color", "the app's compileSdk", "exact names as listed there", version rows at +25). Its findings are dispositioned like the others.
    Run the three toolkit agents in the background. Name all four launches in the next message to Harold. Paste the Progress and restart block into every toolkit prompt (F317).
  - **Disposition every finding** (all four sources) with these fields: **What** (quoted or summarized), **Why** (context), **Impact** (what changes if addressed), **Recommendation** -- `Fix now` (with proposed change), `Add to backlog` (title + rationale), or `Not applicable` (reasoning). **Fix review findings WITHOUT asking** (Harold, 2026-10-08, Sprint 77: *"I asked for a numbered list for alternatives ... as the Question and Answer format - I did not realize I had asked for that to be applied to all PR review identified fixes - that is not needed. None of these needed approval from the Chief Architect or Chief Developer."*). Ask Harold -- as a numbered list he can answer by digit -- ONLY for a finding whose fix is a decision-class change (architecture, a prior development decision, or sprint scope; CLAUDE.md "Decision-Class Taxonomy") or that you recommend sending to the backlog or marking not applicable (both are scope decisions). Everything else is fixed, tested, pushed and REPORTED afterwards with its What / Why / prevention / fix, in the 7.7.1 evidence line and the readiness message.
  - **SIZE LIMIT on fixing without asking** (Harold, 2026-10-09): fix a finding without asking ONLY when it can be resolved effectively by changing **fewer than 4 code files AND fewer than 600 lines of code**. If the effective fix needs **4 or more code files, OR 600 or more lines**, STOP and ask Harold before writing it -- as a numbered list: the finding, the proposed fix, its file count and line estimate, and the alternatives (for example, a smaller instance fix now plus a backlog card for the prevention).
    - **Counting**: per finding (findings resolved by one shared change count together). Code files are production, script and hook source (`mobile-app/lib/`, `mobile-app/android/`, `mobile-app/windows/`, `scripts/`, `.claude/hooks/*.ps1`). Tests, test helpers, hook test cases and fixtures, and docs do NOT count. Lines are added plus removed in the counted files (`git diff --numstat`).
    - **When**: estimate BEFORE writing the fix. The prevention-first extension below counts toward the limit. If a fix grows past the limit while it is being written, stop and ask then; do not finish it first.
    - **Record** each fix's code-file and line count in the 7.7.1 evidence line, so the limit can be checked afterwards.
    - (Sprint 77 calibration: finding 5, the Replace question on every add path, changed 7 code files / ~280 lines and would have been asked; the IMAP sign-in fix, 3 code files / ~300 lines, would not.)
  - **PREVENTION FIRST -- applies to EVERY PR reviewer comment and suggestion** (Copilot, pr-review-toolkit, Harold's own review; Harold, 2026-10-06, verbatim): *"Ensure that all fixes first attempt to prevent the problem from happening, then revert to fixing (as you have been for the last 70+ sprints) or implementing additional controls if absolutely necessary. Look for ways of extending current method of preventions 'connected' to the current comment/issue when it makes more sense than creating a new method."* In practice, each `Fix now` states, in this order:
    1. **Prevention**: how the defect CLASS is made impossible or caught automatically next time -- a type, a single shared helper the call sites must use, a test or policy gate, a hook. Name it, or say plainly why none fits.
    2. **Extend before adding**: the EXISTING prevention connected to this finding (the gate, hook, helper or test that already guards the neighbouring case) and how it is extended. Create a new mechanism only when extending the existing one makes less sense, and say why.
    3. **Fix**: the change to this instance -- the fallback when prevention is not possible, never the default.
    4. **Additional control**: only if absolutely necessary, with the reason.
    A finding fixed only at the instance, with no prevention line, is not dispositioned.
  - **Apply** approved `Fix now` items as commits on the sprint branch, each with a mutation check when it guards a bug (`scripts/mutation-test.py`), then analyzer + full suite green and push. File approved `Add to backlog` items in ALL_SPRINTS_MASTER_PLAN.md. Reply to and resolve every Copilot thread.
  - **No automatic re-review.** A fix commit does not trigger Copilot again. If the fixes change behavior substantially, say so to Harold and offer one more 7.7.1 round; do not run it unasked.
  - **Record the evidence** in `SPRINT_N_PLAN.md` as ONE canonical bullet (the close-out hook `verify-closeout-complete.py` check 3d-2 blocks a close-out claim from Sprint 77 on if it is missing, empty, or `PENDING`):
    `- **7.7.1 final code reviews**: <date>, Copilot <result>; files given N / confirmed read M (code-reviewer), M (silent-failure-hunter); code-reviewer <counts>; silent-failure-hunter <counts>; <Fix now / backlog / N/A dispositions, each Fix now with its code-file / line count>; commits <hashes>; improvement review <result, or "no improvement commits">; CI run 1 <result>`
  - **Skip condition**: none for the toolkit reviews. If Copilot genuinely cannot be attached (the request returns an error), record that on the marker line and continue with the toolkit reviews.
  - **Model**: top tier (Fable/Opus) for the disposition analysis.

  **RE-VERIFY THE VERSION BUMP FIRST (F190, Sprint 66).** The bump happened at 3.7.0b, before
  the sprint's content was fully known. Now that retrospective improvements have landed, confirm
  the KIND is still right: if `[Unreleased]` contains a `feat` but the sprint took a PATCH bump,
  correct it to MINOR now. This is the LAST cheap moment -- after this the number is what testers
  and the Store see. It does NOT normally change during PR review; if it changes here, say so in
  the retrospective so the reason is on record.

  After all approved improvements are applied and committed, proceed to the remaining Phase 7.7 mandatory completion updates (CHANGELOG entry for sprint summary if not already present, ALL_SPRINTS_MASTER_PLAN.md Last Completed Sprint update, Past Sprint Summary table row, etc.) and then to Phase 7.8.

  ---

  **Violation handling**: If you discover you have written Harold-role feedback yourself before receiving his input, OR you have skipped the combine-and-display step, OR you auto-applied improvements without Harold's now-vs-backlog decision: STOP immediately, move any incorrectly-authored content to `docs/sprints/drafts/`, mark the sprint Phase 7 as INCOMPLETE in `docs/ALL_SPRINTS_MASTER_PLAN.md`, and restart at Step 1. Do not attempt to retroactively justify the drafted content.

- [ ] **7.4 Record Harold's Feedback Verbatim** (was "Provide Claude Feedback" -- Claude's feedback is now drafted in 7.3 Step 2)
  - Open `docs/sprints/SPRINT_N_RETROSPECTIVE.md` and paste the 14-categories template
  - Record Harold's exact words per category (combined PO/SM/Lead line acceptable)
  - Copy Claude Code Development Team lines from the Step 2 draft
  - See Phase 7.3 Step 3 above for full instructions

- [ ] **7.4.1 Architecture Compliance Check** (MANDATORY - Added Sprint 30)
  - **Purpose**: Verify sprint code changes are consistent with documented architecture. Second safety net after Phase 3.6.1.
  - **Check**: Review all code changes in this sprint against:
    - `docs/ARCHITECTURE.md` -- Are new/changed components, services, screens, database tables reflected?
    - `docs/ARSD.md` -- Are design specifications still accurate after sprint changes?
    - `docs/adr/*.md` -- Were any ADR decisions violated or extended without documentation?
  - **Determine**:
    - (a) Do architecture docs need updating to reflect sprint changes? If yes, add to Phase 7.7 updates.
    - (b) Did code changes diverge from approved architecture without prior approval? If yes, flag for Scrum Master review -- code may need reverting or architecture may need formal update.
  - **If no code changes** (documentation/analysis sprint): Note "No code changes -- architecture compliance N/A" and proceed
  - **Rationale**: Catches architecture drift that slips through planning. Ensures docs stay current with every sprint. (Learned Sprint 30)

- [ ] **7.4.5 Combine and Display Retrospective** (Added Sprint 34, Step 4 of Retrospective Protocol)
  - Display the combined retrospective in chat per the format in Phase 7.3 Step 4 above
  - No border lines (header line OK, fields OK, wrapping within fields OK, spacing between fields OK)
  - Both Harold's and Claude's feedback shown together per category
  - This is a presentation step -- the official retrospective file already contains the same content from Step 3

- [ ] **7.5 Propose Improvements from Combined Feedback** (Updated Sprint 34, Step 5 of Retrospective Protocol)
  - Review the combined retrospective for improvement opportunities
  - Sources: any of the 14 categories from either Harold or Claude, plus Harold's explicit suggestions, plus cross-cutting themes, plus the **7.7.1 findings by class** (every class that recurs from an earlier sprint's 7.7.1 line MUST get a prevention proposal -- Harold, 2026-10-23)
  - Improvements may be of ANY type: process, code, tests, architecture, documentation, tooling
  - Format per proposal: `i1`-`i<n>` with What it is / Source / What it prevents and/or catches / Prevention or control / Extends / Long-term value / Evidence / Effort / lettered Options a.-z. with pros, cons and one (Recommendation) -- the template is in STEP 5 above (Harold, 2026-11-07)
  - Display all proposals in chat for Harold's review -- do NOT auto-apply

- [ ] **7.6 Harold Decides: Apply Now or Add to Backlog** (Updated Sprint 34, Step 6 of Retrospective Protocol)
  - Ask Harold for the option letter of each proposal: `i1. a i2. c ...` or `all as recommended` (Harold, 2026-11-07)
  - Default expectation: most improvements are faster to do now before the next sprint
  - Blanket disposition (all now / all backlog) acceptable
  - Record Harold's decisions in retrospective document under "Improvement Decisions" section
  - Wait for Harold's reply before proceeding to 7.7

- [ ] **7.7 Apply Approved Improvements + Update Documentation** (Updated Sprint 34, Step 7 of Retrospective Protocol)

  **Step 7a: Apply "apply now" improvements to the current sprint**:
  - For each Step 6 proposal Harold marked "apply now":
    - Implement as additional commits on the existing sprint branch (NOT a follow-up PR)
    - Improvement type can be: process docs, code, tests, architecture, hookify rules, memory entries, tooling
    - Re-run `flutter analyze` and `flutter test` after any code/test changes
    - Update CHANGELOG.md if user-facing
    - Push commits to the existing PR branch (PR #N still tracks the sprint)
  - For each Step 6 proposal Harold marked "add to backlog":
    - Add as a numbered F-item to `docs/ALL_SPRINTS_MASTER_PLAN.md` HOLD section (or appropriate priority tier)
    - Include detail section if non-trivial
    - Cross-reference originating retrospective and category
  - For each Step 6 proposal Harold marked "skip":
    - Note in retrospective "Improvement Decisions" section that it was reviewed and declined
    - No further action

  **Step 7b: Mandatory sprint completion updates**:
  - [ ] **Update CHANGELOG.md** (MANDATORY - see Step 3 in "After Sprint Approval")
    - Add entry under `## [Unreleased]` section
    - Format: `### YYYY-MM-DD` with sprint summary
    - Include all user-facing changes from sprint
    - Reference PR number: `(PR #NNN)`
    - **Format Reference**: See CLAUDE.md Changelog Policy for detailed format

  - [ ] **Update ALL_SPRINTS_MASTER_PLAN.md** (MANDATORY - follow Maintenance Guide rules)
    - Update "Last Completed Sprint" section with Sprint N details (objective, tasks, PR link)
    - Add row to "Past Sprint Summary" table
    - Remove completed items from "Next Sprint Candidates" table
    - Remove completed feature/bug detail sections from "Feature and Bug Details"
    - Update priorities or add new items discovered during sprint
    - **Reference**: See "Maintenance Guide" at top of ALL_SPRINTS_MASTER_PLAN.md for all rules

  - [ ] **Create Sprint Retrospective Document** (MANDATORY)
    - Create `docs/sprints/SPRINT_N_RETROSPECTIVE.md`
    - Use template from `docs/SPRINT_RETROSPECTIVE.md`
    - Record feedback, improvements, and action items
    - **TIMING**: Do NOT create the retrospective document until AFTER manual validation (Phase 5) and all testing feedback rounds are complete. Creating it before testing produces stale metrics and incomplete scope. (Learned Sprint 19)

  - [ ] **Create Sprint Summary Document** (MANDATORY - can be deferred to Phase 3.2.1 of next sprint)
    - Create `docs/sprints/SPRINT_N_SUMMARY.md`
    - Content: Sprint objective, tasks completed, deliverables, estimated vs actual duration, key decisions, lessons learned
    - **If created now**: Use current sprint context (most accurate)
    - **If deferred**: Created in Phase 3.2.1 of Sprint N+1 from CHANGELOG, git history, and retrospective

  - [ ] **Update ARCHITECTURE.md** (CONDITIONAL - when architecture changes occur)
    - If sprint introduced new components, patterns, or architectural changes
    - Update relevant sections of `docs/ARCHITECTURE.md`
    - Skip if sprint was purely bug fixes, documentation, or minor UI changes

- [ ] **7.7.5 FINAL PR GATE + announce readiness** (PR lifecycle checkpoint #4 -- MANDATORY, Sprint 42, Harold's spec)
  - **Gate -- ALL of these must be COMPLETE before this step**:
    - [ ] Manual validation complete (Lead Developer signed off, Phase 5.3 loop done)
    - [ ] Sprint retrospective complete (4 roles x 14 categories)
    - [ ] Retrospective improvements complete (all "apply now" IMPs implemented + committed per 7.7; "backlog" IMPs filed)
    - [ ] 7.7.1 final code reviews complete -- Copilot (requested by hand) AND pr-review-toolkit code-reviewer + silent-failure-hunter + comment-analyzer (Sprint 87 i10) -- and the `7.7.1 final code reviews` marker recorded in SPRINT_N_PLAN.md
    - [ ] Every 7.7.1 finding dispositioned (Fix now committed + green, backlog filed, N/A reasoned; Copilot threads replied to and resolved)
    - [ ] Every 7.7.1 fix over the size limit (4+ code files or 600+ lines) was asked of Harold BEFORE it was written, and his answer applied
    - [ ] Every recurring 7.7.1 finding class (2+ findings this sprint, or seen in an earlier sprint's 7.7.1 line) has a 7.5 prevention proposal with Harold's decision recorded
    - [ ] 7.7.1 improvement review done ONCE on the improvement commits (or "no improvement commits") and recorded on the 7.7.1 evidence line; findings at or over the size limit filed for the next sprint's Phase 1 refinement; CI run 1 (started by hand on the draft branch) green or its failures fixed
  - **Set the PR to "Ready for Review" NOW** -- `gh pr ready <PR#>`. This is the ONE draft -> ready conversion of the sprint. Confirm `gh pr view <PR#> --json isDraft,mergeable` shows `isDraft:false`, `mergeable:MERGEABLE`.
  - **Confirm CI run 2 is green on that HEAD** -- `gh pr checks <PR#> --watch`. It fires on `ready_for_review`; run 1 already ran on the draft during the improvement review. A CI failure is fixed on the branch and pushed (CI runs again); never set the PR back to draft to hide it. Do not announce until CI is green.
  - **Action**: give the PR a **final update IF anything needs updating** (description reflects final scope/IMPs/review fixes). **If nothing changed since the last update, NO update is required** -- do not churn the PR for its own sake.
  - **THEN notify the Product Owner / Scrum Master that the PR is ready for FINAL APPROVAL.** This is the ONE readiness announcement of the sprint -- it does not happen earlier (not at 6.5, not at "Phase 6 done", not during the retrospective).
  - On merge, Phase 6.6 fires (open the next sprint branch immediately).

- [ ] **7.8 Summarize Review Results**
  - Provide summary of review findings
  - List which improvements were selected for implementation
  - Confirm PR was readied for final approval at 7.7.5

- [ ] **7.9 Proactive Next Steps** (MANDATORY after sprint completion)
  - **[UPDATED F170, Sprint 61]** After the sprint PR merges to `develop`, the default next step is
    **Phase 8: The Release Cycle** -- NOT "start the next sprint". Starting Sprint N+1 directly skips
    the `main` merge, the completeness sweep, the Store release, and scope selection.
  - Present these options:
    1. **Phase 8 Release Cycle** (DEFAULT): proceed through the cycle below
    2. **Sprint Review**: conduct the retrospective (if not already done in Phase 7)
    3. **Ad-hoc Work**: unplanned tasks or investigations outside the sprint framework
  - **Template**:
    ```
    Sprint N complete! What would you like to do next?

    1. [RELEASE] Phase 8 Release Cycle (default -- see SPRINT_EXECUTION_WORKFLOW.md Phase 8)
    2. [CHECKLIST] Sprint Review (if not already conducted)
    3. [CONFIG] Ad-hoc work (tasks outside sprint framework)

    Please let me know your preference.
    ```
  - Do NOT assume what user wants - always present options
  - This keeps momentum and clarifies next steps

---

## Branch Naming Convention

Format: `feature/<YYYYMMDD>_Sprint_<N><optional_suffix>`

**Examples**:
- `feature/20260124_Sprint_2` - Basic Sprint 2
- `feature/20260124_Sprint_2_Rule_Migration` - Sprint 2 focused on rule migration
- `feature/20260124_Sprint_3_Database_Cleanup` - Sprint 3 for database cleanup

**Components**:
- `feature/` - Branch type (always feature for sprint work)
- `YYYYMMDD` - Date sprint started (ISO 8601 format)
- `Sprint_<N>` - Sprint number (Sprint_1, Sprint_2, etc.)
- `<optional_suffix>` - Optional description of main focus area

---

## GitHub PR Template for Sprint PRs

```markdown
## Summary
Brief description of what this sprint delivers.

## What's Included

### Task A: <Task Name>
- Commit: <hash>
- Files: List of files
- Description: What was done

### Task B: <Task Name>
- Commit: <hash>
- Files: List of files
- Description: What was done

### Task C: <Task Name>
- Commit: <hash>
- Files: List of files
- Description: What was done

## Code Quality
- [OK] <N> tests passing (was <M> before)
- [OK] Zero code analysis issues
- [OK] <X> lines of code added
- [OK] <Y> lines of code removed/refactored

## Related GitHub Issues
- Closes #XX (Task A)
- Closes #YY (Task B)
- Closes #ZZ (Task C)

## Test Coverage
- Unit tests: <N> new tests
- Integration tests: <N> scenarios covered
- Manual validation: <list of scenarios tested>

## Files Modified/Created

### Created (<N> files):
- lib/core/storage/file.dart (X lines)
- test/unit/file_test.dart (Y lines)

### Modified (<N> files):
- pubspec.yaml
- lib/adapters/storage/app_paths.dart

## Next Steps
- [ ] Manual integration testing (Phase 5.3 acceptance criteria above)
- [ ] Loop until Manual integration testing is noted complete by the Lead Developer
  - [ ] Feedback from Manual integration testing
  - [ ] Required updates from testing feedback completed in current sprint (not always)
  - [ ] Required additions to backlog from testing feedback (not always)
- [ ] Code review
- [ ] Sprint <N> retrospective (Phase 7, mandatory)
- [ ] Merge to develop when approved
- [ ] Begin Sprint <N+1>

Generated with [Claude Code](https://claude.com/claude-code)
```

> **Canonical "Next Steps" progression (Sprint 38 retrospective, 2026-05-18)**: The order above is the canonical post-development sequence and MUST NOT be reordered. Specifically:
>
> 1. **Manual integration testing comes FIRST** -- not code review. The Lead Developer (Harold) must complete testing and explicitly mark it complete before Code Review begins.
> 2. **Testing is a loop, not a single step** -- testing feedback can produce in-sprint fixes (Round 1, 2, ..., N) or backlog additions for future sprints. Each loop iteration is in-sprint work and does NOT trigger an early stop.
> 3. **Code Review happens AFTER testing complete** -- reviewing code that still has open testing-feedback fixes wastes review effort.
> 4. **Retrospective is BEFORE merge** -- the retrospective can surface fixes that must land before merge.
> 5. **Sprint N+1 begins only AFTER merge to develop** -- starting Sprint N+1 with Sprint N still unmerged risks divergent branch state.
>
> **[CORRECTED F170, Sprint 61 -- approved by Harold at Phase 3.7, 2026-08-17]** Rule 5 was
> necessary but not sufficient: it jumped straight from the `develop` merge to Sprint N+1, omitting
> four steps the project actually performs every time. The merge to `develop` is the START of
> **Phase 8: The Release Cycle**, not the end of the sprint's sequence. The corrected tail is:
>
> 6. **`develop` merges to `main`** (Harold only). This runs IN PARALLEL and does NOT block the
>    next step -- but it IS a hard precondition of the Store MSIX build (see Phase 8).
> 7. **Backlog Refinement pass 1 -- the COMPLETENESS SWEEP**: verify every sprint-close step was
>    actually captured and completed. This is not scope selection.
> 8. **The Microsoft Store release** (`STORE_RELEASE_PROCESS.md`), which builds from `main`.
> 9. **Backlog Refinement pass 2 -- SCOPE SELECTION**, once the Store submission is in process.
> 10. **THEN Phase 3 planning for Sprint N+1.**
>
> The five original rules are unchanged in intent; this adds the steps that were missing.



---

## Testing Cycle Details

### Compilation
```bash
# Windows desktop
cd mobile-app
flutter build windows

# Android
python scripts/build-apk.py

# Run app
flutter run
```

### Testing
```bash
# All tests
flutter test

# Specific test file
flutter test test/unit/rule_evaluator_test.dart

# With coverage
flutter test --coverage
```

### Code Quality
```bash
# Analysis
flutter analyze

# Format check
dart format --set-exit-if-changed lib/
```

---

## Common Issues & Resolutions

### Issue: Tests fail after changes
**Resolution**:
1. Identify failing test
2. Understand what changed
3. Update test or fix implementation
4. Re-run tests

### Issue: Code analysis shows new warnings
**Resolution**:
1. Fix the warning (do not ignore)
2. Add proper imports/types
3. Re-run analysis to verify

### Issue: Need to add tests
**Resolution**:
1. Create test file in appropriate directory
2. Write tests to cover new code paths
3. Run full test suite to verify

### Issue: Blocking bug discovered during Sprint
**Resolution**:
1. Document in GitHub issue
2. Assess impact on sprint scope
3. Either: (a) Add to sprint and adjust timeline, OR (b) Create follow-up issue for next sprint
4. Notify user immediately

---

## Success Criteria for Sprint Completion

### Before PR Submission (Phase 5 Complete)
- [OK] All sprint cards completed
- [OK] All tests passing (100% pass rate)
- [OK] Zero code analysis errors
- [OK] Local code review completed
- [OK] No blockers remaining

### When PR Submitted (Phase 6 Complete)
- [OK] All commits pushed to remote
- [OK] PR created to `develop` branch (NOT main - critical requirement)
- [OK] PR fully documented (see GitHub PR template)
- [OK] Sprint card issues referenced in PR description, one keyword per card (Closes #XX, Closes #YY, Closes #ZZ)
- [OK] User notified and ready for review

### When PR Approved (Phase 7 Complete)
- [OK] Sprint review COMPLETED (MANDATORY - see Phase 7 above)
- [OK] User feedback collected
- [OK] Improvement suggestions documented
- [OK] Agreed-upon improvements applied to documentation
- [OK] Ready for merge

**[WARNING] CRITICAL**: Phase 7 must be completed BEFORE merge. This is not optional.

### After Merge (Cleanup Complete)
- [OK] PR merged to develop
- [OK] Feature branch RETAINED (local and remote) -- Harold's policy: never delete sprint branches
- [OK] All related GitHub issues closed
- [OK] Sprint retrospective documented (if applicable)
- [OK] Ready to begin next sprint

---

## After Sprint Approval - Merge & Cleanup

Once user approves PR:

1. **Merge to develop**
   - PR approved and merged via GitHub
   - **Do NOT delete the remote branch on merge** -- in the GitHub PR merge UI, leave "Delete branch" unchecked, or restore the branch if it was auto-deleted
   - **Do NOT delete the local feature branch** -- Harold's policy retains all sprint branches indefinitely for historical reference (Sprint 38 policy clarification, 2026-05-05)

2. **Close All Related GitHub Issues**
   - Find all sprint card issues referenced in PR (e.g., #60, #61)
   - Close each issue: `gh issue close #N --reason "completed"`
   - Verify all sprint cards show "Closed" status on GitHub
   - **Note**: since 2026-10-14 (Sprint 79, F288) `develop` is the default branch, so GitHub closes issues when the PR merges into `develop` if the PR body mentions "Closes #N". Still verify all are closed
   - **Review ALL open issues**: Run `gh issue list --state open` and close any that were resolved by this sprint or prior work but not yet closed

3. **Update Sprint Completion Documentation** (MANDATORY)

   - [ ] **Update CHANGELOG.md** (MANDATORY)
     - Add entry under `## [Unreleased]` section
     - Format: `### YYYY-MM-DD` with sprint summary
     - Include all user-facing changes from sprint
     - Reference PR number: `(PR #NNN)`
     - See CLAUDE.md Changelog Policy for format

   - [ ] **Update ALL_SPRINTS_MASTER_PLAN.md** (MANDATORY)
     - Navigate to Sprint N section
     - Add completion metadata:
       ```markdown
       ### Sprint N: [Title] (COMPLETED - YYYY-MM-DD)
       - Estimated Duration: Xh
       - Actual Duration: Yh (Z% variance)
       - Model Used: Haiku/Sonnet/Opus
       - Tasks Completed: N/N
       - Lessons Learned:
         - [Key lesson 1]
         - [Key lesson 2]
       - Improvements Implemented:
         - [Improvement 1] -> Updated [file]
       ```
     - Update future sprint dependencies if needed
     - Update risk assessments based on lessons learned

   - [ ] **Create Sprint Retrospective Document** (if review conducted)
     - Create `docs/sprints/SPRINT_N_RETROSPECTIVE.md`
     - Record what went well, what could improve
     - Document improvements implemented
     - Link to PR for code artifacts
     - See `docs/SPRINT_RETROSPECTIVE.md` for template

4. **Feature branch retention (Harold's policy -- Sprint 38 clarification, 2026-05-05)**
   - **Sprint feature branches are NEVER deleted** (local or remote). Harold retains them indefinitely for historical reference.
   - Do NOT auto-delete the branch after merge.
   - Do NOT suggest `git branch -d` or `git push origin --delete` for sprint branches.
   - Even when GitHub's PR merge UI offers "Delete branch", leave it unchecked. If a branch is auto-deleted on merge, restore it from the PR's "Restore branch" button.
   - Stale branches in `git branch` output are expected and intentional.

---

---

## Phase 8: The Release Cycle

**Added F170 (Sprint 61), approved by Harold at Phase 3.7 on 2026-08-17.** This is the AUTHORITATIVE
definition; every other document cross-references this section rather than restating it.

**Naming note**: this is "Phase 8" or "the Release Cycle" -- deliberately NOT "Step 7", which already
means two different things in this repo (`STORE_RELEASE_PROCESS.md` Step 7 = post-submission
close-out; the Phase 7 retrospective protocol's Step 7 = apply approved improvements).

### Why this exists

The project ran this cycle for many sprints without it being written down anywhere. The only
artifact that described it was `.claude/sprint_status.json` -- a STATE file carrying hand-written
prose, doing a process document's job. The cost was concrete: a close-out hook fired as a false
positive three times in one session because no document told it this window existed.

### The cycle

Runs after EVERY sprint PR merge to `develop`. Not conditional on what the sprint contained.

| # | Step | Owner | Blocking? |
|---|------|-------|-----------|
| 1 | Sprint PR merged to `develop` | Harold | Starts the cycle |
| 2 | `develop` merged to `main` | Harold | **NO** -- runs in parallel; see the dependency note |
| 3 | **Backlog Refinement pass 1 -- COMPLETENESS SWEEP**, ending with the slate shown to Harold (recommendation first) | Claude | Yes, before step 4 |
| 4 | **Microsoft Store release** (`STORE_RELEASE_PROCESS.md`) | Claude builds, Harold uploads | Yes, before step 4b |
| 4b | **Google Play release** (`GOOGLE_PLAY_RELEASE_PROCESS.md`), after the MSIX build finishes, never in parallel | Claude builds, Harold uploads | Yes, before step 5 |
| 4c | **iOS TestFlight upload from `main`** (see "Platform scope") | Claude starts the workflow, Harold installs on the iPad | No -- runs in CI beside 4b |
| 5 | **Backlog Refinement pass 2 -- SCOPE SELECTION** (selection only; the slate was shown in step 3) | Harold selects | Yes, before step 6 |
| 6 | Phase 3 planning for the next sprint | Claude | -- |

**The post-merge prompt (register q32 = b, Harold 2026-12-13)**: "PR merged to develop and main. Run Phase 8."
is a complete instruction. This section, and the documents it names, hold everything that prompt used to say by hand.

### The `main`-merge dependency (Harold, 2026-08-17)

**Do NOT wait for the `main` merge. DO confirm it before building the MSIX.**

Harold performs the `develop` -> `main` merge himself, so step 2 proceeds in parallel with step 3 --
blocking refinement on it wastes time. But the Store MSIX is built from the PROD WORKTREE ON `main`,
so a build started before the merge lands silently packages stale code.

The confirmation is a build-time PRECONDITION, not a waiting step: verify `main` actually contains
this sprint's merge before building.

**And it is not only a verification -- PULL THE PROD WORKTREE. Every release. No exceptions.**

The prod worktree is a SEPARATE checkout that nothing in the sprint updates. Not the sprint
branch, not the PR merge, not the `develop` -> `main` merge. It sits at whatever commit the last
release left it at, so **it is stale by default at every release** -- the normal case, not the
exception.

```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod
git checkout main
git pull origin main
git status -sb          # must NOT report "behind"
git log --oneline -1    # must match origin/main
```

**Caught three sprints running, and getting worse: 33 commits behind in Sprint 60, 52 in Sprint
66, 47 in Sprint 68.** None was noticed by looking; each was caught only because the step was
walked deliberately.

**A stale worktree fails SILENTLY and convincingly.** `flutter clean`, `pub get` and
`msix:create` all succeed. The MSIX builds. It carries the NEW version number wrapped around the
OLD code. Every Step 4 verification still passes, because those checks prove the build is a
genuine prod build -- they cannot tell you it was built from the wrong commit. The failure
surfaces only after customers install it and the sprint's fixes are missing.

Full procedure: `STORE_RELEASE_PROCESS.md` Step 3.0.

### Version bump independence (Harold, 2026-08-17)

The dev version bump may happen BEFORE or AFTER the `main` merge; the two are independent, because
the bump lands in the NEXT sprint's branch, which never touches `main`. This dissolves what
`STORE_RELEASE_PROCESS.md` previously presented as an unresolved ordering ambiguity. The only real
constraint is the build-time precondition above.

### The two refinement passes are DIFFERENT

They share a document (`BACKLOG_REFINEMENT.md`) and a format, but not a purpose:

| | Pass 1 -- Completeness Sweep | Pass 2 -- Scope Selection |
|---|---|---|
| **When** | Immediately after the merge | After the Store submissions are in process |
| **Purpose** | Confirm every sprint-close step was captured and completed, then show the slate | Choose the next sprint's scope |
| **Output** | Corrections and gap-fills; then the slate (`BACKLOG_REFINEMENT.md` "Backlog Presentation Format", all items), with Claude's recommendation for the next sprint placed BEFORE the slate | A Product-Owner-selected scope feeding Phase 3 |
| **Selection?** | **NO** -- Harold reads the slate while the releases run; selecting here is premature | **YES** -- selection only; the slate is not presented again unless Harold asks |

**Why the slate moved to pass 1 (register q32 = b, Harold 2026-12-13)**: Harold reads it during the store releases,
so showing it at pass 2 made him wait. Pass 1 still selects nothing.

Running only one pass is the failure mode this distinction prevents: scope gets picked while
close-out gaps are still open, and those gaps then surface mid-sprint.

### Platform scope

Every cycle releases on three platforms (register q32 = b and q33 = a, Harold 2026-12-13):

- **Windows**: step 4, the MSIX from the prod worktree on `main` (`STORE_RELEASE_PROCESS.md`).
- **Android**: step 4b, the AAB built with `python mobile-app\scripts\build-with-secrets.py --build-type release
  --output aab` and checked with `verify-aab-play-requirements.py` (`GOOGLE_PLAY_RELEASE_PROCESS.md`). It starts
  only after the MSIX build finishes: the two builds share `mobile-app/build/` and must never run together. Play
  has shipped every cycle since Sprint 66; the earlier text here, "NOT part of this cycle today", was stale.
- **iOS**: step 4c, `gh workflow run ios.yml --ref main -f testflight=true` (job "iOS signed build and TestFlight
  upload", about 16 minutes in CI, no Mac needed). Then Harold installs the build from TestFlight on the iPad.
  - Apple needs a new build number for each upload, and within one version each must be higher than the last
    (TN2420). The `+N` in `pubspec.yaml` is shared with the Play versionCode. Step 4c runs with no `build_number`
    input, and `ios.yml` then uploads `<N>.1` (27.1 for +27; register q41 = d). Mid-sprint TestFlight uploads use
    the `ios.yml` input `build_number` with `<N>.0.<k>` (27.0.1, 27.0.2; Sprint 88 Task 1, register q36 and q41),
    which are all lower than `<N>.1`:
    `gh workflow run ios.yml --ref <branch> -f testflight=true -f build_number=<N>.0.<k>`. The input takes one to
    three dot-separated integers; the job fails before any signed build on anything else, and prints the
    `CFBundleVersion` it built. If TestFlight already holds `<N>.1`, skip 4c and record why.
  - Step 4c is TestFlight only. App Store submission joins this step when F67d (privacy manifest, App Privacy
    answers, listing with iPhone screenshots, App Review) is done.
  - First cycle with this step: the Sprint 88 cycle. The Sprint 87 cycle (0.26.1) skipped it, because TestFlight
    already held 0.26.1 (26).
- Record every platform's result in `docs/STORE_VERSION_STATUS.md` and `.claude/sprint_status.json` `store_release`.

### Tooling that knows about this window

- `.claude/hooks/verify-closeout-complete.py` -- its `pr_number` check is gated on `plan_approved`,
  because `pr_number` is legitimately null across this entire cycle (fixed 2026-08-17 after three
  false positives).
- `.claude/hooks/sprint-auto-advance.py` -- asking Harold questions during this cycle is CORRECT,
  not an auto-advance violation; the enforcement window is Phase 3.7 approval to Phase 5.3 only.
- `.claude/sprint_status.json` `current_sprint.status` -- keep it current; it is how a resumed
  session knows which part of the cycle it is in.

**Version**: 2.0
**Last Updated**: February 16, 2026
**Updates in 2.0**:
- Renumbered all phases for clarity and extensibility (Issue #160)
- Phase -1 -> Phase 1 (Backlog Refinement)
- Phase 0 -> Phase 2 (Sprint Pre-Kickoff)
- Phase 1 -> Phase 3 (Sprint Kickoff & Planning)
- Phase 2 -> Phase 4 (Sprint Execution)
- Phase 3 -> Phase 5 (Code Review & Testing)
- Phase 4 -> Phase 6 (Push to Remote & Create PR)
- Phase 4.5 -> Phase 7 (Sprint Review & Retrospective)
- Added Phase Numbering Reference table
- All sub-phase numbers updated consistently (e.g., 4.5.0 -> 7.1, 4.5.8 -> 7.9)

**Updates in 1.2**:
- Enhanced Phase 5.3 pre-testing checklist with explicit build/run steps (Issue #115)
- Added step-by-step sub-items: build, verify, launch, sanity check, notify, monitor
- Clarified Claude Code responsibilities for app preparation before user testing
- Added platform-specific build commands (Windows and Android)

**Updates in 1.1**:
- Added Phase 7: Sprint Review process (user feedback, improvements, documentation)
- Added Phase 2: Pre-Sprint Verification checklist (prevents missed steps on continuation)
- Added "After Sprint Approval - Merge & Cleanup" section
- Emphasized "Push to Remote" as CRITICAL step with note about preventing missed steps
- Updated Success Criteria to show progression through phases

**Reference**: Based on Sprint 1-16 execution experience
