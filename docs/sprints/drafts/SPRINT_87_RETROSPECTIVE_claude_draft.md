# Sprint 87 Retrospective -- Claude Code Development Team draft

[Claude-authored draft, Phase 7.3 Step 2. Written while Harold writes his feedback. It is copied into the
Claude Code Development Team lines of `docs/sprints/SPRINT_87_RETROSPECTIVE.md`; it never replaces Harold's input.
The 7.7.1 findings (Copilot, code-reviewer, silent-failure-hunter) are listed by CLASS in Categories 2 and 9.]

## 1. Effective while as Efficient as Reasonably Possible
All planned tasks (0-13) finished, plus four fix tasks: 14 (5.1.2), 15 (MV-5 dark mode), 16 (q23), 17 (q24), and 18
(7.7.1 fixes). The sprint delivered the first TestFlight build (0.26.1 (26)) and the first real-device iOS check
(iPad), which settled three ADR-0050 UNVERIFIED items. Waste:
- Manual Validation ran 11 days (2026-12-01 to 12-12), mostly waiting on Apple console steps and the TestFlight
  build, not on code.
- The q24 fix shipped to Harold's re-check incomplete: it held on the read-only path he validated and failed in live
  mode. All three 7.7.1 reviewers found it. One more fix round that a correct sibling walk would have avoided.

## 2. Testing Approach
Every fix carried a test and a mutation check: Task 16 3/3, Task 17 2/2, Task 18 8/8 KILLED. Full suite at MV
handover: 3746 passed, 15 skipped. Gaps:
- The q24 tests ran `showLatestSnackBar` alone and pinned three call sites by source text. Neither ran the real
  sequence a live-mode action produces (summary, then outcome), so the queue that remained was invisible.
- `scripts/tests/test_verify_aab_play_requirements.py` was RED before 7.7.1 (the self-test stand-in bundle had no
  service, and a pinned count of 8 was stale) and nothing ran it: the Python script tests are not in the 5.2 suite.
7.7.1 by class (Copilot 2 M; code-reviewer 1 H / 4 M / 4 L; silent-failure-hunter 2 H / 2 M / 5 L; 0 CRITICAL):
- **A sibling left on the old pattern** (SnackBar summary at :3301 in all three reports; the Setup dialog step
  digit beside the step text fixed in Task 15; `launchUrl` not awaited where the Help screen awaits it): RECURRING
  (Sprint 73 rule, Sprint 75 IMP-3). The Task 17 grep FOUND the summary site and dismissed it with a wrong premise
  ("one per run").
- **A failure the user does not see** (rule-save failure cut short and unrecorded; platform write logged only;
  greeting error hidden as a stall; greeting stall worded as a network problem): RECURRING (Sprint 81 IMP-1, 85, 86).
- **A gate that passes because it saw nothing** (AAB accessibility rule with 0 services read; hook cases that only
  pass from the main checkout): RECURRING (Sprint 69 F210, 84, 85, 86).
- **Docs or comments that state what the code does not do** ("Nothing is lost", "every color", the version rows at
  +25, the compileSdk comment, the Play gate list "exact names as listed there"): RECURRING (Sprints 84-86).
- **Unverified concurrency** (task-clock lock takeover race): RECURRING (q16, Sprint 86).

## 3. Effort Accuracy
Estimate 675-1200m plus the signing box. The task clock exists, but several numbers are not usable:
- Tasks 3 (1004 min) and 4 (929 min) include an overnight idle span; Task 6 (310 min) kept an agent segment open.
- Task 12 (131 min) spans 10 days of waiting on Apple; Task 13 recorded 1 min because the device-check analysis
  happened while no task was open for it (Tasks 15-17 were open instead).
Lesson: a task that waits on Harold or a vendor needs `finish` (or a stop) when the wait starts, not when it ends.

## 4. Planning Quality
Tasks 12 and 13 depended on Apple console steps and were correctly planned with a time box and a stopping-criterion
note. MV-4 step 8 (notification prompt) was written without tracing the code: the iOS build has no notification
code, so the step could not pass. Sprint 75 IMP-5 and Sprint 77 IMP-1 (rehearse) already cover this; MV-4 was "not
rehearsable", and the step was never traced either.

## 5. Model Assignments
No issues -- expectations met. Opus main session for the device evidence and every fix; the reviewers on their
default model.

## 6. Communication
Harold answered questions in one digit each (q21-q24). Two misses of mine: a status line with a time not read from
the clock (corrected before commit), and a commit gate block because a message named a task never started.

## 7. Requirements Clarity
MV-5 feedback ("make the text for #1-#5 white") was exact and fixed in one round. q23 and q24 came from the iPad
check with screenshots, and the register entries carried the evidence.

## 8. Documentation
ADR-0050 got a dated device-check note. The version records drifted at the +26 build-number bump (no gate checked
the Dev worktree row); fixed and now gated.

## 9. Process Issues
- The sibling walk ran and found the right line, then a wrong premise closed it. A grep result needs a reason that
  is checked against the code path, not assumed ("one per run" was not checked against live mode).
- Manual Validation on read-only accounts cannot exercise live-mode code paths (re-process, moves). A fix whose
  path is live-only needs a test of that path, because MV will not reach it.
- Python script tests (`scripts/tests`) are outside the Phase 5.2 suite, so a red test there went unnoticed.
- The task clock under-records work done while another task is open.

## 10. Risk Management
The q24 live-mode gap would have reached the Android closed test (the only build that acts on mail). The 7.7.1
review caught it before merge. The Play gate's stricter-than-policy entries (q25) could block a compliant release.

## 11. Next Sprint Readiness
Open: register q25-q29. iOS background scanning and notifications, the iOS Background toggle, Xcode 27 before April
2027, and file_picker on iOS are backlog items.

## 12. Architecture Maintenance
No issues -- expectations met. ADR-0050 updated; no new ADR needed.

## 13. Minor Function Updates for the Next Sprint Plan
- Settings "Pin Google OAuth certificates" text mentions only Android (seen on the iPad).
- Default Gmail folder list includes "Unwanted", which a new Gmail account does not have, so the first scan shows
  "Folder not found: Unwanted" (honest, but noisy for a new user).

## 14. Function Updates for the Future Backlog
- iOS background scanning and notifications (the toggle turns on but nothing runs).
- Replace file_picker on iOS (it forces camera and photo purpose strings).
- Xcode 27 SDK requirement before April 2027.
- Items from q26-q29 if answered "backlog".
