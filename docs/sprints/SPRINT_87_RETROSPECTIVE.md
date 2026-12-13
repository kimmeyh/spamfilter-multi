# Sprint 87 Retrospective
**Sprint**: 87 -- first TestFlight build (0.26.1 (26)) and first iPad device check (F67b, ADR-0050), F373 Android
toolchain, F367 Play permission gates, F371 IMAP greeting limit, F374 App Password help in dark mode, F370 task-clock
robustness, F372 hook fixtures, MV fixes (MV-5 dark mode, q23 platform at save, q24 Results confirmations), 7.7.1
fixes (Tasks 18, 19), version 0.26.1+26
**PR**: #590 (feature/20261129_Sprint_87 -> develop), DRAFT until 7.7.5
**Date**: 2026-12-12
**Manual Validation**: complete (Harold, 2026-12-12: the Windows DEV re-check items PASS, iPad MV-4 step 9 "took
Browser oAuth", and "Manual Validation complete" at the top of his retrospective feedback).

Harold provided combined Product Owner / Scrum Master / Lead Developer feedback per category (recorded verbatim
below, counting for all three roles). His paste is headed "Sprint 88 Review/Retrospective"; it was given in the
Sprint 87 retrospective, in answer to the Sprint 87 prompt, so it is recorded here as Sprint 87 feedback (the same
case as Sprint 86). The Claude Code Development Team lines are Claude's own (draft:
`docs/sprints/drafts/SPRINT_87_RETROSPECTIVE_claude_draft.md`). Harold's "Questions to be discussed before ending the
sprint": "none". Register answers given before the feedback (2026-12-12, verbatim): "q25. 1 q26 2 q27. 1 q28. 1 q29 3".

## 7.7.1 findings by class

Reviews (started 2026-12-12 at 1523fe17, PR #590 DRAFT): Copilot 2 MEDIUM; code-reviewer 0 C / 1 H / 4 M / 4 L (66
of 79 files read); silent-failure-hunter 0 C / 2 H / 2 M / 5 L (22 of 79 plus 3 partly; the rest docs, fixtures and
tests with no error handling). Eleven fixed without asking (Task 18, commit 5872b267); five asked as q25-q29 and
applied per Harold's answers (Task 19). Full disposition: `SPRINT_87_PLAN.md` "7.7.1 final code reviews".

- **Class A -- a sibling left on the old pattern** (3): the "Re-processed" SnackBar (CR H-1 = SF H1 = Copilot 1),
  the Setup dialog step digit (CR M-2), unawaited `launchUrl` (Copilot 2). RECURRING: Sprints 73, 75, 86. -> i9.
- **Class B -- a failure the user does not see** (4): rule-save failure cut short and unrecorded (CR M-1 = SF H2),
  platform write logged only (SF M1), greeting error hidden as a stall (SF L2), greeting stall worded as a network
  problem (SF L1, q26). RECURRING: Sprint 81 IMP-1, Sprints 85, 86. -> i7.
- **Class C -- a gate that passes because it saw nothing** (2): AAB accessibility rule with zero services read (SF
  M2), hook cases that pass only from the main checkout (CR L-4). RECURRING: Sprint 69 F210, Sprints 84-86.
  Sprint 86 i1 (empty-input DoD line) applied; both instances predate it or sit in older code. No new proposal.
- **Class D -- docs or comments that state what the code does not do** (5): "Nothing is lost", "every color", the
  version rows at +25 (CR M-4), the compileSdk comment (q29), "exact names as listed there" (q25). RECURRING:
  Sprints 84-86. -> i10.
- **Class E -- unverified concurrency** (2): task-clock lock takeover race (CR L-2 = SF L4), failed launch closes
  another segment (q28). RECURRING: Sprint 86 q16. Backlog F370 (q28 = 1).
- **Single**: the dead IMAP client after a greeting timeout (q27 = 1, not applicable).
- **Tracked i5** (count caller files before calling a fix under the size limit): trigger not met. The largest fix,
  q26, changed 3 code files.

## Sprint 87 Retrospective Feedback

### 1. Effective while as Efficient as Reasonably Possible

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: All planned tasks (0-13) finished, plus fix Tasks 14-19. The sprint delivered the
  first TestFlight build and the first real-device iOS check, which settled three ADR-0050 UNVERIFIED items. Waste:
  Manual Validation ran 11 days, mostly waiting on Apple console steps and the TestFlight build. The q24 fix went to
  Harold's re-check incomplete (it held in read-only mode and failed in live mode), which cost one more fix round.

### 2. Testing Approach

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: Every fix carried a test and a mutation check (Task 16 3/3, Task 17 2/2, Task 18
  8/8, Task 19 5/5 KILLED). Gaps: the q24 tests ran the helper alone and never the live-mode sequence (-> i9); a
  Python script test was red from Task 4 to 7.7.1 because 5.2 does not run `scripts/tests` (-> i8).

