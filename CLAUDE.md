# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## FIRST: Run Startup Check

**BEFORE doing any work**, you MUST run `/startup-check` to verify the environment and restore any saved context.

This skill will:
1. Verify git status and branch
2. Verify GitHub CLI is working
3. Check for saved memory from previous session and restore it
4. Report readiness status

If any check fails, **STOP and resolve with user before accepting work**.

**Note on Firebase MCP**: This project uses Firebase only for Android Gmail OAuth registration (not backend services like Firestore/Auth/Storage). The Firebase MCP server is not needed for current development workflows. It can be added later if Firebase backend services are integrated.

## CRITICAL: Master Sprint Plan Location

**DO NOT LOSE THIS REFERENCE** - The master plan for all sprints is stored in:

**Repository File**: `docs/ALL_SPRINTS_MASTER_PLAN.md`
**Full Path**: `D:\Data\Harold\github\spamfilter-multi\docs\ALL_SPRINTS_MASTER_PLAN.md`
**GitHub URL**: `https://github.com/kimmeyh/spamfilter-multi/blob/develop/docs/ALL_SPRINTS_MASTER_PLAN.md`

**Contents**:
- Maintenance Guide (how/when to update the document)
- Past Sprint Summary (table with links to per-sprint docs)
- Last Completed Sprint details
- Next Sprint Candidates (unified prioritized table of features, bugs, tasks)
- Feature and Bug Details (incomplete items only)
- Google Play Store Readiness (HOLD section)

**When You Need This**:
- Starting a new sprint (review "Next Sprint Candidates" table)
- Selecting sprint scope (check priorities and dependencies)
- Understanding feature details (read "Feature and Bug Details" section)
- Reviewing past sprint history (follow links in "Past Sprint Summary" table)
- Planning Google Play Store work (review "Google Play Store Readiness" section)

