# Backlog Refinement Process

**Purpose**: Guide for Product Owner-led backlog refinement sessions to prioritize, estimate, and clarify future work items before sprint planning.

**Audience**: Product Owner (user), Claude Code (facilitator)

**Last Updated**: February 1, 2026

---

## SPRINT EXECUTION Documentation

**This is part of the SPRINT EXECUTION docs** - the authoritative set of sprint process documentation. Reference these documents throughout sprint work:

| Document | Purpose | When to Use |
|----------|---------|-------------|
| **ALL_SPRINTS_MASTER_PLAN.md** | Master plan for all sprints | Before starting any sprint, after completing a sprint |
| **SPRINT_PLANNING.md** | Sprint planning methodology | When planning a new sprint |
| **SPRINT_EXECUTION_WORKFLOW.md** | Step-by-step execution checklist | During sprint execution (Phases 1-7) |
| **SPRINT_STOPPING_CRITERIA.md** | When/why to stop working | When uncertain if blocked or should continue |
| **SPRINT_RETROSPECTIVE.md** | Sprint review and retrospective guide | After PR submission (Phase 7) |
| **BACKLOG_REFINEMENT.md** (this doc) | Backlog refinement process | When requested by Product Owner |
| **TESTING_STRATEGY.md** | Testing approach and requirements | When writing or reviewing tests |
| **QUALITY_STANDARDS.md** | Quality standards for code and documentation | When writing code or documentation |
| **TROUBLESHOOTING.md** | Common issues and solutions | When encountering errors or debugging |
| **ARCHITECTURE.md** | System architecture and design | When making architectural decisions or understanding codebase |
| **CHANGELOG.md** | Project change history | When documenting sprint changes (mandatory sprint completion) |

---

## Overview

### What is Backlog Refinement?

Backlog refinement (also called "grooming") is a collaborative session where the Product Owner and development team review, prioritize, and clarify backlog items to ensure they are ready for future sprints.

### When to Conduct Refinement

