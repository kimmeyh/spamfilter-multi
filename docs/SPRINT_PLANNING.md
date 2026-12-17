# Sprint Planning and Development Workflow

This document describes the sprint-based development methodology used for spamfilter-multi.

## SPRINT EXECUTION Documentation

**This is part of the SPRINT EXECUTION docs** - the authoritative set of sprint process documentation. Reference these documents throughout sprint work:

| Document | Purpose | When to Use |
|----------|---------|-------------|
| **ALL_SPRINTS_MASTER_PLAN.md** | Master plan for all sprints | Before starting any sprint, after completing a sprint |
| **SPRINT_PLANNING.md** (this doc) | Sprint planning methodology | When planning a new sprint |
| **SPRINT_EXECUTION_WORKFLOW.md** | Step-by-step execution checklist | During sprint execution (Phases 1-7) |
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

## Overview

The spamfilter-multi project uses **time-boxed sprints** focused on delivering one key enhancement that can be:
- Fully developed and tested
- Reviewed and accepted by product managers (Claude Code and user)
- Released as a cohesive feature or bug fix

Each sprint is composed of **Cards** (GitHub issues) broken into **Tasks** assigned to models based on complexity and cognitive load.

---

## Backlog Refinement (On-Demand)

**When**: Requested by Product Owner (not before every sprint)
**Duration**: 30-60 minutes (timeboxed)
**Purpose**: Keep future features prioritized, estimated, and ready for sprint planning

**Triggers for Refinement**:
- Product Owner explicitly requests it
- Significant new features need scoping
- Priorities have shifted due to business changes
- Backlog has grown stale (items over 3 sprints old)
- Major sprint completed that opens new possibilities

**Process Summary**:
1. **Review** - Scan current backlog, identify stale entries
2. **Prioritize** - Re-order based on value, effort, and risk
3. **Estimate** - Update estimates with velocity calibration
4. **Add** - Capture newly identified work items
5. **Cleanup** - Remove obsolete items, update dependencies
6. **Commit** - Push changes to repository

**Detailed Process**: See `BACKLOG_REFINEMENT.md` for complete step-by-step guide.

**Quick Priority Changes**: Minor priority adjustments can be handled during sprint planning without full refinement session.

---

## Sprint Structure

### Sprint Duration
- **Standard sprint length**: 1-2 weeks (user-defined at sprint kickoff)
- **Sprint phases**: Planning → Execution → Review → Retrospective
- **Naming convention**: `Sprint N` where N is sequential (Sprint 1, Sprint 2, etc.)

### Team Roles

| Role | Assigned To | Description |
|------|------------|-------------|
| **Customer Representative** | Harold Kimmey | Represents end-user needs; validates features meet real-world requirements; provides acceptance criteria from the user perspective |
| **Product Owner** | Harold Kimmey | Owns the product backlog; prioritizes work items; approves sprint scope; makes trade-off decisions between features, quality, and timeline |
| **Agile Coach** | Harold Kimmey | Guides process improvement; ensures agile principles are followed; identifies and removes organizational impediments |
| **Agile Coach Assistants** | Claude Code Team | Supports process adherence; flags deviations from sprint workflow; suggests process improvements in retrospectives |
| **Scrum Master** | Harold Kimmey | Facilitates sprint ceremonies; enforces sprint discipline and timeboxes; manages sprint timeline and scope |
| **Assistant Scrum Master** | Claude Code Team | Executes sprint checklist steps; tracks task completion; manages sprint documentation and status updates |
| **Chief Architect** | Harold Kimmey | Makes final architectural decisions; approves ADRs; ensures system coherence and design integrity across sprints |
| **Architecture Development Team** | Claude Code Team | Researches architectural options; drafts ADRs; performs gap analysis; implements approved architectural designs |
| **Chief Developer** | Harold Kimmey | Approves PRs; performs manual validation; makes final implementation decisions; owns merge-to-main authority |
| **Lead Developer** | Claude Code Fable/Opus (top tier, latest) | Complex debugging, performance optimization, critical path features; cross-cutting architectural implementation |
| **Senior Developers** | Claude Code Sonnet (latest, N instances) | Architectural decisions, complex refactoring, multi-file changes, research spikes |
| **Developers** | Claude Code Haiku (latest, N instances) | Straightforward implementation, bug fixes, tests, documentation, single-file changes |
| **Chief Test Engineer** | Harold Kimmey | Defines test strategy; performs manual and exploratory testing; approves test coverage and quality |
| **Senior Test Engineers** | Claude Code Team | Writes unit and integration tests; runs test suites; analyzes test failures and regressions |
| **Production Readiness Team** | Harold Kimmey + Claude Code Team | Build verification, store submission prep, deployment checklists, release validation |
| **User Research** | Harold Kimmey + Claude Code Team | User surveys, testing feedback analysis, competitive research, usability assessment |

**Note**: "Claude Code Team" refers to whichever model (Haiku, Sonnet, Fable/Opus) is executing the current task. Multiple instances may run in parallel via subagents.

### Activities Requiring Fable/Opus (MANDATORY -- the top available tier; Fable 5 preferred when enabled, Opus otherwise. Sprint 49 retro, Harold 2026-07-22)

The following activities require the **top available tier -- Claude Code Fable 5 when enabled, otherwise Opus** (not Sonnet or Haiku). These activities involve broad reasoning, judgment, and synthesis that benefit from top-tier capability:

| Activity | Why Fable/Opus |
|----------|----------|
| **Sprint Planning** (Phase 3.1-3.6) | Weighing priorities, scoping, model assignment, risk assessment across the backlog |
| **Sprint Retrospectives** (Phase 7) | Synthesizing feedback, drafting improvement suggestions, combining multi-perspective ratings |
| **Architecture Deep Dives** (e.g., F60 gap analysis) | Cross-cutting analysis of ADRs, code, and documentation |
| **Security Audits / Deep Dives** (e.g., F68) | OWASP Top 10 reasoning, threat modeling, severity calibration |
| **Research Spikes** (any spike-type sprint) | Exploratory investigation with open-ended scope |
| **Best Practices Research** (any domain) | Synthesizing industry guidance against project constraints |
| **Code Review Analysis** (Phase 7.7.1; was 5.1.1 until 2026-10-06) | Pattern recognition across diff, judgment on convention adherence |
| **ADR Authoring** | Trade-off analysis, architectural judgment |
| **Backlog Refinement** | Prioritization across competing concerns, estimation calibration |

**Verification**: Before starting any of the above activities, confirm the active model is the top available tier (Fable 5 preferred, Opus otherwise). If on a lower-tier model, escalate before proceeding.

**Implementation tasks may use Haiku/Sonnet** as documented in the Model Tiering Strategy section below -- Opus requirement applies only to the planning/analysis activities listed above.

### ADR-First Approach for Architectural Changes

For sprints involving major architectural changes, use an **ADR-first approach**: design the ADR in one sprint (or during planning), get user review and approval, then implement in the next sprint. This produces better results because:
- Design issues are caught before code is written (less rework)
- User provides input on design decisions early (version strategy, data isolation, etc.)
- Implementation sprint has a clear specification to follow
- Learned from Sprint 21 (ADR-0035): thorough ADR design in Sprint 20 led to minimal rework during implementation

### Tooling-Capability Pre-Flight (MANDATORY for "bolt X onto tool Y" items)

For any sprint item that adds a capability **X** on top of an external tool **Y** (test harness, CLI, MCP server, plugin, third-party library), the FIRST sub-task is a ~5-minute **capability spike** proving tool Y can actually do X *before* any feature is built. Do not author the feature, then discover the tool cannot support it.