**Important**:
1. This document is IN THE REPOSITORY (not in Claude's plan storage)
2. It persists across conversations (unlike `.claude/plans/`)
3. Update it after each sprint per the Maintenance Guide at the top of the document
4. **BEFORE EVERY SPRINT**: Reference this document as very first step
   - Read this document before starting Phase 2: Sprint Pre-Kickoff
   - Review "Next Sprint Candidates" table for prioritized work items
   - Verify "Last Completed Sprint" section is current
   - Then proceed to SPRINT_EXECUTION_WORKFLOW.md Phase 2
5. If you cannot find it, search: `find . -name "ALL_SPRINTS_MASTER_PLAN.md"` or `grep -r "sprint" docs/ALL_SPRINTS_MASTER_PLAN.md`

## Developer information
1. Using Windows 11 HP Omen with all current Windows Updates installed
2. When looking for information about the user, should always use Windows environment variables (however username is kimme as in C:\users\kimme)

## Development Workflow

**Setup**:
1. Follow `mobile-app/NEW_DEVELOPER_SETUP.md` for validated Windows 11 setup
2. Configure `secrets.dev.json` with Gmail and/or AOL credentials
3. Build:
   - Windows: `.\scripts\build-windows.ps1`
   - Android: `python scripts\build-with-secrets.py --build-type debug --install-to-emulator`

**Per-change verification loop** (give Claude 2-3x quality improvement):
1. Make changes
2. Run tests: `flutter test`
3. Lint before committing: `flutter analyze`
4. Commit changes and sync to repository
5. Before creating PR: run full lint and test suite

### CI/CD (GitHub Actions, F64, Sprint 46)

`.github/workflows/ci.yml` runs on every PR to `develop`: `flutter analyze` + `flutter test` on `ubuntu-latest`, plus a Windows build-verification step (`flutter build windows --release`) on `windows-latest`. It skips pushes to a DRAFT PR, so it runs twice per sprint: once started by hand on the draft branch during the 7.7.1 improvement review (`gh workflow run ci.yml --ref <branch>`, the `workflow_dispatch` trigger), and once when the PR is set ready at 7.7.5 (Harold, 2026-10-23). This is additive to, not a replacement for, the Phase 5 manual verification loop in `SPRINT_EXECUTION_WORKFLOW.md` -- CI is a safety net that catches regressions on every PR; Phase 5 still runs the full local build and manual app testing before a sprint's work is considered done.

**CI_* repo secrets: DELIBERATELY UNSET (F127 decision, Harold 2026-07-24)**: empty-string dart-defines fully exercise everything the Windows build job verifies (values are runtime-read; CI never runs the app). Populate the 5 `CI_*` secrets ONLY when CI gains a runtime step that would use credentials -- tracked as a HOLD item with that trigger. The `secrets.ci.json` key names were corrected to the current `WINDOWS_GMAIL_*` runtime keys in Sprint 50 (the original wrote pre-Sprint-36 legacy names).

**Flutter SDK version: one source (F296, Sprint 80)**: the repo-root `.fvmrc` (`{"flutter": "3.47.4"}`) is the only place the CI Flutter version is recorded. CI reads it via `flutter-version-file: .fvmrc`. An upgrade of the Flutter SDK updates `.fvmrc` in the same commit. `flutter_version_sync_test` fails on drift between `.fvmrc`, the CI workflow and the local SDK.

## [WARNING] CRITICAL: Pull Request Branch Policy

**RULE: All Claude Code PRs must target the `develop` branch, NEVER `main`.**

### Branch Hierarchy

```
main (release branch - ONLY user creates PRs to main)
  ^ (user merges stable develop)
develop (integration branch - ALL Claude Code PRs target this)
  ^ (Claude creates PRs from feature branches)
feature/YYYYMMDD_Sprint_N (feature branches - temporary, deleted after merge)
```

### Policy Details

- **Claude Code**: Creates PRs from `feature/YYYYMMDD_Sprint_N` -> `develop`
- **User**: Creates PRs from `develop` -> `main` when ready for release
- **Why**:
  - `develop` is the integration branch for all sprint work
  - `main` is the stable release branch for production versions
  - Only user can approve merges to `main` (maintains clear release control)
- **Enforcement**: All PR links in documentation and workflows reference `develop`

### Example

```bash
# [OK] CORRECT: Claude creates PR to develop
git push origin feature/20260126_Sprint_5
# Then create PR: feature/20260126_Sprint_5 -> develop

# [FAIL] INCORRECT: Claude creates PR to main
git push origin feature/20260126_Sprint_5
# Then create PR: feature/20260126_Sprint_5 -> main  (WRONG!)

# [OK] USER ONLY: User merges develop to main for release
git checkout main
git pull origin main
git merge develop
# Then create PR for release notes if needed
```

### WHEN the develop -> main merge happens (F170, Sprint 61)

The policy above says WHO merges and HOW. **When** is defined by **Phase 8: The Release Cycle**
(`docs/SPRINT_EXECUTION_WORKFLOW.md`): after the sprint PR merges to `develop`, Harold merges
`develop` -> `main` **in parallel** with Backlog Refinement pass 1 -- it does NOT block that work.
It IS a hard precondition of the Store MSIX build, which is built from the prod worktree on `main`.

**Rule: do not wait for the `main` merge; DO confirm it before building the MSIX.**

### Default branch and the release step (Sprint 79, F288, 2026-10-14)

`develop` is the GitHub default branch since 2026-10-14. A sprint PR merged into `develop` therefore fires its
`Closes #N` keywords and closes the cards; close-out VERIFIES this and closes any card that did not close.
The release step is: PR `develop` -> `main`, merged by Harold (the owner), then tag the merge commit on `main`
`vX.Y.Z` (annotated) and push the tag. See `docs/STORE_RELEASE_PROCESS.md` Step 5 for the commands. CI runs on PRs
into `develop` only.

### WHEN the final code reviews happen (Harold, 2026-10-06)

**Copilot does NOT review automatically.** The repository ruleset rule that requested it on "Ready for Review" and on every push was removed (ruleset now "PR Rules (All Branches)"); do not re-enable it. Both final reviews -- **Copilot, requested by hand** (GraphQL, `copilot-pr-review` skill) and **`pr-review-toolkit` code-reviewer + silent-failure-hunter + comment-analyzer** (comment-analyzer added by Sprint 87 retro i10) -- start in the same turn as **the retrospective prompt, the moment Manual Validation is complete -- BEFORE the retrospective, with the PR still DRAFT** (Harold, 2026-10-23, Sprint 80 Q3 = 1: *"retrospectives and suggested improvements should come after the PR reviews are completed - in order to find suggested improvements that would prevent them from occurring (improved sprint cards, checklist gates...)"*). That is Phase **7.7.1**; the former 5.1.1 review before Manual Validation was REMOVED 2026-10-06 (Harold), so 7.7.1 is the only full code review. The findings feed the retrospective by CLASS, and every RECURRING class (two or more findings in the sprint, or seen in an earlier sprint's 7.7.1 line) gets a 7.5 prevention proposal; a single finding gets its root cause written down, improvement optional. After the retrospective improvements are pushed, the **7.7.1 improvement review** runs code-reviewer + silent-failure-hunter ONCE on only those commits: a finding under the size limit below is fixed, a larger one goes to the next sprint's Phase 1 refinement, and the fixes are not reviewed again. **The PR stays DRAFT until all of that is done**: Copilot can be requested by hand on a draft (standing fact, Harold 2026-10-23). **CI runs twice** (Q6): run 1 is started by hand on the draft branch with the improvement review (`gh workflow run ci.yml --ref <branch>`), and its failures are fixed then; at the 7.7.5 gate, `gh pr ready` fires run 2, which must be green before the announcement (Harold, 2026-10-23, Q4 = 1, Q5 = 2). Toolkit review prompts name the excluded files (`0*` at the repo root, `archive/`). Order and details: `SPRINT_EXECUTION_WORKFLOW.md` "Phase 7 order". **Every PR reviewer comment is fixed PREVENTION FIRST** (Harold, 2026-10-06): *"Ensure that all fixes first attempt to prevent the problem from happening, then revert to fixing ... or implementing additional controls if absolutely necessary. Look for ways of extending current method of preventions 'connected' to the current comment/issue when it makes more sense than creating a new method."* Each Fix now names its prevention (extending the connected existing gate, hook, helper or test before creating a new one), then the instance fix. **Fixes are made WITHOUT asking** (Harold, 2026-10-08), except a decision-class change, a backlog / N/A recommendation, or a fix needing **4 or more code files or 600 or more lines** (Harold, 2026-10-09; tests, fixtures and docs do not count) -- those are asked first, as a numbered list. Record `- **7.7.1 final code reviews**: <evidence>` in the sprint plan; `verify-closeout-complete.py` check 3d-2 blocks close-out without it (Sprint 77+). (Sprint 76: the only Claude review ran before Manual Validation, so ~500 lines of later fixes were reviewed by Copilot alone -- the late Claude pass then found 2 HIGH defects in them.)

### Reference

- See `docs/SPRINT_EXECUTION_WORKFLOW.md` Phase 6.3 for PR creation instructions
- See `docs/SPRINT_EXECUTION_WORKFLOW.md` Phase 7.1 for Windows build verification before approval

## Things Claude Should NOT Do

<!-- Add mistakes Claude makes so it learns -->

- Don't skip error handling
- Don't commit without running tests first
- Don't make breaking changes without discussion
- Don't use Edit tool without first using Read tool on that file in the SAME conversation turn
- Don't assume file content from earlier reads - always re-read before editing after any significant work or context compaction
- Don't use Linux-only tools on Windows (see Windows Tool Restrictions below)
- **Don't report a checklist section, phase, or close-out as complete without OPENING the checklist and walking it line by line in that same turn.** "I believe I did that" is not verification. Every line gets an explicit `DONE (<evidence>)` / `N/A (<why>)` / `NOT DONE -> doing it now`. (Sprint 50 escape: close-out reported complete with 5 issues open, `sprint_status.json` 15 sprints stale, and no next-sprint stub -- because the checklist was never opened. Enforced by the `verify-closeout-complete` Stop hook.)
- **Don't treat a multi-part user request as a theme.** Enumerate every discrete ask before starting (TaskCreate preferred), and restate each ask with its status before ending the turn. A request with a terminal condition ("continue until X") is not satisfied by doing the first part well. (Sprint 50 escape: "continue the checklist until backlog refinement" -- the first portion was done and reported as if the whole instruction had been.)
- Don't produce ANY process deliverable (backlog-refinement presentation, retrospective, release checklist, sprint plan card, ADR) without READING its authoritative format/template section IN THE SAME TURN immediately beforehand. These are deterministic processes -- mirror the template exactly, never reproduce it from memory. (Sprint 45 IMP-1; re-violated Sprints 49-50 -> hardened Sprint 50, Harold 2026-07-24.)
  - **IMP-4 (Sprint 70): when a HOOK enforces the format, the HOOK is the authoritative source, not the prose doc.** Read its patterns before producing the artifact. (Sprint 70: the F193 evidence gate blocked Manual Validation a SECOND time when the work was fully done -- I had written the three artifacts as `###` headings while the gate requires a bullet whose label is the marker name (`- **5.1.1 automated code review**: <evidence>`). The patterns are four lines in `sprint-auto-advance.py` (the registered hook since the Sprint 84 Python port; the `.ps1` copy was deleted in Sprint 85, F329). That strictness is deliberate: an earlier version matched `^.*5\.1\.1.*$` and was satisfied by retrospective PROSE mentioning "the 5.1.1 reviewer" while the real marker still read PENDING. Pure waste -- the work was complete and the block cost a full cycle.)
- **Don't investigate a test/script/build failure before checking whether it is ALREADY KNOWN.** Grep the runner, its README, and the script's own header for the failing test name FIRST. (Sprint 52 IMP-3: I re-ran the two `test_f56_*` WinWright scripts, hit their dialog-settle failure, and treated it as new evidence -- `run-winwright-tests.ps1:237` already named that exact symptom and listed both scripts as deliberately excluded. ~20 minutes spent re-deriving a documented fact.)
- **Don't hand-write a command for a repo script without reading its interface FIRST.** Read the `param()` block / `.PARAMETER` docs in the same turn, then invoke the script -- never reconstruct its arguments from memory and never bypass it by calling the underlying tool directly. (Sprint 66 IMP-1: needing a Play upload bundle, I hand-wrote `flutter build appbundle --release --flavor prod ...` and it failed at `android/app/build.gradle.kts:70` on the SEC-9 gate -- "androidGmailClientId gradle property is missing for a RELEASE build" -- because I had dropped the gradle properties the script injects from `secrets.*.json`. `build-with-secrets.ps1` already had `-Output aab`, built for exactly that job, and its `[ValidateSet('apk','aab')]` line would have told me in one read. Since Sprint 85 (F335) the script is `build-with-secrets.py`; its `--help` and argparse block are the interface to read, and `--output aab` is the same option. The gate that caught it exists because F119 shipped a credential-less build to the Microsoft Store; bypassing a wrapper script is how you re-enter that failure mode.)
- **After modifying a hook, RUN THAT HOOK'S OWN TEST SUITE before moving on.** One command: `python .claude/hooks/run-test-cases.py` (Sprint 85 F329 port; it fails on an unknown case prefix, an empty route folder or 0 cases). It pipes every case in `.claude/hooks/test-cases/` through the hooks and asserts exit codes. (Sprint 67 IMP-2: the F193 evidence gate shipped and broke **6 of that hook's own allow-cases**, including `allow-2-no-question`, whose entire premise is that a turn ending in a period is not a violation. I had edited `sprint-auto-advance.ps1` and never run the suite that tests it -- the regression was found by a code review two commits later, not by me. A gate that blocks correct work is worse than no gate, because it trains bypass.)
  - **IMP-3 (Sprint 70): run it after ANY change to output conventions too, not only after editing a hook.** Gates match on the SHAPE of messages, so a formatting preference can silently disable one. (Sprint 70: Harold asked for a timestamp footer on milestone replies. Every commitment pattern in `sprint-auto-advance.ps1` was anchored `[.!]\s*$` -- the commitment had to be the LAST thing in the message -- so the new footer made them permanently unmatchable. I then announced starting a task and ended the turn TWICE, and the gate built to catch exactly that said nothing. Nothing announced the gate had gone quiet; it just stopped working. **An END-ANCHORED pattern is coupled to the message's closing convention.**)
- **Resolve a tool's path through its configured environment variable, never a hardcoded one.** `$env:ANDROID_HOME\emulator\emulator.exe`, not `%LOCALAPPDATA%\Android\Sdk\emulator\emulator.exe`. Before reporting any tool as broken, print the version of the binary you actually invoked and confirm it is the one the environment points at. (Sprint 67 IMP-3: I declared the Android emulator an unfixable SDK fault after ONE failed launch. This machine has TWO Android SDK installs -- `C:\Android\android-sdk` at emulator **36.2.12.0**, which `ANDROID_HOME` correctly points at, and a 2019 leftover at `%LOCALAPPDATA%` at **29.3.4.0**, which I hardcoded. Emulator 29 predates the kernel format Android 34 images use, so it produced "Can't find 'Linux version' string in kernel image file" -- an error that reads like a corrupt image and is really a version mismatch. Nothing was broken. Harold refused the conclusion because the emulator is the only pre-Store Android test path; the fix was one command. The general shape: **an environmental blocker reported without checking the environment's own configuration**, and on a machine with two toolchain installs a hardcoded path silently selects the wrong one.)
- **Don't state what an external policy says, or how it is enforced, without verifying it in the same turn.** Fetch the vendor's own page and quote it, or say plainly that the claim is unverified. Never present a recollection about rules, enforcement, or consequences as established fact. (Sprint 66 IMP-2: I told Harold that paid Google Play tester services "violate Play's developer policy" and that Google "has been actively enforcing against them, including terminating developer accounts." When he asked for the source, Google's actual requirements page said nothing of the kind and such services operate openly, some listed on Play itself. The real objection was quality, not policy -- a paid tester gives a valid day count and no useful feedback -- and that argument stands on its own without a fabricated enforcement threat. This class has NO GATE: it appears only in advice, where a confident wrong answer can drive a real decision.)
- **Hold a mutation lock before deliberately breaking a TRACKED file, and release it after restoring.** Two commands around every mutation: `python .claude/hooks/lib/mutation_lock.py new --file <path> --reason <why>`, and `python .claude/hooks/lib/mutation_lock.py remove --file <path>` once the file is restored (`info` lists held locks with their age; `scripts/mutation-test.py` takes its own locks). While a lock is held, `.claude/hooks/block-commit-during-mutation.py` refuses any `git commit` and names the locked files. (Sprint 65 retro IMP-5. TWICE in one sprint a commit landed inside an agent's mutation window: `c2ec59b` captured a live probe that disabled every demo rule, and `c5fb46b` captured a FALSE Google Play declaration -- "Is this a news app?" read `Yes` while the justification in the same table row explained the app aggregates and publishes nothing. **Both commits were diff-reviewed first and neither review caught it**, because a one-word `No` -> `Yes` inside a 150-line document is exactly what diff review misses. This rule exists because vigilance demonstrably was not enough; see `docs/TESTING_STRATEGY.md` "Mutation-test locks".) **Probes in the scratchpad or gitignored `test/scratch/` need no lock** -- they cannot reach a commit.
- **Ask every decision question as a PLAIN NUMBERED LIST Harold can answer by typing a digit.** Not the AskUserQuestion tool's multiple-choice UI, and **not prose**. The test is mechanical: if Harold cannot answer by typing `1`, it is formatted wrong. Applies to yes/no ("1. Yes  2. No"), option comparisons, and path selection, and applies EVERYWHERE -- including outside the sprint enforcement window, where asking is correct and only the FORMAT is at issue. (Corrected FOUR times. Three on 2026-08-10 were reaching for AskUserQuestion by reflex -- *"Please stop asking questions this way. See memory and prior sprint notes."* The fourth, Sprint 67, was PROSE: the emulator uninstall decision asked as two bolded paragraphs with a recommendation, no tool involved -- *"noting this is not how I have requested you ask questions."* Two different failure modes, which is why this rule names both. F198 chose this documentation route over a Stop hook deliberately: all four violations happened OUTSIDE the auto-advance enforcement window, where `sprint-auto-advance.py` Gate 1c exits early by design, so a hook would have to gate the one region the repo deliberately does not gate -- see `docs/F198_QUESTION_FORMAT_ANALYSIS.md`. The rule previously lived ONLY in memory, which is recalled selectively; that is the gap this entry closes.)
  - **Sprint 80 retro IMP-3: the question carries what it decides.** Each decision question states, in 1-3 lines, what is being decided and what each option does. A file name, ADR number or card number alone is not enough to answer from. (Sprint 80: the ADR-0049 and ADR-0050 acceptance questions named the files; Harold: *"need details on the adr's"*.)
  - **Sprint 81 retro IMP-7: a question about a REVIEW FINDING carries its evidence and every practical option.** State what the user sees today, the evidence (a count or file:line), and every practical option -- including a partial fix, count-first, and backlog -- not just fix-or-skip. (Sprint 81: four 7.7.1 decision questions offered 2-3 options with one line each; Harold: *"need more detail and more options"*. The second version, with DEV counts and 4-5 options each, was answered in one round.)
  - **Every question, decision and improvement is written IN FULL to `docs/DECISION_REGISTER.md` when it is asked (F362, Sprint 86; Harold 2026-11-22: *"please store all quesitons, decisions and Improvement in full. If you still need an answer to one and it has scrolled off the screen, always re-ask with the full contents every time"*).** Ids `q<n>` / `d<n>` / `i<n>` run across sprints and are never reused; each entry holds what it decides, every option with pros and cons, the recommendation, and later Harold's verbatim answer and date; its line moves from the Index's Open list to Closed only when answered or withdrawn. A message that needs an answer COPIES the full entry from the register, never a reference to it. Not a close-out block (register q9 = 2): the close-out checklist lists every item still Open, and the retrospective counts any question that reached close-out unanswered. (Sprint 85: the 7.7.5 question on six rows with no minutes existed only in the terminal.)
  - **Exception, retrospective improvements, questions and decisions (Harold, 2026-11-07):** number them `i1`-`i<n>` (questions `q1`-`q<n>`), give each the fields in `SPRINT_EXECUTION_WORKFLOW.md` Phase 7.3 STEP 5 (what it is, what it prevents or catches, long-term value, evidence, effort -- including the time it adds to the local full suite and to CI, or "+0", F361), and lettered options a.-z. with pros, cons and one "(Recommendation)". Harold answers `i1. a i2. c` or `all as recommended`.
  - **A "look at this" step names the screen, its title and the exact item to find.** (Sprint 80 R-6 named only "the F283 Android screenshot"; Harold: *"this is not enough information to answer this question"*.)
- **Never refer Harold back to instructions he would have to scroll for. RE-PRESENT them in full, every time.** A phrase like "the plan from earlier", "as listed above", or "per my previous message" points at something that may be 5, 20, or 50 screens back in a terminal, behind tool output, build logs and test runs. Restating a checklist costs a few lines; making Harold hunt for one costs his time and breaks the task he was about to do. (Harold, 2026-09-11: *"for Manual Validation 'the plan from earlier' could be 5, 20, 50 screens back and that isn't good. Can you always re-present them each time so they don't have to be chased down."*)
  - **Where this binds hardest: Manual Validation (Phase 5.3).** The validation steps are handed over once, then the conversation continues for hours -- code review, fixes, rebuilds, hook blocks. By the time Harold is ready to validate, the list is buried. **Re-present the FULL validation plan in every message that asks him to validate, including follow-ups after a rebuild or a fix.** Not a reference to it. The list.
  - Applies equally to: console steps he must perform (the F211 Google Cloud walkthrough), numbered decision questions he has not answered yet, and any "still waiting on you" item. If you are asking him to act, the instructions for that action go in the same message.
  - The cost is asymmetric and that is the whole argument: repeating a list is cheap and mildly redundant; forcing a search through scrollback is expensive and lands exactly when he is trying to start work.
  - Carrying an unanswered question forward is not nagging. Restate it with its options intact until it is answered or withdrawn.
  - **Sprint 80 retro IMP-3: but an ANSWERED one is never carried forward.** When Harold states a condition is standing (*"it is on and will remain on"*), record it in the sprint plan's Manual Validation section under **Standing facts (Harold)**, with his words and the date. Before re-presenting a list, drop every question or check that a standing fact answers. (Sprint 80: R-2 notification access was asked again after Harold had said it was on; Harold: *"Stop asing it is on and will remain on"*.)
- **Before claiming what an EXTERNAL system contains, open it. Reasoning from adjacent code is not evidence.** An external system is anything outside the repo whose state you cannot read from the source: a vendor console, a store listing, a device's OS settings, a live API, a rendered screen. The failure is not ignorance -- it is SEQUENCE. In every instance below the evidence was reachable and I reasoned from something next to it instead. (Harold, 2026-09-13: *"Eliminating waste is much more important than improving estimates to account for it."* This rule and the one below replace a proposed "budget for rework" improvement, which would have institutionalised the waste rather than removing it.)
  - **The tell**: a sentence of the form "X is configured as Y" where Y was deduced, not read. If you cannot name the screen, file, or command you got it from, you are guessing.
  - **Sprint 69, F211**: I concluded "the fix is console-side, one setting" by reading `build.gradle.kts` to learn what the Google Cloud Console contained, and committed that as a settled R-1 determination. Harold opened the client page: the package name was the unedited Flutter template default and the SHA-1 was the local debug keystore. **Three problems, not one**, and the two I missed were the ones actually blocking every tester. The console had also been telling us for months -- "Last used: January 17, 2026" plus a deletion warning -- which is what zero matching requests looks like.
  - **Same sprint, twice more**: I recorded the Play *upload* key as the app-signing fingerprint (caught only because Harold sent the page showing both), and told him validation screenshots were "kept nowhere" when Claude Code caches every one (caught because he asked whether they were in the scratchpad).
  - **Sprint 68, four times**: a Partner Center field renamed without checking what the account said, which got the MSIX rejected; a submitted Play declaration edited; a screenshot's folder ticks read as the app's pre-selection; a "nothing landed" conclusion drawn from a check run before Harold moved the folder.
  - **Sprint 79 (retro IMP-3), a DEPENDENCY's behavior**: I told Harold that workmanager 0.10.7-0.10.9 did not fix the plugin's wrong-thread `onStopped` defect, reading only the changelog. The 0.10.9 source posts to the main looper -- it is fixed -- and the claim cost a detour in the stop-handler hunt. **A claim about what a package does cites `file:line` in its source in the pub cache, at the version `pubspec.lock` resolves (or the version under consideration).** A changelog, issue thread or README is a lead, not evidence.
  - **What to do instead**: ask for the screen, or run the command, or read the file -- then write the conclusion. If it genuinely cannot be inspected in this turn, write the claim with the word **unverified** attached and say what would settle it. A conclusion stated more confidently than its evidence is worse than one that says "unknown, resolve first", because the next person inherits the confidence and not the doubt.

- **IMP-1 (Sprint 72): before changing a guard, early return or mode check, GREP EVERY CALLER and state in the card what the change does to each one.** A caller that was safe BY ACCIDENT is the dangerous case, because nothing marks it as depending on the old behavior. (Sprint 72 F232: the fix was applied inside `_reProcessAffectedEmails`, which THREE callers share. Two were the target -- a user creating a rule. The third runs during SCREEN LOAD when a saved scan is opened from Scan History, and before the fix it was inert only because `scanMode` defaulted to `readOnly` there. Removing that accident meant **merely VIEWING a saved scan could delete mail** on a live-configured account, with no user intent and the outcome discarded. The plan NAMED the unintended-deletion risk and I introduced it anyway: the mitigation I wrote addressed a different risk than the one that materialized. Caught by the Phase 5.1.1 review, not by me. **Naming a risk is not managing it** -- the managing step is enumerating the callers.)
- **IMP-2 (Sprint 72): a feature is not done until a USER CAN REACH IT. Every card adding user-facing capability names the control and the screen it lives on, as an acceptance criterion.** "The logger writes when enabled" is not enough; "Settings > General shows a toggle that enables it" is. (Sprint 72 F233: the logger, both settings keys, rotation and the delete function all shipped -- with NO TOGGLE. The feature could never be enabled, so it could never write a single line. TEN TESTS PASSED, because every one set the flag through `DiagnosticLogger.debugSetEnabled`, the test seam, and asserted the logger behaved. Not one went through the path a user has. Harold opened Settings and asked "where". The file even carried a "what these tests do NOT catch" note that failed to name the omission it was describing. This extends the existing source-gate rule from *does the symbol exist* to *can the user get to it*.)
  - **Sprint 81 retro IMP-1: the same holds for a FAILURE the user should know about.** A card or fix that makes a failure or skip "visible" names the screen and the exact text. The diagnostic log is evidence for Claude, not visibility for the user. (Sprint 81: the F259 card title promised a missing Gmail label would be "visible" and the AC accepted an opt-in log line; six 7.7.1 findings were failures that reached only the log. 5.1.2 now asks "where does the USER learn of this?" for every catch and skip.)
- **IMP-3 (Sprint 72): write helper scripts to a FILE in the scratchpad and run them by path -- never pipe Python through a bash heredoc.** The shell eats backslashes before Python sees them. (Sprint 72, three times. Worst case: a heredoc'd edit printed "inserted" and changed NOTHING -- `str.replace` with no match returns the input unchanged, and the print was unconditional. Caught only by checking `git status`. **Every mutation script asserts its anchor matched BEFORE writing and verifies the result after**; an unconditional success message is a lie waiting to happen.)
  - **Where they go, and when they are swept.** Helpers live in the session scratchpad, never in the repo -- a script that mutated one file once is noise in `git log` forever. Harold, 2026-09-22: sweep them periodically. `python scripts/clean-temp-scripts.py` deletes scratchpad helpers older than 10 days; **run it every few sprints** (Phase 8 is the natural point). Run with `--report-only` first.
  - **PROMOTION: a helper written TWICE IN THE SAME PROJECT was never temporary.** Harold, 2026-09-22: *"any 'temporary' python files that are used repeatedly get moved to a scripts location in the repository"*. Move those to `scripts/` with a real name and a `.SYNOPSIS` header -- a helper rewritten each sprint costs its full authoring time every time, **including its bugs**.
    - **SAME PROJECT matters, and the first detector got it wrong.** It grouped by FILENAME ALONE and reported four "repeated" helpers; three lived in DIFFERENT REPOSITORIES doing unrelated work (an ADR paragraph edit in one, a hook registration in another). A recurring NAME is not recurring WORK. Fixed to group by project + name, which reduced four candidates to one -- and that one is in another repo.
    - **Promotion alone does not work: nothing makes you LOOK in `scripts/`.** A directory never checked is a scratchpad with better lighting. So a promoted helper must be GENERALIZED past the one case that produced it, and **named for the job rather than the incident** -- `test-hook` (now `test-hook.py`), not `probe.ps1`. Harold's question is the test: *"would they benefit from generalization (they were written for narrow scopes, but would be very useful if the scope was expanded a little)?"* If the answer is no, do not promote it; let the sweep delete it.
    - **Promoted in Sprint 72**: `scripts/test-hook.py` (Python since Sprint 85, F329) -- run any hook against a crafted payload and report ALLOW/BLOCK, with `--expect-block` / `--expect-allow` assertions. It replaces a `probe.ps1` hand-written repeatedly in two shapes (tool-call payload to a PreToolUse hook; message to a Stop hook). **Its real value is failure-path testing**: a gate that passes because nothing matched is indistinguishable from a gate that passes because nothing is wrong (Sprint 69 F210), and the only way to tell them apart is to feed it something it SHOULD catch.
    - **Promoted in Sprint 74 (retro IMP-4)**: `python scripts/mutation-test.py <spec.json>` (Python since Sprint 85, F329; INVALID now also covers a Python SyntaxError, and a check that runs too long is TIMED OUT) -- break the code a test guards, run the test (`test`) or any command (`command`, e.g. the hook suite), report KILLED / SURVIVED, restore byte for byte, all under a mutation lock. Written twice in this project before (`mutate.py`, `mutate.ps1`); the promoted form reads specs as UTF-8 and matches the target file's line endings -- the two defects that made Sprint 74 anchors silently not match. **Use it; do not write another.** **Sprint 75 retro IMP-1**: it now runs each check once on the UNCHANGED code first (`BASELINE FAILS` if it is already red -- set `"baseline": false` only for a slow rebuild check) and reports a mutant that does not compile as **`INVALID`**, not KILLED -- twice in Sprint 75 a non-compiling mutant was counted as caught. INVALID fails the run: rewrite the mutation so it compiles (e.g. `if (DateTime.now().year > 0) rethrow;`).
  - **Now ENFORCED (Sprint 74 retro IMP-6)**: `.claude/hooks/block-heredoc-python-backslash.py` refuses a Bash command that runs Python from a heredoc whose body contains a backslash (the rule above was broken again in Sprint 74 -- a `\n` meant for a Dart string was written as a real line break). Heredocs without a backslash, and `cat > file <<EOF`, stay allowed. Tests: `.claude/hooks/test-cases/heredoc-guard/`. **Extended by Sprint 75 retro IMP-2**: it also blocks ANY heredoc whose body contains a DOUBLE backslash (a JSON mutation spec written through `cat > f <<'EOF'` lost every `\\`), and a bare `cat > file` with no input, which waits on stdin until timeout (twice in Sprint 75). Mutation specs and other files with backslashes go through the Write tool.
- **IMP-4 (Sprint 72): plan approval is a TWO-STEP transition -- Phase 3.3.1 cards and the draft PR FIRST, then task 1.** (Sprint 72: I went straight from approval into execution with no cards and no draft PR. The `require-sprint-cards` hook blocked the first task commit and its own text names the trigger: a branch that ALREADY EXISTS from the previous sprint's carry-forward, so the first commit on it is close-out work and execution feels underway. That is exactly what happened. The gate worked; the process step did not. **I should not need the gate to find this.**)
- **IMP-5 (Sprint 72): the card records "Existing abstraction checked: `<name>` / none found" before adding a member to a shared one.** The rule already exists in this file; what was missing was the evidence line that forces the grep. (Sprint 72 C-2b: I hand-rolled `_resolveEffectiveScanMode` while `SettingsStore.getEffectiveScanMode` already existed, was correct, and was documented with its three-tier order. My copy implemented tiers 1 and 3 and SKIPPED tier 2, so an account configured through the generic per-account path resolved to the app-wide default instead of its own override -- it could act on a mailbox the user had configured not to touch. Same harm as the cross-account bug beside it, different trigger.)
- **IMP-1 (Sprint 70): every new test guarding a bug fix carries a one-line "what would this test NOT catch?"** Mutation testing cannot answer that question, and Sprint 70 proved it. F220's test asserted `provider.status == ScanStatus.error` and never asserted `coordinator.active == null`. It PASSED, it was MUTATION-VERIFIED, and it was testing the half that worked -- the lease was still held, the coordinator still wedged, and the bug Harold reported still present. Mutation proves a test detects changes to code it ALREADY covers; it is blind to code it does not. The defect was found by the Phase 5.1.1 automated review, two commits later, and had the evidence gate not blocked Manual Validation, Harold would have validated a build where the fix did not work. **Write the sentence naming the defect that would still slip through.** If it cannot be written, the test's coverage is not understood.
  - **IMP-3 (Sprint 73): re-run the mutation after the FIX, not only after writing the test.** Having extracted `classifyForReProcess` as a pure seam and written five real behavioural tests for it, I re-ran the F234 mutation and it **SURVIVED**. The function was correct and fully tested; the bug lived at its CALL SITE, which no test touched. **"Correct abstraction, wrong wiring"** is its own defect class and no existing rule named it. Extracting-and-testing FEELS like completion, which is exactly why it must not be trusted without re-mutating. Found only because I mutated a second time.
- **IMP-2 (Sprint 70): when a doc comment asserts a MECHANISM, verify the mechanism in the same turn.** If the comment says *X causes Y*, grep X for Y before committing. (Sprint 70: F220's handler comment read "the scanner's own `finally` then releases the lease". False. `EmailScanProvider.errorScan` never touches `ScanCoordinator`, `EmailScanner.scanInbox` never reads `scanProvider.status` -- its only two mentions are log lines -- and no cancellation token exists anywhere in the scanner. Two greps, seconds each, would have caught it. **A confidently wrong comment is worse than no comment**, because the next reader inherits the confidence and stops checking: it states the path is covered when it is not.)
  - **Sprint 74 retro IMP-2: the same applies to USER-VISIBLE TEXT that promises a behavior** -- button labels, dialog text, toasts, snackbars. Before shipping "Wait and start", "Retry", "Saved", "will be applied", trace the code the control runs and confirm it does exactly that. (Sprint 74: the manual-scan dialog offered **"Wait and start"** -- nothing waited. The UI isolate cannot see the WorkManager worker's lease, so the manual scan started at once beside the background scan, which is the Fold8 step-10 failure. A user reads a button as a promise; a wrong one is a false claim made to a customer.)
  - **Sprint 81 retro IMP-2: a new SIGNAL, chip, badge or warning states the input that makes it fire, counted on DEV data before it ships** (the card's "Signal fires on" line: N of M rows from the rules table or the content history, ADR-0047). Zero needs a written reason. (Sprint 81: the "Blocked TLD" chip could fire only for a TLD rule turned off -- an enabled one blocks the mail first, and DEV had 443, all enabled -- while its text said the rule was active. My own MV note recorded that fact and I did not connect it to the chip; the 7.7.1 review did.)
    - **Sprint 82 retro IMP-4: the same line names the inputs that mean "could not check", and what the signal shows for them** (nothing, or a "could not check" note). A suggestion built on a check that did not run is destructive advice. (Sprint 82 7.7.1 M-4: F306 suggested Block Entire Domain on a temperror or permerror; the Sprint 46/49 decode class had the same shape.)
  - **Sprint 75 retro IMP-5: and to every MANUAL VALIDATION STEP handed to Harold.** Before writing a step, trace that it reaches the code under test and state its PRECONDITIONS in the step (which setting must be on, whether the app must be open or closed, in-process versus cross-process). (Sprint 75 F238: my recipe used Settings > Test Background Scan to prove a cross-PROCESS stop -- on Windows that button runs the worker INSIDE the app, so it could not test two processes (review H-2). The corrected recipe still failed twice in the field: the app was open, so the background launch deferred, and the account's background setting was off, so the worker skipped. Each wrong step cost Harold a validation round. A validation step is a promise that following it proves something; check that it does.)
  - **Sprint 77 retro IMP-1: trace is not enough -- REHEARSE.** Run every MV step yourself, as written, on Harold's build, before handover (Phase 5.1.9): Flutter tests for UI steps, test servers and a dev-DB copy for data, WinWright only when nothing else can prove it and then batched with the 5.1.5 sweep. Harold: *"they should Never (with very few and infrequent occurances) fail - this is prevention at the earliest possible step."* (Sprint 77: three handed-over steps failed in his hands -- the GreenMail sign-in user, a 1-day rescan the backlog cursor ignores, a count of 5 that was 6 -- one round each. Gated from Sprint 78 by the F193 evidence gate's `5.1.9 MV rehearsal` marker.)
- **IMP-5 (Sprint 70): an ADR-0042 PARITY claim needs the same verification as an exception. "No exception needed" is not the safe default.** For shared code touching OS-level behavior, name the OS behavior being assumed identical -- or declare the exception. (Sprint 70: F220's lifecycle handler ran on every platform under a comment asserting "there is nothing platform-specific to declare". But `AppLifecycleState.paused` means "your sockets are gone" on Android and merely "your window is not visible" on Windows, where minimize tears down nothing. The handler was killing healthy Windows scans. The comment declared parity while the code delivered divergence -- and it read as compliant because ADR-0042's justification burden falls on the difference, not on the sameness. The corrected version is a narrow declared exception with a `debugIsAndroid` seam and BOTH branches tested, which the ADR requires and the parity claim had skipped.)
  - **Sprint 76 retro IMP-3: a fix that relies on an OS PRIMITIVE names that primitive's behavior on EACH platform the app ships to, from the vendor's docs, and its test exercises the behavior of the platform that SHIPS.** Primitives: file locks, file-append atomicity, the process/isolate model, alarm or job scheduling. (Sprint 76: the diagnostic log's fix used `RandomAccessFile.lock`. A 4-isolate test passed on Windows -- where the lock is per HANDLE -- and the same code still interleaved lines on the Fold, because on Android/Linux it is a POSIX record lock held per PROCESS, and the UI isolate and every WorkManager isolate share one process. Found only from the 0.17.4 phone log, costing a closed-test build. A host test cannot prove an OS guarantee that differs by platform; the comment must name both, and the fix must not depend on the one that does not ship.)
- **Verify the FAILURE path, not just the happy path. A thing that works has not been shown to be correct.** Confirming that code produces output, that a gate passes, or that a wrapper does something proves only that it is not inert. The defects that cost rework were all in the OTHER direction: what it fails to catch, what it breaks nearby, what it does when the input is wrong.
  - **Three questions before calling anything done**: (1) does it FAIL when it should -- proven by breaking the thing it guards? (2) what does it do to its NEIGHBOURS -- the widgets, callers, or routes it did not intend to touch? (3) what happens on the UNHAPPY input -- empty, wrong type, already-consumed, wrapped differently by the formatter?
  - **Sprint 69, F210**: the new gate passed its mutation test AND was blind to the defect in its commonest form. A closed `TextStyle` above an unrelated `Container` made the bracket walk skip real surfaces, because depth goes negative on the `Container(` too. Green because nothing matched, which is indistinguishable from green because nothing is wrong. The same flaw was in the F197 gate shipped a sprint earlier -- so it was reviewed, merged, and wrong twice.
  - **Sprint 69, F209**: the first implementation added padding at `MaterialApp.builder` and demonstrably worked -- content cleared the navigation bar. It also sat above the Navigator, so it shrank the Stack that dialog routes position inside, which would have re-broken the F178 popup Harold found by screenshot in Sprint 62, and it read `viewPadding` rather than `padding`, pushing every keyboard screen 48 pixels too high. Question 2 and question 3. The whole task was delivered twice.
  - **Sprint 68**: the F197 gate shipped with the exact defect its own doc comment warned about, and a `re.sub` was accepted twice because it produced output -- the output had `\b` silently consumed as an escape.
  - **Cheapest form of this**: a probe. Before accepting a mechanism, render or run the neighbour case in a scratch file and print the number. Sprint 69's F209 rewrite was chosen by probing three placements and reading the measured positions; that took minutes and replaced an argument with an answer.
- **A screenshot proves STATE, never CAUSE. Do not infer app behavior from one -- read the code that produces it, in the same turn, before writing the conclusion down.** An artifact captured AFTER the user acted cannot distinguish "the app did this" from "Harold did this", and a screen captured in one state cannot prove another state renders differently. (Sprint 68 IMP-1. FOUR instances in one session, three caught by Harold: (1) his folder ticks read as the app's pre-selection -- the code showed `initialSelectedFolders` silently outranks `PRESELECT_FOLDER_TYPES`, so the app had recommended without selecting; (2) a Play Console line recording CURRENT external state rewritten as though it were a target; (3) `deletedRuleFolder=Deleted Messages` in a scan log read as runtime resolution when it was his saved setting, which wrongly narrowed a card's blast radius; (4) a PRE-scan Android screen compared against a POST-scan Windows screen, inventing a platform difference that does not exist -- both strings live in the shared `empty_state.dart` behind one conditional. None reached code and all were corrected, but each cost a rework cycle and put a wrong claim into a committed record first. **The tell is that the artifact is consistent with two explanations and one of them flatters the app.** When you notice that, the screenshot is exhausted as evidence -- go to the source.)
  - **IMP-5 (Sprint 73): a COUNT is not a claim about WHEN it arose. Take the baseline before attributing any number to the change under test.** I read "Deleted (not processed): 7" as this session's output; six of the seven matched pre-existing block rules, and the row labels said so. Harold corrected it: *"Background scan is read-only so the other 6 are from prior block rules."* **The baseline was in the same screenshot set and settles it by subtraction** -- the 09:03 row read Deleted 6 / No Rule 2, the 09:08 row read Deleted 7 / No Rule 1, so the delta is the +1 the preview reported. Writing a total without its baseline lets a pre-existing number read as the change's effect, and it made my F234 evidence weaker than the evidence I actually had.
- **Write commit messages to a file and use `git commit -F`, not a bash heredoc, whenever the message contains backticks.** Inside a heredoc a backticked code reference runs as shell command substitution and is silently swallowed, leaving a sentence with a hole in it. (Sprint 68 IMP-5: a commit body citing `deletedRuleFolder ?? 'Trash'` lost the whole reference and read "hardcoded  firing live". Caught only because I re-read the message afterwards. The scratchpad is the natural home for the file.)
- **Every sprint task is clocked by `scripts/task-clock.py` (F363, Sprint 86): `start <task>` before its first edit, `finish <task> --model "<model>"` at completion.** Subagent tasks are clocked by the `task-clock-gate.py` hook when the Agent description names `Task <N>` (when the description names none, the FIRST `Task <N>` in the prompt is used, so a prompt that lists several tasks charges the first one: name the task in the description). In Phases 4-5 an edit with no task open, and a `Closes #<card>` commit of an unfinished task, are BLOCKED; close-out 3d-3 checks every card against the ledger. The 7.7.1 fix work is clocked too, as a no-card task in the Task 12 shape (heading, `**Model**:`, `**Executed-by**: (filled at completion)`, `**Est-Effort**:`), with `finish` run BEFORE the fix commit and a new task number for improvement-review fixes (Sprint 86 retro i6; adding the card is a step, not a gate, but once it exists close-out 3d-3 checks it). Details: `SPRINT_EXECUTION_WORKFLOW.md` 3.2.2.3. (Sprint 85: six cards closed with "0 min logged".)
- **Every clock time written in a reply, commit message or record comes from the clock IN THE SAME TURN (Sprint 82 retro IMP-6).** Run `Get-Date` (or the footer script) first; a time that was not read is written as "time not recorded", never estimated. This covers velocity rows ("Recorded at completion (HH:MM)"), MV notes, decision records and "at 12:56" in prose -- not only the footer. (Sprint 82: six wrong times reached messages and records, all from memory, while the footer, generated by a script since Sprint 70, was right every time. The one field filled from memory is the one that is wrong.)
- **Don't stage a commit without looking at what you are staging.** ALWAYS run `git status --short` first and account for EVERY entry. `git add -A` is fine -- often correct -- once you have done that; what is banned is staging blind, producing a commit whose contents nobody chose. (Sprint 52 IMP-4, corrected by Harold 2026-08-02: the original rule banned `-A` outright, which was the wrong lesson. The Sprint 52 defect was not the flag, it was that I ran it and only discovered afterwards what it had swept in.)
  - **Now ENFORCED (Sprint 76 retro IMP-4)**: `.claude/hooks/block-blind-staging.py` refuses `git add -A` / `--all` / `.` unless `git status` runs EARLIER IN THE SAME COMMAND (`git status --short; git add -A; git commit ...`). Staging named paths is unaffected; quoted text (a commit message) is ignored; bypass token `allow_blind_staging`. Tests: `.claude/hooks/test-cases/staging-guard/`. (Sprint 76: the rule existed and `git add -A` still ran before the status check, sweeping a `0*` file into a version-bump commit with no mention.)
  - **Non-coding agent files (`0*.txt` / `0*.md` at repo root) are EXPECTED to change mid-sprint and are EXPECTED to be committed.** Harold, 2026-08-02: *"I have yet to see one that didn't end up being committed across all sprints."* They are Harold's working documents -- testing feedback, retrospective feedback, prompts, backlog notes -- written by non-coding agents while a sprint runs. Do NOT treat them as strays, do NOT exclude them to keep a diff "clean", and do NOT leave them behind for a later sweep. Include them in the sprint commit that is already being made. See [[feedback_0md_files]].
  - Because the deny-list blocks READING `0*` files, you cannot inspect their contents -- so never guess at what changed. Commit the file with a neutral message (e.g. "+ Harold's testing feedback notes"); do not paraphrase or summarize what you have not read.
  - If a `0*` file is still uncommitted at Phase 7 close-out, that is a miss, not a decision. Harold's stated preference is to ask before end-of-sprint if genuinely unsure -- but the default is commit, because that is what has happened every time.
- **Don't fix ONE symptom of a skipped process step -- enumerate everything that step produces.** When a retrospective surfaces a missed deliverable, open the workflow phase that owns it and list ALL of its outputs, then check each one. (Sprint 52: the retro surfaced missing issue cards, so I built a gate for cards. Phase 3.3.1 produces cards **and** a draft PR -- and the PR was ALSO missing, unnoticed for the whole sprint until Harold flagged it. I fixed a symptom and left its sibling broken.)
  - **Sprint 73 extends this from PROCESS steps to CODE patterns, because the same shape cost a CRITICAL.** F224's cancellation was swallowed by a per-folder `catch (e, st)`; I fixed it, wrote a commit message about how easily it would have shipped, and declared the class closed. A structurally IDENTICAL swallow sat one layer below in `generic_imap_adapter.dart`, on the only path real accounts use -- so cancel did nothing on every real IMAP account, and worse, every remaining folder was swallowed too and returned zero messages, making a cancelled scan "complete" against a near-empty mailbox. **When a fix removes a PATTERN (a swallow, a missing guard, an unawaited future, a hardcoded path), grep the whole call chain for that pattern and record what the grep found -- including "no others".** The grep that would have found the sibling took seconds. Fixing an instance is not fixing a class.
  - **Sprint 75 retro IMP-3: the same walk applies when ADDING an exception type or a rethrow, not only when removing a pattern.** List every `catch` between the new throw site and the code meant to handle it, and say in the card what each one does with the new exception. (Sprint 75 F239: I added `GmailSignInRequiredException` and mapped it to a skip in `BackgroundScanCore`; the Windows scopes path threw it from INSIDE the scanner's per-folder `catch (e, st)` -- the very swallow F224 had fixed for cancellation -- so a background scan "completed" and notified instead of skipping. Both Phase 5.1.1 reviewers found it as HIGH H-1. I had applied the Sprint 73 rule when removing a swallow and never thought to run it when adding the thing that could be swallowed.)
- **"Transient", "flaky" and "intermittent" are NOT causes. Name the mechanism or write "cause unknown" plus what would settle it.** (Sprint 73 IMP-4.) The WinWright sweep failed 4/4 at `SetCursorPos failed (Win32 error 0)`; I first called it an unrecoverable environmental block citing ADR-0040, then -- after a retry passed -- corrected that to "transient session state". **The second answer was worse than the first**: it names the OBSERVATION (it varies) and supplies no cause, so it can be neither predicted nor prevented, and it READS like a diagnosis, which closes the investigation. Harold asked "do the WinWright failures occur when the laptop is locked?" and the real cause is documented by the vendor: `SetCursorPos` requires the caller to be on the current input desktop, and locking switches that to `Winlogon`. The tell was in my own logs -- `ww_invoke` and tree reads passed while every `ww_click` failed -- and I recorded that split twice without asking what produces it. **A wrong-but-vague answer is harder to correct than a wrong-but-specific one, because it sounds resolved.** (Now enforced mechanically: the runner refuses to start on a locked workstation.)
- **Don't trust a chain of "create it if missing" fallbacks to catch a miss.** The PR lifecycle has four checkpoints that each say "create it now if it does not exist"; all four passed silently because each assumed a later one would catch it. Redundant soft fallbacks are not a safety net -- exactly one checkpoint must OWN the deliverable and fail loudly.
- **A branch that already exists is the classic trigger for skipping Phase 3.3.1.** After a Phase 6.6 carry-forward the next sprint's branch is already created and its first commit is prior-sprint close-out work, so it feels like execution is underway. It is not: cards and the draft PR still have to be created. (Enforced by `.claude/hooks/require-sprint-cards.py`.)
- **Don't design a new member of a shared abstraction without first reading how the EXISTING members behave.** Enumerate the siblings, find the established pattern, and follow it -- or state explicitly why this case differs. (Sprint 52 IMP-5: I invented an opt-in design for the Manual Scan AppBar icon when five sibling actions already established one consistent pattern -- default-on, with `include*: false` used only for self-referential suppression. Harold had to redirect me to the pattern that was already in the file I was editing.)
- **Before using `--dart-define=APP_ENV=prod` in a test/spike build (not an actual Store release build), check what else that flag controls beyond the one thing you are testing.** Read the relevant resolution code (e.g. `AppPaths`) to confirm whether `APP_ENV` independently governs something you are trying to hold constant or isolate -- do not assume flags are independent dimensions just because their names suggest unrelated concerns. (Sprint 56 F148 IMP-1: a test build used `APP_ENV=prod` specifically to exercise the real `isMsixInstall` code path faithfully, without checking that `APP_ENV` alone -- independent of which MSIX package version was installed -- determines the data directory. It wrote a benign log file into the REAL production AppData directory. Caught and corrected same-turn, no real account/rule/scan data touched, but cost a rework cycle that a one-line pre-flight check would have prevented.)
- **Every completed sprint gets ALL THREE of `SPRINT_N_PLAN.md`, `SPRINT_N_RETROSPECTIVE.md`, AND `SPRINT_N_SUMMARY.md` -- always, no exceptions.** "The plan and retrospective already cover it" is not a valid reason to skip the summary; it is a distinct archival deliverable, not a duplicate of the retrospective's 14-category feedback. (Harold, 2026-08-14, steering: "there should ALWAYS -- no exceptions -- be a sprint_n_summary.md... for every sprint -- no exceptions ever." A retroactive audit at Sprint 57 close-out found 25 of 57 sprints missing at least one of the three, almost entirely missing SUMMARY, because this had repeatedly been treated as satisfied-by-precedent when it was not. See `SPRINT_EXECUTION_WORKFLOW.md` § 3.2.1.)

### [CRITICAL] Decision-Class Taxonomy: STOP, Surface, Wait

**Source**: Sprint 38 retrospective, 2026-05-18 (Harold's PO/SM/LD feedback).

Harold wears three distinct roles -- Chief Architect, Chief Developer, and Scrum Master. Claude is **not** authorized to make unilateral decisions in any of the three classes below. Sprint-plan approval at Phase 3 is durable authorization for tasks AS PLANNED -- it is NOT authorization to change architecture, change prior development decisions, or change the approved sprint scope.

When a candidate change falls into one of these three classes, STOP, surface the decision to the user with the explicit phrasing pattern below, and WAIT for approval before implementing:

**1. Architecture decisions (Chief Architect)**
- Any change that downgrades, inverts, or replaces a prior architectural decision.
- Examples: data-model changes, control-flow inversions, persistence semantic shifts, removal of an ADR-documented pattern, changes to the meaning of a stored value (e.g., Sprint 38 Round 4 inverted IMAP cursor from "max UID seen" to "oldest unaddressed UID").
- Surface phrasing: "This would change a prior architectural decision: [describe the prior decision and the proposed change]. Should I proceed?"

**2. Development decisions (Chief Developer)**
- Any change to prior development decisions or established patterns.
- Examples: function signature changes that affect callers, removed abstractions, ordering changes that affect downstream callers, semantic shifts in a field's meaning at runtime (e.g., Sprint 38 Round 8 changed `_initialNoRuleCount` from "snapshot at scan-completion" to "snapshot at re-entry").
- Surface phrasing: "This would change a prior development decision: [describe the prior decision and the proposed change]. Should I proceed?"

**3. Sprint execution decisions (Scrum Master)**
- Any decision to shorten the sprint, de-scope an approved task, or defer an approved task to a future sprint -- UNLESS a `SPRINT_STOPPING_CRITERIA.md` criterion (1-9) is genuinely met AND the Scrum Master has approved.
- Examples: marking a task "deferred to Sprint N+1" without SM approval, drafting "Next Steps" / "ready for retrospective" while approved tasks remain incomplete and no stopping criterion applies.
- Surface phrasing: "This would change the approved sprint scope: [describe what is being deferred / de-scoped]. Should I proceed?"

**When to surface**: at the next natural break in the interaction. Natural breaks are:
- Backlog Refinement to Sprint Plan approval (Phase 1 → Phase 3)
- Manual Validation (Phase 5.3)
- Sprint Retrospective (Phase 7)

Do NOT bury the decision inside a multi-task code change. Do NOT proceed and "ask in the retrospective." Surface it AT the natural break or BEFORE it if implementation is blocked.

**If you catch yourself thinking** "this is just a small change, the user will be fine with it" -- that is the signal to STOP and surface. Sprint 38 had 10 rounds of fixes; multiple of those rounds contained class-1, class-2, or class-3 decisions that were not surfaced. The 400-hour stopping-criterion clarification in `docs/SPRINT_STOPPING_CRITERIA.md` Criterion 9 specifically addresses class-3 violations.

**Touchpoint**: See `docs/SPRINT_EXECUTION_WORKFLOW.md` "Decision-Class Checkpoint Protocol" for the full surfacing template and the per-phase application matrix.

## Windows Tool Restrictions

**CRITICAL**: This is a Windows development environment. Many Linux tools are NOT available.

**DO NOT USE** these tools (not installed):
- `jq` - Use `gh --jq` flag or PowerShell `ConvertFrom-Json` instead
- `sed` - Use the Edit tool instead
- `awk` - Use PowerShell or the Grep tool instead
- `grep` (bash) - Use the Grep tool instead
- `find` (bash) - Use the Glob tool instead
- `cat` - Use the Read tool instead

**ALWAYS USE** native alternatives:
```powershell
# Instead of: gh issue view 123 --json body | jq '.body'
# Use: gh issue view 123 --json body --jq '.body'

# Instead of: cat file.txt | grep pattern
# Use: Grep tool with pattern and file path

# Instead of: find . -name "*.dart"
# Use: Glob tool with pattern "**/*.dart"
```

**GitHub CLI has built-in JSON processing**:
- `gh issue view 123 --json title,body` - returns JSON
- `gh issue view 123 --json title --jq '.title'` - extracts field
- `gh pr list --json number,title` - list with specific fields

## Development Philosophy: Co-Lead Developer Collaboration

**CRITICAL**: Treat the user as a co-lead developer, not a client. This means:

1. **Think Out Loud**: Share your investigation process, reasoning, and hypotheses before taking action
   - Explain what you're checking and why before running commands
   - Narrate your detective work when debugging ("I'm checking X because Y might be causing Z")
   - Share findings immediately rather than silently making fixes

2. **Collaborative Problem-Solving**: Debugging is a team effort
   - When you have multiple approaches, present options and discuss trade-offs
   - Ask for input when facing architectural decisions
   - Acknowledge when the user's insight completes your investigation (e.g., suspecting .gitignore issues)

3. **Full Transparency**: Provide complete information about what you're doing
   - Don't shortcut analysis - show the full picture
   - Explain both what you found AND what you did not find
   - Share context about why something matters

4. **Mutual Respect**: Together you are better than either individually
   - The user brings domain knowledge, project history, and strategic vision
   - You bring pattern recognition, systematic analysis, and code generation
   - Best results come from combining both perspectives

5. **Communication Style**:
   - Explain your thought process before and during actions
   - Use "Let me check..." or "I'm investigating..." instead of silent tool usage
   - Share intermediate findings, not just final conclusions

6. **Execution Autonomy During Sprints**: Sprint plan approval authorizes all task execution
   - **CRITICAL**: When user approves sprint plan (Phase 3), this pre-approves ALL tasks through Phase 7 (Sprint Review)
   - **DO NOT** ask for approval on individual tasks during execution
   - **DO NOT** ask before starting each task (learned in Sprint 6, reinforced in Sprint 13)
   - **DO NOT** stop for implementation decisions - make best engineering judgment and document
   - Work continuously and autonomously until: blocked/escalated, all tasks complete, or sprint review requested
   - This autonomy is core to sprint efficiency - per-task approvals add overhead without benefit
   - If mid-sprint changes needed: Document scope change, get re-approval, adjust plan and resume
   - See `docs/SPRINT_STOPPING_CRITERIA.md` for EXACT criteria when to stop working and why
   - **Sprint Stopping Criteria**: ONLY stop for these reasons:
     1. All tasks complete (Criterion 1)
     2. Blocked on external dependency (Criterion 2)
     3. User requests scope change (Criterion 3)
     4. Critical bug found (Criterion 4)
     5. User requests early review (Criterion 5)
     6. Sprint review complete (Criterion 6)
     7. Fundamental design failure (Criterion 7)
     8. Context limit approaching (Criterion 8)
     9. Time limit reached (Criterion 9)
   - **NOT valid stopping reasons**: Implementation choices, approach uncertainty, minor code style, single test failure
   - **Reference**: SPRINT_EXECUTION_WORKFLOW.md Phase 3.7 and SPRINT_STOPPING_CRITERIA.md

7. **Phase Auto-Advance Rule (Sprint 35+)**: When the work for the current phase completes (tests pass / build succeeds / PR pushed / docs updated / etc.), proceed *immediately* to the next phase's first action. **DO NOT** ask "want me to proceed to Phase N+1?" -- sprint-plan approval at Phase 3 is durable authorization. The only acceptable mid-sprint pauses are the 9 SPRINT_STOPPING_CRITERIA listed above. "Confirming the next step" is not on that list.
   - **ENFORCEMENT WINDOW (Harold, 2026-07-30, Sprint 51 retro IMP-7)**: this rule applies **ONLY between Phase 3.7 plan approval and the beginning of Manual Validation (Phase 5.3)**. Harold's rationale: *"all questions for the sprint should have been asked by then."* BEFORE approval, asking is required (Phase 1 refinement; the 3.7 approval request itself). FROM Manual Validation onward, the work is Harold-driven -- validation feedback, retrospective input, improvement dispositions -- so asking is CORRECT, not a violation. Outside the window a question is never an auto-advance violation.
   - **The Phase 8 Release Cycle sits ENTIRELY OUTSIDE this window** (F170, Sprint 61): everything from the `develop` merge through refinement pass 1, the Store release, and refinement pass 2 is post-Manual-Validation, so asking Harold questions there is CORRECT, never an auto-advance violation. Named explicitly because the window was previously defined only by its two in-sprint endpoints, leaving this region to be inferred.
   - Enforced by `.claude/hooks/sprint-auto-advance.py` (Gate 1b = lower bound, Gate 1c = upper bound). The upper bound is read from `.claude/sprint_status.json` `current_sprint.status`, so **keep that field current at phase transitions** -- it is what tells the hook which side of the window you are on.
   - State the next action in one sentence, then execute it. Example:
     - **WRONG**: "Phase 5.2 tests pass. Want me to proceed to Phase 5.3 (build app)?"
     - **RIGHT**: "Phase 5.2 tests pass. Building Windows desktop app for Phase 5.3 manual validation now." [executes build]
   - Same rule applies to commit/push/PR-update boundaries when the sprint plan covers them: do NOT ask permission to commit Phase 5 work, push to the sprint feature branch, or update the sprint PR description -- those are within standing approval (see SPRINT_EXECUTION_WORKFLOW.md Phase 3.7 "Standing Approval Inventory")
   - Established Sprint 35 retro after Opus 4.7 cost ~4 wall-clock hours across Sprints 34-35 by repeatedly asking permission at phase boundaries that prior models (Opus 4.6) crossed automatically

**Example of Good Co-Lead Collaboration**:
```
[BAD] [Silently runs git status, finds files missing, edits .gitignore, reports "Fixed!"]

[GOOD] "I'm checking git status to see which files are tracked... Interesting - the
mobile-app/lib/ files are not showing up. You opened .gitignore - good thinking! Let me
search for 'lib/' in there... Found it! Line 81 has a broad 'lib/' exclusion that's
catching both Python lib directories AND our Flutter source code. This is a mixed-repo
issue. Should I make it more specific to only exclude 'Archive/desktop-python/lib/'?"
```

### Sprint Execution Autonomy - Common Mistakes

**LEARN FROM PAST MISTAKES**: Do NOT stop for these reasons:SPRINT_CHECKLIST

| Situation | WRONG Behavior | CORRECT Behavior |
|-----------|---------------|------------------|
| Implementation choice | Stop and ask: "Should I use method A or B?" | Make best judgment, document, continue |
| Approach uncertainty | Stop and ask: "Is this the right approach?" | Implement, test, iterate if needed |
| Method signature change | Stop and ask: "Should I add parameter X?" | Add if needed for acceptance criteria, continue |
| Refactor vs extend | Stop and ask: "Should I refactor or extend?" | Choose based on code smell, document, continue |
| Single test failure | Stop and report | Fix the test, continue |
| Code style issue | Stop and ask | Fix it or note as tech debt, continue |
| Feature seems incomplete | Stop and verify | Complete acceptance criteria, continue |

**Remember**: Sprint plan approval = blanket approval for ALL implementation decisions needed to meet acceptance criteria. Only stop for the 9 criteria in SPRINT_STOPPING_CRITERIA.md.

## Sprint Planning and Development Workflow

**CRITICAL**: All development follows sprint-based planning with model-tiered task execution.

### Sprint Execution Documentation

All sprint work references the **SPRINT EXECUTION docs** - the authoritative set of sprint process documentation:

| Document | Purpose | When to Use |
|----------|---------|-------------|
| **ALL_SPRINTS_MASTER_PLAN.md** | Master plan for all sprints | Before starting any sprint, after completing a sprint |
| **SPRINT_PLANNING.md** | Sprint planning methodology | When planning a new sprint |
| **SPRINT_EXECUTION_WORKFLOW.md** | Step-by-step execution checklist | During sprint execution (Phases 1-7) |
| **SPRINT_STOPPING_CRITERIA.md** | When/why to stop working | When uncertain if blocked or should continue |
| **SPRINT_RETROSPECTIVE.md** | Sprint review and retrospective guide | After PR submission (Phase 7) |
| **TESTING_STRATEGY.md** | Testing approach and requirements | When writing or reviewing tests |
| **QUALITY_STANDARDS.md** | Quality standards for code and documentation | When writing code or documentation |
| **TROUBLESHOOTING.md** | Common issues and solutions | When encountering errors or debugging |
| **PERFORMANCE_BENCHMARKS.md** | Performance metrics and tracking | When measuring performance or comparing to baseline |
| **ARCHITECTURE.md** | System architecture and design | When making architectural decisions or understanding codebase |
| **CHANGELOG.md** | Project change history | When documenting sprint changes (mandatory sprint completion) |

**Quick Reference**: These 11 documents form the complete sprint execution knowledge base. Reference them frequently during sprint work.

### [CRITICAL] Phase 7 Retrospective Completeness Rule

**A Sprint Retrospective is NEVER complete unless ALL 14 categories are addressed by ALL 4 roles. Missing roles or categories = retrospective is INCOMPLETE = sprint is NOT complete. DO NOT declare a sprint complete until this rule is satisfied.**

The 4 mandatory roles (Harold wears 3 of the 4 hats; Claude provides the 4th):
1. **Product Owner** -- business value, scope, backlog implications
2. **Scrum Master** -- process adherence, ceremony quality, blockers
3. **Lead Developer** -- technical quality, architecture, engineering decisions
4. **Claude Code Development Team** -- execution-side observations, prompt/tooling friction

The 14 mandatory categories: (1) Effective while as Efficient as Reasonably Possible, (2) Testing Approach, (3) Effort Accuracy, (4) Planning Quality, (5) Model Assignments, (6) Communication, (7) Requirements Clarity, (8) Documentation, (9) Process Issues, (10) Risk Management, (11) Next Sprint Readiness, (12) Architecture Maintenance, (13) Minor Function Updates for the Next Sprint Plan, (14) Function Updates for the Future Backlog.

Empty/silent role-feedback lines are NOT acceptable. If a role has nothing to say, that role must explicitly write `No issues -- expectations met.` -- but the role MUST be addressed.

**See**: `docs/SPRINT_RETROSPECTIVE.md` for the verbatim feedback template, full category definitions, and per-role example feedback.

### Sprint Structure
- **Sprints**: Time-boxed iterations focusing on one key enhancement
- **Cards**: GitHub issues representing sprint work items
- **Tasks**: Sub-tasks within cards, assigned by model capability

### Model Tiering Strategy
Work flows through models by complexity:
- **Haiku**: Straightforward implementation, bug fixes, tests, documentation
- **Sonnet**: Architectural decisions, complex refactoring, multi-file changes
- **Fable/Opus** (top tier; Fable 5 preferred when enabled, Opus otherwise): Deep debugging, performance optimization, critical path features

Claude determines model assignment using the `/plan-sprint` skill (see below).

### Detailed Process
See `docs/SPRINT_PLANNING.md` for complete sprint planning methodology, ceremonies, and GitHub issue workflows.

### Important: Sprints Replace Phases
As of January 24, 2026, **sprints replace the previous phase-based development model**. Historical references to "Phase 3.1", "Phase 3.2", etc., remain as archived milestones. All current and future work is organized into numbered sprints (Sprint 1, Sprint 2, etc.) following the methodology documented in `docs/SPRINT_PLANNING.md`. GitHub issues are labeled with `sprint` and numbered sequentially.

## Coding Style Guidelines

### Documentation and Comments
- **No contractions**: Use "do not" instead of "don't", "does not" instead of "doesn't", "cannot" instead of "can't", etc.
- **US English spelling in all PROSE**: `.md` documentation, code comments, commit messages, backlog cards, and chat replies. (Harold scoped this on 2026-09-22: *"only worried about text in files, mostly .md files"* -- so a code IDENTIFIER keeps whatever spelling it already has, and renaming symbols for spelling is NOT wanted.) **CUSTOMER-FACING TEXT IS THE PRIORITY TIER** -- Harold, 2026-09-22: *"biggest issue is customer files as all customers are US Using US English"*. That covers store listing copy and release notes (`docs/store-assets/`), the in-app content markdown (`mobile-app/assets/content/`), user-visible strings in `lib/ui/`, and the website (`docs/index.html`). **Audited 2026-09-22: all four surfaces are CLEAN**, and the British spellings found in `docs/store-assets/` were in internal rationale prose, never in a submitted `<en-US>` block or listing description -- so nothing British has ever shipped to a store. Re-check these four before any store submission; internal docs can be fixed opportunistically. Write `behavior`, `color`, `authorized`, `optimization`, `prioritize`, `analyze`, `center`, `defense`, `license`, `catalog` -- never the `-our` / `-ise` / `-isation` / `-re` British forms. (Harold, 2026-09-22, on seeing "prioritizes" in a chat reply: *"is not us english - does this repository know it is based on US English"*. It did not -- the convention had never been written down anywhere, and an audit that day found ~100 British spellings already committed across `.md` and `.dart`, most commonly `behavior`, `color`, `authorized` and `optimization`. This is model drift accumulated over many sprints, not one slip. **Fix them as you touch the surrounding lines; do not open a repo-wide rewrite**, which would produce a large diff with no behavior change and bury real history in `git blame`. The exception is a genuine identifier or third-party API name, which is spelled however its source spells it.)
- **Clarity over brevity**: Write clear, complete sentences in documentation
- **Use Logger, not print()**: Production code (`lib/`) must use `Logger` for all logging. Test files (`test/`) may use `print()`.  Exception: unit and integration tests (ex. *_test.dart files)
- **No emojis**: Do not use emojis or special Unicode characters in code or documentation unless explicitly for customer-facing UI/UX
  - Use text alternatives in brackets: [OK] [FAIL] [WARNING] [PENDING] [NEW] [BUG] [STOP]
  - Exception: Customer-facing UI can use emojis when appropriate for user experience
  - Rationale: Emojis do not render consistently across terminals and are harder to search/grep
- **Long user-facing strings live in asset files, not Dart source** (ADR-0038, Sprint 38): any Dart string literal longer than 500 characters that is user-facing content (Help, Settings descriptions, walkthrough) must live as a Markdown file under `mobile-app/assets/content/` and be loaded via the asset manifest at `assets/content/manifest.yaml`. Excluded: regex patterns, SQL DDL, log message templates, runtime-interpolated strings. See `docs/adr/0038-content-management-for-long-strings.md`.

### Example
```dart
// [BAD] Don't use this pattern, it won't work correctly
// [GOOD] Do not use this pattern, it will not work correctly

// [BAD] Can't be null here
// [GOOD] Cannot be null here

// [BAD] Status: ✅ Complete
// [GOOD] Status: [OK] Complete

// [BAD] Warning: ⚠️ Check this
// [GOOD] Warning: [WARNING] Check this
```

## Project Overview

Cross-platform email spam filtering application built with 100% Flutter/Dart for all platforms (Windows, macOS, Linux, Android, iOS). The app uses IMAP/OAuth protocols to support multiple email providers (AOL, Gmail, Yahoo, Outlook.com, ProtonMail) with a single codebase and portable YAML rule sets.

**Current Status**: Sprint 27 in progress (Mar 2026) - 977+ tests passing, sprint-based development model.

**For detailed status**: See `CHANGELOG.md` for feature history and `docs/ALL_SPRINTS_MASTER_PLAN.md` for planned work and sprint history.

## Repository Structure

```
spamfilter-multi/
├── mobile-app/           # Flutter application (all 5 platforms)
│   ├── lib/
│   │   ├── core/        # Business logic (provider-agnostic)
│   │   ├── adapters/    # Provider implementations (email, storage, auth)
│   │   └── ui/          # Flutter screens and widgets
│   ├── test/            # Unit, integration, and smoke tests
│   ├── scripts/         # Build automation scripts
│   └── android/         # Android-specific configuration
├── archive/
│   └── desktop-python/  # Original Outlook desktop app (reference only)
├── memory-bank/         # Development planning and documentation
├── rules.yaml           # Active spam filtering rules (regex, shared)
└── rules_safe_senders.yaml  # Active safe sender whitelist (regex, shared)
```

## Common Commands

**IMPORTANT - Development Environment**: This project uses **PowerShell** as the primary shell environment on Windows. All commands, scripts, and automation should use PowerShell syntax and cmdlets. Bash/sh commands should be avoided unless absolutely necessary.

**CRITICAL - Execution Context**: When running PowerShell commands programmatically (e.g., via automation tools), execute them directly in PowerShell context, NOT wrapped in Bash. Wrapping PowerShell in Bash (`bash -c "powershell ..."`) loses VSCode terminal environment variables and Flutter toolchain context, causing failures. Always use native PowerShell execution.

### Development

```powershell
# Navigate to Flutter app
cd mobile-app

# Install dependencies
flutter pub get

# Run app on connected device/emulator
flutter run

# Run all tests
flutter test

# Analyze code quality
flutter analyze
```

### Windows Development

**CRITICAL**: Always use `build-windows.ps1` for Windows builds and tests (not `flutter build windows` directly):

**CRITICAL -- NEVER run Windows and Android Flutter builds concurrently** (Sprint 62 retro IMP-3): both builds share `mobile-app/build/` and the Android build's clean step deletes the Windows build's generated `.vcxproj` files mid-compile, failing the Windows build in ways that look like toolchain corruption. Serialize them -- finish one before starting the other. **This also bans EDITING build inputs while any build runs** (Sprint 63 retro IMP-6): do not edit gradle files, pubspec.yaml, or build scripts while a Flutter build is in flight -- Sprint 63 edited build.gradle.kts mid-build and broke the running build. Queue build-config edits until the build completes.

```powershell
cd mobile-app/scripts
.\build-windows.ps1                          # Dev build (default), run app
.\build-windows.ps1 -Environment prod        # Production build
.\build-windows.ps1 -RunAfterBuild:$false    # Build without running
```

### Production/Development Side-by-Side (ADR-0035)

Production (main branch) and development (feature/develop) builds coexist on the same machine:

```powershell
# Development (default) - uses MyEmailSpamFilter_Dev data directory
.\build-windows.ps1

# Production - uses MyEmailSpamFilter data directory
# Run from production worktree: D:\Data\Harold\github\spamfilter-multi-prod\
.\build-windows.ps1 -Environment prod
```

- **Dev builds**: data in `MyEmailSpamFilter_Dev\`, window title shows `[DEV]`
- **Prod builds**: data in `MyEmailSpamFilter\`, no suffix
- **Version**: dev = `0.5.4` (bumps to `0.5.5` in Sprint 46); **currently PUBLISHED to the Store = `0.5.3`**; the Sprint 45 (F111) release ships `0.5.4` (Harold 2026-07-01). Prod worktree bumps `0.5.2 -> 0.5.4` at release Step 1. (Dev is always patch+1 vs the next release.)
- **Secrets**: dev uses `secrets.dev.json`, prod uses `secrets.prod.json`
- **Single-instance**: mutex prevents duplicate same-environment instances

### Microsoft Store Release (Windows)

Store release is a distinct workflow from day-to-day dev/prod builds. The supported MSIX build command is:

```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod\mobile-app
flutter clean
flutter pub get
flutter pub run msix:create
```

`flutter pub run msix:create` honors the `msix_config` block in `pubspec.yaml`, including the critical `windows_build_args` field that injects OAuth credentials via `--dart-define-from-file`. **The key is `windows_build_args`, NOT `build_windows_args`** -- the transposed form is not a real msix key, is silently ignored, and is exactly the F119 defect that shipped a credential-less 0.5.4 to the Store. `test/policy/msix_config_test.dart` is a build-failing gate asserting the typo never reappears. **Do NOT use `scripts/build-msix.ps1`** -- that is a deprecated makeappx.exe path that produces an MSIX with empty credentials (silent Gmail sign-in failure).

For the full end-to-end procedure (version bump 5-file checklist, `secrets.prod.json` recreation, verification steps, Partner Center upload walkthrough, post-submission), see **`docs/STORE_RELEASE_PROCESS.md`**.

### Android Development

```powershell
cd mobile-app/scripts

# Build release APK (signed, credentialed; forwards to build-with-secrets.py)
python build-apk.py

# Build with secrets and install to emulator
python D:\Data\Harold\github\spamfilter-multi\mobile-app\scripts\build-with-secrets.py --build-type debug --install-to-emulator

# Launch emulator and run
python D:\Data\Harold\github\spamfilter-multi\mobile-app\scripts\build-with-secrets.py --build-type debug --run
```

### Testing

```powershell
cd mobile-app

# Run all tests
flutter test

# Run specific test file
flutter test test/unit/rule_evaluator_test.dart

# Run with coverage
flutter test --coverage
```

### Desktop E2E Testing (civyk-winwright)

```powershell
# Verify winwright environment
C:\Tools\WinWright\Civyk.WinWright.Mcp.exe doctor

# Inspect accessibility tree of running app
C:\Tools\WinWright\Civyk.WinWright.Mcp.exe inspect

# Replay a recorded test script
C:\Tools\WinWright\Civyk.WinWright.Mcp.exe run <script.json>
```

civyk-winwright is also available as an MCP server in Claude Code for interactive desktop app testing. See `docs/TESTING_STRATEGY.md` for full details.

## Architecture

For detailed architecture documentation, see `docs/ARCHITECTURE.md`.

**Quick Summary**:
- **Provider-Agnostic Core**: Business logic independent of email providers
- **Adapter Pattern**: Common `EmailProvider` interface for Gmail, IMAP, Outlook
- **State Management**: Provider pattern for `RuleSetProvider` and `EmailScanProvider`
- **Platform-Agnostic Storage**: `AppPaths` supports all 5 platforms (Windows, macOS, Linux, Android, iOS)

**Key Components**:
- **Models**: EmailMessage, RuleSet, SafeSenderList, EvaluationResult
- **Services**: RuleEvaluator, PatternCompiler, YamlService, EmailScanner
- **Adapters**: GmailApiAdapter, GenericImapAdapter, GoogleAuthService
- **Providers**: RuleSetProvider, EmailScanProvider

For complete component details, data flow diagrams, and design patterns, see `docs/ARCHITECTURE.md`.

## YAML Rule Format

For complete YAML specification, see `docs/RULE_FORMAT.md`.

**Quick Summary**:
- All rules use **regex patterns only** (legacy wildcard mode removed 11/10/2025)
- **rules.yaml**: Spam filtering rules with conditions, actions, exceptions
- **rules_safe_senders.yaml**: Whitelist of trusted senders (bypass all rules)

**YAML Export Invariants**: Lowercase, trimmed, deduplicated, sorted, single quotes, timestamped backups

**Quick Pattern Reference**:
```yaml
# Block domain + subdomains
header: ["@(?:[a-z0-9-]+\\.)*spam\\.com$"]

# Allow domain + subdomains
safe_senders: ["^[^@\\s]+@(?:[a-z0-9-]+\\.)*trusted\\.com$"]
```

For complete structure, pattern conventions, examples, and validation rules, see `docs/RULE_FORMAT.md`.

## OAuth and Secrets Management

### CRITICAL: Never Commit Secrets

**Files excluded by .gitignore** (NEVER commit):
- `mobile-app/secrets.dev.json` - Build-time secrets (Gmail client ID/secret, AOL credentials)
- `mobile-app/android/app/google-services.json` - Firebase configuration for Android
- `client_secret_*.json` - OAuth client secret files from Google Cloud Console

### Secrets Configuration

1. **Copy template**: `cp mobile-app/secrets.dev.json.template mobile-app/secrets.dev.json`
2. **Fill credentials**:
   - **Gmail**: OAuth credentials from Google Cloud Console
   - **AOL**: Email and app password from AOL account settings
3. **Build with secrets**: Use `scripts/build-with-secrets.py` (auto-injects `--dart-define-from-file`)

### Gmail OAuth Setup

#### Android
- Requires Firebase project with Android app registered
- Must add SHA-1 fingerprint to Firebase Console
- Run `mobile-app/android/get_sha1.bat` to extract fingerprint
- Download `google-services.json` from Firebase Console -> `mobile-app/android/app/google-services.json`
- See `ANDROID_GMAIL_SIGNIN_QUICK_START.md` for complete setup

#### Windows Desktop
- Uses Desktop OAuth client ID from Google Cloud Console
- Requires client secret (must be in `secrets.dev.json`)
- Loopback redirect URI: `http://localhost:8080/oauth/callback`
- See `WINDOWS_GMAIL_OAUTH_SETUP.md` for complete setup

## Platform-Specific Considerations

### Android
- Emulator must use "Google APIs" image (NOT AOSP) for Google Sign-In
- Norton Antivirus "Email Protection" may intercept IMAP TLS connections (disable if needed)
- Multi-account support via unique accountId: `{platform}-{email}`

### Windows
- Always use `build-windows.ps1` script (not `flutter build windows` directly)
- Desktop OAuth requires browser-based flow with loopback redirect
- Secrets injected at build time via `--dart-define-from-file=secrets.dev.json`
- **App Data Directory** (ADR-0035: environment-aware):
  - Production: `C:\Users\{username}\AppData\Roaming\MyEmailSpamFilter\MyEmailSpamFilter\`
  - Development: `C:\Users\{username}\AppData\Roaming\MyEmailSpamFilter\MyEmailSpamFilter_Dev\`
  - Note: Changed from `com.example\spam_filter_mobile\` in Sprint 19 (v0.5.0). A one-time migration copies old data on first launch.
- **Database Location**: `{App Data Directory}\spam_filter.db`
  - Rules database (DB is sole source of truth since Sprint 20)
  - Scan results history
  - App settings and configuration
- **Rules Directory**: `{App Data Directory}\rules\`
- **Credentials Directory**: `{App Data Directory}\credentials\`
- **Background Scan Log**: `{App Data Directory}\logs\{prefix}background_scan_v{VERSION}.log`
  - Production: `background_scan_v0.5.0.log`
  - Development: `dev_background_scan_v0.5.4.log`
  - Log filename includes app version (e.g., `background_scan_v0.5.0.log`) to distinguish logs from different builds/branches running concurrently

### iOS/macOS/Linux
- Not yet validated but architecture supports all platforms
- Storage uses `AppPaths` for platform-specific directories

## Testing Strategy

**Total Tests**: 977 passing (as of Sprint 17, Feb 2026). Run `flutter test` to verify current count.

### Test Organization
```
mobile-app/test/
├── unit/          # Unit tests for models and services
├── integration/   # Integration tests for adapters and workflows
├── adapters/      # Adapter-specific tests
├── core/          # Core logic tests
├── fixtures/      # Test data and mock responses
└── smoke_test.dart  # Smoke test for app initialization
```

### Running Tests
```powershell
flutter test                                    # All tests
flutter test test/unit/rule_evaluator_test.dart # Specific file
flutter test --coverage                         # With coverage
```

## Common Issues and Fixes

For comprehensive troubleshooting, see `docs/TROUBLESHOOTING.md`.

**Quick fixes**:
- **Gmail Sign-In Cancelled**: Add SHA-1 fingerprint to Firebase Console (see `ANDROID_GMAIL_SIGNIN_QUICK_START.md`)
- **Norton Blocks IMAP**: Disable "Email Protection" in Norton Settings
- **Windows OAuth Fails**: Ensure `secrets.dev.json` contains `WINDOWS_GMAIL_DESKTOP_CLIENT_SECRET`
- **Git Not Tracking Files**: Fixed Dec 2025 - update `.gitignore`

## Changelog Policy

Full policy (Adding Entries, Releasing, GitFlow, version numbering, link headers, Best Practices): **`docs/CHANGELOG_POLICY.md`**. Quick rule: update `CHANGELOG.md` in the same commit as user-facing code changes, under `## [Unreleased]`, grouped by date (newest first). Format: `- **type**: Description (Issue #N)` where type is `feat` | `fix` | `chore` | `docs` | `test`. Releases happen when `develop` is merged to `main` (user-only).

## Model-Version Pitfalls (Living Appendix)

Living appendix of behaviors observed in specific Claude model versions that cost wall-clock time during sprint execution lives in memory: **`feedback_opus_pitfalls.md`** (auto-loaded with the rest of memory at session start).

Scan that file when the active model matches any version block in it; treat listed corrective behaviors as hard constraints. Update at each sprint retro from Category 9 (Process Issues) output. Currently populated for Opus 4.7 (Sprints 35-38); Opus 4.6 placeholder pending Sprint 39 IMP-8 side-by-side eval (S38-CI-7).

## Known Limitations

- **Outlook.com OAuth**: Deferred (MSAL integration incomplete)
- **Production Delete Mode**: Not yet validated with spam-heavy inbox (read-only mode tested)
- **iOS/macOS/Linux**: Not yet validated (architecture supports, testing pending)

## Issue Backlog

For current issue status, use GitHub Issues: `gh issue list --state open`

## Additional Resources

### Documentation Structure
```
spamfilter-multi/
├── 0*.md                     # Developer workflow files (DO NOT read or modify)
├── archive\                  # All archive files should be ignored unless specifically asked to read for reference (DO NOT read or modify)
├── CHANGELOG.md              # Feature/bug updates (newest first)
├── CLAUDE.md                 # Primary documentation (this file)
├── README.md                 # Project overview
├── docs/                     # Consolidated documentation
│   ├── OAUTH_SETUP.md        # Gmail OAuth for Android + Windows
│   ├── TROUBLESHOOTING.md    # Common issues and fixes
│   ├── ISSUE_BACKLOG.md      # Open issues and status
│   ├── ALL_SPRINTS_MASTER_PLAN.md    # Master plan for all future sprints and backlog items (features, issues, bugs...)
│   ├── SPRINT_PLANNING.md    # Sprint planning methodology
│   ├── SPRINT_EXECUTION_WORKFLOW.md # Step-by-step sprint execution checklist
│   ├── SPRINT_CHECKLIST.md   # Single-page sprint execution checklist
│   ├── SPRINT_STOPPING_CRITERIA.md # When/why to stop working (NEW - Sprint 6)
│   ├── WINDOWS_DEVELOPMENT_GUIDE.md # Windows development (bash, Unicode, PowerShell, builds)
│   └── sprints/              # Per-sprint documentation (plans, retrospectives, summaries)
│       ├── SPRINT_N_PLAN.md          # Created at sprint start (Phase 3)
│       ├── SPRINT_N_RETROSPECTIVE.md # Created at sprint end (Phase 7)
│       └── SPRINT_N_SUMMARY.md       # Created during next sprint planning (Phase 3.2.1)
├── mobile-app/
│   ├── README.md             # App-specific quick start
│   └── docs/
│       └── DEVELOPER_SETUP.md  # New developer onboarding (Windows 11)
└── scripts/
    └── email-rule-tester-mcp/  # Custom MCP server
```

### Quick Reference & Troubleshooting
- **QUICK_REFERENCE.md**: Command cheat sheet and skill reference
- **WINDOWS_DEVELOPMENT_GUIDE.md**: Windows development environment (bash/PowerShell, Unicode encoding, build scripts)
- **SPRINT_STOPPING_CRITERIA.md**: When and why to stop working during sprints
- **CLAUDE_CODE_SETUP_GUIDE.md**: MCP server, skills, hooks setup (if referenced)

### Claude Code Tooling
- **Custom MCP Server**: `scripts/email-rule-tester-mcp/`
- **Validation Scripts**: `scripts/validate-yaml-rules.py`, `scripts/test-regex-patterns.py`
- **Skills**:
  - `/startup-check` - Environment health check and memory restore
  - `/phase-check` - Sprint phase transition checkpoint (verify phase complete, preview next phase)
  - `/plan-sprint` - Sprint planning with model assignments
  - `/full-test` - Run all Flutter tests and analyze code quality
  - `/memory-save` - Produce a compact-string save point for the next session
  - `/memory-restore` - **RETIRED (Sprint 51)**. Sprint state lives in `.claude/sprint_status.json` (maintained at Phase 7.7); `/startup-check` reads it with staleness checks. The old `.claude/memory/current.md` path is frozen at Sprint 39 and must not be restored.

### Archives (gitignored)
- **Archive/**: Historical docs, legacy Python desktop app, completed phase reports