**[CORRECTED F170, Sprint 61]** This section previously said refinement was "on-demand (not before
every sprint)", which CONTRADICTED the Sprint 36 policy stated in both
`SPRINT_EXECUTION_WORKFLOW.md` ("Phase 1 | Backlog Refinement | **MANDATORY** -- every sprint; no PO
request needed") and `SPRINT_CHECKLIST.md`. The mandatory policy is authoritative; this document was
stale. `ALL_SPRINTS_MASTER_PLAN.md` carried the same stale trigger and is corrected with it.

Refinement is **MANDATORY**, and it runs **TWICE per cycle** as part of Phase 8 (the Release Cycle).
The two passes share this document's format but have DIFFERENT purposes:

#### Pass 1 -- Completeness Sweep (Phase 8.2)

Runs immediately after the sprint PR merges to `develop`, in parallel with Harold's `main` merge.

- **Purpose**: confirm every sprint-close step was actually captured and completed -- cards closed,
  docs triad present, master plan rolled, status file current, shipped items pruned from candidates.
- **Output**: corrections and gap-fills, so the backlog reflects reality.
- **Ends by showing the slate** (register q32 = b, Harold 2026-12-13): Claude's recommendation for the next sprint
  first, then the full presentation in the "Backlog Presentation Format" below (all items). Harold reads it while
  the store releases run.
- **Does NOT select scope.** Selecting the next sprint's scope here is premature: the Store release
  has not happened, and close-out gaps may still be open.

#### Pass 2 -- Scope Selection (Phase 8.4)

Runs once the store submissions are in process.

- **Purpose**: capture the Product Owner's selection from the slate shown at the end of pass 1. The slate is not
  presented again unless Harold asks; new or changed items since pass 1 are named in one short list.
- **Output**: the selected scope, feeding Phase 3 planning.
- **This is the ONLY pass that selects scope.**

Additional (non-cycle) triggers for an extra full refinement still apply: a Product Owner request,
significant new features needing scoping, shifted priorities, a stale backlog (items over 3 sprints
without review), or accumulated technical debt needing prioritization.

**Note**: Quick priority changes can be handled during sprint planning without full refinement.

---

## Refinement Session Structure

### Time Investment: 30-60 Minutes

| Activity | Duration | Purpose |
|----------|----------|---------|
| **Backlog Review** | 10-15 min | Scan current items, identify stale entries |
| **Prioritization** | 10-20 min | Re-order based on value/effort/risk |
| **Estimation Updates** | 5-10 min | Adjust estimates with new learnings |
| **New Items** | 5-10 min | Add newly identified work |
| **Cleanup** | 5-10 min | Remove obsolete items, update dependencies |

### Efficiency Principles

1. **Timebox strictly** - refinement should not exceed 60 minutes
2. **Focus on top priority items** - deep dive on next 2-3 sprints only
3. **Defer details** - if item is more than 3 sprints away, leave as placeholder
4. **Use relative sizing** - compare to completed work rather than absolute estimates
5. **Parallel information gathering** - Claude Code can research while discussing

---

## Step-by-Step Process

### Step 1: Prepare the Session (Claude Code - 5 minutes)

Before the refinement session begins:

```
1. Read ALL_SPRINTS_MASTER_PLAN.md (cache key sections)
2. Read ISSUE_BACKLOG.md (open issues)
3. Gather recent sprint velocity data (actual vs estimated)
4. Prepare summary of current backlog state:
   - Total items in backlog
   - Items by priority (Critical/High/Medium/Low)
   - Stale items (not reviewed in 3+ sprints)
   - Blocked items (dependencies unresolved)
```

**Output**: Brief status summary to Product Owner

### Step 2: Backlog Review (10-15 minutes)

Present current backlog state to Product Owner:

#### 2.1 Review Open Issues

```bash
# Check GitHub issues
gh issue list --state open --label "backlog" --limit 50
gh issue list --state open --label "enhancement" --limit 50
gh issue list --state open --label "bug" --limit 50
```

#### 2.2 Review Future Features

From ALL_SPRINTS_MASTER_PLAN.md:
- **Priority 1** (Required for MVP): Must complete before release
- **Priority 2** (High Value): Significant user value
- **Priority 3** (Nice to Have): Would enhance product
- **Priority 4** (Future): Long-term considerations

#### 2.3 Identify Stale Items

Items that have not been reviewed in 3+ sprints need attention:
- Still relevant? → Keep and update
- Obsolete? → Remove with reason
- Blocked? → Identify and document blocker

### Step 3: Prioritization Discussion (10-20 minutes)

Product Owner drives prioritization using these criteria:

#### 3.1 Value Assessment (What benefit does this provide?)

| Value Level | Description | Example |
|-------------|-------------|---------|
| **Critical** | Blocks core functionality or release | Fix readonly mode bypass |
| **High** | Significant user value or productivity | Background scanning |
| **Medium** | Nice to have, improves experience | UI polish items |
| **Low** | Minor enhancement, edge case | Rare platform support |

#### 3.2 Effort Assessment (How much work?)

Use relative sizing compared to completed work. **Durations are Claude Est-Effort MINUTES**, anchored
to the measured Estimate Table in `docs/CODING_VELOCITY.md` -- not hours.

| Size | Reference Point | Typical Est-Effort |
|------|-----------------|--------------------|
| **XS** | Single file change, clear scope | 3-10m |
| **S** | 2-3 files, well-defined | 10-25m |
| **M** | Multiple files, some unknowns | 25-45m |
| **L** | Architectural changes, cross-cutting | 45-120m |
| **XL** | Major feature, multiple sprints | 120m+ or split it |

**Calibration**: use `docs/CODING_VELOCITY.md` -> Estimate Table (per step-type medians from the
Actuals Log, recomputed every retro), NOT remembered sprint totals. For scale: a UI-MOVE measured 3-6m
and a UI-NEW 30-40m. **The pre-Sprint-39 hour-anchored figures that used to sit here (XS = "1-2
hours") ran roughly an order of magnitude high** -- that is exactly why the minute-based model
replaced them. If a candidate's step-type has no entry in the Estimate Table, size it `[no-history]`
and time-box rather than inventing a range.

#### 3.3 Risk Assessment (What could go wrong?)

| Risk Level | Criteria | Action |
|------------|----------|--------|
| **High** | Unknown technology, security-related, breaking changes | Spike first, prototype |
| **Medium** | Some unknowns, integration complexity | Include buffer time |
| **Low** | Well-understood, similar to past work | Standard estimates |

#### 3.4 Priority Formula

```
Priority Score = Value × (1 / Effort) × (1 / Risk)
```

Higher scores = higher priority. But Product Owner makes final call based on:
- Business urgency
- User feedback
- Technical dependencies
- Team capacity

### Step 4: Estimation Updates (5-10 minutes)

Update estimates based on new information:

#### 4.1 Apply Velocity Calibration

Do NOT hand-roll a velocity number here. `docs/CODING_VELOCITY.md` already maintains the authoritative
calibration, recomputed from the Actuals Log at every retro (Category 3):

```
Median Error-ratio = median(Act-Effort / Est-Effort)      # 1.0 = perfect
                                                          # < 1 = over-estimated
                                                          # > 1 = under-estimated
```

Read the current ratio and MAPE from the **Accuracy Trend** table in `CODING_VELOCITY.md` and size
candidates accordingly. Both metrics are in MINUTES, and the two tracked quantities are `Est-Effort`
(Claude working minutes) and `Est-Wall` (wall-clock, including Harold's review turns) -- they diverge
sharply when work runs in parallel agents, so never conflate them.

#### 4.2 Update ALL_SPRINTS_MASTER_PLAN.md

For items in "Future Features" section, update:
- Estimated effort (with calibration)
- Dependencies (based on recent changes)
- Model assignment (based on complexity)

### Step 5: Add New Items (5-10 minutes)

For newly identified work:

#### 5.1 Quick Capture Template

```markdown
### [Feature Name]
**Status**: [CHECKLIST] NEW (refinement date)
**Priority**: [Critical/High/Medium/Low]
**Estimated Effort**: [XS/S/M/L/XL] (~N hours)
**Value Statement**: This enables... / This prevents...
**Dependencies**: [List any blockers]
**Evidence** (if from screenshot): `validation-screenshots/sprint-NN/filename.png`
**Notes**: [Any context from refinement discussion]
```

When a card is authored from a screenshot, include the relative image path in the Evidence field so the visual evidence is preserved after the session ends.

#### 5.2 Defer Details

For items more than 3 sprints away:
- Capture title and one-line description only
- Mark as "Needs Refinement" for future session
- Do not invest in detailed task breakdown yet

#### 5.3 Item Identification

Every backlog item MUST have a unique identifier. Use the appropriate prefix:
- **F#**: Feature or enhancement (F28, F29, etc.) -- also used for bugs and tech debt
- **WS-***: Windows Store readiness items (WS-B1, WS-I1, etc.)
- **GP-#**: Google Play Store readiness items (GP-2, GP-3, etc.)
- **Issue #N**: GitHub issue number (when no F#/WS/GP identifier exists)

When adding a new item that has no identifier, assign the next available F# number. Check existing F# numbers in ALL_SPRINTS_MASTER_PLAN.md to avoid conflicts.

### Step 6: Cleanup and Documentation (5-10 minutes)

#### 6.1 Remove Obsolete Items

Items to remove:
- Features superseded by other work
- Bugs already fixed in other changes
- Requirements that are no longer relevant
- Items that have been in backlog for 6+ sprints without action

Document removal reason in ALL_SPRINTS_MASTER_PLAN.md or CHANGELOG.md.

#### 6.2 Update Dependencies

Review and update:
- Cross-feature dependencies
- Technical prerequisites
- External blockers (third-party libraries, API changes)

#### 6.3 Commit Changes

```bash
git add docs/ALL_SPRINTS_MASTER_PLAN.md docs/ISSUE_BACKLOG.md
git commit -m "docs: Backlog refinement - [date] - [summary of changes]"
git push
```

---

## Efficient Refinement Patterns

### Pattern 1: Quick Priority Shuffle (15 minutes)

When only priority order needs adjustment:

1. **List current top 10 items** (2 minutes)
2. **Product Owner re-ranks** (10 minutes)
3. **Update ALL_SPRINTS_MASTER_PLAN.md** (3 minutes)

Skip estimation, new items, and cleanup.

### Pattern 2: New Feature Scoping (30 minutes)

When adding significant new capability:

1. **Product Owner describes feature** (5 minutes)
2. **Claude Code researches implementation** (10 minutes - parallel with discussion)
3. **Break into tasks with estimates** (10 minutes)
4. **Add to backlog with priority** (5 minutes)

### Pattern 3: Technical Debt Review (20 minutes)

When addressing accumulated technical debt:

1. **Review open bugs and issues** (5 minutes)
2. **Identify patterns** (5 minutes)
3. **Group related items** (5 minutes)
4. **Prioritize debt reduction** (5 minutes)

### Pattern 4: Full Refinement (60 minutes)

When comprehensive review is needed (quarterly or after major release):

1. **Complete Steps 1-6** as documented above
2. **Review all backlog items**, not just top priority
3. **Archive items dormant for 6+ sprints**
4. **Reset estimates based on current velocity**

---

## Backlog Item States

### Ready State (Definition of Ready)

An item is "Ready" for sprint planning when:

| Criterion | Description |
|-----------|-------------|
| **Clear scope** | What to build is understood |
| **Acceptance criteria** | Measurable success criteria defined |
| **Estimated** | Size/effort estimate assigned |
| **No blockers** | Dependencies resolved or planned |
| **Prioritized** | Relative priority is clear |

### Not Ready States

| State | Meaning | Action Needed |
|-------|---------|---------------|
| **Needs Clarification** | Scope unclear | Product Owner input |
| **Needs Research** | Technical unknowns | Spike or investigation |
| **Blocked** | Dependency unresolved | Resolve or defer |
| **Too Large** | Cannot fit in sprint | Break into smaller items |

---

## Integration with Sprint Planning

### Before Sprint Planning

If backlog refinement was recently completed:
- Sprint planning can proceed directly
- Reference refined priorities in ALL_SPRINTS_MASTER_PLAN.md
- Select top items that fit sprint capacity

If backlog refinement was NOT recently completed:
- Quick priority review during sprint planning (10 minutes)
- Full refinement only if significant uncertainty exists

### Outputs to Sprint Planning

Refinement produces:
1. **Prioritized backlog** in ALL_SPRINTS_MASTER_PLAN.md
2. **Updated estimates** calibrated with recent velocity
3. **Resolved blockers** or documented dependencies
4. **Ready items** that meet Definition of Ready

Sprint planning consumes:
1. **Top N items** based on priority and capacity
2. **Task breakdown** from refinement or created during planning
3. **Acceptance criteria** from item descriptions

---

## Anti-Patterns to Avoid

### 1. Analysis Paralysis
- **Problem**: Spending too long on estimation
- **Solution**: Timebox strictly, use relative sizing, accept uncertainty

### 2. Premature Detail
- **Problem**: Breaking down items 5+ sprints away
- **Solution**: Defer details, capture title and priority only

### 3. Stale Backlog
- **Problem**: Items sitting for months without review
- **Solution**: Regular refinement (at least quarterly), archive dormant items

### 4. Missing Value Statements
- **Problem**: Items without clear "why"
- **Solution**: Require "This enables..." or "This prevents..." for all items

### 5. Unrealistic Estimates
- **Problem**: Estimates not calibrated with actual performance
- **Solution**: Track velocity, apply calibration factors

### 6. Feature Creep
- **Problem**: Scope expanding during refinement
- **Solution**: Timebox, defer new ideas to future refinement

---

## Refinement Artifacts

### ALL_SPRINTS_MASTER_PLAN.md Updates

After refinement, update:
- "Future Features (Prioritized)" section with new ordering
- Estimated effort based on calibration
- Dependencies and blockers
- Removed items (note removal reason)

### ISSUE_BACKLOG.md Updates

After refinement, update:
- Open issues list with current status
- Priority labels on GitHub issues
- Blocked issues with blocker description

### GitHub Issue Updates

After refinement:
```bash
# Update priority labels
gh issue edit #N --add-label "priority:high"
gh issue edit #N --remove-label "priority:medium"

# Close obsolete issues
gh issue close #N --reason "not planned" --comment "Removed during backlog refinement - [reason]"
```

---

## Quick Reference

### Backlog Presentation Format

All backlog items in ALL_SPRINTS_MASTER_PLAN.md MUST use this format. This is the **authoritative format** for sprint refinement output -- **including the in-chat candidate presentation to the Product Owner (Phase 1.2)**, which mirrors this template exactly: same headers, same `Priority <N>` numbers, same `Phase`/`Platform` bullets. **The presentation is NOT grouped by phase (F293, Harold 2026-10-13)**: it shows ALL open backlog items, active first and then ON HOLD, each group in one priority order, in the index and in the details alike (see "Presentation order" below; Harold 2026-11-23); the master plan's own storage stays grouped by phase (Sprint 79 Q5 = 1). The presentation IS the refinement output; producing it in any other shape (ad-hoc tiers, selection numbering, unregistered ids) is a process violation (Sprint 50 correction, Harold 2026-07-24). READ this section in the same turn immediately before producing the presentation -- deterministic process, zero improvisation.

**Presentation order (F293, Harold 2026-10-13)**: *"the 'candidates at a glance' includes the next 20 (currently 10)
and details of the 20 in the same order (not separated by type - while this was a good idea, it makes them harder for
me to find)."*
**ALL open items, not the next 20 (Harold, 2026-11-23, for this and all future sprints)**: *"include all open
backlog items in priority order, group by non-on hold the by on hold, then for details, include details for all of
the items listed in the first part."* This replaces the F293 limit of 20.
- The index lists **every open active item**, sorted by `Priority <N>` (lowest number first; ties keep master-plan
  order), whatever its phase, under `## Candidates at a glance`. No cutoff.
- **Every open HOLD item** follows in a SEPARATE list under its own heading, `## ON HOLD Candidates`, one line each
  (Harold, 2026-10-23: *"HOLD items should be a separate list in the Candidates at a glance "Candidates at a glance"
  and "ON HOLD Candidates""*), in master-plan order.
- The details follow for **every item in both lists, in the same order**: all active cards under `## Details`, then
  all HOLD cards under `## ON HOLD Details`. One after another, with **no phase-group headers**. Each card keeps its
  own `- Phase:` bullet, so the phase is still shown.
- Completeness check before sending: the count of index lines equals the count of detail cards, for each group, and
  equals the count of open items in the master plan (active and HOLD). A mismatch is fixed before the presentation
  is sent.
- **When the presentation is too long for one message (Harold, 2026-11-23, register q3 = 2)**: send it as several
  chat messages in a row, all in the same turn. Message 1 holds both index lists in full. The details follow in
  order, split only between cards, and each message starts with `Part <n> of <m>: <first id> to <last id>`. Nothing
  is summarized or left out.
- **The generated presentation is committed (register q5 = 1)** as `docs/sprints/SPRINT_<N>_BACKLOG_SLATE.md`, the
  record of what pass 1 showed. The master plan stays the source; the file is not edited after the selection.
- **Recommendation first (register q32 = b, Harold 2026-12-13)**: the message that opens the presentation starts with
  `## Recommendation for Sprint <N>`: the recommended ids, the total estimate, and one line of reason per id. Then
  the index lists and the details follow, unchanged. The recommendation is also the first section of the slate file.

**Summary Index (REQUIRED at the top of every presentation -- Harold, Sprint 50)**: before the detailed cards, list the header line only (no bullets) of every open active item, in presentation order, then every HOLD item, so the Product Owner can scan the slate at a glance:

```markdown
## Candidates at a glance

- **F126. Remove the 4 ambiguous legacy TLD-block body rules (~15m) Priority 10**
- **F122. Review-No-Rule screen load-error polish (~30m) Priority 12**
- ...
- **F94. Android dev/prod/store flavors + applicationId diagnosis (~6-8h) Priority 50**

## ON HOLD Candidates

- F70. Periodic Security Deep Dive (~4-8h per review) Priority HOLD
- F111. Periodic Windows App Store upload readiness verification (~110-175m per review) Priority HOLD
- ...
```

**Details in the same order (F293)**: the cards follow the index top to bottom, with no `###` phase headers between
them, even when consecutive cards are in different phases:

```markdown
**F126. Remove the 4 ambiguous legacy TLD-block body rules (~15m) Priority 10**
- Phase: Core App
- Platform: All
- ...

**F122. Review-No-Rule screen load-error polish (~30m) Priority 12**
- Phase: UI
- Platform: All
- ...

(... through the last active card ...)

## ON HOLD Details

**F70. Periodic Security Deep Dive (~4-8h per review) Priority HOLD**
- Phase: ...
- Platform: ...

(... through the last HOLD card ...)
```

**HOLD item display (Harold, 2026-08-17)**: HOLD items are listed **one line each**, carrying the
same information as an active item's header line -- `<ID>. <Title> (~<effort>) Priority HOLD` --
NOT collapsed into a bare list of ids. Rationale: an id alone (`F165`, `SEC-8b`) forces the Product
Owner to go look up what it even is before deciding whether it should leave HOLD. The whole point of
the summary view is scanning the full slate without cross-referencing. Example of the required shape:

```markdown
- F165. Cross-device rules-DB sharing + hosted tier exploration (~half-day) Priority 30
```

**EFFORT IS IN MINUTES, ALWAYS** (Harold, 2026-09-22, correcting a presented slate that used
hours). `CODING_VELOCITY.md` Rule 1 says so explicitly -- *"Estimate in MINUTES, not hours. No
1-hour floor."* -- and Rule 2 says to derive the number from the **Estimate Table by step-type**,
not by converting an hour figure.

**The drift was systemic, not a one-off**: at the Sprint 73 refinement, 41 active cards carried
hour estimates against 2 in minutes. And Sprint 72's own Actuals Log shows why it matters -- EVERY
hour-anchored estimate ran high, most by 2-3x (F217 estimated 240-480 and took ~70; F232 mechanism
A estimated 240-360 and took ~90). An hour figure is not a minute figure divided by 60; it is a
different and worse estimate, because hours invite rounding up to the nearest half-day.

**When converting an existing card, re-derive from the step-types.** Do not multiply.

**Item format**:
```markdown
**<ID>. <Title> (~<effort>) Priority <N>**
- Phase: <phase name>
- Platform: <platform(s)>
- <bullet point description>
- <bullet point description>
- Depends on: <dependencies if any>
```

**Rules**:
- **ID**: Use F#, WS-*, GP-#, or Issue #N (see Step 5.3 for prefixes)
- **Priority**: Numeric, generally in increments of 10; items that can sprint together use increments of 2
- **Phase**: In the MASTER PLAN's storage, group items under section headers by phase (e.g., "Windows Store Readiness", "Core App"). In the PRESENTATION, do NOT group by phase: all open active items follow one priority order, then all HOLD items, each with its `- Phase:` bullet (F293, Sprint 79 Q5 = 1; all items, Harold 2026-11-23)
- **Platform**: Windows Desktop, Android, All, or N/A
- **HOLD items**: Use `Priority HOLD` instead of a number; grouped in a separate HOLD section. In the SUMMARY INDEX they appear **one line each** in full `<ID>. <Title> (~<effort>) Priority HOLD` form -- never squashed to a comma-separated id list (Harold, 2026-08-17). In the DETAIL sections they keep the standard Phase/Platform/description bullets like any other item.
- **No separate sections** for bugs or tech debt -- they are interleaved by priority within their phase group
- **Completed items**: Remove from the backlog (history lives in sprint docs and CHANGELOG.md)

**Section structure** (the MASTER PLAN's storage only -- the presentation has no `###` phase headers, F293):
```markdown
### <Phase Name>

**<ID>. <Title> (~effort) Priority <N>**
- Phase: <phase>
- Platform: <platform>
- <details>

### HOLD Items (<reason>)

**<ID>. <Title> (~effort) Priority HOLD**
- Phase: <phase>
- Platform: <platform>
- <details>
```

**Example**:
```markdown
### Windows Store Readiness

**WS-B1. MSIX config fixes (~1h) Priority 20**
- Phase: Windows Store Readiness
- Platform: Windows Desktop
- Enable store: true in pubspec.yaml MSIX config
- Fix logo path reference
- Sync msix_version with pubspec version

**WS-B3. MSIX signing strategy ADR (~2h) Priority 22**
- Phase: Windows Store Readiness
- Platform: Windows Desktop
- ADR for code signing approach: MS Store auto-signing vs developer certificate
- Decision impacts CI/CD pipeline and local build workflow
```

### Refinement Checklist

```
[ ] Prepare: Read current backlog state
[ ] Review: Scan all items, identify stale entries
[ ] Prioritize: Re-order based on value/effort/risk
[ ] Estimate: Update with velocity calibration
[ ] Add: Capture new items (title + priority minimum)
[ ] Cleanup: Remove obsolete, update dependencies
[ ] Commit: Push changes to repository
```

### When to Skip Refinement

**[CORRECTED F170, Sprint 61]** The two Phase 8 passes are **NEVER skipped** -- they are mandatory
per the Sprint 36 policy, and skipping pass 1 is precisely how close-out gaps survive into the next
sprint. The criteria below apply ONLY to an EXTRA, out-of-cycle full refinement:

Skip an extra out-of-cycle refinement if:
- Last refinement was within 2 sprints
- No significant new features identified
- Priorities unchanged since last review
- Sprint planning can handle minor adjustments

A pass can be SHORT when there is genuinely little to correct or select -- "short" is not "skipped",
and the pass still produces its recorded output.

### When to Request Refinement

Request refinement if:
- Major feature direction change
- User feedback suggests new priorities
- Technical debt is blocking progress
- Backlog items over 3 sprints old
- Uncertainty about what to work on next

---

## Version History

**Version**: 1.0
**Date**: February 1, 2026
**Author**: Claude Opus 4.5
**Status**: Active

**Updates**:
- 1.8 (2026-12-13): The slate is shown at the end of pass 1 with the recommendation first; pass 2 is selection only; the all-items rule (1.6) is kept -- Harold, register q32 = b
- 1.7 (2026-11-23): A presentation too long for one message is split across consecutive messages (index first, details split between cards, "Part n of m"); the generated slate is committed as `SPRINT_<N>_BACKLOG_SLATE.md` -- Harold, register q3 = 2 and q5 = 1
- 1.6 (2026-11-23): The presentation shows ALL open items, not the next 20: every active item in priority order, then every HOLD item; details for every item in both lists, in the same order (`## Details`, then `## ON HOLD Details`) -- Harold, for this and all future sprints
- 1.5 (2026-10-13): The presentation shows the NEXT 20 active candidates in one priority order, index and details in the same order, no phase-group headers; HOLD items in the index only; the master plan's storage stays grouped by phase (F293, Harold; Sprint 79 Q5 = 1)
- 1.4 (2026-08-17): HOLD items in the Summary Index display one line each in full `<ID>. <Title> (~<effort>) Priority HOLD` form, never a bare id list -- Harold
- 1.3 (2026-07-24): Summary Index required at the top of every presentation (header lines only, then details) -- Harold, Sprint 50
- 1.2 (2026-07-24): Presentation-format scope clarified -- the in-chat Phase 1.2 candidate presentation mirrors the Backlog Presentation Format exactly (Sprint 50 correction)
- 1.1 (2026-03-19): Added Backlog Presentation Format spec, item identification rules (F#/WS/GP prefixes)
- 1.0 (2026-02-01): Initial backlog refinement process document