- **What to prove**: the single primitive the feature depends on. Run it once against the real tool and confirm a real result, not a doc claim.
- **Example spike questions**: "Can the WinWright CLI return an element's `BoundingRectangle`?" / "Does this MCP server expose a write tool, or read-only?" / "Does this CLI subcommand exist and accept these flags?"
- **If the spike fails**: the item is re-scoped or moved to a tool that can do X -- BEFORE estimating or coding.
- **Learned from Sprint 41 (F76)**: a full WinWright layout-bounds visual-regression check (696-line script + runner wiring + baselines) was built and then entirely reverted after discovering the standalone WinWright CLI cannot read element bounds at all (no `get_attribute`; `inspect` has no bounds; `run` rejects attribute/assert steps). A 5-minute spike would have caught this on day one and routed the work straight to F99 (`integration_test`).
- **Also applies to manual-validation steps that depend on an external build/environment succeeding at all** (Sprint 57 retro IMP-1), not just to bolting a new capability onto a tool. Before writing "this manual step is not optional" into a plan, confirm the underlying build/environment actually completes right now -- do not assume it will succeed just because the feature under test does not obviously depend on the part that could fail. **Learned from Sprint 57 (F142)**: the plan called the Android-emulator manual validation step "not optional," but the Android debug build itself failed outright at `:app:processDebugGoogleServices` (a pre-existing, unrelated `google-services.json`/`applicationId` mismatch, F94/F150) -- a mismatch F142's own change had nothing to do with. A one-line pre-flight check ("does an Android debug build even complete on this machine right now") would have caught this during planning instead of during execution, and let the plan pre-scope a fallback (as F149's plan did for its own on-demand-reproduction uncertainty) instead of discovering it live.
- **WinWright-specific pre-flight (MANDATORY before ANY WinWright session -- F153, Sprint 59)**: (1) run `python mobile-app/scripts/enable-screen-reader-flag.py status` and enable if `False` -- the `SPI_SETSCREENREADER` flag gates ALL Flutter semantics visibility, and skipping this check is exactly how F140 (Sprint 54) recorded a wrong "Flutter exposes nothing" conclusion that stood for 5 sprints; (2) prime the semantics tree with one `ww_get_snapshot` immediately after attach/launch, before any other query (Flutter builds semantics lazily -- the first raw query is empty even with the flag on). Full capability/limitation record: `docs/WINWRIGHT_SELECTORS.md` Prerequisites + the F153 section.

### Sprint Phases

#### Phase 1: Planning (Kickoff)
- **Duration**: 30 minutes - 1 hour
- **Participants**: All
- **Inputs**:
  - Sprint goal (1-2 sentence vision)
  - Prioritized backlog of potential Cards
- **Outputs**:
  - Sprint backlog (Cards selected for sprint)
  - Task breakdown for each Card (with model assignments)
  - Acceptance criteria for each Card
  - **SPRINT_<N>_SUMMARY.md** for previous sprint (background process)
  - **SPRINT_N_PLAN.md** for current sprint (MANDATORY - see SPRINT_EXECUTION_WORKFLOW.md § 3.2.2)
- **Process**:
  1. **Create SPRINT_<N>_SUMMARY.md** for previous sprint (background process - see SPRINT_EXECUTION_WORKFLOW.md § 3.2.1)
     - Use retrospective, CHANGELOG, git history, and GitHub issues as sources
     - Update "Past Sprint Summary" table in ALL_SPRINTS_MASTER_PLAN.md
     - Keeps master plan focused on current/future work
  2. User proposes sprint goal and selects Cards
  3. Use `/plan-sprint` skill to analyze each Card and assign models/tasks
  4. Estimate complexity (low/medium/high)
  5. Create GitHub issues with model assignments
  6. Review and commit to sprint backlog

**Example Goal**: "Improve email security by implementing DKIM validation for OAuth providers"

#### Phase 2: Execution (Daily/Throughout Sprint)
- **Duration**: Bulk of sprint time
- **Participants**: Claude Code models (as assigned)
- **Inputs**: Assigned Cards from sprint backlog
- **Outputs**:
  - Completed tasks with passing tests
  - Pull requests linked to Cards
  - Daily progress updates
- **Process**:
  1. Haiku picks up assigned Cards/Tasks, works autonomously
  2. If blocked or needs design input → escalates to Sonnet
  3. If Sonnet cannot complete → escalates to Opus
  4. All task status updates recorded in GitHub issue comments
  5. Blockers reported immediately to user
  6. Code changes linked to GitHub issues

#### Phase 3: Review (Sprint Conclusion)
- **Duration**: 1-2 hours
- **Participants**: All
- **Inputs**:
  - Completed Cards with pull requests
  - Test results and code quality metrics
- **Outputs**:
  - Acceptance decision for each Card (accept/reject/rework)
  - Release notes entries
  - Data for heuristic updates
  - **MANDATORY**: Updated CHANGELOG.md entry
  - **MANDATORY**: Updated ALL_SPRINTS_MASTER_PLAN.md
- **Process**:
  1. Review each completed Card against acceptance criteria
  2. Verify tests passing and code quality acceptable
  3. Approve or request changes
  4. Collect feedback on model assignment accuracy
  5. **Update CHANGELOG.md** (MANDATORY - see SPRINT_EXECUTION_WORKFLOW.md Phase 7.7)
     - Add entry under `## [Unreleased]` section
     - Format: `### YYYY-MM-DD` with sprint summary
     - Include all user-facing changes from sprint
  6. **Update ALL_SPRINTS_MASTER_PLAN.md** (MANDATORY - see SPRINT_EXECUTION_WORKFLOW.md Phase 7.7)
     - Add actual duration vs estimated to current sprint section
     - Record lessons learned
     - Update future sprint dependencies
     - **NOTE**: Full sprint details archived to SPRINT_<N>_SUMMARY.md during next sprint planning (Phase 3)
  7. Prepare release notes (if needed for major releases)
  8. **Build and Launch Application** (MANDATORY - Phase 5.3 in SPRINT_EXECUTION_WORKFLOW.md)
     - Claude Code MUST build and launch the app BEFORE declaring ready for manual validation
     - Windows: `cd mobile-app/scripts && .\build-windows.ps1`
     - Android: `cd mobile-app/scripts && python build-with-secrets.py --build-type debug --install-to-emulator`
     - Verify build succeeds and app launches without errors
     - User should NOT have to build the app themselves

#### Phase 4: Retrospective (Post-Sprint)
- **Duration**: 30 minutes - 1 hour
- **Participants**: All
- **Inputs**:
  - Completed Cards with feedback
  - Model assignment data from sprint
  - Issues encountered
  - Updated CHANGELOG.md and ALL_SPRINTS_MASTER_PLAN.md (from Phase 5)
- **Outputs**:
  - Updated `/claude/model_assignment_heuristics.json`
  - Lessons learned for next sprint
  - Process improvements identified
  - SPRINT_N_RETROSPECTIVE.md document (if detailed review conducted)
- **Process**:
  1. Review which model assignments were accurate (Haiku completed on first try? Sonnet needed help? Etc.)
  2. Identify failed assignments and update heuristics
  3. Discuss process improvements (was task breakdown too granular? Unclear requirements?)
  4. Plan improvements for next sprint
  5. User runs `/update-heuristics` command with outcomes
  6. **Verify MANDATORY updates completed** (from Phase 3):
     - [ ] CHANGELOG.md updated
     - [ ] ALL_SPRINTS_MASTER_PLAN.md updated with actuals and lessons learned
  7. Create detailed retrospective document if needed (see `docs/SPRINT_RETROSPECTIVE.md`)

---

## GitHub Issue Workflow

All sprint work is tracked via GitHub issues using standardized templates in `.github/ISSUE_TEMPLATE/`.

### Issue Types and Templates

#### 1. Sprint Card (`sprint_card.yml`)
The main work item representing a deliverable feature or bug fix.