### 3. Effort Accuracy

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: Four task numbers are not usable: Task 13 recorded 1 min (its analysis ran while
  other tasks were open), Task 12 recorded 131 min across 10 days of waiting, and Tasks 3 and 4 include an overnight
  idle span (1004 and 929 min). -> i11.

### 4. Planning Quality

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: The Apple-dependent tasks (12, 13) were planned with a time box and a stopping
  note. MV-4 step 8 asked for a notification prompt the iPhone build cannot show; it was "not rehearsable" and so
  never traced. -> i12.

### 5. Model Assignments

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: No issues -- expectations met. The main session ran the device evidence and every
  fix; the reviewers ran on their default model.

### 6. Communication

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: Every question was answered in one round (q21-q29). Two misses of mine: a status
  time written without reading the clock (corrected before commit), and a commit message that named a task never
  started (the commit gate blocked it).

### 7. Requirements Clarity

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: No issues -- expectations met. MV-5 ("make the text for #1-#5 white") was exact
  and fixed in one round; q23 and q24 came with screenshots.

### 8. Documentation

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: ADR-0050 got a dated device-check note. Five doc and comment statements reached
  7.7.1 (class D); the version rows drifted at the +26 bump and are now gated. -> i10.

### 9. Process Issues

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: Sprint 86 i3 (own-diff check on fixes added after 5.1.2) ran for Task 14 only;
  Tasks 15-17 changed app code without it, and two 7.7.1 findings came from them (-> i7). The sibling walk in Task 17
  found the right line and a wrong premise closed it (-> i9). Script tests are outside 5.2 (-> i8).

### 10. Risk Management

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: The q24 live-mode gap would have reached the Android closed test, the only build
  that acts on mail; 7.7.1 caught it before merge. The Play gate's stricter-than-policy entries are fixed (q25).

### 11. Next Sprint Readiness

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: No issues -- expectations met. q25-q29, q30 and i7-i12 are answered; the
  register has no open item.

### 12. Architecture Maintenance

- **Product Owner**: Very Good
- **Scrum Master**: Very Good
- **Lead Developer**: Very Good
- **Claude Code Development Team**: No issues -- expectations met. ADR-0050 updated. The q26 exception type
  (`ImapGreetingStallException`, not session-fatal) is named in its doc comment; no new ADR needed.

### 13. Minor Function Updates for the Next Sprint Plan

- **Product Owner**: none
- **Scrum Master**: none
- **Lead Developer**: none
- **Claude Code Development Team**: candidates asked as register q30 (not added).

### 14. Function Updates for the Future Backlog

- **Product Owner**: none
- **Scrum Master**: none
- **Lead Developer**: none
- **Claude Code Development Team**: candidates asked as register q30 (not added). F370 and F377 gained the q28 and
  q29 items from Harold's answers, not from this category.

## Improvement Decisions

Proposals i7-i12 and question q30 presented 2026-12-12, written in full to `docs/DECISION_REGISTER.md`. Harold's
answers (2026-12-12, verbatim per item): i7 "b", i8 "e", i9 "a", i10 "c", i11 "a", i12 "a", q30 "a". Applied as
Task 20.

- i7: b -- backlog card F380 (close-out check that every fix task added after 5.1.2 is in the own-diff line).
- i8: e -- skip this sprint, track. Trigger: a `scripts/tests` failure first seen at 7.7.1 or in CI, not at 5.2.
- i9: a -- `Scan-mode reach:` and `Sibling sites left unchanged:` lines in the `SPRINT_PLANNING.md` card template.
  Applied.
- i10: c -- `pr-review-toolkit:comment-analyzer` runs as a third toolkit reviewer at 7.7.1 (workflow Phase 7 order
  and 7.7.1, checklist, CLAUDE.md). Applied.
- i11: a -- `task-clock.py finish` warns on a segment longer than 6 hours, and the wait and side-work rule in
  workflow 3.2.2.3. Applied. Tests: the helper (2 of 2 mutants KILLED) and, after the improvement review (CR L-1),
  `finish` itself prints the warning (KILLED by removing the print loop).
- i12: a -- every MV step carries `Reaches: <file:line> on <platform>` (workflow 5.1.9, checklist). Applied.
- q30: a -- backlog cards F381 (pin text), F382 (default "Unwanted" folder), F383 (iOS notifications), F384
  (`file_picker` on iOS), F385 (Xcode 27 SDK, unverified date).

## Completeness Validation (Phase 7.3/7.4 exit gate)

- [x] All 14 categories are present
- [x] Each category has all 4 roles (Harold's combined line counts for PO, SM and Lead Developer)
- [x] No line is empty or a placeholder
- [x] Harold's feedback is recorded verbatim
- [x] Category 13: Harold "none"; Claude: candidates asked as q30
- [x] Category 14: Harold "none"; Claude: candidates asked as q30