**Structure**:
```markdown
**Sprint**: Sprint 5
**Category**: Enhancement
**Priority**: High

## Description
Clear statement of what needs to be done and why.

## Value Statement
**This enables**: [What capability this unlocks]
**This prevents**: [What problem this solves]

## Acceptance Criteria
- [ ] Criterion 1 (quantifiable: "All unit and integration tests pass" not "comprehensive testing")
- [ ] Criterion 2 (measurable: "Reduce analyzer warnings to 0" not "improve code quality")
- [ ] All tests pass
- [ ] Code review approved

**IMPORTANT**: All acceptance criteria must be quantifiable and measurable. Avoid subjective terms like "comprehensive", "good quality", or "works well".

**Examples**:
- [FAIL] BAD: "Comprehensive testing"
- [OK] GOOD: "All unit and integration tests are error free and produce expected results"
- [FAIL] BAD: "Code quality improvements"
- [OK] GOOD: "Reduce all warnings in production code that can be accomplished in 1 hour"

**Multi-Account UI Features**: For UI tasks that involve multi-account features, acceptance criteria MUST specify account-scoping behavior explicitly. (Learned Sprint 19 -- 3 bugs found during manual validation where scan history, folder display, and account context were not scoped to the current account.)

**Examples**:
- [FAIL] BAD: "Scan history displays past scans"
- [OK] GOOD: "Scan history filters by current account -- shows only scans for the selected email account"
- [FAIL] BAD: "Folder selection works correctly"
- [OK] GOOD: "Folder display uses getSelectedFoldersForAccount() to show folders for the current account only"

## Model Assignment
Estimates are in MINUTES per `docs/CODING_VELOCITY.md`. Every Sonnet / Fable-Opus row MUST carry a
"why not the cheaper tier" note -- an all-top-tier sprint has to be a visible, justified choice.

| Task | Assigned Model | Est-Effort | Est-Wall | Why not the cheaper tier |
|------|----------------|-----------|----------|--------------------------|
| Task A: Implement core logic | Haiku | 12-20m | 25m | n/a -- cheapest tier |
| Task B: Integrate with existing module | Sonnet | 30-45m | 90m | Touches 3 call sites; Haiku heuristics cover single-file changes only |
| Task C: Performance optimization | Fable/Opus | `[no-history]` | time-boxed | Algorithmic redesign across the evaluator hot path; beyond Sonnet heuristics |

**Total Est-Effort**: sum the ranges; state `[no-history]` items separately rather than folding an
invented number into the total.

## Risk Assessment
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Task A breaks existing tests | Low | Medium | Run full test suite after implementation |
| Task B requires API changes | Medium | High | Review API design with architect before coding |
| Task C performance targets not met | Medium | Medium | Benchmark before and after, have rollback plan |

**Risk Level**: Medium (even for maintenance work, document "Low - maintenance work" if no risks identified)

## Sprint Backlog Tracking
- [ ] Planning: Assigned to sprint backlog
- [ ] Execution: In progress
- [ ] Review: Ready for acceptance
- [ ] Retrospective: Accepted/Rejected + Heuristic feedback recorded
```

## Sprint-Card Task Template (Sprint 47 Spike)

**Source**: Sprint 47 retrospective, Category 7 (Requirements Clarity) -- Harold asked for each per-task card in `SPRINT_N_PLAN.md` to carry richer requirements, architecture-fitting acceptance criteria, per-requirement test specifications, and a written Definition of Done, informed by a research spike on Agile sprint-card best practices for 7-9-member teams on large codebases.

**Why large-team practice for a solo+AI workflow**: large-team cards are written to be self-contained and unambiguous so any team member can execute without tribal knowledge. Here, "any team member" maps to "any Claude model tier" -- a card that is complete enough for a Haiku agent to execute correctly is exactly the goal. Every recommendation below is tuned to that solo-developer-plus-Claude reality; full large-team ceremony that adds no value here is deliberately omitted.

### Best-practices summary (from the spike)

- **INVEST** (Independent, Negotiable, Valuable, Estimable, Small, Testable). The existing cards were already Independent / Estimable / Small / Negotiable. The three gaps this template closes: **Valuable** (a one-line value statement), **Testable** (measurable acceptance criteria + named tests per requirement), and self-containment (explicit dependencies + non-functional requirements).
- **Acceptance-criteria style: checklist-primary, Gherkin for behavioral UI.** Default to a measurable checklist (matches the existing house rule: no subjective terms like "works well / comprehensive"). Use Given/When/Then only where a test driver replays the steps (behavioral UI flows).
- **Test spec = intent, not code.** Name *what must be proven* and *which pyramid level* (`TESTING_STRATEGY.md`: Unit / Widget / Integration / E2E), one test-intent line per acceptance criterion, name the target file when it is an obvious extension. Do NOT write assertions / mocks / expected literals into the card -- that over-constrains a cheaper-tier implementer.
- **Two Definition-of-Done scopes.** Task-level DoD (this change is coded, tested, documented, verified) vs sprint-level DoD (the release gate in `SPRINT_EXECUTION_WORKFLOW.md` Phase 5-7). This repo already had a de-facto sprint-level DoD; the task-level DoD below is the new piece.
- **Traceability (R-N / AC-N / T-N)** is the cheapest high-value addition -- it makes a card self-contained for any executor and lets tests and the DoD reference specific requirements.

### Task-Level Definition of Done (default -- referenced by every card, not copy-pasted)

A task is "done" only when all of the following are true (a card lists only *additions or deviations* to this default):

1. All acceptance criteria met and demonstrably verified.
2. Named tests written and passing; full `flutter test --concurrency=4` suite green.
3. `flutter analyze` clean -- 0 new issues (`QUALITY_STANDARDS.md`).
4. Coding-style conventions honored in touched code: no contractions, `Logger` not `print()`, no emojis in code/docs (CLAUDE.md).
5. CHANGELOG `[Unreleased]` entry added in the same commit (CHANGELOG policy).
6. Actual coding minutes recorded in `docs/CODING_VELOCITY.md` (Sprint 47 retro Proposal 2 -- log at task completion, not batched at sprint end).
7. Docs / ADR / ARCHITECTURE updated if behavior or architecture changed (architecture-docs-no-defer rule).
8. Decision-class check: no un-surfaced Class-1/2/3 change was made (CLAUDE.md Decision-Class Taxonomy).

### Audit-first check (MANDATORY at planning -- Sprint 65 retro IMP-2)

Before writing a card that says "build X", answer one question in the card itself:

> **Is X already true in the codebase?**

Two sprints running, a "build it" card turned out to be a "verify it" card:

- **Sprint 64 GP-8** (target API level + 16KB alignment): the build ALREADY met the
  post-August-2026 Play requirement. The task was the verification, not a change.
- **Sprint 65 GP-7** (adaptive icons): the adaptive config and all five densities were
  ALREADY correct. Only the 512x512 listing icon genuinely had to be produced, and the task
  came in under estimate BECAUSE the card required an audit before any regeneration.

The cost of asking is a grep. The cost of not asking is a card estimated and staffed as
implementation work that is really an audit -- and worse, an agent that "fixes" something
already correct and has to be reviewed for what it disturbed. Where the answer is "partly",
say which part, so the card scopes to the gap rather than the whole surface.

This is a planning question, not an execution one: it belongs in the card's Requirements
(as an R-1 "audit first, build second"), which is exactly how GP-7 was written.

### Single-session sprints and model deviation (Sprint 68 IMP-4)

A sprint that runs as ONE continuous interactive session -- Harold validating live between
tasks, with no natural handoff point -- will execute every task on the session's model
regardless of assignment. Sprint 68 assigned Haiku x1 and Sonnet x4 and executed all five on
Opus for exactly that reason.

That is not a planning error and should not be written up as five identical per-task
deviations. The ASSIGNMENTS were still correct: F199 was genuinely Haiku-shaped work, and
recording it as such keeps the cheapest-first discipline honest.

**When a sprint is expected to run this way, do ONE of:**

- **(a) Record the deviation ONCE, up front**, in the plan's model-assignment summary: "expected
  to run as a single interactive session; assignments reflect task shape, execution will be the
  session model." Then `Executed-by` per task cites that line rather than repeating the reason.
- **(b) Batch the cheaper-tier tasks into a delegable block** scheduled BEFORE manual validation
  begins, so they can actually run on the assigned tier.

Prefer (b) when the cheap tasks are independent and front-loadable; (a) when validation feedback
is expected to interleave with implementation, which is what makes the session continuous in the
first place.

### Definition of Ready (one line)

A task is **Ready** to start when Value, Requirements, Affected files, Dependencies, Acceptance criteria, and Tests-to-write are filled in, and no open Class-1/2/3 question remains.

### Augmented per-task template

Bold = mandatory. _Italic_ = optional (include only when the trigger applies). This template AUGMENTS the existing fields (Model + "why not cheaper", Step-types, Est-Effort, decision-class interrupts) -- none are removed.

```markdown
### Task N -- F<ID>: <Short title> (Priority <P>)

**Value**: This enables <capability> / This prevents <problem>.   <!-- MANDATORY, 1 line (INVEST-Valuable) -->

**Requirements** (numbered, detailed):   <!-- MANDATORY -->
- R-1: <specific, unambiguous statement of what must be true>
- R-2: <...>

**Affected components / files**:   <!-- MANDATORY -->
- `path/to/file.dart:LINE` -- <what changes>

**Existing abstraction checked**: `<name>` / none found   <!-- MANDATORY when ADDING a member to a shared abstraction (a resolver, a helper family, a gate). IMP-5, Sprint 72: the "read the existing one first" rule already existed; this line is what forces the grep. Sprint 72 hand-rolled a scan-mode resolver while SettingsStore.getEffectiveScanMode existed and was documented -- the copy implemented 2 of its 3 tiers and could act on a mailbox the user had configured not to touch. -->

**Existing code reused**: `<function or constant>` -- the new code CALLS it / none exists (grep: `<search>`)   <!-- MANDATORY when the card adds a NEW CALLER of an existing user action (a second "Turn on", "Block", "Save" path), a new LIST of ids, platforms or keys, or a new PATTERN or regex shape. "Call it, do not copy it": a second copy drifts from the first. Sprint 83 retro IMP-1 (Harold, 2026-11-05: "why are we copying code ... KISS"): three 7.7.1 findings were copies that drifted -- the account list's "Turn on" skipped the frequency and permission steps Settings runs; the IMAP platform ids lived in two lists; the safe-sender miner built the BLOCK-rule regex shape. None was a new MEMBER, so the line above never fired. If the existing code does not fit as-is, the card says how it is split or given a parameter so both callers share it; it does not copy it. 5.1.2 class 1 checks the code against this line. -->

**Existing behavior relied on**: `<claim about current behavior the card depends on>` -- verified at `<file:line or log line>` / none   <!-- MANDATORY when a requirement or AC rests on what the code ALREADY does ("the existing X already handles Y"). Sprint 76 retro IMP-6: the F253 card stated "the existing incremental cursors already do this" -- true only for a date-window Scan Range; "Scan all" does a full fetch by design (F147). Caught the same day from the Fold log, before it shipped. A claim with no file:line is a guess; this line is what forces the read. Extends the "Existing abstraction checked" line above, which forces the same grep for a new MEMBER. -->

**Port of existing code**: original `<file>` reviewed for defects FIRST: <each defect, file:line, and whether the port fixes or keeps it> / none found / N/A
- Error paths: <each external call (subprocess, file, network, git, gh): what the port prints and returns when it fails or returns nothing> ; real failing command tested in: `<test name>`   <!-- Sprint 85 retro i4: at least one test per port runs a REAL failing command (a missing executable, a non-zero exit), not only a faked exit code. Sprint 85 7.7.1: mutation-test.py counted a command that could not start as KILLED (cmd returns 1, not the faked 9009) and its own test passed; 8 class-B findings were tools reporting success after a failed or empty step. -->
- Gates by file type: <each gate that selects files by extension or folder (version sweep, missing-scripts gate, redaction lanes, test inventory): its list includes the new file type: yes / changed in this card> / none   <!-- Sprint 85 retro i4: the version sweep did not read `.py` and the missing-scripts gate did not read `.md` after the ports (7.7.1 class C); Sprint 84 had 3 of the same class. -->
<!-- Port of existing code is MANDATORY when the card ports, rewrites or translates existing code (a language port, a hook rewrite). Parity with the original proves only that the copy matches it, defects included. Failure-path cases are written from the SPEC, with the real shape of the input file (for example the real sprint_status.json), not from what the original does. A MISSING line is not gated (caught only at plan approval or by the 7.7.1 review); the CONTENT of a line that exists is gated by close-out check 3d-4 from Sprint 86 (see the note below). Sprint 84 retro i3: three 7.7.1 findings were defects the Python hooks copied from the PowerShell ones (the card gate counted any non-empty dict; the stash guard let `list && pop` and `git -C` through; a missing plan passed check 3d), and the parity probes proved the copy equal to a defective original. -->

**Old name search**: `<old file, command, setting or name>` -- hits: <file:line, updated / kept because ...> / N/A   <!-- MANDATORY when the card moves, renames, replaces or retires a file, command, setting or name. In the same commit, search the whole repo (docs, CLAUDE.md, settings, scripts, and other tools' config such as `.codex/`) for the old name and record every hit. A MISSING line is not gated (caught only at plan approval or by the 7.7.1 review); the CONTENT of a line that exists is gated by close-out check 3d-4 from Sprint 86. Sprint 84 retro i4: after the hook port, CLAUDE.md and `.codex/hooks.json` still named the unregistered `.ps1` hooks (7.7.1 CR M3); Sprint 83: three files still called ADR-0051 "Proposed" after it was accepted. -->

<!-- RESULTS RECORDED AT COMPLETION (Sprint 85 retro i5): at task completion, the text on the "Port of existing code" and "Old name search" lines ITSELF is replaced with their RESULTS (hits with file:line and "updated" or "kept because ..."; defects found; "none found" / "no hits"; or "N/A -- <reason>"). A separate completion-note paragraph is not read by the gate. The "- Error paths:" sub-line names the test in backticks, and "- Gates by file type:" is filled. An ADR hit is never a bare "kept": it gets a dated note in the ADR that names the replacement. `verify-closeout-complete.py` check 3d-4 (Sprint 86+) blocks close-out when a line or sub-line still holds template text (`<...>` outside backticks), says only what will be done ("at completion", "TBD", "if none", the template's "/ none found / N/A"), has a bare "N/A", or records no result; and when a line starting with either label is written in another shape (for example `**Old name search:**`). It prints how many lines it read. Sprint 85: 7 cards carried both lines and none recorded a result; ADR-0017, 0027 and 0039 still named the deleted `.ps1` scripts until the 7.7.1 review. -->

**Callers of any guard being changed**: <list, and what the change does to each>   <!-- MANDATORY when a card changes a guard, early return, or mode check. IMP-1, Sprint 72: F232's fix went inside a method THREE callers share; the third ran on screen load with no user intent and was safe only BY ACCIDENT, so removing the accident created a deletion path from viewing history. A caller that was safe by accident is the dangerous one, because nothing marks it. Sprint 75 retro IMP-4: when the change alters WHEN or HOW a PROCESS runs (startup, a background launch, a lock, a deferral), the "callers" include the TOOLING that launches or kills that executable -- the WinWright runner, build scripts, Claude's own pre-build cleanup. F243 let background scans run with the app open; the WinWright runner's per-script cleanup (stop every process of the exe) then also killed background scans, and a background scan changed test data mid-sweep -- found only at the fourth sweep. -->
- Tooling that launches or kills the same executable (when process behavior changes): <runner/script, and what the change does to it> / N/A
- Sibling sites left unchanged: <file:line of each site the grep found and did not change, with the file:line of the condition that makes it safe> / none   <!-- Sprint 87 retro i9 (Harold 2026-12-12). Task 17 grep FOUND the "Re-processed" SnackBar and dismissed it as "one per run" without checking the condition; in live mode it fires once per action (7.7.1 CR H-1 = SF H1 = Copilot 1). A reason with no file:line is an assumption. -->
- Catches between any NEW throw (or early exit) and the code meant to handle it: <file:line of each catch, and what it does with the new exception> / none   <!-- MANDATORY when the card adds a throw, a rethrow, an exception type or an early exit (Sprint 81 retro IMP-3). The rule existed as prose (Sprint 75 retro IMP-3) and was skipped because the card had no place for the list: F259 added a label check that threw BEFORE the 403 scope handler, so a sign-in failure read as a folder error (7.7.1 CR L-1 = SF M-1). Same cause as Sprint 75 H-1 and Sprint 79 H-1. -->

**User-reachable control**: <the control and the screen it lives on> / N/A   <!-- MANDATORY when the card adds user-facing capability. IMP-2, Sprint 72: F233 shipped a logger, settings keys, rotation and a delete function with NO TOGGLE -- ten tests passed via the test seam and no user could enable it. "The logger writes when enabled" is not an acceptance criterion; "Settings > General shows a toggle that enables it" is. Sprint 81 retro IMP-1: the same applies to a FAILURE or skip the card says the user will see ("visible"): name the screen and the exact text. The diagnostic log is evidence for Claude, not visibility for the user (F259's "visible" title was met by an opt-in log line). -->

**Signal fires on**: Fires when <input>; on DEV data it fires on <N> of <M> rows (<rules table / content history (ADR-0047) / scan results>). Inputs that mean "could not check": <list, for example temperror, permerror, a decode failure, a timeout>; for these it shows <nothing / a "could not check" note> / N/A   <!-- Sprint 82 retro IMP-4: the "could not check" list is MANDATORY with this line. A suggestion or warning built on a check that did not run is destructive advice (Sprint 82 7.7.1 M-4: F306 suggested Block Entire Domain on a temperror; Sprint 46/49 BUG-DECODE: a decode failure classified a rule as deletable). -->  <!-- MANDATORY when the card adds a signal, chip, badge, flag or warning (Sprint 81 retro IMP-2). Zero rows is allowed only with a reason written here. Check the user text against the input in the same turn. Sprint 81: the F271 "Blocked TLD" chip could fire only for a TLD rule that was turned off (an enabled one blocks the mail first; DEV had 443 TLD rules, all enabled), while its text said the rule was active. Found by the 7.7.1 review; removed (Harold Q1 = 1). -->

**Scan-mode reach**: <read-only | live only | both>; live-only paths tested by: `<test name>` / N/A   <!-- MANDATORY when the card changes code that runs during or after a scan (Sprint 87 retro i9, Harold 2026-12-12). Windows DEV and Prod accounts are READ-ONLY and the Android closed test is the only build that acts on mail, so Manual Validation on Windows cannot reach a live-only path (moves, deletes, re-process). A live-only path needs a test that drives it. Sprint 87: the q24 fix passed Harold's read-only re-check and still queued SnackBars in live mode. -->

**Observable behavior -- before / after**: BEFORE: <what the user sees today, in plain words> / AFTER: <what the user will see> / N/A   <!-- MANDATORY when the card changes anything a user sees (order, labels, dialogs, messages, what a button does). Sprint 74 retro IMP-1: the F222 card described an IMPLEMENTATION ("newest-first, clustered by base domain"), so plan approval could not see it differed from what Harold meant ("keep the folder/domain/address default; add a switch to newest first") -- built, shown, rebuilt (~60 min). Describe what is SEEN, not how it is built; this is the requirement echo (memory feedback_echo_requirements) moved into the card Harold approves. -->

**Dependencies / blockers**:   <!-- MANDATORY IF ANY; else "None" -->
- <Task X must land first> / <external Harold action> / None

**Non-functional requirements**:   <!-- MANDATORY IF the task touches multi-account UI, user-facing widgets, platform-specific code, persistence, security, or a log or diagnostic line; else omit -->
- Account-scoping: <e.g. uses getSelectedFoldersForAccount(); scoped to current account>  (Sprint 19 rule)
- Accessibility: <semantics/contrast per QUALITY_STANDARDS.md / ADR-0037>
- Platform: <e.g. gated behind if (Platform.isWindows)>
- Diagnostic line: reaches the file at process exit: <how, for example a flush before exit()>; with the log off: <not computed | computed, not written>; a failed read inside it: <the text it writes>   <!-- MANDATORY when the card adds or changes a log or diagnostic line (Sprint 86 retro i2, Harold 2026-11-29). The F346 and F347 cards said WHAT to log and not what happens to the line, and six findings followed: 7.7.1 M-2 (the F347 line was lost when the background process exited), M5 (the device-state read delayed the stop line), L7 (a failed read gave no reason), Copilot (the read ran with the log off), M4, and 5.1.2 C6-1 (a failed connect waited about 6 s on the diagnostic with the log off). Extends Sprint 81 retro IMP-1. A MISSING or unfilled line is not gated (caught only at plan approval or by the 7.7.1 review). -->

**Acceptance criteria** (measurable, traceable):   <!-- MANDATORY; checklist-primary, Given/When/Then for behavioral UI -->
- AC-1: <measurable condition -- NO subjective terms like "works well / comprehensive">
- AC-2 (behavioral, if UI flow): Given <state>, When <action>, Then <observable result>

**Tests to write** (one intent per AC; name pyramid level + target file):   <!-- MANDATORY -->
- T-1 (verifies AC-1) -- TEST-UNIT in `test/unit/<file>_test.dart`: <what it proves>
- T-2 (verifies AC-2) -- TEST-WIDGET in `test/widget/<file>_test.dart`: <what it proves>
  (Reference: TESTING_STRATEGY.md pyramid + coverage requirements. State intent, not assertions.)

**Definition of Done**: default task-level DoD (above) PLUS:   <!-- MANDATORY; list only additions/deviations, or "None -- default DoD only" -->
- <task-specific extra, e.g. "manual clean-user visual verification on a prod build">
- Empty-input case: `<test or hook case name>`   <!-- MANDATORY when the card adds or changes a gate: a hook, a close-out check, a policy test or a script check (Sprint 86 retro i1, Harold 2026-11-29). Beside the case that proves the gate blocks, one case feeds it input that is EMPTY, ABSENT or UNREADABLE, and the gate must BLOCK or report that it did not run, never pass. Sprint 86 7.7.1 found five gates green on empty input: M1 (a `py -3.14` that cannot start let every hook fail open), M2 (an empty card map), M3 (zero card headings), L6 (minutes matched in any shape), M-1 (an orphan agent segment opened the edit gate). Same class: Sprint 69 F210, Sprint 85 7.7.1 class B. Extends CLAUDE.md "Verify the FAILURE path" question 3. A MISSING or unfilled line is not gated (caught only at plan approval or by the 7.7.1 review). If it is ever gated: the placeholder sits inside backticks, which `card_value_problem` strips before its template-text test. -->

**Model**: <Haiku|Sonnet|Fable/Opus> -- *why not the cheaper tier*: <one line>   <!-- MANDATORY (existing rule) -->
<!-- Sprint 75 retro IMP-6: every CODING SUB-AGENT prompt (any tier) carries the
     delegation checklist below, verbatim. Sprint 75: the Sonnet/Fable prompts that
     spelled these out got clean, mutation-checked work; the Haiku batch, without
     them, returned a test that did not compile, a test that passed vacuously (no
     slider rendered), and an export header added on the Android path only. The
     gap tracked the prompt more than the model.
     DELEGATION CHECKLIST:
       1. Run every new or changed test file and report the pass count.
       2. Mutation-check each test with scripts/mutation-test.py (specs written with
          the Write tool); every mutant must COMPILE and be KILLED -- INVALID or
          SURVIVED means the work is not done.
       3. Prove the test can fail on the real path: a test that passes with the
          feature absent (nothing rendered, nothing called) is vacuous.
       4. Write each test's "what this does NOT catch" line.
       5. ADR-0042: name the Windows AND Android paths the change runs on and show
          both are covered (or that only one exists).
       6. Report judgment calls and anything not done -- never commit or push.
       7. For every new throw, rethrow or early exit: list each catch between it and
          its handler (file:line) and what each does with it (Sprint 81 retro IMP-3).
       8. Paste the "Progress and restart" block (docs/SPRINT_EXECUTION_WORKFLOW.md,
          Phase 7, "Progress and restart -- canonical block") VERBATIM into the
          prompt, so a usage-limit stop loses nothing and a restart skips finished
          work (F317, Sprint 82). Print it with
          `python scripts/subagent-brief.py block --task <task-name> --scratch <path>`
          (F344, Sprint 86); do not retype it. -->
**Delegation checklist included in the sub-agent prompt** (when delegated): yes / N/A

**Executed-by** (filled at completion): <model that actually executed> -- <one line why, MANDATORY whenever it deviates from the assignment>   <!-- MANDATORY at completion (Sprint 49 retro IMP-3; justification hardened Sprint 50 retro IMP-7) -->

**Step-types**: <UI-MOVE | SVC-EDIT | DATA | TEST-UNIT | TEST-WIDGET | TEST-INTEGRATION | DOCS | HOOK | NATIVE-WIN ...>   <!-- MANDATORY (existing) -->

**Est-Effort**: <min-max>m  (TWO-metric MINUTE-based per CODING_VELOCITY.md)   <!-- MANDATORY (existing) -->

_**Risk & rollback**_: <one-line risk + mitigation; rollback plan>   <!-- MANDATORY for DATA/migration/release/NATIVE-WIN tasks; optional otherwise -->

_**Decision-class interrupts**_: <Class-1/2/3 items to surface + wait>   <!-- OPTIONAL; include only if the task carries one -->

**Added after 5.1.2**: yes   <!-- ONLY on a card written after the 5.1.2 precheck ran (a Manual Validation fix task); omit otherwise (F380, Sprint 88) -->
**Own-diff check (5.1.2 classes 6 and 3)**: <commit>: <catch or skip: screen and text / need not know, because ...>; <claim: file:line> / none   <!-- MANDATORY on a card marked "Added after 5.1.2"; recorded before the rebuild for Harold (SPRINT_EXECUTION_WORKFLOW.md 5.4); close-out check 3d-5 blocks a marked card without a result -->
```

**Right-sizing note**: mandatory-vs-optional keeps mechanical tasks terse (a constant change lists Value / one Requirement / one AC / one test / "None -- default DoD only") while behavioral-UI and DATA/release tasks carry the full rigor (NFRs, Gherkin AC, risk + rollback).

**Labels**: `sprint`, `card`, `priority:high/medium/low`, `phase:3.x`

#### 2. Bug Report (`bug_report.yml`)
Issues reporting bugs discovered during development or testing.

**Structure**:
```markdown
**Platform**: Android / Windows / macOS / iOS / Linux
**Flutter Version**: 3.x.x
**Dart Version**: 3.x.x

## Description
Brief summary of the bug.

## Steps to Reproduce
1. Step 1
2. Step 2
3. Expected: X
4. Actual: Y

## Logs and Screenshots
Attach relevant logs, screenshots, or error messages.

## Model Assignment Recommendation
- **Suggested Model**: Haiku (if straightforward) / Sonnet (if requires design knowledge) / Opus (if needs deep investigation)
- **Reasoning**: Why this model is recommended
```

**Labels**: `bug`, `platform:android/windows/macos/ios/linux`, `priority:critical/high/medium`, `sprint` (if assigned to sprint)

#### 3. Feature Request (`feature_request.yml`)
Issues proposing new capabilities or enhancements.

**Structure**:
```markdown
## Use Case
Describe the user problem or opportunity.

## Proposed Solution
Detailed description of the proposed feature.

## Alternatives Considered
Other approaches considered and why they were not chosen.

## Impact Analysis
- **Affected Components**: Which parts of the codebase are impacted?
- **Breaking Changes**: Does this break existing functionality?
- **Dependencies**: Are new dependencies required?

## Model Assignment Recommendation
- **Suggested Model**:
- **Task Breakdown**: How should this be broken into tasks?
```

**Labels**: `feature-request`, `enhancement`, `priority:high/medium/low`

#### 4. Test Failure (`test_failure.yml`)
Issues for test failures requiring investigation and fix.

**Structure**:
```markdown
**Test File**: `test/unit/rule_evaluator_test.dart`
**Test Name**: `test_spam_rule_with_header_matching`
**Flutter Version**: 3.x.x
**Platform**: Windows / macOS / Linux / Android / iOS

## Failure Output
[Paste full error message and stack trace]

## Steps to Reproduce
1. Run: `flutter test test/unit/rule_evaluator_test.dart`
2. Expected: All tests pass
3. Actual: Test fails with above error

## Investigation Notes
Any relevant context or prior debugging attempts.

## Model Assignment
- **Suggested Model**: Haiku (simple fix) / Sonnet (requires architecture understanding)
```

**Labels**: `test-failure`, `sprint` (if blocking sprint), `priority:high/medium`

### Issue Labeling Strategy

Use consistent labels for organization:

**Category**:
- `sprint` - Part of sprint backlog
- `card` - Main work item (vs task)
- `bug` - Bug report
- `feature-request` - Feature proposal
- `test-failure` - Test issue

**Priority** (for non-sprint items):
- `priority:critical` - Breaks core functionality
- `priority:high` - Should be in next sprint
- `priority:medium` - Nice to have
- `priority:low` - Backlog

**Platform** (if relevant):
- `platform:android`
- `platform:windows`
- `platform:macos`
- `platform:ios`
- `platform:linux`

**Phase**:
- `phase:3.5` (current)
- `phase:4.0` (planned)
- `phase:future` (long-term backlog)

---

## Model Assignment Methodology

### Core Principle: CHEAPEST-FIRST DESIGN (Sprint 43 retro IMP-1, Harold 2026-06-25)

**Assign the cheapest model that can do the task -- and design the task FOR that model.** Model assignment is bottom-up, not top-down: do not "score the complexity, then pick a tier." Instead, for EVERY task, walk the escalation ladder from the cheapest model up, and stop at the first tier whose heuristics the task design fits:

1. **Design the task for Haiku FIRST.** Designing for the cheapest model exerts useful pressure to keep the solution simple and reduce development cost. If the resulting design fits Haiku per the heuristics below -> **assign Haiku**.
2. **Else, design the task for Sonnet** (again favoring the simplest design that works). If it fits Sonnet per the heuristics -> **assign Sonnet**.
3. **Else, design the task for Opus** -> **assign Opus**.

**Mandatory justification**: in `SPRINT_N_PLAN.md`, record each task's assigned tier AND a one-line **"why not the cheaper tier"** note whenever the assignment is Sonnet or Opus (e.g. "Opus -- touches auth-header parsing + a Class-1 redaction policy change, beyond Haiku/Sonnet heuristics"). This makes an all-Opus (or all-Sonnet) sprint a **visible, justified choice** rather than a silent default. (Sprint 43 ran entirely on Opus with no per-task justification -- the gap this rule closes.)

**Important scope note**: this cheapest-first ladder governs the per-task IMPLEMENTER model. It does NOT lower the planner/analyst model -- the "Activities Requiring Fable/Opus (MANDATORY)" list above (sprint planning, retrospectives, deep dives, ADR authoring, etc.) still runs on the top available tier (Fable 5 preferred, Opus otherwise) regardless, because those are reasoning/synthesis activities, not implementation tasks.

The healthy steady-state distribution this produces:
1. **Haiku handles the majority of work** (straightforward tasks where speed and cost matter)
2. **Sonnet handles the architectural / complex-refactoring minority**
3. **Opus handles only deep debugging / critical-path / cross-cutting work**

Tasks are assigned based on **complexity**, **risk**, and **cognitive load** -- not by effort estimate -- but always resolved cheapest-capable-tier-first per the ladder above.

### Model Capability Matrix

#### Haiku - Efficient Implementer
**Strengths**:
- Straightforward feature implementation
- Bug fixes with clear root cause
- Unit tests and integration tests
- Code documentation and comments
- Simple refactoring (rename, extract method)
- Regex pattern creation and testing
- Mobile app UI components with existing patterns

**Limitations**:
- Does not handle architectural decisions well
- Struggles with ambiguous requirements
- May miss cross-cutting concerns
- Limited context for very large changes

**Task Examples**:
- "Add new filter rule type following existing patterns" → Haiku
- "Fix off-by-one error in email counter" → Haiku
- "Update UI label from 'Inbox' to 'Primary Folder'" → Haiku
- "Create 15 new regex patterns for spam detection" → Haiku
- "Write unit tests for RuleEvaluator edge cases" → Haiku

#### Sonnet - Architect and Problem Solver
**Strengths**:
- Architectural decisions and design
- Complex refactoring affecting multiple components
- Performance optimization (algorithm-level)
- Ambiguous requirement clarification
- Cross-cutting concerns (logging, error handling)
- Integration between multiple systems
- Investigating root causes of complex bugs

**Limitations**:
- Not needed for simple, well-defined work
- May over-engineer straightforward solutions
- Slower execution than Haiku (but better design)

**Task Examples**:
- "Refactor EmailProvider interface to support new OAuth flow" → Sonnet
- "Design caching strategy for email folder list" → Sonnet
- "Investigate intermittent test failures in scan provider" → Sonnet
- "Implement DKIM validation across all email adapters" → Sonnet
- "Optimize email scanning performance for large inboxes" → Sonnet (algorithm-level, not just code cleanup)

#### Opus - Deep Problem Solver
**Strengths**:
- Deep debugging of complex, multi-component issues
- Performance optimization at systemic level
- Novel algorithm implementation
- Critical security issues
- Architecture-wide refactoring
- Edge cases and race conditions

**Limitations**:
- Overkill for routine work (wastes tokens)
- Should only be engaged when Sonnet is stuck

**Task Examples**:
- "Fix intermittent race condition in token refresh during concurrent email scans" → Opus
- "Implement efficient pattern matching for 10,000+ regex rules" → Opus
- "Root cause analysis of 50% performance regression in email filtering" → Opus
- "Security audit and hardening of OAuth token storage" → Opus

### Assignment Algorithm

Use the `/plan-sprint` skill to analyze Cards and assign models. The skill uses the following heuristic scoring system:

**Complexity Scoring** (0-40 points):
- **File Impact**:
  - 1 file modified = +10 (Haiku territory)
  - 2-3 files modified = +20 (Sonnet zone)
  - 4+ files or architecture-wide = +30 (Opus likely)

- **Cognitive Load**:
  - "Bug fix" or "add" in scope = +5 (Haiku)
  - "Refactor" or "optimize" = +15 (Sonnet)
  - "Design" or "architecture" = +25 (Opus)

- **Risk Factors**:
  - UI-only changes = +5
  - Core model changes = +20
  - New dependencies = +15
  - Security-related = +20

**Model Assignment Thresholds**:
- **Score ≤ 15**: Assign to Haiku
- **Score 16-25**: Assign to Sonnet (or Haiku with Sonnet backup)
- **Score > 25**: Assign to Opus

**Confidence Scoring**:
- **High confidence** (85%+): Prior similar task completed by assigned model
- **Medium confidence** (60-84%): Score is borderline or task type is new
- **Low confidence** (<60%): High-risk assignment, manual review recommended

### Escalation Patterns

**Haiku → Sonnet**:
- Haiku encounters architectural decision needed
- Haiku finds cross-cutting concerns affecting multiple components
- Task requires understanding design rationale from existing code
- Test failures suggest design issue, not implementation issue

**Sonnet → Opus**:
- Sonnet completes design but hits fundamental algorithmic challenge
- Performance profiling reveals systemic bottleneck
- Security analysis uncovers critical vulnerability
- Sonnet attempts fail and require fresh perspective

### Recording Assignment Outcomes

After sprint review, update the heuristic database with assignment accuracy:

```json
{
  "date": "2026-01-31",
  "sprint": "Sprint 5",
  "assignment_outcomes": [
    {
      "card": "Issue #45 - Add DKIM validation",
      "assigned_model": "haiku",
      "actual_model_needed": "haiku",
      "status": "success",
      "completed_on_first_try": true,
      "time_to_completion": "2 hours"
    },
    {
      "card": "Issue #48 - Optimize folder discovery",
      "assigned_model": "sonnet",
      "actual_model_needed": "opus",
      "status": "escalated",
      "reason": "Complex algorithm optimization required",
      "escalation_point": "After 3 hours of Sonnet work"
    }
  ]
}
```

The user runs `/update-heuristics` after sprint retrospective with this data.

---

## Planning Process (Using `/plan-sprint` Skill)

### Quick Start: Analyzing a Single Card

**Input**: Card description from GitHub issue
```
Sprint Goal: Improve email security
Card: Add DKIM validation for all OAuth providers
Details: Implement DKIM header validation in RuleEvaluator, add to all adapter implementations, create tests
```

**Run `/plan-sprint` skill**:
```
/plan-sprint Issue #45 - Add DKIM validation for all OAuth providers
```

**Output**:
```
[CHECKLIST] SPRINT CARD ANALYSIS

Card: Add DKIM validation for all OAuth providers
Complexity Score: 18/40

Task Breakdown:
  1. Task A: Add DKIM validation logic to RuleEvaluator
     - Model: Haiku
     - Complexity: Low
     - Files: 1 (rule_evaluator.dart)
     - Rationale: Clear implementation following existing pattern

  2. Task B: Integrate DKIM check into GenericIMAP and Gmail adapters
     - Model: Sonnet
     - Complexity: Medium
     - Files: 2 (generic_imap_adapter.dart, gmail_api_adapter.dart)
     - Rationale: Requires understanding both adapter patterns

  3. Task C: Write comprehensive tests for DKIM validation
     - Model: Haiku
     - Complexity: Low
     - Files: 1 (rule_evaluator_test.dart)
     - Rationale: Testing patterns well-established

Recommended GitHub Labels: sprint, card, phase:3.5, priority:high

Confidence: High (83%) - Similar pattern used for header validation in Issue #37
```

### Analyzing Multiple Cards (Sprint Planning)

**Input**: 5-10 Cards selected for sprint

```
/plan-sprint sprint-backlog
[Paste list of Cards or issue numbers]
```

**Output**: Table with all Cards, model assignments, confidence scores

---

## Execution Tracking

### Daily Status Updates

While executing tasks, models update the GitHub issue with progress:

**Task Status Comment Template**:
```markdown
**Status Update** - [Date] [Time]
- Task A: [OK] Complete (8:00 AM)
- Task B: [PENDING] In Progress - [Current work description]
- Task C: [BLOCKED] - [Reason and escalation]

Confidence: [High/Medium/Low] that schedule remains on track
Next: [What happens next]
```

### Blockers and Escalation

If a task encounters a blocker:

1. **Document the blocker** in GitHub issue comment:
   ```markdown
   [STOP] BLOCKED: [Brief description of blocker]

   Root cause: [Why this is blocking progress]
   Attempted solutions: [What did not work]
   Needs: [What is required to unblock - input from user, design decision, escalation to Sonnet/Opus]
   ```

2. **Escalate immediately** if:
   - Architectural decision needed (Haiku → Sonnet)
   - Algorithmic breakthrough required (Sonnet → Opus)
   - User input needed for requirements
   - External dependency blocked

3. **User resolves blocker** within 24 hours or notes issue for sprint review

### Sprint Burn-Down

Sprints use voluntary status tracking (not mandatory metrics):
- User may track approximate task counts as optional visibility
- Focus is on completion quality, not velocity (avoid artificial rushing)
- If sprint scope becomes unrealistic, re-plan rather than compromise quality

---

## Review and Acceptance

### Sprint Review Meeting (End of Sprint)

**Participants**: Claude Code (Haiku, Sonnet, Opus), User

**Agenda** (60-90 minutes):

1. **Card Presentation** (5 min per Card)
   - Completed task overview
   - Demo if applicable (show running tests, screenshot of UI changes)
   - Link to merged pull request
   - Review against acceptance criteria

2. **Acceptance Decision**:
   - [OK] **Accept**: Card meets all acceptance criteria
   - [PENDING] **Revise**: Minor issues, scheduled for follow-up task
   - [FAIL] **Reject**: Does not meet criteria, return to backlog

3. **Feedback Collection**:
   - Collect data on model assignment accuracy for heuristic updates
   - Note what worked well and what did not

### Release Notes

Accepted Cards are added to `CHANGELOG.md` following [Keep a Changelog](https://keepachangelog.com/) format:

**Example Entry**:
```markdown
### 2026-01-31
- **feat**: Add DKIM validation for Gmail OAuth emails (Issue #45)
- **feat**: Implement dynamic folder discovery for all email providers (Issue #37)
- **fix**: Resolve race condition in concurrent email scans (Issue #51)
```

---

## Retrospective and Heuristic Updates

### Retrospective Meeting (60 minutes, post-sprint)

**Process**:

1. **Model Assignment Review** (20 min)
   - Which models delivered successfully on first assignment?
   - Which assignments escalated? Why?
   - Update success/failure data

2. **Process Improvements** (20 min)
   - What went well? (accelerators)
   - What was difficult? (blockers)
   - What should we change next sprint?

3. **Heuristic Updates** (20 min)
   - User runs `/update-heuristics` with sprint data
   - Database is updated with new patterns and success rates
   - Thresholds adjusted if needed

### Running `/update-heuristics`

**Command** (run after retrospective):
```
/update-heuristics sprint:5 outcomes:[json-data]
```

**Effect**:
- Adds new task patterns if any novel work types were encountered
- Updates success rates for existing patterns
- Records escalations in learning log
- Suggests threshold adjustments if needed

**Example Heuristic Update**:
```json
Before Sprint 5:
{
  "pattern": "Add validation logic to RuleEvaluator",
  "recommended_model": "haiku",
  "success_rate": 0.92,
  "sample_size": 12
}

After Sprint 5 (with 1 new success):
{
  "pattern": "Add validation logic to RuleEvaluator",
  "recommended_model": "haiku",
  "success_rate": 0.923,
  "sample_size": 13
}

Plus new entry in learning log:
{
  "date": "2026-01-31",
  "pattern": "Add validation logic with adapter integration",
  "status": "escalated_to_sonnet",
  "reason": "Underestimated complexity of multi-adapter changes"
}
```

---

## Best Practices

### For Effective Sprint Planning

1. **Clear Sprint Goal**: 1-2 sentences that fit on a slide. Example: "Improve security by implementing DKIM validation." NOT "Work on various quality improvements."

2. **Right-Sized Cards**: Each Card should be completable in 4-8 hours with 1-2 models. If larger, break into multiple Cards.

3. **Clear Acceptance Criteria**: Measurable, specific criteria. Example: "All tests pass" or "Gmail DKIM validation working on 100 test emails" - NOT "Works well" or "No regressions."
   - **Quantifiable Criteria**: Every acceptance criterion must be measurable. Avoid subjective terms like "comprehensive", "good quality", or "works well".
   - **Value Statement**: Each task must include "This enables..." or "This prevents..." statement explaining why the work matters.
   - **Explicit Criteria from Issues**: Sprint plan should repeat acceptance criteria from GitHub issues (must match exactly). All criteria reflected in sprint execution/completion checklists.

4. **Realistic Model Assignments**: Use `/plan-sprint` skill rather than guessing. Confidence scores reveal uncertain assignments.

5. **Effort Estimation**: Estimate in **MINUTES**, matched by step-type against the Estimate Table in
   `docs/CODING_VELOCITY.md` -- never hour-floored guesses. Hour-anchored estimates ran **4-14x high**
   (Sprint 39 retro), which is why the minute-based two-metric model replaced them.
   - **Two metrics per task**: `Est-Effort` (Claude working minutes) and `Est-Wall` (wall-clock
     minutes, which includes Harold's review and manual validation turns).
   - **No sample -> say so**: if `CODING_VELOCITY.md` has no comparable step-type, mark the task
     **`[no-history]`** and time-box it instead of inventing a range. A fabricated range that looks
     calibrated is worse than an explicit unknown (Sprint 51: an invented "~3-6h" dominated a total
     and had to be withdrawn).
   - **Examples**:
     - Task A: 12-20m Est-Effort / 25m Est-Wall (matches "single-file bounded change")
     - Task B: 30-45m Est-Effort / 90m Est-Wall (includes a manual-validation round trip)
     - Task C: `[no-history]` -- time-boxed by tier, no prior sample of this step-type
   - **Track Actuals**: log the ACTUAL Effort and Wall minutes per task in `docs/CODING_VELOCITY.md`
     on completion (rule 3) -- that is what makes the NEXT estimate of this step-type real.

6. **Risk Assessment**: Every sprint task must document risks (even if "Low - maintenance work").
   - **Risk Description**: What could go wrong?
   - **Likelihood**: Low / Medium / High
   - **Impact**: Low / Medium / High
   - **Mitigation Strategy**: How to prevent or minimize the risk
   - **Examples**:
     - "Breaking existing tests (Low/Medium): Run full test suite after implementation"
     - "API changes required (Medium/High): Review design before coding"
     - "Performance targets not met (Medium/Medium): Benchmark before/after with rollback plan"

7. **Integration Test Coverage**: For tasks that include comprehensive testing, include all impacted integration tests that combine components.
   - Do NOT only add unit tests - integration tests verify components work together
   - Example: EmailScanner integration test (scanner + provider + evaluator working together)
   - Example: Rule loading integration test (YAML service + RuleSetProvider + LocalRuleStore)
   - Integration tests should cover data flow, state management, error handling across boundaries

8. **Stretch Goals** (For Low-Complexity Sprints): Include 1-2 "stretch goal" tasks to utilize full capacity.
   - Stretch goals are optional tasks that can be completed if primary tasks finish early
   - Should be low-risk, low-complexity tasks that add value
   - Examples: Additional test coverage, minor documentation improvements, code cleanup
   - Clearly mark as "Stretch Goal" in sprint plan
   - Do NOT block sprint completion if stretch goals are not completed

### For Smooth Execution

1. **Model Autonomy**: Once assigned, models work independently until blocked or escalated. Avoid context-switching with multiple questions.

2. **Immediate Escalation**: If blocked, escalate immediately rather than struggling silently for hours.

3. **Test-First Validation**: Tests passing is the primary acceptance signal, not code review opinion.

4. **Document Decisions**: Architecture decisions made during sprint are recorded in commit messages and code comments for future reference.

### For Accurate Model Assignment Over Time

1. **Track Outcomes**: Record every assignment (success/escalation/failure) after each sprint.

2. **Watch for Patterns**: After 3-4 sprints, look for patterns (e.g., "Haiku always escalates on OAuth changes" = needs Sonnet from start).

3. **Adjust Thresholds**: If success rate drops below 80% for any model assignment category, investigate and adjust scoring.

4. **Learn from Escalations**: When Sonnet escalates to Opus, add entry to learning log for future reference.

---

## FAQ

**Q: What if a Card grows larger mid-sprint?**
A: Document the scope change, re-run `/plan-sprint` to see if model assignment should change, escalate if needed. Sprint scope can be adjusted post-retrospective for future sprints.

**Q: Can Haiku refuse a task?**
A: Yes. If Haiku determines it cannot complete successfully, it should escalate to Sonnet immediately (don't struggle). Escalations are tracked in heuristics for learning.

**Q: How do we handle urgent bugs not in sprint?**
A: Urgent production bugs can be pulled into sprint as interrupt work. Update sprint goal and adjust other Cards as needed. Track interrupts in retrospective.

**Q: What if a task is still in progress at sprint end?**
A: Move incomplete work back to backlog or create follow-up Card. Partially completed work is not accepted unless acceptance criteria are fully met.

**Q: Can we run multiple sprints in parallel?**
A: Not recommended. Sequential sprints allow learning from retrospectives to improve future sprints. If workload requires multiple streams, use different teams.

---

## Related Documentation

- **CLAUDE.md** - Quick reference and development philosophy
- **CHANGELOG.md** - Released features and bug fixes
- **ISSUE_BACKLOG.md** - Current open issues and priorities
- **.github/ISSUE_TEMPLATE/** - GitHub issue templates for Cards and tasks
- **`.claude/model_assignment_heuristics.json`** - Machine-readable heuristic database
