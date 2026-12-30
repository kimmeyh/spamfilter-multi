# Decision Register: questions, decisions and improvements

**Purpose**: one file that holds, in full, every question Claude asks Harold, every decision Harold makes, and
every improvement proposed to him. Items can cross sprints and some are not part of any sprint plan, so they live
here and not in `SPRINT_N_PLAN.md`. Source: Harold, 2026-11-22 and 2026-11-23 (d1 below). Backlog card F362.

## How to use this file

- **Ids**: `q<n>` question, `d<n>` decision, `i<n>` improvement. Each counter runs across all sprints and an id is
  never reused, so `q1` always means the same item. Ids used inside older sprint documents (for example the Sprint
  85 retrospective's i1-i8) are separate and stay where they are.
- **Find an item**: search for its heading, for example `^### q1\.` (Grep tool, or `rg "^### q1\." docs`). The
  Open index below lists every item that still needs an answer.
- **Full text**: each entry holds what it decides, every option with its pros and cons, the recommendation, and
  later Harold's verbatim answer and the date. A message that needs an answer copies the full entry from here.
- **Close an item**: add `- **Answer (Harold, <date>)**: "<verbatim>"` and what was done, then move its line from
  Open to Closed in the index. Never delete an entry. An improvement answered "e" (skip, track) also gets a line,
  with its trigger, in the Tracked list, which Phase 7.5 checks every sprint.

## Index

### Open

- q52. iOS "Scan every" is per account in Settings but one value for all accounts on iPhone and iPad (Sprint 88 5.1.2 F2)
- q53. iOS background failures that reach only the diagnostic log (Sprint 88 5.1.2 F10)
- q54. The open-a-link code is copied in 3 screens (Sprint 88 5.1.2 F13)

### Tracked (answered "e": checked against each sprint's findings at Phase 7.5)

- i8. Run the Python script tests in the local 5.2 suite -- trigger: a `scripts/tests` failure is first seen at 7.7.1 or in CI, not at 5.2 -> propose again (Sprint 87)
- i5. Count every caller file before calling a shared-helper fix "under the size limit" -- trigger: a 7.7.1 or 5.1.2
  fix again edits 4 or more code files (callers included) without asking first -> propose again (Sprint 86)

### Closed

- q49. F391 Decisions and Improvements v2 -- as written, keep E2-E8, E1 dropped (per-sprint ids); E9: section 9 to the Sprint 89 retro (Harold, 2026-12-29/30)
- q47. iPad background observation length -- answered b, 2 days (Harold, 2026-12-30)
- q50. F392 Backlog Refinement v2 -- as written, keep E2-E10; E1: one refinement after the store release images are built (Harold, 2026-12-29/30)
- q51. App Review sign-in -- a: Demo Mode only, no reviewer account (Harold, 2026-12-30)
- q48. F388, rule added from Review No Rule Items -- answered a, act on the email at once per the saved scan mode (Harold, 2026-12-29)
- q46. 7-day iPad run with AOL only -- answered b, AOL only, Gmail not measured (Harold, 2026-12-29)
- q41. Mid-sprint TestFlight build numbers -- answered d, 27.0.k mid-sprint, 27.1 release upload (Harold, 2026-12-29)
- q45. Store screenshot UI flaws -- answered a, fix both and capture again (Harold, 2026-12-26)
- q44. App Privacy answer -- answered a, declare GoogleSignIn's list, remove msal_auth (Harold, 2026-12-26)
- q43. iOS keychain after app deletion -- answered c, policy text only, no card (Harold, 2026-12-26)
- q42. Windows export backup with file_picker 13.x -- answered a, accept, no Archive copy (Harold, 2026-12-26)
- q40. F67d -- answered a, submit with manual release (Harold, 2026-12-14)
- q39. Keep the iPad in the App Store listing, or limit the app to iPhone -- answered a, keep iPad (Harold, 2026-12-14)
- q38. Which Apple devices are available for Sprint 88 -- answered b, iPad only; iPhone screenshots from the Simulator (Harold, 2026-12-14)
- q37. F384 -- answered a, upgrade to 13.6.3 (Harold, 2026-12-14)
- q36. Build numbers for TestFlight uploads during a sprint -- answered a, build_number input (Harold, 2026-12-14)
- q35. F67c -- answered a, measure then decide after a couple of sprints (Harold, 2026-12-14)
- q34. Store listing screenshots -- answered a, card F386; Claude captures the Play set from the emulator (Harold, 2026-12-13)
- q33. iOS in Phase 8 -- answered a, step 8.3c TestFlight upload from main, from the Sprint 88 cycle (Harold, 2026-12-13)
- q32. Phase 8 docs and the post-merge prompt -- answered b, docs absorb the prompt, all-items slate kept (Harold, 2026-12-13)
- q31. CodeQL on PRs to develop only -- answered a, advanced setup applied (Harold, 2026-12-12)
- q30. Claude's Category 13 and 14 candidates -- answered a, F381-F385 added (Harold, 2026-12-12)
- i7. Own-diff check at close-out -- answered b, backlog F380 (Harold, 2026-12-12)
- i8. Script tests in local 5.2 -- answered e, tracked (Harold, 2026-12-12)
- i9. Scan-mode reach and sibling-reason card lines -- answered a, applied (Harold, 2026-12-12)
- i10. comment-analyzer -- answered c, third reviewer at 7.7.1 (Harold, 2026-12-12)
- i11. Task clock waits and long-segment warning -- answered a, applied (Harold, 2026-12-12)
- i12. MV step `Reaches:` line -- answered a, applied (Harold, 2026-12-12)
- q25. Play bundle check permissions -- answered 1, CALL_PHONE removed, SCHEDULE_EXACT_ALARM a WARN, Task 19 (Harold, 2026-12-12)
- q26. Greeting stall message -- answered 2, own message now, Task 19 (Harold, 2026-12-12)
- q27. Dead IMAP client after a greeting timeout -- answered 1, N/A, retry kept (Harold, 2026-12-12)
- q28. Failed Agent launch closes another clock segment -- answered 1, backlog card (Harold, 2026-12-12)
- q29. Hard-coded library compileSdk 36 -- answered 3, comment fixed, backlog card (Harold, 2026-12-12)
- q23. Gmail (IMAP) first-scan folders -- answered 1, platform stored at account save, Sprint 87 Task 16 (Harold, 2026-12-11)
- q24. Results confirmations queue up -- answered 1, hide the current one first, Sprint 87 Task 17 (Harold, 2026-12-11)
- q22. ITMS-90683 camera and photo library purpose strings -- answered 1, both keys added, build 0.26.1+26 (Harold, 2026-12-10)
- q21. MV-2 F346 stop line not observed -- answered a (option 1), MV-2 closed, standing `powerSave=` check (Harold, 2026-12-09)
- q18. 0.26.0 upload status -- answered 1, both uploaded and submitted (Harold, 2026-11-30)
- q19. Add F304 to Sprint 87 -- answered 3, F304 and the F67b device check added (Harold, 2026-11-30)
- q20. F367 parity gates -- answered 1, Windows and iPhone gates in Task 4 (Harold, 2026-11-30)
- i1. Every new gate has an "input empty or missing" test beside its block test -- answered a, done (Harold, 2026-11-29)
- i2. A card that adds a diagnostic line states what happens to it at exit and with the log off -- answered a, done (Harold, 2026-11-29)
- i3. A fix task added after 5.1.2 runs the 5.1.2 class 6 question on its own diff -- answered a, done (Harold, 2026-11-29)
- i4. A port or rename greps every doc for the old name and the old behavior -- answered a, done (Harold, 2026-11-29)
- i5. Count every caller file before calling a shared-helper fix "under the size limit" -- answered e, tracked, not built (Harold, 2026-11-29)
- i6. Clock the 7.7.1 fix work -- answered a, done (Harold, 2026-11-29)

- q15. F349 test timeouts -- answered "skip for this sprint" (option 1), F349 stays in the backlog (Harold, 2026-11-28)
- q16. Task clock ledger lock and failed-agent minutes -- answered a (option 1), backlog card F370 (Harold, 2026-11-28)
- q17. Provider IMAP greeting timeout -- answered a (option 1), backlog card F371 (Harold, 2026-11-28)
- q14. Default account set during a session -- answered 1, fix in Sprint 86 as Task 14 (Harold, 2026-11-24)
- q11. Play trader status -- answered 1, keep NON-TRADER (Harold, 2026-11-24)
- q12. F364 proposed cards -- answered 1, all four (F365-F368) to the backlog (Harold, 2026-11-24)
- q13. Retire two Android helper scripts -- answered 1, retire both through backlog card F369 (Harold, 2026-11-24)

- q7. Keep F363 and F364 in Sprint 86 -- answered 1, keep both (Harold, 2026-11-24)
- q8. Hooks to `py -3.14` -- answered 1, move and run the hook suite (Harold, 2026-11-24)
- q9. Close-out gate on unanswered questions -- answered 2, documentation only, and track (Harold, 2026-11-24)
- q10. Sprint 86 version -- answered 2, 0.26.0 (Harold, 2026-11-24)
- q6. Sprint 86: which more items join F364, F363, F362 and F307 -- answered with a scope list (Harold, 2026-11-23)
- q3. Where the all-items backlog details are shown when they are too long for one message -- answered 2 (Harold, 2026-11-23)
- q5. Commit the generated backlog slate file -- answered 1 (Harold, 2026-11-23)
- q4. Which EU status was declared in Play Console -- answered 2, non-trader (Harold, 2026-11-23)
- q1. Sprint 85: how to record six task rows that have no minutes -- answered 2 (Harold, 2026-11-23)
- q2. F363: may the task-clock gates add new hook matchers to `.claude/settings.json` -- answered 1 (Harold, 2026-11-23)
- d4. F364 (Google Play policy and Console changes: analysis and compliance cards) is in Sprint 86 (Harold, 2026-11-23)
- d3. Backlog refinement shows ALL open items with details for all (Harold, 2026-11-23)
- d1. Questions, decisions and improvements live in this register with short ids (Harold, 2026-11-23)
- d2. F363 (task clock: minutes recorded for every task) is in Sprint 86 (Harold, 2026-11-23)

## Questions

### q1. Sprint 85: how to record six task rows that have no minutes
- **Asked**: 2026-11-21 04:15 at Phase 7.7.5 (Sprint 85). Old label: q-S85-min.
- **Status**: CLOSED.
- **Answer (Harold, 2026-11-23)**: "q1 2".
- **Done (2026-11-23 14:01)**: the six `**Executed-by**` lines in `docs/sprints/SPRINT_85_PLAN.md` and the six
  Sprint 85 rows in `docs/CODING_VELOCITY.md` now carry estimated minutes, each marked "estimated from commit
  times (Harold, register q1 = 2)" with its method: Task 1 ~10 (low confidence, no commit names it), Task 2 ~110,
  Task 4 ~23, Task 5 ~20, Task 7 ~17, Task 8 ~8 (main-session part only; the Haiku agent's time cannot be read
  from commits).
- **What it decides**: Sprint 85 Tasks 1, 2, 4, 5, 7 and 8 never had their minutes recorded. Their
  `**Executed-by**` lines in `docs/sprints/SPRINT_85_PLAN.md` say "actual minutes not recorded, 0 min logged ...
  (Sprint 85 retro i7)", and close-out check 3d-3 accepted that text. How should these six rows be recorded?
- **Options**:
  1. Keep "actual minutes not recorded, 0 min logged" (Recommendation). Pro: it does not invent numbers. F363
     makes the miss impossible from Sprint 86 on. Con: the velocity table has six rows with no time.
  2. Write estimated minutes from the commit times, each marked "estimated". Pro: the velocity table has a number
     for each task. Con: the time between commits includes reviews, builds and idle time, so a number can be wrong
     by a large amount.
- **Note (2026-11-23)**: Harold's reply to this question was the instruction that became F363 ("This cannot happen
  for any task ever again"). It did not choose option 1 or 2 for the six existing rows, so the question stays open.

### q2. F363: may the task-clock gates add new hook matchers to `.claude/settings.json`
- **Asked**: 2026-11-23 13:49 (Sprint 85 cycle, Phase 8.3).
- **Status**: CLOSED.
- **Answer (Harold, 2026-11-23)**: "q2 1". F363 adds all three gates (Agent, Edit|Write|NotebookEdit, commit);
  recorded on the F363 card.
- **What it decides**: F363 needs hooks that run on tools no hook watches today. `.claude/settings.json` now
  registers hooks only for `Bash|PowerShell` (PreToolUse) and Stop. F363 adds:
  - **Agent** (PreToolUse and PostToolUse): records a sub-agent task's start at handoff and its end at handback,
    with no step for Claude to forget.
  - **Edit|Write|NotebookEdit** (PreToolUse): blocks a code edit during Phases 4-5 when no task clock is open.
    This is the gate that catches a main-session task, which is where five of the six Sprint 85 misses happened.
  - The commit gate stays on `Bash|PowerShell`.
- **Options**:
  1. Add all three gates (Recommendation). Pro: covers sub-agent and main-session tasks, so no task can run
     without a clock. Con: every Edit and Write in Phases 4-5 runs one more hook (measured target: under 100 ms),
     and an edit outside a task (a plan typo fix) needs a short "no task" exemption list.
  2. Agent and commit gates only, no Edit gate. Pro: fewer hooks. Con: a main-session task can still run with no
     clock until its first commit, which is the Sprint 85 failure.
  3. Script and documentation only, no new gates. Pro: no settings change. Con: it relies on Claude remembering,
     which is what failed in Sprint 85.

### q3. Where the all-items backlog details are shown when they are too long for one message
- **Asked**: 2026-11-23 (Sprint 85 cycle, Phase 8.4); in full at 19:33.
- **Status**: CLOSED.
- **Answer (Harold, 2026-11-23)**: "q3. 2".
- **Done**: `docs/BACKLOG_REFINEMENT.md` "Presentation order" (version 1.7): several consecutive chat messages,
  index first, details split between cards, "Part n of m".
- **What it decides**: the d3 presentation (all items, details for all) was 50 active and 29 HOLD items, 1,059 lines,
  about 115,000 characters, far more than one message.
- **Options**: 1. Repo file plus the full index in chat (Recommendation). Pro: complete, searchable, in git. Con:
  details read in VS Code. 2. Several chat messages in a row. Pro: all in chat. Con: scrolling; hard to find an item
  later. 3. A private web page with expandable details. Pro: readable, linkable. Con: outside the repo; drifts.

### q5. Commit the generated backlog slate file
- **Asked**: 2026-11-23 19:33 (Sprint 85 cycle, Phase 8.4).
- **Status**: CLOSED.
- **Answer (Harold, 2026-11-23)**: "q5. 1".
- **Done**: `docs/sprints/SPRINT_86_BACKLOG_SLATE.md` committed; rule in `docs/BACKLOG_REFINEMENT.md` 1.7.
- **What it decides**: whether the script-generated slate is kept in git as the pass 2 record.
- **Options**: 1. Commit it (Recommendation). Pro: a fixed record of what was chosen from. Con: a second copy that
  ages. 2. Do not commit; regenerate when needed. Pro: no duplicate. Con: no record.

### q6. Sprint 86: which more items join F364, F363, F362 and F307
- **Asked**: 2026-11-23 (Sprint 85 cycle, Phase 8.4 pass 2), after the all-items slate
  (`docs/sprints/SPRINT_86_BACKLOG_SLATE.md`, 50 active and 29 HOLD) was shown in 8 parts.
- **Status**: CLOSED.
- **Answer (Harold, 2026-11-23, verbatim)**: "Sprint 86 Scope should include the below items. Please complete sprint
  planning (/docs/sprint_planning.md) for the below items and present for approval." Items: F362, F307, F336, F361,
  F346, F347, F359, F340, F344 (option 3: the recommendation plus F336 and F344). F363 and F364 are not in the list;
  see q7.
- **What it decides**: the rest of Sprint 86 scope. Already in: F364 (~60-120m), F363 (~180-270m), F362 (~45-60m),
  F307 (~45-75m) = ~330-525m.
- **Options**:
  1. Add F361 (~30-45m), F346 (~30m), F347 (~45m), F359 (~120-180m) and F340 (~20-40m) (Recommendation). Total
     about 575-865m. Pro: F361 pairs with F362 (both change how retrospective items are written); F346 and F347 add
     the logging that names the cause of the phone errors still seen (AOL errors on 11-22); F359 puts the
     phone-only defect paths under an automatic test; F340 is a small cleanup. Con: F363 is a large tooling item and
     comes first, so the app work starts later in the sprint.
  2. No additions: only F364, F363, F362, F307 (~330-525m). Pro: a short sprint, F363 and the Play deadline get full
     attention. Con: no app quality work this sprint.
  3. Option 1 plus items Harold names by id. Pro: Harold's own picks. Con: a larger sprint.
- **Left out of the recommendation**: F336 (~150-260m, another large tooling item beside F363); the iOS items
  F67a-F67d and F304 wait on Apple.

### q7. Sprint 86: keep F363 (task clock) and F364 (Play policy analysis)
- **Asked**: 2026-11-23, with the Sprint 86 plan for approval. **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q7. 1 q8. 1 q9. 2 and track q10. 2")**: option 1, keep both. Done: Tasks 10 (F363) and 11 (F364) are in the approved plan.
- **What it decides**: the 2026-11-23 scope list names nine items and leaves out F363 (register d2, "add to this
  sprint") and F364 (register d4, "add to backlog for next sprint"). The plan carries both as Tasks 10 and 11, pending
  this answer.
- **Options**:
  1. Keep both (Recommendation). Pro: F363 is the gate that stops a task closing with no minutes, and it runs first so
     every Sprint 86 task uses it; F364 has a Play window that ends about 2026-11-28 (counting unverified). Con: adds
     240-390m (sprint 785-1245m).
  2. Keep F364 only. Pro: the deadline item stays. Con: Sprint 86 minutes are recorded by hand again, the Sprint 85
     failure. Adds 60-120m.
  3. Keep F363 only. Pro: minutes are gated. Con: the Play analysis waits a sprint past its window. Adds 180-270m.
  4. Drop both to Sprint 87. Pro: the nine-item sprint (545-855m). Con: both cons above.

### q8. F344: move the hook registrations from Python 3.12 to `py -3.14`
- **Asked**: 2026-11-23, with the Sprint 86 plan. **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q7. 1 q8. 1 q9. 2 and track q10. 2")**: option 1. Done in Task 9: the hook registrations move to `py -3.14` and the hook suite runs.
- **What it decides**: F344 R-3. `.claude/settings*.json` runs every hook with `python` (3.12.10 on PATH). Harold
  chose Python 3.14 for tooling (Sprint 83 MV Question D = 2); changing the registrations is a `.claude` settings
  change, so it is asked now, not mid-sprint.
- **Options**:
  1. Move to `py -3.14`, then run the full hook suite (Recommendation). Pro: one Python version for hooks and scripts.
     Con: if a hook fails under 3.14, every tool call is affected until it is fixed; the suite run is the check.
  2. Leave the hooks on 3.12. Pro: no risk to the hooks this sprint. Con: two Python versions stay in use.

### q9. F362 R-4: does close-out block on an unanswered register question
- **Asked**: 2026-11-23, with the Sprint 86 plan. **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q7. 1 q8. 1 q9. 2 and track q10. 2")**: option 2, documentation only, "and track". Done in Task 1: no blocking gate. Read as "track": the close-out checklist lists every register item still Open as a report line (not a block), and the retrospective counts any question that reached close-out unanswered; a gate is proposed again if that count is above zero.
- **What it decides**: whether `verify-closeout-complete.py` gets a check that blocks sprint close-out while a register
  question asked in that sprint is still Open with no answer.
- **Options**:
  1. Add the check (Recommendation). Pro: an unanswered question cannot be forgotten at close-out (the Sprint 85 q1
     rows were found only at 7.7.5). Con: +3-4 hook cases, under 2 s locally and in CI; a question Harold wants to
     leave open must be moved to the next sprint by name.
  2. Documentation only. Pro: no new gate. Con: relies on remembering, which failed in Sprint 85.

### q11. Play trader status: keep NON-TRADER with an LLC as the developer name?
- **Asked**: Sprint 86 Manual Validation (written 2026-11-24 from F364, Task 11). **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q11. 1 - I am not charging for the app, therefore a non-trader q12 1
  q13. 1")**: option 1, keep NON-TRADER, no Console change. Note recorded with the answer: on Google's page, no
  charge meets only the profit criterion; the condition the page states for non-trader is no distribution in the
  EEA or UK. F365 confirms the current Console country list and adds the release rule that re-decides trader
  status before an EEA or UK country, a price, an in-app product or ads is added.
- **What it decides**: whether the Play Console trader declaration stays NON-TRADER. Google's deadline to declare is
  2027-02-01. Source: Google, "Trader status declaration", answer/17594752, fetched 2026-11-24; full analysis in
  `docs/GOOGLE_PLAY_POLICY_2026-10-29_ANALYSIS.md` section "Non-trader declaration".
- **Evidence**: the page's only permissive condition is "If you don't distribute apps in the European Economic Area
  or the United Kingdom, you can declare as a non-trader"; the last recorded country list is United States only
  (recorded at 0.14.1, current Console list not checked). Trader criteria: profit motive (paid apps, in-app
  purchases, ads), transaction volume, business setup, legal status (for example D-U-N-S). The app is free, no ads,
  no purchases. The developer name is "Kimmey Consulting LLC"; the account type is Personal; whether the LLC has a
  D-U-N-S number is not recorded. Misdeclaring can lead to global account suspension.
- **Options**:
  1. Keep NON-TRADER, no Console change (Recommendation). Pro: matches the profit and transaction criteria (none)
     and the US-only distribution; no public contact details. Con: the LLC name points at "business setup"; if
     Google disagrees it asks for confirmation first (no response in time "can lead to app removal").
  2. Change to TRADER. Pro: removes the LLC ambiguity. Con: from 2027-03-01 contact details are shown publicly, and
     for an individual account a phone number and address; D-U-N-S may be needed.
  3. Ask Google Play developer support first, then decide. Pro: an answer from the source. Con: a support wait; the
     2027-02-01 deadline still applies.

### q12. Which F364 proposed cards (F365 to F368) join the backlog
- **Asked**: Sprint 86 Manual Validation (written 2026-11-24 from F364, Task 11). **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q12 1")**: option 1, all four. Done: F365-F368 added to
  `docs/ALL_SPRINTS_MASTER_PLAN.md` "Backlog from the Sprint 86 Manual Validation decisions".
- **What it decides**: which of the four proposed cards are added to `docs/ALL_SPRINTS_MASTER_PLAN.md`. Full card
  text: `docs/GOOGLE_PLAY_POLICY_2026-10-29_ANALYSIS.md` section "Proposed cards".
- **The cards**:
  - F365. Trader status: confirm the Console declaration (q11) and add a release-process rule: adding an EEA or UK
    country, a price, an in-app product or ads re-decides trader status first. ~20-30 min, high, deadline 2027-02-01.
    The only card that closes an APPLIES gap.
  - F366. Android vitals "Memory" and App bundle explorer check (Harold opens the Console; Claude records the
    values or "insufficient data"). ~20-30 min, medium, before 2027-02-01. Settles an UNKNOWN.
  - F367. `verify-aab-play-requirements.py` fails when the bundle requests a Play-restricted permission (location,
    contacts, SMS / call log, all-files, exact alarm, local network, and more). ~45-60 min, medium, no deadline.
    Prevention: today only AD_ID is caught, and a plugin upgrade could add one silently.
  - F368. targetSdk 37 readiness: Android 17 blocks LAN TCP by default, which affects a custom IMAP host on a home
    network. Decision between requesting ACCESS_LOCAL_NETWORK with a declaration, or a user-visible message. ~60-120
    min, low; trigger is Flutter or Play moving to target 37 (date unverified).
- **Options**:
  1. Add all four (Recommendation). Pro: every APPLIES and UNKNOWN topic is covered, plus one prevention gate and one
     future trigger. Con: four more backlog rows.
  2. Add F365 and F366 only. Pro: covers the dated items. Con: no gate against a silent restricted permission.
  3. Add F365 only. Pro: smallest. Con: the memory UNKNOWN stays open past its February 2027 date.
  4. Add F365, F366 and F367; drop F368. Pro: all dated and prevention items. Con: no record of the targetSdk 37 LAN
     change until it bites.

### q13. Retire the Android helper scripts setup-android-oauth.py and export-tokens-for-android.py?
- **Asked**: Sprint 86 Manual Validation (written 2026-11-24 from the 5.1.2 review of Task 3, F336). **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q13. 1")**: option 1, retire both through a backlog card. Done: F369
  added to `docs/ALL_SPRINTS_MASTER_PLAN.md` "Backlog from the Sprint 86 Manual Validation decisions".
- **What it decides**: whether two of the seven Android helper scripts ported this sprint stay in
  `mobile-app/scripts/` or are deleted with their tests and references (a backlog card, not this sprint).
- **Evidence**: `export-tokens-for-android.py` looks for Gmail tokens in Windows Credential Manager (`cmdkey`), but
  the app stores tokens in a DPAPI-encrypted file: `flutter_secure_storage_windows` 4.1.0 (the version
  `pubspec.lock` resolves), `flutter_secure_storage_windows_ffi.dart:234` (`flutter_secure_storage.dat`) and
  `:388-404` (`CryptProtectData`). So its lookup cannot find a token; only its printed guidance is useful.
  `setup-android-oauth.py` wrote a key no build read (`GMAIL_OAUTH_CLIENT_SECRET`); 5.1.2 fixed it to write
  `WINDOWS_GMAIL_DESKTOP_CLIENT_SECRET`, but that secret serves the Windows build only, and its Android premise is
  mostly stale since #575 (the Android OAuth client is set in Google Cloud Console, not by the script).
- **Options**:
  1. Retire both through a backlog card (Recommendation). Pro: removes two scripts that cannot do their main job;
     less to maintain and port. Con: about 15-30 min of a later sprint; the printed guidance moves to a doc.
  2. Retire `export-tokens-for-android.py` only; keep the fixed `setup-android-oauth.py`. Pro: keeps a working
     secrets-file writer. Con: a Windows-secret writer named "android" stays misleading.
  3. Keep both as they are now. Pro: no work. Con: one script that cannot work stays in the repo.

### q16. Task clock: ledger lock and failed-agent minutes (7.7.1 L4 and M-1 rest): backlog card or now
- **Asked**: Sprint 86 Phase 7.7.1, 2026-11-25. **Status**: CLOSED.
- **What it decides**: whether two remaining task-clock gaps from the 7.7.1 reviews are fixed in Sprint 86 or in a
  backlog card. A backlog recommendation is a scope decision, so it is asked.
- **Evidence**:
  - L4 (silent-failure-hunter): `task_clock.py` saves the ledger with read-modify-write and no lock (`lib/task_clock.py`
    save). Two hook processes writing at once could lose a segment. UNVERIFIED that Claude Code runs hooks
    concurrently. The real Sprint 86 ledger shows four agent launches within 11 s (Tasks 11, 2, 5, 6 at 01:46) and
    four Task 12 agents within 39 s; all segments survived.
  - M-1 rest (code-reviewer): the main fix is DONE (a denied Agent launch no longer opens the edit gate for the main
    session). Still open: that launch's segment stays open until `finish`, so its minutes count. The hooks page
    (https://code.claude.com/docs/en/hooks): "Permission denials fire PreToolUse but not this event"; a FAILED launch
    fires `PostToolUseFailure`, which `.claude/settings.json` does not register. Registering it changes settings.json.
- **Options**:
  1. Backlog card F370 "Task clock robustness" (Recommendation): a 20-process stress test first, then a lock file
     only if a segment is lost; register `PostToolUseFailure` for Agent and close the pending segment. About 60-90 min.
     Pro: the race is unverified and the ledger shows no loss; Sprint 86 stays in Phase 7. Con: a lost segment or a
     few inflated minutes stay possible until then.
  2. Fix both in Sprint 86 now (2 code files plus settings.json and tests). Pro: closed now. Con: more Phase 7 work
     for an unverified race, and a settings.json change late in the sprint.
  3. Leave as is (no card). Pro: no work. Con: the gaps are only in this register.
- **Recommendation**: 1.
- **Answer (Harold, 2026-11-28)**: "q16. a". Read as the first option, 1: backlog card F370 added to
  `docs/ALL_SPRINTS_MASTER_PLAN.md`.

### q52. iOS "Scan every" is per account in Settings but one value for all accounts on iPhone and iPad
- **Asked**: 2026-12-30, at the Sprint 88 Manual Validation handover (5.1.2 F-PRECHECK finding F2). Class 2
  (development decision: it changes what a saved setting means on one platform). **Status**: OPEN.
- **What the user sees today**: Settings > Background shows "Scan every" for each account, on every platform. On
  Windows and Android each account runs on its own interval. On iPhone and iPad there is one background task
  (Info.plist allows one identifier). Its earliest start is the SMALLEST "Scan every" among the accounts with
  background scanning on, and each run scans ONE account, the accounts taking turns.
- **Evidence**: `background_scan_scheduler.dart:589-597` (one task, smallest interval);
  `background_scan_ios_worker.dart` turns; ADR-0050 R-6a/R-6c. Example: AOL at 10 minutes and Gmail at 24 hours
  -> the task asks for every 10 minutes and Gmail gets every second turn, so about every 20 minutes or more, not
  daily. Today only the AOL account is on (q46 = b), so Harold's iPad is not affected yet.
- **Options**:
  - a. Declare it as an iOS exception and say so on screen: keep the behavior; add one line under "Scan every" on
    iOS ("On iPhone and iPad, all accounts share the shortest interval"). Pro: small (1 code file plus Help); true
    text. Con: the per-account control still reads as per-account; a 24-hour account is scanned far more often.
  - b. Honor each account's interval in the worker: at each run, take the next account in turn whose own "Scan
    every" has passed since its last completed scan; skip the others. Pro: same meaning as Windows and Android
    (ADR-0042 parity). Con: about 2 code files plus tests; a run may scan nothing when no account is due.
  - c. Show one app-wide "Scan every" on iOS only. Pro: the control matches the mechanism. Con: a UI difference
    between platforms; more UI work and a settings migration.
  - d. a now (one line of text this sprint), b as a Sprint 89 backlog card. Pro: true text today, parity next
    sprint. Con: two changes to the same area.
  - e. Backlog only (Sprint 89), no change now. Pro: no work this sprint. Con: the screen stays misleading for a
    multi-account iPad user until then.
- **Recommendation**: d.

### q53. iOS background failures that reach only the diagnostic log
- **Asked**: 2026-12-30, at the Sprint 88 Manual Validation handover (5.1.2 F-PRECHECK finding F10). Class 2 (adds a
  user-facing status). **Status**: OPEN.
- **What the user sees today**: nothing. The background switch stays on and no scan happens, or a scan fails, and
  the only record is a diagnostic log line (which is off by default).
- **Evidence**: three sites: `main.dart:381-392` (start-up task setup failed: no background runs at all until the
  next app start); `background_scan_ios_worker.dart:255` (one account's scan failed, new in 5d9f2495);
  `background_scan_ios_worker.dart:303` (the whole run failed). Windows and Android have the same gap for a failed
  background run (Scan History shows only the runs that wrote a row).
- **Options**:
  - a. A "Last background run" line on Settings > Background, every platform: time and result ("Completed",
    "Stopped by the time limit", "Failed: <reason>", "Not scheduled"). Pro: one place the user can check; parity.
    Con: a new store value plus UI, about 3-4 code files.
  - b. A notification on a failed run (iOS and Android; Windows toast). Pro: the user learns without looking. Con:
    noisy if the failure repeats every run; needs a rate limit.
  - c. Backlog card for Sprint 89 with option a. Pro: no new UI this late in Sprint 88. Con: the gap stays until
    then.
  - d. No change; the diagnostic log is enough. Pro: no work. Con: against the Sprint 81 retro rule ("where does
    the USER learn of this?").
- **Recommendation**: c.

### q54. The open-a-link code is copied in 3 screens
- **Asked**: 2026-12-30, at the Sprint 88 Manual Validation handover (5.1.2 F-PRECHECK finding F13). Class 2.
  **Status**: OPEN. Asked because a shared helper is 4 code files (the size rule).
- **What the user sees today**: nothing wrong; each copy works. The risk is drift: the copies already differ in
  what they show when the browser cannot open.
- **Evidence**: `help_screen.dart:488`, `settings_screen.dart:2584` (the new privacy link), and
  `app_password_instructions.dart:181`, each calling `launchUrl(..., LaunchMode.externalApplication)` with its own
  failure text. (`gmail_windows_oauth_handler.dart:152` is the sign-in flow and stays separate.) Existing
  abstraction checked: none found.
- **Options**:
  - a. Add one helper now (`openExternalLink(context, url)`, shows the address on failure) and use it in the 3
    screens: 4 code files, tests updated. Pro: one failure text everywhere. Con: touches 2 screens outside this
    sprint's scope just before Manual Validation.
  - b. Backlog card for Sprint 89. Pro: no late change. Con: copies stay one more sprint.
  - c. No change; record "none exists" on the card. Pro: no work. Con: the next link adds a fourth copy.
- **Recommendation**: b.

### q51. App Review sign-in: Demo Mode only, or a dedicated reviewer mail account
- **Asked**: 2026-12-30 08:28 (Sprint 88 Phase 4, Task 5), after Harold asked: "there is no demo account address or
  demo account password and no sign-in is "required" -- am I missing somehting?"
- **Status**: CLOSED.
- **Answer (Harold, 2026-12-30)**: "q51. a". Read as: Demo Mode only, "Sign-in required" unchecked, for TestFlight
  and the App Store; option b only if App Review asks for an account. Harold then saved Test Information, added
  27.0.1 to the external group and submitted it ("waiting for Review").
- **Done**: `docs/store-assets/ios/LISTING_COPY.md` review notes changed to the Demo Mode text (no AOL account).
- **Why it is asked**: Harold is right. No reviewer mail account exists. The iOS review notes in
  `docs/store-assets/ios/LISTING_COPY.md` ("sign in with the demo account in the Sign-In Information fields") and
  Claude's TestFlight field list of 2026-12-30 08:20 assumed one; that was never verified and is wrong. Play's
  GP-18 decision (`docs/GOOGLE_PLAY_ACCOUNT_SETUP.md` "App access", R-2) chose Demo Mode with no login and rejected
  a dedicated account. Apple Guideline 2.1(a), as quoted in LISTING_COPY.md: "include demo account info ... if your
  app includes a login. If you are unable to provide a demo account due to legal or security obligations, you may
  include a built-in demo mode in lieu of a demo account with prior approval by Apple." The app needs no sign-in to
  use Demo Mode (first screen, "Try Demo Mode instead").
- **What it decides**: what TestFlight external review (now) and App Store review (Sprint 89) get for sign-in.
- **Options**:
  - a. Demo Mode only (Recommendation for TestFlight now): leave "Sign-in required" unchecked; review notes give the
    Demo Mode path and say the app signs in only to the user's own mail provider. Pro: same as Play's GP-18
    decision; no credential to create or maintain; Demo Mode shows real filtering (59 messages, 26 deleted). Con:
    Apple's 2.1(a) text asks for prior approval to use a demo mode instead of an account, so review may reject and
    ask for an account (cost: one resubmission).
  - b. Create a dedicated reviewer mail account now (for example a new AOL account with an app password) and enter
    it in Sign-In Information. Pro: meets 2.1(a) as written; reviewers can test a real mailbox. Con: a real
    credential outside the repo that must not expire; Harold's time to create and seed it; the reviewer acts on
    that mailbox.
  - c. a now for TestFlight; b before the App Store submission in Sprint 89. Pro: no delay today; the App Store
    path gets the stronger answer. Con: the account work still comes, in Sprint 89.
- **Recommendation**: c (a now; decide b for the App Store at Sprint 89 planning, or earlier if TestFlight review
  rejects for sign-in).

### q50. F392: exceptions to the Backlog Refinement v2 prompt for this repository
- **Asked**: 2026-12-29 23:40, with backlog card F392 (Harold: "with minor exceptions you propose for differences
  in this repository/solution/application"). **Status**: OPEN, answer by Sprint 89 planning. Class 3 (process).
- **What it decides**: which parts of `D:\Data\Temp\Downloads\IMPLEMENT_BACKLOG_REFINEMENT.v2.md` F392 adopts as
  written and which it adapts. Everything not listed is adopted as written.
- **Proposed exceptions**:
  - E1. Two passes stay (F170). Phase 8.2 pass 1 shows only the Reconciliation section; Phase 8.4 pass 2 shows the
    full display (Reconciliation, Recommendation, All backlog items, Details, Decisions and Requests, Scope reply).
  - E2. Always-included group: this repository has no dependency bot (`.github/dependabot.yml` absent, checked
    2026-12-29). The group holds open security findings (SEC-*) at or above a severity Harold names, and dated
    external deadlines (for example the F366 re-read, Apple SDK upload deadlines). When empty: "zero, verified".
  - E3. The nine display fields (Priority, Estimate, Phase, Platform, Issue, Summary, Scope / Acceptance, Depends
    on, Readiness) replace the current card template in `docs/BACKLOG_REFINEMENT.md` "Backlog Presentation Format"
    and the backlog-refinement skill. The master plan keeps its storage grouped by phase (Sprint 79 Q5 = 1). Old
    cards are not rewritten in bulk: a card gains Summary and Readiness when it is next refined, and until then
    shows "Readiness: Needs Refinement".
  - E4. Platform values: Windows, Android, iPhone, iPad, or All, with the ADR-0042 / ADR-0050 exception named.
  - E5. Estimate anchors: one per-task-kind table added to `docs/CODING_VELOCITY.md`, fed from the task-clock
    ledgers; a kind with no measurement keeps the "estimate unverified" label.
  - E6. The saved display is `docs/sprints/SPRINT_<N>_REFINEMENT.md`, linked by full path in the status line.
  - E7. GitHub cards are created only at Phase 3.3.1, so most backlog items show "Issue: none"; every open issue
    (8 on 2026-12-29) is still reconciled.
  - E8. The executable check is a Python script in `scripts/` with cases in `scripts/tests`, comparing the saved
    display's ids with the master plan both ways and covering the prompt's "prove the checks catch" list.
  - E9. Decisions and Requests at the end use the F391 method, so F392 runs after F391 in the same sprint.
  - E10. The prompt's "Additional recommendations" are not adopted as policy now; they go to the Sprint 89
    retrospective as proposals.
- **Options**:
  - a. (Recommendation) Accept E1-E10 as proposed. Pro: fits the existing phases, files and decisions. Con: the
    display differs from the kit in the places listed.
  - c. Adopt the prompt as written, with no exceptions. Pro: identical to the kit. Con: conflicts with F170 passes,
    the phase-grouped storage and the missing dependency bot; old cards need a bulk rewrite.
  - e. Change named exceptions: reply with the E numbers and the change.
  - k. Decide at Sprint 89 planning.
- **Answer (Harold, 2026-12-29, received by 23:53)**: "q50. adopt as written with exceptions: e2, e3,
  e4, d5, e6, e7, d8, e9, e10 - need better descriptions e1". Read as: adopt the prompt as written, keeping
  exceptions E2-E10 ("d5" and "d8" read as E5 and E8, the key beside e). E1 is not decided: Harold asked for a
  better description. **Status**: PARTLY ANSWERED; E1 re-asked in full below and in chat.
- **E1, re-asked with more detail (2026-12-29)**:
  - Today Phase 8 runs refinement twice (F170, Sprint 61). Pass 1 (Phase 8.2) runs right after the sprint PR merges
    to develop. It is a completeness sweep: it checks that close-out happened (cards closed, plan, retrospective
    and summary present, master plan rolled, sprint_status.json current, shipped items removed). It selects no
    scope, because the store release has not happened and close-out gaps may still be open. Pass 2 (Phase 8.4)
    runs once the store submission is in process: Claude presents the full slate and Harold selects the scope.
  - The prompt as written runs one refinement "on request and after notification that the preceding sprint
    merged": reconciliation, then the recommendation, all items, details and questions, and Harold's scope reply,
    all in one session. It has no second pass.
  - The prompt's Reconciliation section and pass 1 check much the same things, so E1 maps them onto each other.
  - a. (Recommendation) Keep both passes: pass 1 shows only the prompt's Reconciliation section; pass 2 shows the
    full display and takes the scope reply. Pro: no scope is picked before the release and close-out are done;
    pass 1 stays short. Con: two sessions per sprint, as today.
  - c. One refinement after the merge, as written: full display and scope reply at pass 1 time; Phase 8.4 is
    removed. Pro: one session; matches the kit. Con: scope is chosen before the store release, so release
    findings need a late addition (the prompt's delta line handles that).
  - e. Both passes show the full display; the scope reply is taken only at pass 2. Pro: Harold sees the whole
    backlog twice. Con: the longest option; pass 1 repeats work pass 2 redoes.
  - k. Decide at Sprint 89 planning.
- **Answer to E1 (Harold, 2026-12-30, received by 00:30)**: "q50 e1 - one refinement after the store images have
  been built". Read as: Harold's own choice, not a/c/e: ONE refinement session per sprint (the prompt's single
  session, with Reconciliation, Recommendation, all items, details, questions and the scope reply), held after the
  store release images (MSIX, AAB, iOS build) are built, not right after the merge. Pass 1 (8.2) and pass 2 (8.4)
  become that one session; the Reconciliation section takes over pass 1's completeness checks. If "store images"
  meant the store screenshots, Harold corrects it at F392 start. **Status**: q50 CLOSED.

### q49. F391: exceptions to the Decisions and Improvements v2 prompt for this repository
- **Asked**: 2026-12-29 23:40, with backlog card F391 (same instruction as q50). **Status**: OPEN, answer by Sprint 89
  planning. Class 3 (process).
- **What it decides**: which parts of `D:\Data\Temp\Downloads\IMPLEMENT_DECISIONS_AND_IMPROVEMENTS.v2.md` F391
  adopts as written and which it adapts. Everything not listed is adopted as written.
- **Proposed exceptions**:
  - E1. Ids: keep this one cross-sprint register and its never-reused counters (F362, Harold 2026-11-22), not d1/i1/r1
    restarted each sprint. Questions keep `q<n>` (the prompt accepts it as a legacy prefix), plus `d<n>`, `i<n>`,
    and a new `r<n>` for Requests. The index line names the sprint, which gives the prompt's "S89-" qualifier.
  - E2. Option letters: new items use the prompt's fixed meanings (a now / b backlog, c / d, e-i other, j measure,
    k skip and track, l close). Items already answered keep their old meanings, including "e = skip, track" in the
    Tracked list (read as k).
  - E3. "Value over 20 sprints" includes the existing F361 field (time added to the local full suite and to CI) and
    takes minutes from `docs/CODING_VELOCITY.md`.
  - E4. "Natural break" is the CLAUDE.md Phase Auto-Advance window: no questions between plan approval (3.7) and
    Manual Validation (5.3) except stopping criteria. Prepare-then-ask work is clocked under the open task and
    stays uncommitted, as the prompt says.
  - E5. Display: the fenced `text` block with `- ` lines is adopted. Because the auto-advance hook matches message
    shapes (CLAUDE.md IMP-3, Sprint 70), the hook suite gets cases with a fenced block and is run.
  - E6. End markers (`<!-- END q49 -->`) and the Status / Owner / Next action index apply from q49 forward; the 64
    older entries are not migrated (the prompt allows this).
  - E7. The section 10 checks are a Python script in `scripts/` with cases in `scripts/tests` (index resolves both
    ways, duplicate keys, missing end markers, reply-form parser, Request states), run in the local 5.2 suite and
    by close-out, which already lists open items.
  - E8. Owner: Harold holds Product Owner, Scrum Master and Lead Developer; each item keeps its decision-class tag
    (CLAUDE.md taxonomy) to name the role.
  - E9. Section 9 "recommended refinements" are not adopted as gates now; they go to the Sprint 89 retrospective.
- **Options**:
  - a. (Recommendation) Accept E1-E9 as proposed. Pro: keeps the register's history and the existing gates. Con:
    ids and the register file differ from the kit.
  - c. Adopt the prompt as written, with no exceptions. Pro: identical to the kit. Con: restarts ids each sprint,
    which reverses F362, and splits the register by sprint.
  - e. Change named exceptions: reply with the E numbers and the change.
  - k. Decide at Sprint 89 planning.
- **Answer (Harold, 2026-12-29, received by 23:53)**: "q49. adopt the prompt as written with these
  exceptions: E2, E3, e4, d5, e6, d7, d8 -- need better description for e9". Read as: adopt the prompt as written,
  keeping exceptions E2-E8 ("d5", "d7", "d8" read as E5, E7, E8). E1 is NOT kept: the prompt's per-sprint ids apply
  (d1, i1, r1 restart each sprint, keys qualified as S89-d1, one register file per sprint). This replaces the F362
  rule "each counter runs across all sprints" from Sprint 89 on; old q/d/i ids stay valid as history and remain
  unique by their file. E9 is not decided: Harold asked for a better description. **Status**: PARTLY ANSWERED; E9
  re-asked in full below and in chat.
- **E9, re-asked with more detail (2026-12-29)**: the prompt's section 9 lists three "recommended refinements for
  long-term repository health" and says to evaluate them and label them suggestions until approved, with no blanket
  mandatory gates. The three:
  - S1. For each material choice, name the condition that would reverse the recommendation, the easiest safe
    rollback and who owns it. In this repository: one more line ("Reverse if") in every Decision and Improvement.
  - S2. Before replacing a safeguard (a hook, gate, test or check), list what it catches today; give the
    implementer a pair of nearly identical inputs that should give different results, plus a valid input that must
    keep working; the coordinator verifies through the real entry point. In this repository: close to the
    existing CLAUDE.md rules on failure-path testing and mutation tests, but adds the "list what it catches today"
    step before a gate is changed.
  - S3. Record first-pass resolution, repeat defects and defects introduced by fixes separately; at the next review
    compare the cost of the wider analysis with the time it saved; retire a duplicate check only after showing
    equal protection. In this repository: three new counts in the retrospective (today Category 2 and the 7.7.1
    finding classes cover part of this).
  - My E9 proposed sending all three to the Sprint 89 retrospective instead of evaluating them inside F391.
  - a. (Recommendation) Evaluate S1-S3 inside F391, as the prompt says, and present each as an improvement with its
    own options at the Sprint 89 retrospective; none becomes a rule until Harold answers. Pro: as written; each
    gets a real value estimate. Con: about 20-30 more minutes in F391.
  - c. Adopt S1 and S2 as rules now in the method document (they are small and match existing practice); S3 to the
    retrospective. Pro: the two cheap ones start at once. Con: adds rules without the value comparison.
  - e. Name the S numbers to adopt now, evaluate, or drop.
  - l. Do not adopt section 9 at all. Pro: least work. Con: loses the three ideas.
- **Answer to E9 (Harold, 2026-12-30, received by 00:37)**: "q49 e9 - send all to retrospective or review and
  disposition". Read as: E9 kept as first proposed: S1-S3 go to the Sprint 89 retrospective, each reviewed and
  dispositioned there; F391 does not evaluate or adopt them. **Status**: q49 CLOSED.

### q48. F388: what a rule added from Review No Rule Items does to that email
- **Asked**: Sprint 88, 2026-12-29 23:27, in chat with the F388 card (written to this register late, at the answer).
  **Status**: CLOSED. Class 2 (adds mailbox actions to a screen that has none).
- **What it decides**: whether the Review No Rule Items quick action deletes (or files) the email when the rule is
  saved, or leaves it for the next scan.
- **Facts**: the Fold 0.26.1 log shows rules added from that screen at 07:53 on 12-29 and the next background scan
  deleting the 7 emails at 07:56; a rule added from a scan's results screen acted in 6 s (`F38/re-process`). The
  screen code (`no_rule_review_screen.dart:659-736`) saves the rule and marks the row addressed, nothing else.
- **Options**:
  - a. Act at once on the email and the rows the rule covers, per the account's saved scan mode, using the results
    screen's re-process rules (read-only accounts get the preview text). Pro: matches what the user expects and
    the results screen. Con: the most work; a new mailbox path to test.
  - b. Start one immediate background scan for that account after the rule is saved. Pro: reuses the scan path.
    Con: a full scan for one email; the result is not shown on the screen.
  - c. Keep the behavior; change the message to say the email is handled at the next scan. Pro: least work.
    Con: the delay stays.
- **Recommendation**: none was given in chat.
- **Answer (Harold, 2026-12-29)**: "f388 a". F388 card updated to option a, Sprint 89.

### q47. Length of the iPad background observation (Task 2 R-9): 7 days, or shorter
- **Asked**: Sprint 88 Task 2, 2026-12-29 20:35 (written when found, from Harold's remark with the q46 answer).
  **Status**: OPEN. Class 3 (changes an approved acceptance criterion, AC-3 "7-day table").
- **What it decides**: how long the iPad runs before Claude writes the background table and Task 2 can close.
- **Facts**:
  - Harold, 2026-12-29: "Not sure 7 days is needed if it is running background scans every 5 minutes."
  - "Scan every 5 minutes" is only the earliest start time passed to iOS. iOS picks the real launch times from its
    own budget for the app, which changes with how often the app is used and the time of day (Apple,
    BGTaskScheduler / BGAppRefreshTaskRequest earliestBeginDate; the launch pattern itself is not documented).
  - Seen so far: ONE background launch, at 08:27 PM, about 10 minutes after background scanning was turned on. It
    ended at the 25-second time limit with Found 0 ("The background time limit ended this scan before it
    finished"). The manual scan of the same account at 08:16 PM took 40 s (Found 229, scan range all days).
  - So the open question is no longer only "how often does iOS launch", it is also "can one run finish an AOL scan
    in 25 s". That second answer may come in the first day.
  - The 7 days were chosen to see the overnight and day-to-day pattern for the design review after a couple of
    sprints (q35 = a). Task 2 and Phase 5.3 wait on this table.
- **Options**:
  - a. Keep 7 days. Pro: the full pattern, as planned. Con: Task 2 and Manual Validation wait about a week.
  - b. (Recommendation) 2 days: Claude reads the log after day 1 and day 2 and writes the table from 2 days; the
    longer pattern is a backlog measurement for the design review. Pro: answers the 25-second question and shows
    one overnight period; Task 2 closes about 5 days sooner. Con: less pattern data for the design review.
  - c. Stop after day 1. Pro: fastest. Con: one night is weak evidence of iOS behavior.
- **Recommendation**: b.
- **Answer (Harold, 2026-12-30, received by 00:37)**: "q47 b". 2-day observation: Claude reads the iPad log after
  day 1 and day 2 of the run started 2026-12-29 about 20:17 and writes the AC-3 table from those 2 days; the longer
  pattern is F387's measurement. Recorded in the Task 2 card. **Status**: CLOSED.

### q46. The 7-day iPad background run with the AOL account only: add a Gmail account or not
- **Asked**: Sprint 88 Task 2, 2026-12-29 20:22 (written when found, from Harold's iPad report).
  **Status**: CLOSED. Class 3 (changes how an approved acceptance criterion is measured).
- **Answer (Harold, 2026-12-29 20:35)**: "4. b Not sure 7 days is needed if it is running background scans every 5
  minutes". AOL only; the Gmail renewal column is recorded "not measured (AOL only, Harold 2026-12-29)"; the Gmail
  measurement is a backlog item for a later TestFlight build. The remark on 7 days is q47.
- **What it decides**: whether the Task 2 7-day measurement (R-9, AC-3) includes a Gmail account.
- **Facts**:
  - R-9 asks for two Gmail accounts and one IMAP account, and records per day whether Gmail renewed its sign-in
    while the iPad was locked (`renewsGmailWithStoredRefreshToken`, ADR-0050 lines 66-69). The card's DoD says a
    failed renewal while locked goes to Harold as a Class 2 decision.
  - Harold, 2026-12-29: "using aol account with imap instead of gmail. Did a manual scan for all days. Added an exact
    email safe-sender. Enabled background scanning every 5 minutes."
  - With AOL only: the Gmail renewal column cannot be filled, and the round-robin order over several accounts (R-5)
    is not exercised. Launch counts, completions, time-limit stops and failures are still measured.
  - "Scan every 5 minutes" is passed to iOS as the earliest start time only; iOS decides when the task really runs
    (Apple, BGTaskRequest earliestBeginDate). Fewer launches than every 5 minutes is expected, and that count is
    part of the measurement.
  - The iPad build is a prod build. A Gmail account added there for the run should use read-only scan mode, so the
    run does not move mail.
- **Options**:
  - a. (Recommendation) Add one Gmail account on the iPad now, read-only, beside the AOL account, for the rest of
    the 7 days. Pro: measures Gmail renewal while locked (the one open ADR-0050 question this run exists to answer)
    and the round-robin with two accounts. Con: about 5 minutes of setup on the iPad.
  - b. AOL only. The Gmail column is recorded "not measured (AOL only, Harold 2026-12-29)" and the Gmail
    measurement becomes a backlog item for a later TestFlight build. Pro: no setup. Con: the design review after a
    couple of sprints (q35 = a) has no Gmail data; a renewal failure would only show when a user hits it.
  - c. AOL now, add Gmail later in the 7 days. Pro: no setup today. Con: fewer Gmail days; the table mixes one- and
    two-account days.
- **Recommendation**: a.

### q45. Store screenshots show two old UI flaws: fix and recapture now, or ship as is
- **Asked**: Sprint 88 Task 6, 2026-12-17 (found in the R-6 review of the App Store images from run 50017474932).
  **Status**: CLOSED. A Class 3 scope question (adds UI work and a recapture to Task 6).
- **Answer (Harold, 2026-12-26 23:10)**: "q41. Can we match major upload numbers between Apple and Google and windows? q42. a q43. c q44. a q45. a." Read as a. Fix both flaws now (header only when a phase 2 provider exists; Settings tabs fit on a phone, same on every platform), then capture the iOS set and Play phone_05 again (Task 6).
- **What it decides**: whether two UI flaws that the new store screenshots show are fixed in Sprint 88 (with the
  affected screenshots captured again), or the screenshots ship as they are and the flaws go to the backlog.
- **Facts**:
  - Flaw 1: the provider list always draws a "Coming Soon" header, even when no provider is in phase 2 (today none
    is), so the header has nothing under it. Code: `platform_selection_screen.dart:175`. All three platforms. Seen in
    `ipad_01_choose_provider.png` only; the Windows and Play provider images stop above it.
  - Flaw 2: on a phone the Settings tab bar has fixed-width tabs, so "Background" wraps as "Backgrou / nd" and the
    title truncates to "Settin...". Code: `settings_screen.dart:698`. Android and iPhone. Seen in
    `iphone_05_background_scan.png` and the Play `phone_05_background_scan.png`. On the iPhone, "Manage Rul..." also
    truncates in iphone_04 (title plus four actions).
  - Both flaws are older than Sprint 88. Neither stops the screenshots from meeting R-4 (sizes, RGB, content).
  - Recapture cost: iOS is one `ios.yml` push (about 95 minutes of CI, no Claude time); Play phone_05 is one emulator
    capture; Windows needs nothing (neither flaw is in its images).
- **Options**:
  - a. (Recommendation) Fix both now: draw the "Coming Soon" header only when a phase 2 provider exists; make the
    Settings tab labels fit on a phone (scrollable tab bar on narrow widths, the same on every platform). Then
    capture again ipad_01, iphone_05 and Play phone_05 (the whole iOS set comes from one run). Pro: the first App
    Store listing and the Play listing show no visible flaw; two files, small change, with widget tests. Con: adds
    about 60 to 90 minutes to Task 6 plus one CI run; touches shared UI during the sprint.
  - b. Fix flaw 1 only, capture the iOS set again. Pro: smallest change. Con: the wrapped tab label stays in two
    store listings.
  - c. Ship the screenshots as they are; add one backlog card for both flaws. Pro: no added sprint work. Con: the
    first App Store listing shows an empty header and a broken tab label; the next recapture is a separate task.
  - d. Fix both now, recapture in a later sprint. Pro: the app is right now. Con: the store images stay wrong until
    then.
- **Recommendation**: a.
- **Built now**: the 10 App Store images are committed as captured; nothing changed in the UI.

### q44. App Store App Privacy answer: "Data Not Collected", or declare what the sign-in SDKs list
- **Asked**: Sprint 88 Task 5, 2026-12-16 (written when found; asked with q41, before TestFlight upload 1; asked 2026-12-17 00:52).
  **Status**: CLOSED. A customer-facing store declaration (Harold enters it) and possibly a Class 2 dependency change.
- **Answer (Harold, 2026-12-26 23:10)**: "q41. Can we match major upload numbers between Apple and Google and windows? q42. a q43. c q44. a q45. a." Read as a. Declare what GoogleSignIn lists in App Privacy; remove `msal_auth` from the app; the policy gains one sentence naming Google's sign-in SDK (Task 5).
- **What it decides**: what Harold enters in App Store Connect > App Privacy, and whether the iOS app keeps the
  Microsoft sign-in library (MSAL) that only the unimplemented Outlook adapter uses.
- **Facts**:
  - The app's own `PrivacyInfo.xcprivacy` declares no collected data and no tracking.
  - The 2026-12-10 TestFlight archive (run 48618976494) holds 28 privacy manifests. Read with
    `scratchpad/privacy_report.py`: no SDK sets tracking. Two declare collected data:
    - GoogleSignIn: name, email address, phone number, other data types, coarse location, user ID, device ID, other
      usage data; all "linked", none "tracking"; purposes App Functionality, and Analytics for user ID, device ID,
      usage data and other data.
    - MSAL (from the `msal_auth` ^3.3.0 dependency, used only by `outlook_adapter.dart`, which is unimplemented):
      name, email, other contact info, customer support, user ID, device ID, other diagnostic data, phone number.
  - Xcode's privacy report aggregates all of these manifests. Apple's App Privacy page
    (https://developer.apple.com/app-store/app-privacy-details/) says the developer answers for "you and/or your
    third-party partners", and "Data that is processed only on device is not 'collected'".
  - Neither Google nor Microsoft publishes guidance on what an app must declare for these SDKs (searched
    2026-12-16: Google Sign-In iOS docs, GoogleSignIn-iOS repo and PR #382, MSAL repo and PR #1984: no statement
    of who receives the data or that the app must declare it).
  - Required-reason APIs in the archive are all covered (FileTimestamp, SystemBootTime, UserDefaults, each with a
    reason in the manifest of the code that uses it). That part of R-1 has no gap.
- **Options**:
  - a. (Recommendation) Declare what GoogleSignIn lists, as "Data Linked to You", purpose App Functionality (plus
    Analytics where the SDK says so), and remove `msal_auth` from the app (Outlook is unimplemented; removing it
    drops MSAL's eight types from every platform build). Pro: the App Privacy answer matches the privacy report
    Apple sees; fewest declared types; no unused sign-in library shipped. Con: the product page no longer reads
    "Data Not Collected"; removing `msal_auth` touches `pubspec.yaml` and `outlook_adapter.dart` (Outlook comes
    back with a dependency when it is built).
  - b. Declare both SDKs' lists and keep `msal_auth`. Pro: no code change. Con: the label lists data types for an
    Outlook path that does not exist.
  - c. Answer "Data Not Collected" (our reading: the data goes to Google, the identity provider the user signs in
    to, never to the developer). Pro: matches the policy's "we collect nothing". Con: contradicts the SDK manifests
    in the privacy report; App Review can reject, costing a review round.
  - d. Remove `msal_auth` now and decide the Google answer after App Review's first response. Pro: smaller change
    first. Con: the first submission still needs an answer.
- **Recommendation**: a. The privacy policy stays true under every option (the developer receives nothing); under
  a or b the policy gains one sentence naming Google's sign-in SDK.
- **Built now**: nothing; `docs/store-assets/ios/APP_PRIVACY.md` holds option c's text and the risk note until
  this is answered.

### q43. iPhone and iPad: sign-in data can stay in the iOS keychain after the app is deleted
- **Asked**: Sprint 88 Task 5, 2026-12-16 (written when found; asked with q41 and q42, before TestFlight upload 1; asked 2026-12-17 00:52).
  **Status**: CLOSED. Class 3 (adds work to an approved task) and a customer-facing privacy statement.
- **Answer (Harold, 2026-12-26 23:10)**: "q41. Can we match major upload numbers between Apple and Google and windows? q42. a q43. c q44. a q45. a." Read as c. Policy text only, as written in Task 5; no first-launch keychain clear, no backlog card.
- **What it decides**: whether deleting the iPhone app should remove its saved sign-ins, as uninstall does on
  Windows (MSIX) and Android, or whether the privacy policy only tells the user to remove accounts first.
- **Facts**:
  - Credentials and the database key are in the iOS keychain (`secure_credentials_store.dart:82-84`,
    `secure_token_store.dart:43-45`, `KeychainAccessibility.first_unlock_this_device`).
  - Apple has never documented what happens to keychain items when an app is deleted. Apple DTS (Quinn, Apple
    Developer Forums thread 36442, https://developer.apple.com/forums/thread/36442): it "was most definitely an
    implementation detail ... Our keychain documentation has never specified what would happen in this case", and
    "don't rely on that" (thread 730924). Developers report items surviving deletion as recently as iOS 17.5. Not
    tested on Harold's iPad.
  - Apple DTS's method that works either way: tie the keychain items to a marker stored in the app's own files,
    which iOS deletes with the app. In this app: on first launch, when the app's settings file does not exist yet,
    delete every keychain item the app owns before anything reads them.
  - Removing an account in the app already deletes its credentials (`data_deletion_service.dart:214` ->
    `deleteCredentials`, which deletes the password and token keys).
  - The policy text written now (Task 5, `docs/legal/PRIVACY_POLICY.md`) is true under every option: "On iPhone and
    iPad, iOS can keep keychain entries after an app is deleted, so remove your accounts in the app first".
- **Options**:
  - a. (Recommendation) Add the first-launch keychain clear now, in Task 5 (iOS only, a declared ADR-0050 platform
    exception; about 30 lines plus a test). The policy then says uninstall removes everything on every platform.
    Pro: matches Windows and Android, and a reinstall never starts with an old sign-in. Con: about 45 minutes; an
    iOS-only code path that only the iPad can prove (delete, reinstall, see no accounts).
  - b. Policy text only (as written now); add the first-launch clear as a backlog card. Pro: no new code this
    sprint. Con: until it ships, a deleted app can leave the sign-in in the keychain, and a reinstall may find it.
  - c. Policy text only, no card. Pro: no work. Con: the gap stays.
- **Recommendation**: a.
- **Built now**: the policy text (true under a, b and c). No code yet.

### q42. file_picker 13.x on Windows: YAML export can no longer back up a file it replaces
- **Asked**: Sprint 88 Task 4, 2026-12-16 (written when found; asked with q41, before TestFlight upload 1; asked 2026-12-17 00:52).
  **Status**: CLOSED. Class 2 (changes a prior development decision: the export backup) and a dependency choice.
- **Answer (Harold, 2026-12-26 23:10)**: "q41. Can we match major upload numbers between Apple and Google and windows? q42. a q43. c q44. a q45. a." Read as a. Accept: the plugin writes the export on all three platforms; the dialog's replace question is the guard; no Archive copy on export. Already built.
- **What it decides**: whether Windows YAML export keeps its "copy the old file to `Archive/` before replacing it"
  step after the q37 = a upgrade to `file_picker` 13.6.3.
- **Facts**:
  - Today (8.3.7) the Windows save dialog returns a path and the app writes the file itself through
    `YamlService.exportRules` / `exportSafeSenders` (`yaml_service.dart:246-266`), which first copies an existing file
    to `Archive/` with a timestamp (`_createBackup`).
  - In 13.x `saveFile` requires `bytes` on every platform and writes them itself. Windows: `windows_file_picker`
    2.2.0 `file_picker_windows.dart:293-296` (`await file.writeAsBytes(bytes); return Uri.file(savedFilePath);`).
    No Windows option returns the path without writing (`FilePickerWindowsOptions` fields read; no such flag). The
    old file is replaced before the app could copy it.
  - The Windows dialog still asks before replacing a file (`confirmOverwrite: true`, `:288`), so nothing is replaced
    without the user's yes.
  - Android and iPhone never had the backup (the plugin already wrote the bytes there in 8.3.7). So option a makes
    Windows match the phones; option b keeps Windows as it is.
  - `file_selector` (Flutter team, `flutter/packages`) has `getSaveLocation`, which returns the chosen path and
    writes nothing (`file_selector_windows` 0.9.3+6 `file_selector_windows.dart:73-86`). It is a new dependency.
- **Options**:
  - a. (Recommendation) Accept: on Windows the plugin writes the file, as on Android and iPhone; the dialog's
    "replace?" question is the guard; no `Archive/` copy on export. Pro: one package, one save path on all three
    platforms (ADR-0042), no new dependency. Con: a user who confirms "replace" by mistake cannot get the old export
    back from `Archive/`. The exported file is a copy of what is in the app's database, so the app's data is not at risk.
  - b. Keep the backup: Windows uses `file_selector.getSaveLocation` for the save dialog and the app writes as today;
    Android and iPhone use `file_picker`. Pro: Windows behavior unchanged. Con: a new dependency and a declared
    platform exception for one backup step.
  - c. Back up a same-named file in the dialog's start folder before the dialog opens. Pro: no new dependency. Con:
    misses a file in any other folder, and makes a backup even when the user cancels.
- **Recommendation**: a.
- **Built now**: a (the plugin writes on all three). Option b or c is a contained change to `saveYamlExport` if chosen.

### q41. Build numbers for mid-sprint TestFlight uploads: 27.1 and 27.2 block the release upload 27
- **Asked**: Sprint 88 Task 1, 2026-12-15 (written when found; asked when TestFlight upload 1 is the next action; asked 2026-12-17 00:52).
  **Status**: CLOSED. Class 2 (changes the numbers in Harold's q36 answer).
- **Answer (Harold, 2026-12-29)**: "q41. d". Mid-sprint TestFlight uploads use `<N>.0.<k>` (27.0.1, 27.0.2); the
  release upload (step 4c, no `build_number` input) gets `<N>.1` (27.1) from `ios.yml`; Play stays versionCode 27
  and Windows 0.27.0.0. Applied 2026-12-29: `ios.yml` step "Resolve the build number to upload", the q36 Answer
  line, `STORE_VERSION_STATUS.md`, the plan's Upload plan, `SPRINT_EXECUTION_WORKFLOW.md` step 4c and
  `SPRINT_CHECKLIST.md` 8.3c.
- **What it decides**: which build numbers the two Sprint 88 TestFlight uploads use, so that the release upload at
  Phase 8 step 4c (plain `27`, q33 = a) is still accepted by Apple.
- **Facts**:
  - q36 = a gives mid-sprint uploads `<N>.<k>` (27.1, 27.2) and the release upload plain `27`, all for version 0.27.0.
  - Apple, Technical Note TN2420 (https://developer.apple.com/library/archive/technotes/tn2420/_index.html, last
    revised 2017-06-15, marked "no longer being updated"): "as you create and submit new builds for any release, the
    build numbers you assign to them must be in ascending sequential order"; "For every new build you submit, you will
    need to invent a new build number whose value is greater than the last build number you used (for that same
    version)"; "For iOS apps, build numbers must be unique within each release train, but they do not need to be
    unique across different release trains." Its sample rejection: "The build version (CFBundleVersion) '1.6095' ...
    must be higher than the build version (CFBundleVersion) '1.6096' of the latest build within train version".
  - So after 27.1 and 27.2 for 0.27.0, `27` is not greater than 27.2 and is expected to be rejected (inference from
    TN2420; not tested). Step 4c would fail every cycle, the failure q36 was chosen to prevent.
  - Under q40 = a, upload 2 is the build submitted for App Review. The release-cycle upload (step 4c) comes later.
  - The `build_number` input built in Task 1 accepts any of the options below; only the numbers differ.
- **Options**:
  - a. (Recommendation) Mid-sprint uploads use `<N-1>.<k>`: for 0.27.0+27, 26.1 and 26.2; the release upload uses
    plain `27`. Pro: keeps every outcome of q36 = a (release on the same number on every store, Play versionCodes
    untouched, step 4c always runs); 26.x is below 27 however the parts are compared; TN2420 allows 26 to be reused in
    the new train 0.27.0. Con: 26.1 can be misread as a 0.26.1 build (the version 0.27.0 shows beside it in
    TestFlight).
  - b. Keep 27.1 and 27.2; the release upload uses the next free Play number (28) and pubspec moves to +28 at release.
    Pro: mid-sprint numbers read naturally. Con: the release build number and the Play versionCode drift apart each
    cycle; the bump has to happen at release, not at 3.7.0b.
  - c. Keep 27.1 and 27.2 and skip step 4c when the App Review build is already in App Store Connect. Pro: no
    change. Con: the build released to the public is a mid-sprint build, not the build from `main`; this is the
    Sprint 87 skip that q33 = a removed.
  - d. (added 2026-12-26 for Harold's question) Every upload on every store starts with the same major number N.
    Mid-sprint TestFlight uploads use `<N>.0.<k>` (27.0.1, 27.0.2); the iOS release upload uses `<N>.1` (27.1).
    Play keeps versionCode N (27) and Windows keeps 0.N.0.0 (0.27.0.0). Pro: 27 on every upload of the 0.27.0
    cycle, on all three stores; 27.0.1 < 27.0.2 < 27.1 under TN2420's ascending rule (inference, not tested). Con:
    the iOS release build reads 27.1, not plain 27; the release step passes `<N>.1` (one `ios.yml` default change,
    about 15 minutes).
- **Follow-up (Harold, 2026-12-26 23:10)**: "Can we match major upload numbers between Apple and Google and
  windows?" Facts added: the release numbers already match (pubspec 0.27.0+27 gives Play versionCode 27, iOS 27,
  Windows MSIX 0.27.0.0, where 27 is the second part; Windows has no separate build number). Only the mid-sprint
  TestFlight numbers differ: option a gives 26.x. Option d keeps 27 on those too.
- **Recommendation**: d (changed from a on 2026-12-26: it gives the match Harold asked for at the cost of one
  default change).
- **To fix when answered**: `docs/STORE_VERSION_STATUS.md` dev row ("27.1, 27.2"), the plan's "Upload plan" line,
  and the q36 Answer line.

### q40. F67d: how far the App Store step goes in Sprint 88
- **Asked**: Sprint 88 Phase 3, 2026-12-13 (plan approval). **Status**: CLOSED.
- **Answer (Harold, 2026-12-14)**: "q40 ... a". Task 5 prepares; Harold submits upload 2 for App Review with manual release.
- **What it decides**: whether Sprint 88 ends with an App Review submission, and who presses release.
- **Facts**: the first build for external testers and every App Store build go through App Review (F295 Q6). Claude
  cannot open App Store Connect; entering App Privacy answers, listing text, images and pressing Submit are Harold's.
- **Options**:
  - a. (Recommendation) Submit TestFlight upload 2 for App Review with "manually release this version". Claude
    prepares every text, answer and image (Task 5, Task 6); Harold enters them and submits; nothing goes public until
    Harold presses release. Pro: public iPhone users as soon as Apple approves, with Harold's hand on release. Con:
    a rejection can arrive after the sprint ends (handled as a fix card).
  - b. TestFlight external group only (also goes through App Review for the first build); public listing next sprint.
    Pro: smaller step. Con: a second review cycle later.
  - c. Prepare only, no submission. Pro: no review risk. Con: no iPhone users outside TestFlight.
- **Recommendation**: a.

### q39. Keep the iPad in the App Store listing, or limit the app to iPhone
- **Asked**: Sprint 88 Phase 3, 2026-12-13. **Status**: CLOSED.
- **Answer (Harold, 2026-12-14)**: "q39 ... a". iPad stays in the listing; Task 6 captures a 13-inch iPad set.
- **What it decides**: whether the App Store listing needs a 13-inch iPad screenshot set.
- **Facts**: the app targets iPhone and iPad today (`TARGETED_DEVICE_FAMILY = "1,2"`, project.pbxproj) and ran on
  Harold's iPad in Sprint 87 (MV-4). Apple's screenshot page (fetch summary 2026-12-13, to be re-read): "iPad (if
  your app supports iPadOS): At least one screenshot for iPad 13-inch display" -- "Required if app runs on iPad".
- **Options**:
  - a. (Recommendation) Keep iPad. Capture a 13-inch-size iPad set in Task 6 (from Harold's iPad if its screen size
    matches an accepted size, else from the iOS Simulator in the `ios.yml` macOS runner). Pro: the iPad already works
    and stays offered. Con: one more screenshot set.
  - b. iPhone only: set `TARGETED_DEVICE_FAMILY = 1`. Pro: one screenshot set. Con: iPad users get the iPhone app
    in compatibility mode or cannot find it; the iPad testing done in Sprint 87 is set aside.
- **Recommendation**: a.

### q38. Which Apple devices are available for Sprint 88
- **Asked**: Sprint 88 Phase 3, 2026-12-13. **Status**: CLOSED.
- **Answer (Harold, 2026-12-14)**: "q38 ... b". Only the iPad: the 7-day run and device checks are on the iPad (Tasks 2-4); the iPhone screenshots come from an iOS Simulator job in `ios.yml` (Task 6, +30-60m).
- **What it decides**: where the F67c 7-day background run happens and how the iPhone and iPad screenshots are
  captured (no Mac on this machine; iPhones do not connect over MTP).
- **Options** (answer with the model names if you can):
  - a. A real iPhone is available (model: ___) and the iPad (model: ___). The 7-day run is on the iPhone; Harold
    captures the iPhone and iPad screenshots in Demo Mode and sends them (AirDrop to a computer, or the Photos
    import in Windows); Claude checks sizes.
  - b. Only the iPad. The 7-day run is on the iPad (iPadOS has the same Background App Refresh rules -- unverified
    for scheduling frequency); iPhone screenshots come from the iOS Simulator in the `ios.yml` macOS runner (a CI
    capture step, about +30-60 min in Task 6).
  - c. Neither is available this sprint: F67c device steps and the 7-day window move to a later sprint (scope change).
- **Recommendation**: a, if an iPhone is available.

### q37. F384: upgrade file_picker to 13.x on all three platforms, or replace it
- **Asked**: Sprint 88 Phase 3, 2026-12-13 (Harold: "This needs your approval of the dependency change").
  **Status**: CLOSED.
- **Answer (Harold, 2026-12-14)**: "q37 ... a". Task 4 upgrades file_picker 8.3.7 -> 13.6.3 on all three platforms and removes both strings; the TestFlight upload is the test.
- **What it decides**: how the app drops the camera and photo-library purpose strings it does not need.
- **Evidence** (2026-12-13): the app uses file_picker 8.3.7 for YAML export (`saveFile`), YAML import
  (`pickFiles`) and the CSV export folder (`getDirectoryPath`); no media type is used. The iOS build uses Swift
  Package Manager, and 8.3.7's Package.swift hard-codes `PICKER_MEDIA` and DKImagePickerController (no switch). The
  pub.dev changelog for 12.0.0: "Removed DKImagePickerController / DKPhotoGallery dependency chain." 13.6.3's
  `file_picker_darwin/Package.swift` has no media defines, but its README still has a photo-library picker, so
  Apple may still ask for the strings (UNVERIFIED until an upload). `file_selector` 1.1.0 supports no save location
  on Android or iOS and no directory on iOS. `share_plus` shares files on all three.
- **Options**:
  - a. (Recommendation) Upgrade file_picker 8.3.7 -> 13.6.3 on all three platforms, remove both strings, and let
    TestFlight upload 2 be the test. If Apple raises ITMS-90683 again, restore the strings and come back with b.
    Parity: one package, one code path. About 90-180 min. Pro: smallest change, no new package. Con: five major
    versions; Apple's answer is known only after the upload.
  - b. Replace file_picker with file_selector (import on all three; save location and folder on Windows) plus
    share_plus (export on Android and iOS), and write the CSV export to the app's Documents folder on iOS (visible in
    the Files app; `UIFileSharingEnabled` is already on). Parity: three declared exceptions. About 180-300 min. Pro:
    no photo code at all. Con: two new packages and three platform forks against your parity rule.
  - c. Keep 8.3.7 and the two strings (close F384 as "kept, with reason"). Pro: no work. Con: an App Store reviewer
    can question purpose strings for features the app does not have.
- **Recommendation**: a.

### q36. Build numbers for TestFlight uploads during a sprint
- **Asked**: Sprint 88 Phase 3, 2026-12-13. **Status**: CLOSED.
- **Answer (Harold, 2026-12-14)**: "q36 ... a". Task 1 adds the `build_number` input to `ios.yml`; mid-sprint uploads use <N>.<k>. Numbers changed by q41 = d (2026-12-29): mid-sprint `<N>.0.<k>`, release upload `<N>.1`.
- **What it decides**: how mid-sprint TestFlight uploads get the new build number Apple requires, without spending
  Play versionCodes or blocking the release-cycle iOS step (Phase 8 step 4c, q33 = a).
- **Facts**: the `+N` in pubspec is shared by the iOS build number and the Play versionCode; `ios.yml` has no
  override. Sprint 88 needs two TestFlight uploads before the release. If each takes a new `+N`, the release `+N` is
  already in TestFlight at Phase 8, and step 4c is skipped every cycle (Sprint 87 hit this with 0.26.1 (26)).
  Apple allows a build number of one to three period-separated integers (CFBundleVersion; UNVERIFIED that `flutter
  build ios --build-number` passes a dotted value through -- Task 1 proves it).
- **Options**:
  - a. (Recommendation) Add a `build_number` input to `ios.yml` (Task 1). Mid-sprint uploads use `<N>.<k>` (for
    0.27.0+27: 27.1, 27.2); the release upload at step 4c uses plain `27`. Play versionCodes are not touched. Pro:
    release builds stay on the same number on every store; step 4c always runs. Con: a small workflow change.
  - b. Bump `+N` for each mid-sprint upload. Pro: no workflow change. Con: spends Play versionCodes; step 4c finds the
    release number taken and is skipped.
- **Recommendation**: a.

### q35. F67c: how a time-boxed iOS background run makes progress
- **Asked**: Sprint 88 Phase 3, 2026-12-13. **Status**: CLOSED. Class 1 (changes an accepted ADR).
- **Answer (Harold, 2026-12-14)**: "q35 ... a - to be measured and we may decide later after measure for a couple of sprints". Task 2 builds the one-account round-robin time box and measures it for 7 days on the iPad; ADR-0050 amended; a backlog card reviews the design after a couple of sprints of measurements.
- **What it decides**: what one iOS background run scans, given that iOS gives a background refresh about 30 seconds.
- **Evidence** (2026-12-13): ADR-0050 Exception 1 says each run "scans a time-boxed slice and resumes from the
  existing cursor (ADR-0039)". The code has no such cursor: Gmail's `gmail_history_id` moves only after a whole scan
  completes (`email_scanner.dart:1196-1215`); IMAP has no progress cursor, only the `oldest_no_rule_uid` anchor
  (`email_scanner.dart:2218-2238`). The shared core waits up to 5 min between accounts with a 6-min budget
  (`background_scan_core.dart:302,306`). So a run stopped at 30 s makes no progress today.
- **Options**:
  - a. (Recommendation) One account per run, round-robin, inside a time box (start at 25 s, set from the device
    measurement). A run stopped by the time box records "stopped at time limit" and that account goes first next run.
    Amend ADR-0050 to say this. About +30 min over the card. Pro: no new cursor; uses today's per-account scan
    unchanged; the 7-day window measures whether one account fits. Con: with three accounts, each is scanned every
    third run; a mailbox too big for one run never completes in the background (the 7-day result shows this).
  - b. A new per-folder, per-message checkpoint so a stopped run resumes where it stopped. Pro: progress on any
    mailbox size. Con: new architecture in the scanner shared by all platforms (about +240-480 min); risk to Windows
    and Android scans.
  - c. Measure only: schedule runs, log launches and elapsed time for 7 days, scan nothing; design next sprint. Pro:
    lowest risk. Con: no iPhone background scans this sprint.
- **Recommendation**: a.

### q34. Refresh the Microsoft Store and Google Play listing screenshots
- **Asked**: Sprint 88 Phase 8.3, 2026-12-13 (Harold: "Should we update any of the store listings to have updated
  images?"). **Status**: CLOSED.
- **Answer (Harold, 2026-12-13)**: "q34 a - can't you capture the images from the android emulator?". Done: card
  F386 added to `docs/ALL_SPRINTS_MASTER_PLAN.md` for Sprint 88. On the emulator question: yes. The current Play set
  was itself captured from the `pixel34_updated` AVD (1080 x 2340, Android 34 Google Play image), and those five
  images were accepted by the Play Console on 2026-09-08 (`docs/store-assets/android/ASSET_SPEC.md`). "Harold
  captures" was a Sprint 65 scope choice, not a technical limit. So F386 has Claude capture both sets: the Play set
  from a signed release build on that AVD in Demo Mode; Harold's phone time is not needed.
- **What it decides**: whether, when and by whom the 7 Partner Center and 5 Play phone screenshots are retaken.
- **Evidence** (read 2026-12-13): the Windows set (`docs/store-assets/windows/`, 7 files) was captured from 0.5.7 on
  2026-07-25 (Sprint 50, F-WINSTORE-ASSETS); the Play set (`docs/store-assets/android/phone_01`-`05`) on 2026-09-08
  (Sprint 66). The 0.26.1 dev build (live capture 2026-12-13, between 14:10 and 14:17) opens on the cross-account "Review No Rule Items"
  screen with Account, Folder and Sort chips, a version label and a different app bar icon set; none of the Windows
  images show it. Since the Play set: suspicious-email signals on Review No Rule Items, the rule pop-up, and the
  "Create rule" page removed (Issue #568), so `phone_03_review_no_rule.png` shows a screen that no longer looks like
  that. The app follows the system theme (`main.dart:708`); the old sets are light theme. No open backlog card covers
  this. Listing images change without a new package in both stores (Sprint 50 was a listing-only update).
- **Options**:
  - a. (Recommendation) New card F386 "Refresh store listing screenshots" in Sprint 88: Claude captures the 7 Windows
    images from a prod-mode build in Demo Mode, light theme, 1920x1080 (no `[DEV]`, no real mail; prod data is backed
    up and restored around it); Harold captures the Play phone images in Demo Mode on the S24+ and Claude pulls them
    over MTP; Claude checks each against the store size rules and the iPhone set is left to F67d. About 60-90 min
    for Claude plus about 15 min of Harold's phone time. Pro: listings match the app testers install. Con: one more
    card in Sprint 88.
  - b. Same as a, but the Windows set only, now in Phase 8 before scope selection; Play later. Pro: the most stale set
    is fixed first. Con: Phase 8 work outside a sprint card and clock.
  - c. Backlog only (F386 at a low priority). Pro: no Sprint 88 cost. Con: both listings keep showing an older app.
- **Recommendation**: a.

### q33. Add an iOS release to Phase 8, beside the Microsoft Store and Google Play releases
- **Asked**: Sprint 88 Phase 8.3, 2026-12-13 (Harold: "Should we add an ios release to the google play and microsoft
  store release in this and future sprints?"). **Status**: CLOSED.
- **Answer (Harold, 2026-12-13)**: "q33 a". Done in the same commit as the q32 = b doc edits:
  `SPRINT_EXECUTION_WORKFLOW.md` Phase 8 step 4c and "Platform scope", `SPRINT_CHECKLIST.md` 8.3c. First run: the
  Sprint 88 cycle; 0.26.1 is skipped.
- **What it decides**: whether every release cycle also ships the release version to iPhone/iPad testers, and when
  App Store submission joins the cycle.
- **Facts** (read 2026-12-13): `.github/workflows/ios.yml` job "iOS signed build and TestFlight upload" runs from
  `gh workflow run ios.yml --ref <branch> -f testflight=true` (last success 16 min, 2026-12-09; no Mac needed).
  TestFlight already holds 0.26.1 (26), built from before `main` 3d43d272: 5 later commits change app code. Apple
  needs a new build number for each upload of the same version, and the `+N` build number is shared with the Play
  versionCode; the workflow has no build-number override, so a 0.26.1 upload from `main` needs `+27` on `main`. A
  public App Store release needs F67d first (privacy manifest, App Privacy answers, listing and iPhone screenshots,
  App Review; ~150-240 min plus review time), which is not started.
- **Options**:
  - a. (Recommendation) Add Phase 8 step "iOS TestFlight upload from `main`" from the Sprint 88 cycle on: one command,
    about 16 min of CI, then Harold installs it on the iPad. Skip 0.26.1 (TestFlight already has a 0.26.1 build).
    App Store submission joins the step when F67d is done; select F67d into a sprint to get there. Pro: iOS testers
    get the same version as the other stores every cycle, at almost no cost. Con: TestFlight only, no public users
    until F67d.
  - b. Same as a, and also upload 0.26.1 now: needs `+27` on `main` (a commit Harold merges to `main`), or a new
    build-number input in `ios.yml` (a code change that reaches `develop` only with the Sprint 88 PR). Pro: iPad gets
    the exact store code now. Con: an extra `main` merge for 5 commits of fixes.
  - c. No change: TestFlight uploads stay inside sprints when a card needs one; Phase 8 adds iOS only when F67d is
    done. Pro: no process change. Con: the iPad build drifts behind the store versions.
- **Recommendation**: a. If chosen, the Phase 8 doc edits for q32 = b include this step in the same commit.

### q32. Phase 8 docs: make "PR merged to develop and main. Run Phase 8." a complete prompt
- **Asked**: Sprint 88 Phase 8.3, 2026-12-13 (Harold asked for the shortest effective post-merge prompt). **Status**: CLOSED.
- **Answer (Harold, 2026-12-13)**: "q32. b". Doc edits to be made in one commit with the q33 answer (both change Phase 8).
- **What it decides**: whether the Phase 8 docs absorb what the post-merge prompt has had to say by hand, and how many
  items the pass-1 slate shows.
- **Gaps found** (read 2026-12-12/13): `SPRINT_EXECUTION_WORKFLOW.md` Phase 8 "Platform scope" says the Google Play
  track "is NOT part of this cycle today" (Play has shipped every cycle since Sprint 66); the slate is shown at pass 2
  in the docs, but Harold reads it during the releases (end of pass 1); no doc places the recommendation; the
  item count is all open items (`BACKLOG_REFINEMENT.md` 1.6), while the last two slates showed the next 20 on request.
- **Options**:
  - a. (Recommendation) Edit the docs (about 20-30 min, docs only, +0 test time): Phase 8 gains step 8.3b Google Play
    release (`GOOGLE_PLAY_RELEASE_PROCESS.md`, after the MSIX build, never in parallel); pass 1 ends by presenting the
    slate, recommendation first; pass 2 is selection only; the checklist and the backlog-refinement skill match; the
    slate shows the next 20 active items plus every HOLD line (rest on request), replacing the all-items rule. The
    prompt becomes "PR merged to develop and main. Run Phase 8." Pro: a 10-word prompt; the docs match what is done.
    Con: the next-20 limit reverses the 2026-11-23 all-items rule.
  - b. Same as a, but keep the all-items slate (several messages). Pro: nothing hidden. Con: a slate of about 78
    cards to read while releasing.
  - c. No doc change; use the 41-word prompt. Pro: no work. Con: the Play gap stays in the docs.
- **Recommendation**: a.

### q31. CodeQL: keep it on PRs to develop, turn it off on PRs to main
- **Asked**: Sprint 87 Phase 8, 2026-12-12 (Harold's question after PR #590 merged). **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "q31. a after sprint close is complete and before backlog refinement".
- **Applied 2026-12-12 (Sprint 87 Phase 8)**: `.github/workflows/codeql.yml` (aa2379cb; PR and push to develop,
  weekly, workflow_dispatch; actions, c-cpp, javascript-typescript, python; build mode none; codeql-action v4, as
  default setup ran in 49057925939). Default setup set to `not-configured`. New ruleset 29394931 "Main Rules (no
  code scanning)" on main (deletion, non-fast-forward, same bypass actors); ruleset 15061270 now targets the default
  branch and develop only (backup of its earlier form in the session scratchpad). **Not yet proved**: a
  workflow_dispatch run is refused until the file is on the default branch (HTTP 404), so the first run is the
  Sprint 88 draft PR into develop (pull_request runs on drafts). Check at Sprint 88 Phase 3.3.1: four Analyze jobs
  pass and upload, and the CodeQL ruleset check passes. Until Sprint 88 merges, develop has no scheduled scan.
  **Proved 2026-12-13 (Sprint 88 Phase 3.3.1)**: the first `codeql.yml` run on draft PR #611, run 49213179250, completed
  success: Analyze actions, c-cpp, javascript-typescript and python all success; the "CodeQL" PR check passed.
- **What it decides**: how CodeQL is limited so it runs on PRs into develop but not on PRs into main.
- **Facts (read 2026-12-12)**:
  - CodeQL is GitHub "default setup" (repo setting, configured 2026-12-09; no workflow file). It ran on PR #590
    (to develop) and PR #602 (develop to main): 4 language jobs plus the CodeQL check on each.
  - GitHub docs (https://docs.github.com/en/code-security/concepts/code-scanning/setup-types): default setup scans
    "On each push to the repository's default branch, or any protected branch" and on "a pull request based against
    the repository's default branch, or any protected branch". main and develop are both protected. Its only
    settings are languages, query suite and threat models; for anything else "you should instead configure
    advanced setup".
  - Ruleset "PR Rules (All Branches)" targets the default branch, main and develop, and has a `code_scanning` rule
    (CodeQL, alerts errors, security high or higher). The docs do not say what that rule does to a PR on which
    CodeQL never runs (UNVERIFIED; it may block or wait).
- **Options**:
  - a. (Recommendation) Switch to advanced setup: a `.github/workflows/codeql.yml` with `pull_request: branches:
    [develop]`, `push: branches: [develop]` and the weekly schedule, same languages and query suite; turn default
    setup off; move main out of the `code_scanning` rule (split the ruleset, so main keeps deletion and
    non-fast-forward). About 30-45 min; Claude writes the workflow, the two settings changes are Harold's or done
    by Claude on his yes. Pro: does exactly what was asked; main's PR only re-scanned code develop already scanned.
    Con: one more workflow file to keep current (action versions, F378).
  - b. Same as a, but keep the scan on push to main (only the PR scan is off). Pro: the release commit is still
    scanned once. Con: a scan of code develop already scanned.
  - c. Leave it as is. Pro: no work. Con: every develop-to-main PR waits about 1 minute for a duplicate scan.
- **Recommendation**: a.

### q30. Sprint 87 retrospective: Claude's Category 13 and 14 candidates
- **Asked**: Sprint 87 Phase 7.5, 2026-12-12. **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "a". Option a: F381-F385 added to `docs/ALL_SPRINTS_MASTER_PLAN.md`.
- **What it decides**: whether these items, seen during Sprint 87 and not on the backlog, become backlog cards.
  Harold answered "none" for Categories 13 and 14, so they are asked here, not added.
- **Items** (none in `docs/ALL_SPRINTS_MASTER_PLAN.md` today, checked 2026-12-12; iOS background scanning is already
  F67c, so it is not listed):
  1. Settings "Pin Google OAuth certificates" text speaks only of Android (seen on the iPad, MV-4).
  2. The default Gmail folder list includes "Unwanted". A new Gmail account does not have it, so its first scan
     shows "Folder not found: Unwanted" (honest, `settings_store.dart:163`, but noisy for a new user).
  3. iOS notifications: the iPhone build has no notification code (MV-4 step 8).
  4. Replace `file_picker` on iOS: it forces the camera and photo library purpose strings (q22, ITMS-90683).
  5. Xcode 27 SDK before April 2027. UNVERIFIED: based on Apple's yearly pattern (new SDK required each April); to
     be confirmed on Apple's "Upcoming requirements" page before the card is sized.
- **Options**:
  - a. (Recommendation) Add all five as backlog cards (about 20 min, 1 file). Pro: nothing seen is lost. Con: five
    more cards to rank in refinement.
  - b. Add only the ones you name (answer like "q30. b 1 3"). Pro: a shorter backlog. Con: the others are dropped.
  - f. Add none.
- **Recommendation**: a.

### q29. 7.7.1 finding: the root Gradle file hard-codes compileSdk 36 for library modules
- **Asked**: Sprint 87 Phase 7.7.1, 2026-12-12 13:05. **Status**: ANSWERED 2026-12-12.
- **What it decides**: whether to make the library-module compileSdk follow the app's value now or later.
- **What the user sees**: nothing today. Both values are 36.
- **Evidence**: code-reviewer L-3. `mobile-app/android/build.gradle.kts` sets `val appCompileSdk = 36` and its
  comment calls it "the app's compileSdk", but the app reads `flutter.compileSdkVersion`. A Flutter upgrade that
  raises the app's value would leave the library override at 36 without warning.
- **Options**:
  1. Backlog card: read the value from `project(":app")`'s android extension, verified by a release AAB build in
     the sprint that does it. (Recommendation) Pro: the change is tested by a real Android build. Con: the drift
     risk stays until then (low: Flutter upgrades are planned work).
  2. Fix now. Pro: closes it this sprint. Con: a Gradle change after Manual Validation with no Android build or
     device check left in the sprint.
  3. Correct only the comment now (say it must match `flutter.compileSdkVersion`), plus option 1. Pro: no false
     comment meanwhile. Con: none beyond a doc line.
- **Recommendation**: 3.
- **Answer (Harold, 2026-12-12)**: "q29 3". Option 3: the comment in `mobile-app/android/build.gradle.kts` is corrected (Sprint 87 Task 19), plus the option 1 backlog card.

### q28. 7.7.1 finding: a failed Agent launch can close another launch's clock segment (same task)
- **Asked**: Sprint 87 Phase 7.7.1, 2026-12-12 13:05. **Status**: ANSWERED 2026-12-12.
- **What it decides**: whether to fix a task-clock accuracy gap now or later.
- **What the user sees**: nothing in the app. Only the minutes a task records can be short.
- **Evidence**: silent-failure-hunter L5. `.claude/hooks/task-clock-gate.py:266-276` and `306-310`: on
  `PostToolUseFailure` the hook closes the NEWEST pending segment of the task. With two agents launched for the SAME
  task at once, one launch's failure can close the other launch's segment before its PostToolUse arrives, and that
  agent's minutes are under-recorded. Another task's segment is never touched.
- **Options**:
  1. Backlog card: match the segment by the launch's tool_use_id (both events carry it), with a hook test case.
     (Recommendation) Pro: an exact fix, tested. Con: the gap stays until then; it needs two parallel launches of
     one task plus a failed launch.
  2. Fix now. Pro: closes it. Con: hook change after Manual Validation; it needs the hook suite plus a new case.
  3. Not applicable: parallel launches of one task are rare. Pro: no work. Con: the time record can be wrong.
- **Recommendation**: 1.
- **Answer (Harold, 2026-12-12)**: "q28. 1". Option 1: backlog card in `docs/ALL_SPRINTS_MASTER_PLAN.md`.

### q27. 7.7.1 finding: after a greeting timeout the adapter keeps the dead IMAP client
- **Asked**: Sprint 87 Phase 7.7.1, 2026-12-12 13:05. **Status**: ANSWERED 2026-12-12.
- **What it decides**: whether a provider IMAP account that stalls on its greeting keeps retrying the connect on
  every later operation of the scan, or stops after the first failure.
- **What the user sees**: against a server that accepts the connection and never greets, each later operation in
  the same scan waits up to 40 s (connect plus greeting) before it fails; a message-id lookup returns no match.
- **Evidence**: silent-failure-hunter L3. `generic_imap_adapter.dart:433-435` sets `_imapClient` before the connect,
  so a greeting failure leaves it set; `_checkAndReconnect` then retries before each operation. The code-reviewer
  found the same and called it consistent: a TCP connect timeout leaves the client set too, and the retry is how a
  scan recovers from a short network drop. The LOGIN-failure branch discards the client (to stop repeated wrong
  password attempts), which is a different reason.
- **Options**:
  1. Not applicable: keep the retry, as for a TCP timeout (the greeting stall is now bounded at 20 s, F371).
     (Recommendation) Pro: a short stall can recover inside the scan; same behavior as the sibling. Con: a server
     that never greets costs up to 40 s per operation until the scan ends.
  2. Discard the client on a greeting failure (mirror the LOGIN branch). Pro: the scan fails fast. Con: also stops
     recovery from a single stall; makes greeting and TCP timeouts behave differently.
  3. Backlog card: limit reconnect attempts per scan for both timeout kinds. Pro: fixes the cost for both. Con:
     a design change for a later sprint.
- **Recommendation**: 1.
- **Answer (Harold, 2026-12-12)**: "q27. 1". Option 1: not applicable, the retry is kept (also kept for the new greeting-stall exception, which is not session-fatal).

### q26. 7.7.1 finding: a greeting stall tells the user to check their internet connection
- **Asked**: Sprint 87 Phase 7.7.1, 2026-12-12 13:05. **Status**: ANSWERED 2026-12-12.
- **What it decides**: whether the message for a server that connects but never greets changes now or later.
- **What the user sees**: "Unable to connect to the email server. Please check your internet connection and try
  again." That is also the text for a connect timeout. For a greeting stall the user's internet is fine.
- **Evidence**: silent-failure-hunter L1. `generic_imap_adapter.dart:276-277` maps every `TimeoutException` and
  `SocketException` to `ConnectionException('Network connection failed: ...')`; `util/error_messages.dart:66-67`
  turns that into the text above. The CHANGELOG line for F371 (Issue #596) promised "the same connection-failure
  message as a connect timeout", so the text matches what was approved; the diagnostic log says `phase=greeting`.
- **Options**:
  1. Backlog card: a separate message for a greeting stall ("The email server accepted the connection but did not
     respond. Try again later."), carried as a typed exception so the F347 diagnostic line still records the phase.
     (Recommendation) Pro: honest text, done with the diagnostic contract in view. Con: the generic text stays for
     one more release.
  2. Fix now. Pro: in this release. Con: touches the F347 diagnostic path after Manual Validation.
  3. Not applicable: keep the approved F371 behavior. Pro: no work. Con: the text can mislead.
- **Recommendation**: 1.
- **Answer (Harold, 2026-12-12)**: "q26 2". Option 2, fixed now: `ImapGreetingStallException` (provider path), message "The email server accepted the connection but did not respond. Try again later."; the F347 line still says `phase=greeting`. Sprint 87 Task 19.

### q25. 7.7.1 finding: the Play bundle check fails on two permissions Google does not restrict
- **Asked**: Sprint 87 Phase 7.7.1, 2026-12-12 13:05. **Status**: ANSWERED 2026-12-12.
- **What it decides**: whether the release gate keeps failing a bundle that requests `SCHEDULE_EXACT_ALARM` or
  `CALL_PHONE`.
- **What the user sees**: nothing today. The app requests neither. A plugin upgrade that adds one would stop the
  release build with "[FAIL] ... restricted permission".
- **Evidence**: code-reviewer M-3, checked by a page fetch on 2026-12-12.
  - Play Console Help 10208820 ("Use of SMS or Call Log permission groups"): the Call Log permissions it names are
    `PROCESS_OUTGOING_CALLS`, `READ_CALL_LOG`, `WRITE_CALL_LOG`. `CALL_PHONE` appears once: "The Dial Intent doesn't
    require the `CALL_PHONE` permission." VERIFIED: `CALL_PHONE` is not in that group.
  - Play Console Help 9888170: `USE_EXACT_ALARM` "is a restricted permission"; `SCHEDULE_EXACT_ALARM` is offered as
    the alternative whose "access must be granted by the user". UNVERIFIED verbatim: the fetch returned that part of
    the page only as a summary (the page is longer than the fetch limit). Reading the page in a browser settles it.
  - `verify-aab-play-requirements.py` `RESTRICTED_GROUPS` lists `SCHEDULE_EXACT_ALARM` under "exact alarm" and
    `CALL_PHONE` under "call log" (F367, Sprint 87 Task 4, approved list).
- **Options**:
  1. Remove `CALL_PHONE` now (verified). Change `SCHEDULE_EXACT_ALARM` to a WARN line (the build continues);
     `USE_EXACT_ALARM` stays a FAIL (already listed). (Recommendation) Pro: the gate matches the verified
     policy; an exact-alarm request is still visible. Con: relies on the summary for the exact-alarm split.
  2. Remove both now. Pro: matches the reviewer's reading. Con: the exact-alarm part is not verified verbatim.
  3. Keep both (stricter than Play). Pro: no change; a human looks at any such permission. Con: can block a
     compliant release and teach people to bypass the gate.
  4. Backlog: decide after you read page 9888170. Pro: the decision rests on the page itself. Con: the gate stays
     as is meanwhile.
- **Recommendation**: 1.
- **Answer (Harold, 2026-12-12)**: "q25. 1". Option 1: `CALL_PHONE` removed from the call-log group; `SCHEDULE_EXACT_ALARM` is a [WARN] line; `USE_EXACT_ALARM` stays a FAIL. Sprint 87 Task 19.

### q24. Safe-sender and rule confirmations queue up and keep showing on later screens
- **Asked**: Sprint 87 Phase 5.3 (MV-4, iPad), 2026-12-11 16:51. **Status**: CLOSED.
- **What it decides**: whether a burst of Results actions keeps showing its confirmations for minutes afterwards.
- **What the user sees**: Harold added about 120 safe senders from the AOL Results screen (IMG_0022: "121 of 122
  addressed"). On the Select Email Provider, Gmail Sign In Method and Gmail Account Setup screens (IMG_0023-0025,
  4:38 pm) the bottom bar still showed older confirmations, one after another ("Added gitlab@mg.gitlab.com ...",
  "nco.district@mvnu.edu ...", "googlenest@nest.com ..."). The record of every action (F231 session list) is kept.
- **Evidence**: `results_display_screen.dart:2644` calls `ScaffoldMessenger.of(context).showSnackBar` with a 5 s
  duration (8 s on failure) and no `hideCurrentSnackBar` first. Flutter's `showSnackBar` adds to a queue when one
  is already showing, so about 120 confirmations take about 10 minutes to drain, on whatever screen is open. The
  comment at :2648-2651 (and :373-379) says each new action REPLACES the current SnackBar; that is the reverse of
  the behavior (mechanism comment wrong, CLAUDE.md IMP-2 class). Shared code: Windows and Android behave the same.
  Pre-existing since F231 (Sprint 72), not added this sprint.
- **Options**:
  1. Call `hideCurrentSnackBar()` before each confirmation, so only the latest shows, and correct both comments;
     add a widget test that two quick actions leave one SnackBar. One code file. The full list stays in the F231
     session-activity view. (Recommendation) Pro: small, matches what the comment intended. Con: during a burst
     only the last confirmation is readable (already true in practice, and the list keeps all of them).
  2. Option 1 plus `clearSnackBars()` when leaving the Results screen. Pro: nothing follows the user to another
     screen even for the last 5 s. Con: one more change in navigation code.
  3. Backlog card for a later sprint. Pro: no change now. Con: the behavior stays on all platforms.
- **Recommendation**: 1, done now as a Phase 5.3 fix task (one code file, under the size limit).
- **Answer (Harold, 2026-12-11)**: "q24  1". Option 1: Sprint 87 Task 17.

### q23. A new Gmail (IMAP) account's first scan uses the Google Sign-In folder list ("Folder not found: SPAM")
- **Asked**: Sprint 87 Phase 5.3 (MV-4, iPad), 2026-12-11 16:51. **Status**: CLOSED.
- **What it decides**: whether a newly added Gmail App Password (IMAP) account scans its Spam folder on its first
  scan, and whether the Manual Scan screen shows the right folder list for it.
- **What the user sees**: Gmail added by App Password (IMG_0025 "Platform: Gmail (IMAP) (gmail-imap)"). The Manual
  Scan screen shows "Folders: INBOX, SPAM, Unwanted" (IMG_0026). The first scan shows the chip "Folder not found:
  SPAM" (IMG_0027) and so did not scan Gmail's spam folder. The next scan (Scan History, IMG_0030) used INBOX,
  Gmail/Spam, Unwanted.
- **Evidence (mechanism from source; the iPad database was not read)**: the IMAP account id is the bare email
  (`account_setup_screen.dart:641`). The scan screen resolves folders with `getEffectiveFolders`
  (`scan_progress_screen.dart:1172`) BEFORE `startScan` creates the `accounts` row that stores `gmail-imap`
  (`email_scan_provider.dart:520`, `:950`). With no row, `_providerDefaultsFor` falls back to `inferPlatformId`
  (`settings_store.dart:223-224`), which maps any `@gmail.` address to `gmail`, the API adapter, whose default
  list holds the API label `SPAM` (`settings_store.dart:162-163`), not the IMAP `[Gmail]/Spam` (`:129-132`). The
  Manual Scan screen display uses `providerDefaultFolders`, the heuristic only (`:232-235`), so it shows `SPAM` for
  this account even after the row exists. Shared code: Windows and Android behave the same for a new Gmail IMAP
  account. Pre-existing (F202, Sprint 74), not added this sprint. The scan reports the skip (chip), so it is not
  silent.
- **Options**:
  1. Write the `accounts` row with the platform id when the account is saved (in `_finishAccountAdded`), and make
     the Manual Scan display read the stored platform; add a test that a new `gmail-imap` account with a bare
     `@gmail.com` id resolves `[Gmail]/Spam` before its first scan. About 2-3 code files. (Recommendation) Pro:
     fixes the first scan and the display at the cause. Con: touches account setup, a shared path.
  2. Only change `inferPlatformId` to prefer `gmail-imap` when saved IMAP credentials exist for the id. Pro: one
     file. Con: a heuristic on a heuristic; the display path has no credential lookup.
  3. Backlog card for Sprint 88 with the evidence above. Pro: no change during MV. Con: every new Gmail IMAP user
     misses Spam on the first scan until then.
- **Recommendation**: 1, as a Phase 5.3 fix task; it changes when the `accounts` row is written (a development
  decision), so it waits for your answer.
- **Answer (Harold, 2026-12-11)**: "q23. 1". Option 1: Sprint 87 Task 16. Added scope from IMG_0051-0052 (Google
  Sign-In replaced the App Password account for the same address): the stored platform is also updated on replace.

### q22. Apple flagged TestFlight build 25 for missing camera and photo library purpose strings: how to fix
- **Asked**: Sprint 87 Phase 5.3, 2026-12-09 10:18. **Status**: CLOSED.
- **What it decides**: how Task 12 gets a TestFlight build Apple accepts. Adding an iPhone usage-description key
  needs Harold's approval (q20 gate, `test/policy/platform_permissions_test.dart`, allowed set empty today).
- **Evidence**: App Store Connect email, 2026-12-09 08:41, build 0.26.1 (25): "Please correct the following issues
  and upload a new binary": ITMS-90683 missing `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription`
  ("If you're using external libraries or SDKs, they may reference APIs that require a purpose string. While your
  app might not use these APIs, a purpose string is still required."). Listed as not required: ITMS-90683
  `NSLocationWhenInUseUsageDescription`, and ITMS-90725 (iOS 27 SDK from April 2027). Source of camera and photos:
  `file_picker` 8.3.7. Its `Package.swift:28` always defines `PICKER_MEDIA`, and the app builds plugins through Swift
  Package Manager (no Podfile), so the CocoaPods `PICKER_MEDIA=false` switch does not apply. The app calls only
  `FileType.any`, `FileType.custom`, save and `getDirectoryPath` (`yaml_import_export_screen.dart`,
  `settings_screen.dart:1564`), which all take the document picker (`FilePickerPlugin.m:120-160`). So the media
  picker code is never run and the strings would never be shown. The location source was not looked up. The re-upload
  also needs a build number above 25 (pubspec `0.26.1+25`).
- **Options**:
  1. Add `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` to `ios/Runner/Info.plist` with plain
     strings ("MyEmailSpamFilter does not use the camera. This entry is required because a file-picker component
     in the app contains camera code."; the same for the photo library), add both keys to the allowed set in
     `platform_permissions_test.dart`, raise the build to `0.26.1+26`, and re-run the TestFlight job
     (Recommendation). Pro: build today; MV-4 can start; no code change. Con: two declared permissions the app never
     asks for; App Review for a public release might question the wording (unverified; internal TestFlight builds
     are not reviewed).
  2. Option 1 plus `NSLocationWhenInUseUsageDescription`. Pro: clears the location warning before it becomes
     required. Con: a third unused permission; Apple says it is not required now.
  3. Replace `file_picker` on iOS with a document-only picker or the share sheet, so the camera and photo code is
     not in the app. Backlog card; MV-4 waits for it. Pro: no unused permission. Con: code change in import, export
     and folder pick; TestFlight stays blocked this sprint.
  4. Fork `file_picker` to drop `PICKER_MEDIA` from its `Package.swift`. Pro: no unused permission, small change.
     Con: a fork to keep current with each upgrade.
- **Recommendation**: 1, with option 3 as a backlog card for before a public App Store release.
- **Answer (Harold, 2026-12-10)**: "q22. 1"
- **Done** (2026-12-10 13:36, Task 12): both keys and strings added to `ios/Runner/Info.plist`, both keys added to
  `allowedIosUsageDescriptionKeys` in `test/policy/platform_permissions_test.dart` (its header names the reason),
  pubspec `0.26.1+25` -> `0.26.1+26`, `flutter test test/policy` 207 passed, new signed TestFlight run dispatched.
  The option 3 backlog card is recorded for Phase 7 (master plan backlog).

### q21. MV-2 F346 stop line not observed in 7 days of Fold logs: how to close MV-2
- **Asked**: Sprint 87 Phase 5.3, 2026-12-06. **Status**: CLOSED.
- **What it decides**: whether MV-2 (carried from Sprint 86) closes with F347 confirmed and F346 still unseen, or
  stays open until the phone records a stop.
- **Evidence**: the 2026-12-06 pull (8 logs, 2026-11-29 to 12-05, 0.26.0 from 2026-11-30 19:24) has two F347
  `phase=tcp+tls` lines (12-03 16:31, 12-05 18:09) and no F346 line. There are 0 `[worker/android]` stop lines,
  so Android never stopped a background scan in that window. The F346 line is written only in the stop handler
  (`android_background_scan_worker.dart` `readState`, about line 148), so no stop means no line. That is not a
  defect. The unit tests for the line passed in Sprint 86.
- **Options**:
  1. Close MV-2: F347 validated, F346 validated by unit tests only. Record a standing check: every later Fold pull
     greps for `powerSave=`, and the first stop line found is checked then (Recommendation). Pro: MV is not held by
     an event nobody controls. Con: the field proof of F346 comes later, outside this sprint.
  2. Keep MV-2 open in Sprint 87 and pull again before the retrospective. Pro: one more chance in the field. Con: a
     stop has not happened in 7 days, so a few more days probably add nothing, and the sprint waits.
  3. Try to cause a stop: turn on Power saving on the Fold during a background scan, then pull. UNVERIFIED that
     Power saving makes Android stop the worker; it may only delay the next run. Pro: could give the line today.
     Con: may prove nothing and costs a test round.
- **Recommendation**: 1.
- **Answer (Harold, 2026-12-09)**: "q21. a" (read as option 1, the first option). Done: MV-2 closed in
  `SPRINT_87_PLAN.md`; F347 validated on the Fold, F346 by unit tests; the standing `powerSave=` check runs on every
  later Fold pull.

### q20. F367 parity gates: Windows MSIX capabilities and iPhone usage descriptions
- **Asked**: Sprint 87 Phase 3 (plan approval), 2026-11-30. **Status**: CLOSED.
- **What it decides**: whether Task 4 (F367) also gets the Windows and iPhone versions of "a new permission cannot
  ship without notice", as Harold's parity rule asks (Windows app, Android app and iPhone app the same unless a
  platform cannot). This is sprint scope (+15-30 min).
- **Evidence**: F367 gates the Android bundle only. No test pins the Windows MSIX capabilities
  (`mobile-app/pubspec.yaml:160`: `internetClient, internetClientServer, privateNetworkClientServer`), so a restricted
  capability added there ships unnoticed. The iPhone `ios/Runner/Info.plist` has no `NS*UsageDescription` key today
  and no test that would notice one.
- **Options**:
  1. Add both (Recommendation): one policy test, `test/policy/platform_permissions_test.dart`. The MSIX capabilities
     must equal today's three, and Info.plist may hold no usage-description key outside an allowed set (empty
     today). Pro: the same protection on all three platforms, and it runs in CI. Con: +15-30 min; a deliberate new
     permission needs a one-line test edit.
  2. Android only, as the card is written. Pro: smallest change. Con: Windows and iPhone are left without the gate,
     against the parity rule.
  3. Backlog card for the Windows and iPhone gates. Pro: keeps this sprint as selected. Con: the gap stays open.
- **Recommendation**: 1.
- **Answer (Harold, 2026-11-30)**: "q20. 1". Task 4 adds `test/policy/platform_permissions_test.dart`.

### q19. Add F304 (iPhone signing and the first TestFlight build) to Sprint 87
- **Asked**: Sprint 87 Phase 3 (plan approval), 2026-11-30. **Status**: CLOSED.
- **What it decides**: sprint scope. F67a (Task 10) sets up the Apple account, the iOS OAuth client, the API key and
  the six GitHub secrets, but nothing in the selected scope USES them. F304 (Priority 4, card #510) is the job that
  signs the build and uploads it to TestFlight; F67b's device check (#523) waits on that build.
- **Evidence**: Harold, 2026-11-30: "I believe I am all set with the Apple Developer enrollment". The unsigned
  `macos-26` compile job already works (run 40012148625; last `ios.yml` run 42916648939 on 2026-11-10, success).
- **Options**:
  1. Add F304, to start only after Task 10 R-1 confirms the enrollment (Recommendation): +90-180 min plus a 120 min
     time-boxed signing setup. Pro: the first TestFlight build, and so the iPhone device check, comes a sprint
     earlier; the secrets are proved the same sprint they are made. Con: the sprint grows by about a third; signing
     setup is discovery work.
  2. Keep F304 for Sprint 88. Pro: Sprint 87 stays as selected. Con: the secrets stay unproven for a sprint, and the
     iPhone build waits another cycle.
  3. Add F304 and the F67b device check. Pro: the fastest path to an iPhone running the app. Con: +180-300 min more,
     and the device check needs a TestFlight build that may not exist in time.
- **Recommendation**: 1.
- **Answer (Harold, 2026-11-30)**: "q19. 3". F304 (Task 12, #510) and the F67b device check (Task 13, #523) added to Sprint 87.

### q18. 0.26.0 upload status: what has been uploaded to Partner Center and the Play Console
- **Asked**: Sprint 87 Phase 3 (plan approval), 2026-11-30. **Status**: CLOSED.
- **What it decides**: what the 3.7.0b version-bump commit records ("Last uploaded to Play" moves to 0.26.0,
  versionCode 24, only if the bundle was uploaded), and when the carried Fold check of 0.26.0 can run (after the
  closed-test release).
- **Evidence**: both packages were built and verified 2026-11-29 and handed over with full paths; no upload has been
  reported. Claude cannot open Partner Center or the Play Console.
- **Options**:
  1. Both uploaded and submitted. 2. MSIX only. 3. AAB only. 4. Neither yet.
- **Recommendation**: none (a fact only Harold has).
- **Answer (Harold, 2026-11-30)**: "q18. 1". Both uploaded and submitted; "Last uploaded to Play" moves to 0.26.0 (versionCode 24) at 3.7.0b.

### q17. Provider IMAP greeting with no timeout (7.7.1 L8): backlog card, now, or leave
- **Asked**: Sprint 86 Phase 7.7.1, 2026-11-25. **Status**: CLOSED.
- **What it decides**: whether the AOL, Gmail (IMAP), Yahoo and iCloud connect gets a time limit on the server
  greeting. This changes how those connections behave, so it is a development decision.
- **Evidence (enough_mail 2.1.7, pub cache, read 2026-11-25)**: `connectToServer` returns `_greetingsCompleter.future`
  with no timeout (`client_base.dart:117-121`), and `onConnectionError` (`imap_client.dart:331-336`) never completes
  it. So a server that accepts the connection and never greets, or closes during the greeting, leaves the connect
  waiting with no exception and no F347 line. This predates Sprint 86. The adapter comment now states it
  (`generic_imap_adapter.dart`, Sprint 86 7.7.1 L8). What the user sees today: a scan that waits on that account
  until the scan's own limits end it. No such stall is known in the Fold logs.
- **Options**:
  1. Backlog card F371 (Recommendation): add `.timeout(20 s)` on the greeting wait in the adapter, map it like the
     connect timeout, and an F347 phase `greeting`. About 45-60 min with a test server that never greets. Pro:
     planned and tested like any connect change. Con: the gap stays until it runs.
  2. Fix in Sprint 86 now. Pro: closed in 0.26.0. Con: a behavior change to every provider connect after Manual
     Validation, so Phase 5 would run again.
  3. Leave it (the comment documents it). Pro: no work. Con: a stall stays silent.
- **Recommendation**: 1.
- **Answer (Harold, 2026-11-28)**: "q17. a". Read as the first option, 1: backlog card F371 added to
  `docs/ALL_SPRINTS_MASTER_PLAN.md`.

### q15. F349 Task Scheduler test timeouts: fix in Sprint 86 or keep in the backlog
- **Asked**: Sprint 86 Phase 7, 2026-11-25 00:31, after the full suite at 0a2c3235. **Status**: CLOSED.
- **What it decides**: whether the known F349 test timeouts (backlog Priority 44) are fixed in this sprint, which is
  a sprint-scope decision. No Sprint 86 commit touches the service or its test.
- **Evidence**: full suite 3,699 pass, 15 skipped, 3 fail; all 3 are `windows_task_scheduler_service_test`
  "when task does not exist" tests timing out at 30 s. Run alone, 1 still fails (new; F349 said they pass alone).
  After the 2026-11-23 reboot a missing-task `Get-ScheduledTask` still takes 7.9 s with a PowerShell start (bare
  start 2.0 s). Each test deletes, then queries, the legacy name `SpamFilterBackgroundScan_Dev`, which does not
  exist; the real per-account DEV tasks are not touched. CI (ubuntu) does not run these tests, so the PR's CI is
  not affected. What the user sees: nothing; this is the local test suite only.
- **Options**:
  1. Keep in the backlog as F349 (card updated with this evidence). Pro: no scope change; Sprint 86 closes on plan.
     Con: the local full suite stays red by 3 known tests until F349 runs, and each run costs about 90 s waiting.
  2. Fix in Sprint 86 now, timeout only (Recommendation): give the 3 tests a 60 s timeout with the measurement in a
     comment, as the F349 card allows. About 10 min, 1 test file, +0 to CI, +0 to suite time. Pro: the local suite
     is green for the 7.7.5 gate; honest, measured. Con: the cause of the slow query stays unknown (F349 kept open
     for that part).
  3. Fix in Sprint 86 now, seam: replace the real PowerShell query in these tests with the existing test seam.
     About 30-45 min, 1 test file. Pro: the tests become fast and no longer depend on this machine. Con: they no
     longer prove the real query; more work in Phase 7.
- **Recommendation**: 2.
- **Answer (Harold, 2026-11-28)**: "q15. skip for this sprint". Read as option 1: F349 stays in the backlog, not
  fixed in Sprint 86. The F349 card already holds the 2026-11-25 evidence (f8bccdaa).

### q14. Default account set during a session: apply it at once, backlog it, or keep "next start"?
- **Asked**: Sprint 86 Manual Validation, 2026-11-24, after Harold's Store 0.25.0 report (verbatim: "noting repeat of
  bug reported in Dev before rollout - even after default account selected, when going to Settings it pops up screen
  to select account - but it should know which is the default"). **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q14. 1")**: option 1, fix in Sprint 86 as Task 14 (ships in 0.26.0);
  ADR-0052 decision 3 amended.
- **What it decides**: whether a default account set on Select Account is used at once, and when that ships. This
  changes ADR-0052 decision 3 ("At startup, the default seeds `SelectedAccountProvider` once"), so it is an
  architecture and sprint-scope decision.
- **Evidence (code read 2026-11-24)**: `_toggleDefault` saves only the stored default; its comment says "the session
  selection is untouched (it seeds from the default at the next start)" (`account_selection_screen.dart:846-848`).
  Both resolvers check the session selection, then a single account, then show the picker; neither reads the stored
  default (`account_selection_screen.dart:686-719`, `settings_screen.dart:319-366`). So a default set in a session
  has no effect until the app restarts. Sprint 85 MV-1 (a) saw the same pop-up on DEV (2026-11-17) and I classified
  it as "a rehearsal gap, not an F352 defect" (`SPRINT_85_PLAN.md:1200-1205`); that classification missed this case.
  Workaround today: close and restart the app; the default then applies.
- **Options**:
  1. Fix in Sprint 86 as Task 14, ships in 0.26.0 (Recommendation). Both resolvers use the stored default when the
     session has no selection; setting the default also makes it the session selection. ADR-0052 decision 3
     amended. About 30-60 min, 2 code files plus widget tests and a mutation check; a new DEV build and an MV step.
     Pro: the release that goes to the closed test and the Store is fixed. Con: Phase 5 runs again for the change
     (sweep and rehearsal), about 30 min more before the reviews.
  2. Backlog card for Sprint 87 (same fix). Pro: Sprint 86 closes now. Con: 0.26.0 ships with the pop-up.
  3. Keep as designed: the default applies at the next start. Pro: no work. Con: the pop-up you reported stays.

### q10. Sprint 86 version: 0.25.1 or 0.26.0
- **Asked**: 2026-11-23, with the Sprint 86 plan. **Status**: CLOSED.
- **Answer (Harold, 2026-11-24, verbatim: "q7. 1 q8. 1 q9. 2 and track q10. 2")**: option 2, 0.26.0+24 (MINOR). Done at Phase 3.7.0b.
- **What it decides**: the 3.7.0b bump (versionCode 24 either way).
- **Options**:
  1. 0.25.1+24, PATCH (Recommendation). Pro: the sprint adds no new user feature; the user-visible change is the
     removal of a broken page plus log lines. Con: a removed page is a visible change some would call MINOR.
  2. 0.26.0+24, MINOR. Pro: marks the removed page as a visible change. Con: no new capability to justify a MINOR.

### q4. Which EU status was declared in Play Console
- **Asked**: 2026-11-23 19:12 (Sprint 85 cycle, Phase 8.4), after Harold's "I have a EU declared development
  account".
- **Status**: CLOSED.
- **Answer (Harold, 2026-11-23)**: "q4. 2".
- **Done**: `docs/GOOGLE_PLAY_ACCOUNT_SETUP.md` account section and F364 R-5 record NON-TRADER.
- **What it decides**: which trader status the account declared, so F364 checks the right requirements.
- **Options**: 1. Trader. 2. Non-trader. 3. Not sure; send a Play Console > Settings > Developer account screenshot.

## Decisions

### d1. Questions, decisions and improvements live in this register with short ids
- **Harold, 2026-11-23 (verbatim)**: "your memory is good for recent items. Should be in a repository file outside
  of Sprint_??_plan.md as they could cross sprints and some are not related to the plan (improvements, some
  questions and some decisions). Make sure you can get to the questions easily via search (whatever you use) or
  index. But keep the item for me simple (i1, i2... q1, q2.. d1, d2...)"
- **Done**: this file; the Sprint 86 plan's "Open questions" section moved here (q1); F362 R-1 and R-2 changed to
  name this file.

### d2. F363 (task clock: minutes recorded for every task) is in Sprint 86
- **Harold, 2026-11-23 (verbatim)**: "This cannot happen for any task ever again - how do you propose doing it -
  checklist at the end of each task, post start at handoff/send back, post finish at hand back - when the handback
  passe, update... Please figure it out, write a sprint card, add to this sprint as we have been tracking task
  details 20+ sprints and it should never fail for even one task."
- **Done**: card F363 in `docs/ALL_SPRINTS_MASTER_PLAN.md` (Priority 32); listed in `docs/sprints/SPRINT_86_PLAN.md`
  "Start of sprint". The rest of Sprint 86 scope is still selected at Phase 8.4.

### d3. Backlog refinement shows ALL open items with details for all
- **Harold, 2026-11-23 (verbatim)**: "Need to tweek the backlog_refinement.md display for this and all future
  sprints - can you have it include all open backlog items in priority order, group by non-on hold the by on hold,
  then for details, include details for all of the items listed in the first part."
- **Done**: `docs/BACKLOG_REFINEMENT.md` "Backlog Presentation Format" (version 1.6), the backlog-refinement skill,
  `SPRINT_CHECKLIST.md` 1.2 and Phase 1, and `SPRINT_EXECUTION_WORKFLOW.md` Phase 1.2. The index lists every open
  active item, then every HOLD item; details follow for all of them in the same order ("Details", then "ON HOLD
  Details"). Replaces the F293 limit of 20.

### d4. F364 (Google Play policy and Console changes: analysis and compliance cards) is in Sprint 86
- **Harold, 2026-11-23 (verbatim)**: "add to backlog for next sprint: analyze changes to google play store/console
  and their impact on this repository. Follow-up analysis with suggested additions to the backlog to bring the
  repository into compliance https://support.google.com/googleplay/android-developer/answer/18100766"
- **Same message**: "I have a EU declared development account. Make note in the repository".
- **Done**: card F364 in `docs/ALL_SPRINTS_MASTER_PLAN.md` (Priority 30); listed in `docs/sprints/SPRINT_86_PLAN.md`
  "Start of sprint"; EU note in `docs/GOOGLE_PLAY_ACCOUNT_SETUP.md` (account section).

## Improvements

Sprint 85 improvements i1-i8 were decided on 2026-11-21 and are recorded in `docs/sprints/SPRINT_85_RETROSPECTIVE.md`
(their own numbering). From Sprint 86 on, each retrospective improvement gets an `i<n>` entry here.

### i1. Every new gate has an "input empty or missing" test beside its block test
- **Asked**: Sprint 86 Phase 7.5, 2026-11-28. **Status**: CLOSED.
- **Answer (Harold, 2026-11-29)**: "A" (option a). Done: `SPRINT_PLANNING.md` card template DoD line `Empty-input case:`.
- **What it is**: the card template's Definition of Done gains a line for any card that adds or changes a gate
  (hook, close-out check, policy test, script check): `Empty-input case: <test or hook case name>`, a case where the
  input the gate reads is empty, absent or unreadable, and the gate must BLOCK or report "did not run".
- **Source**: 7.7.1 finding class "a gate that passes because it saw nothing" (Claude team, Category 2).
- **What it prevents and/or catches**: a gate that reads green because its input was empty. Sprint 86: M1 (`py -3.14`
  that cannot start lets every hook fail open), M2 (empty card map), M3 (zero card headings), L6 (minutes matched in
  any shape), code M-1 (orphan agent segment).
- **Prevention or control**: prevention (sprint card stage).
- **Extends**: the `SPRINT_PLANNING.md` card template DoD, and CLAUDE.md "Verify the FAILURE path" question 3
  (unhappy input), which names "empty" but is not tied to a card line.
- **Long-term value**: every new gate is tested in the one state that makes it silently useless.
- **Evidence**: RECURRING. Sprint 69 F210 (gate green because nothing matched), Sprint 85 7.7.1 class B ("exit 0 when
  nothing was checked", 8 findings), Sprint 86 7.7.1 (5 findings). Each Sprint 86 finding cost a fix, a test and a
  mutation in Phase 7 (about 15-30 min each) that a card line would have moved into Phase 4.
- **Effort**: about 10 min, 1 file (`SPRINT_PLANNING.md`). Test time added: +0 (a template line; the cases it asks
  for are written with each future card).
- **Options**:
  - a. (Recommendation) Add the DoD line now. 10 min. Pro: prevention at the card, cheap. Con: relies on the card
    being followed; no mechanical check.
  - b. Add the line now AND a close-out check that every Sprint 87+ card touching `.claude/hooks/` names an
    empty-input case (backlog, about 45 min, 2 files, +1-2 s to the hook suite, estimated). Pro: enforced. Con: more
    work; text-shape gate of its own.
  - e. Skip for this sprint, track if it repeats. Pro: no work. Con: it has already repeated three times.
  - f. Skip.

### i2. A card that adds a diagnostic line states what happens to it at exit and with the log off
- **Asked**: Sprint 86 Phase 7.5, 2026-11-28. **Status**: CLOSED.
- **Answer (Harold, 2026-11-29)**: "A" (option a). Done: `SPRINT_PLANNING.md` card template NFR line `Diagnostic line:`.
- **What it is**: the card template's NFR section gains, for any card that adds a log or diagnostic line:
  `Diagnostic line: reaches the file at process exit: <how>; with the log off: <not computed | computed, not written>;
  a failed read inside it: <text>`.
- **Source**: 7.7.1 finding class "a diagnostic that is lost, mislabeled or blocks" (Claude team, Category 2 and 4).
- **What it prevents and/or catches**: Sprint 86 M-2 (the F347 line was lost when the background process exited),
  M5 (the device-state read delayed the stop line), L7 (a failed read gave no reason), Copilot (the read ran with the
  log off), and 5.1.2 C6-1 (a failed connect waited up to about 6 s on the diagnostic with the log off).
- **Prevention or control**: prevention (sprint card stage).
- **Extends**: the `SPRINT_PLANNING.md` NFR lines and Sprint 81 retro IMP-1 ("the diagnostic log is evidence for
  Claude, not visibility for the user").
- **Long-term value**: diagnostic work (F346, F347 style) delivers lines that actually arrive, which is its whole value.
- **Evidence**: RECURRING. Sprint 85 class A (3 findings), Sprint 86 5.1.2 (1) and 7.7.1 (5). Six Sprint 86 findings
  from two cards whose criteria described only WHAT to log.
- **Effort**: about 10 min, 1 file (`SPRINT_PLANNING.md`). Test time added: +0.
- **Options**:
  - a. (Recommendation) Add the NFR line now. 10 min. Pro: puts the three questions at the card, before code. Con: a
    template line only.
  - c. Instead, add the three questions to the 5.1.2 class 6 checklist. 10 min. Pro: checked on the diff. Con: later
    (Phase 5), so the fixes still land late.
  - e. Skip for this sprint, track. Con: repeated twice already.
  - f. Skip.

### i3. A fix task added after 5.1.2 runs the 5.1.2 class 6 question on its own diff
- **Asked**: Sprint 86 Phase 7.5, 2026-11-28. **Status**: CLOSED.
- **Answer (Harold, 2026-11-29)**: "A" (option a). Done: `SPRINT_EXECUTION_WORKFLOW.md` 5.4 step and a `SPRINT_CHECKLIST.md` Phase 5 line.
- **What it is**: a code task added during Manual Validation (Sprint 86 Tasks 14 and 15) runs the 5.1.2 class 6
  question ("for every new catch or skip: where does the USER learn of this?") and the class 3 claim trace on its own
  diff before the rebuild for Harold, and records the result on its card.
- **Source**: 7.7.1 finding class "a failure the user does not see" (L9), traced to its origin.
- **What it prevents and/or catches**: L9. The unreadable-default catch in `account_selection_screen.dart` came from
  Task 14 (0a2c3235), the ONLY Sprint 86 commit to that file before 7.7.1. Task 14 was written after 5.1.2 had run,
  so the 5.1.2 class 6 question never saw it; only the 7.7.1 review did.
- **Prevention or control**: prevention (development stage, before the MV rebuild).
- **Extends**: `SPRINT_EXECUTION_WORKFLOW.md` 5.1.2 and the Phase 5.3 MV-fix steps; `SPRINT_CHECKLIST.md` Phase 5.
- **Long-term value**: MV-phase fixes are the least-reviewed code in every sprint (no 5.1.2, only 7.7.1); this closes
  that gap without another full review.
- **Evidence**: RECURRING class (Sprint 81 IMP-1, Sprint 85 class A, Sprint 86 L9). The MV-phase gap is first seen
  here: 1 finding.
- **Effort**: about 15 min, 2 files. Test time added: +0.
- **Options**:
  - a. (Recommendation) Add the step now. 15 min. Pro: targets the exact gap L9 came through. Con: a process step
    that relies on being followed.
  - c. Run a full 5.1.2 reviewer agent on every MV fix. Pro: thorough. Con: about 20-40 min of agent time per MV fix
    round.
  - e. Skip for this sprint, track. Con: the class has repeated.
  - f. Skip.

### i4. A port or rename greps every doc for the old name and the old behavior
- **Asked**: Sprint 86 Phase 7.5, 2026-11-28. **Status**: CLOSED.
- **Answer (Harold, 2026-11-29)**: "A" (option a). Done: `SPRINT_EXECUTION_WORKFLOW.md` 5.1.2 class 3 sub-step and the `SPRINT_CHECKLIST.md` 5.1.2 line.
- **What it is**: the 5.1.2 class 3 step gains: for every file ported, renamed or removed, and every behavior a card
  changes, grep `*.md`, code comments and console text for the old name and the old behavior, and record
  `<term>: <hits fixed> / none found`.
- **Source**: 7.7.1 finding class "docs that describe behavior the code does not have" (Claude team, Category 8).
- **What it prevents and/or catches**: Sprint 86 L-3 (`DIAGNOSTIC_CHECKLIST.md` setup lines after the Task 3 ports),
  L11 (export-tokens console text named Credential Manager), L-1 (agent clocking in CLAUDE.md and the workflow),
  L-2 and L8 (doc comments).
- **Prevention or control**: control (testing stage); prevention is not practical because the stale text is in
  files the card does not name.
- **Extends**: `SPRINT_EXECUTION_WORKFLOW.md` 5.1.2 class 3 (CHANGELOG and Help claim trace) and Sprint 85 i2.
- **Long-term value**: fewer doc findings at 7.7.1; docs stay trustworthy after each Python port batch.
- **Evidence**: RECURRING. Sprint 84 7.7.1, Sprint 85 7.7.1 (code L-3, L-4, L-5), Sprint 86 7.7.1 (6 findings).
- **Effort**: about 10 min, 2 files (workflow, checklist). Test time added: +0.
- **Options**:
  - a. (Recommendation) Add the grep step now. 10 min. Pro: cheap; the grep takes seconds per term. Con: still
    catches late (Phase 5).
  - b. Backlog: a script that lists every removed or renamed path in the sprint diff and greps the repo for it
    (about 45 min, 1 script plus tests, +2-3 s to the script tests, estimated). Pro: mechanical. Con: catches
    names only, not behavior.
  - e. Skip for this sprint, track.
  - f. Skip.

### i5. Count every caller file before calling a shared-helper fix "under the size limit"
- **Asked**: Sprint 86 Phase 7.5, 2026-11-28. **Status**: CLOSED (tracked).
- **Answer (Harold, 2026-11-29)**: "e" (option e, skip for this sprint, track). Not built. Track: if a 7.7.1 or 5.1.2
  fix again edits 4 or more code files (callers included) without asking first, propose i5 again.
- **What it is**: the 7.7.1 size rule (4 or more code files or 600 or more lines is asked first) states that the
  count is every code file the fix EDITS, including callers of a changed helper, and is taken from the planned edit
  list before the first edit.
- **Source**: Claude team, Category 9 (process issue).
- **What it prevents and/or catches**: Sprint 86 M6 and L10: I counted one helper module (`android_support.py`) and
  edited three callers too (4 code files, about 90 lines) without asking first.
- **Prevention or control**: prevention.
- **Extends**: the CLAUDE.md "Fixes are made WITHOUT asking" rule and `SPRINT_EXECUTION_WORKFLOW.md` 7.7.1.
- **Long-term value**: the ask-first threshold works as Harold set it.
- **Evidence**: 1 occurrence (Sprint 86). Cost: none in code (the fix is tested and KILLED), but a decision that was
  Harold's was taken without him.
- **Effort**: about 5 min, 2 files. Test time added: +0.
- **Options**:
  - a. (Recommendation) Add the sentence now. 5 min. Pro: removes the ambiguity that caused it. Con: none of note.
  - e. Skip for this sprint, track if it repeats. Pro: a single occurrence. Con: the cost of the fix is lower than
    tracking it.
  - f. Skip.

### i6. Clock the 7.7.1 fix work
- **Asked**: Sprint 86 Phase 7.5, 2026-11-28. **Status**: CLOSED.
- **Answer (Harold, 2026-11-29)**: "a" (option a). Done: `SPRINT_EXECUTION_WORKFLOW.md` 3.2.2.3 and 7.7.1, a
  `SPRINT_CHECKLIST.md` Phase 7 line, and the CLAUDE.md task-clock rule.
- **What it is**: the 7.7.1 fix work gets a no-card task heading in the plan ("Task N -- Phase 7.7.1 final review
  fixes"), like Task 12 for 5.1.2, and is clocked with `scripts/task-clock.py start` and `finish`.
- **Source**: Claude team, Categories 3 and 9 (the task clock gate covers Phases 4-5 only).
- **What it prevents and/or catches**: Sprint 86's largest Phase 7 effort (the 7.7.1 fixes, several hours) has no
  measured number, so effort accuracy for review fixes cannot be judged.
- **Prevention or control**: prevention (a recording gap).
- **Extends**: F363 task clock, `SPRINT_EXECUTION_WORKFLOW.md` 3.2.2.3 and 7.7.1.
- **Long-term value**: review-fix effort becomes measurable across sprints, which tells whether earlier gates
  (i1-i4) shrink it.
- **Evidence**: 1 sprint (the first with the clock). The 7.7.1 time for Sprint 86 is "not recorded".
- **Effort**: about 10 min, 2 files. Test time added: +0. Close-out 3d-3 already accepts a no-card task (Task 12).
- **Options**:
  - a. (Recommendation) Add the step now (docs only). 10 min. Pro: measures the effort with no new gate. Con: relies
    on the step being followed.
  - b. Backlog: extend the task-clock edit gate to Phase 7.7.1 (hook change, about 60 min, 2 files plus cases, +1-2 s
    to the hook suite, estimated). Pro: enforced. Con: retrospective doc edits would also need an open task.
  - e. Skip for this sprint, track.
  - f. Skip.

### i7. Every fix task added after 5.1.2 is named in the own-diff check, checked at close-out
- **Asked**: Sprint 87 Phase 7.5, 2026-12-12. **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "b". Option b: backlog card F380.
- **What it is**: a close-out check (`verify-closeout-complete.py`) that every task card added after 5.1.2 ran (a card
  with `**Added after 5.1.2**: yes`) is named in the plan's `Own-diff check` line with its result.
- **Source**: 7.7.1 class "a failure the user does not see" (SF M1) and Claude team Category 9.
- **What it prevents and/or catches**: a fix added during Manual Validation that skips the 5.1.2 questions. Sprint 87:
  the i3 rule (Sprint 86) was live, but the own-diff line names only Task 14. Tasks 15, 16 and 17 changed app code
  and were never checked. Task 16's platform write failed only to the log (SF M1, a class 6 question), and Task 17
  left a live-mode sibling (H1, found by all three reviewers).
- **Prevention or control**: control (blocks close-out); the card field makes it a prevention prompt at the card.
- **Extends**: Sprint 86 i3 (the own-diff rule), the `verify-closeout-complete.py` card checks (3d-2, 3d-3).
- **Long-term value**: the late fixes, the ones no other gate sees, get the same questions as planned work.
- **Evidence**: i3 skipped for 3 of 4 eligible tasks in its first sprint. The two findings cost a fix round in
  Phase 7 (about 45 min with tests and mutations) that the own-diff check would have moved before the MV rebuild.
- **Effort**: about 60-90 min, 2 code files (the close-out hook, the card template) plus 2 hook cases. Test time added:
  hook suite +1-2 s (estimated: 2 cases at under 1 s each); CI +0 (CI does not run the hook suite).
- **Options**:
  - a. (Recommendation) Build it now. Pro: enforced from Sprint 88 on; the rule already failed once unenforced. Con:
    one more close-out check and a field to fill.
  - b. Backlog card for Sprint 88. Pro: no Phase 7 code change. Con: Sprint 88 MV fixes are unguarded.
  - c. Checklist line only: at MV handover, list the tasks added since 5.1.2 and run the check on each (10 min). Pro:
    cheap. Con: the same kind of rule that was just skipped.
  - e. Skip for this sprint, track.
  - f. Skip.

### i8. Run the Python script tests in the local 5.2 suite
- **Asked**: Sprint 87 Phase 7.5, 2026-12-12. **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "e". Option e: skip, tracked (Index, Tracked list).
- **What it is**: Phase 5.2 runs `python -I -m pytest scripts/tests -q` beside `flutter test`, and the hook suite, in
  `SPRINT_CHECKLIST.md`, `SPRINT_EXECUTION_WORKFLOW.md` 5.2 and the `/full-test` skill.
- **Source**: Claude team Categories 2 and 9 (a stale test not run).
- **What it prevents and/or catches**: a red script test that nobody sees until 7.7.1. Sprint 87: Task 4 (F367)
  changed `verify-aab-play-requirements.py`; the self-test test went red (stand-in bundle with no service, a pinned
  count of 8 that was really 38) and stayed red through 5.2 and Manual Validation. CI runs these tests
  (`ci.yml:58`), but CI run 1 comes only at the 7.7.1 improvement review.
- **Prevention or control**: control (testing stage, 4 phases earlier than today).
- **Extends**: the 5.2 "Full test suite passing" checklist line and `/full-test`.
- **Long-term value**: every script change is tested in the same sprint phase as the app code.
- **Evidence**: 1 instance this sprint (2 tests: the self-test test, then the e2e AAB test after the 7.7.1 guard).
  About 20 min of Phase 7 diagnosis.
- **Effort**: about 15 min, 3 doc files. Test time added: local +75 s per 5.2 run (measured today: 71.5 s and 74.9 s
  for `pytest scripts/tests`); CI +0 (already runs).
- **Options**:
  - a. (Recommendation) Add it now, every 5.2 run. Pro: catches script regressions at 5.2. Con: +75 s per run.
  - c. Run it at 5.2 only when the sprint changed `scripts/` or `mobile-app/scripts/`. Pro: +0 most sprints. Con: a
    judgment call, and a hook or helper change can break a script test without touching `scripts/`.
  - e. Skip for this sprint, track.
  - f. Skip.

### i9. A fix on a live-mode-only path names it and tests that path
- **Asked**: Sprint 87 Phase 7.5, 2026-12-12. **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "a". Option a: `Scan-mode reach:` and `Sibling sites left unchanged:` lines in the `SPRINT_PLANNING.md` card template.
- **What it is**: the card template gains `Scan-mode reach: <read-only | live only | both>`. A "live only" path needs a
  test that drives it, because Manual Validation on the read-only Windows accounts cannot reach it. A sibling site
  the walk finds and leaves unchanged gets a reason with the `file:line` of the condition that makes it safe.
- **Source**: 7.7.1 class "a sibling left on the old pattern" (CR H-1 = SF H1 = Copilot 1) and Claude team
  Categories 1, 2 and 10.
- **What it prevents and/or catches**: Sprint 87 Task 17: the sibling grep FOUND the "Re-processed" SnackBar and
  dismissed it as "one per run" without checking live mode, where it fires per action. The tests ran the helper
  alone. Harold's re-check was on read-only accounts, so it passed. The Android closed test (the only build that acts
  on mail) would have shipped it.
- **Prevention or control**: prevention (card and development stage).
- **Extends**: CLAUDE.md Sprint 72 IMP-1 (grep every caller) and Sprint 73 (fixing an instance is not a class).
- **Long-term value**: the scan-mode split, which MV cannot cover on Windows, is named on every card that touches it.
- **Evidence**: the sibling class is RECURRING (Sprints 73, 75, 86 and 87). This instance cost one extra fix round
  across three reviewers.
- **Effort**: about 15 min, 1-2 doc files. Test time added: +0 (each future live-only test is written with its card).
- **Options**:
  - a. (Recommendation) Add both template lines now. Pro: prevention at the card; cheap. Con: no mechanical check.
  - c. Add only the sibling-reason line (`file:line` of the condition). Pro: smaller. Con: the read-only MV gap
    stays unnamed.
  - e. Skip for this sprint, track.
  - f. Skip.

### i10. Run the comment-analyzer agent on the changed code at 5.1.2
- **Asked**: Sprint 87 Phase 7.5, 2026-12-12. **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "c". Option c: `pr-review-toolkit:comment-analyzer` is a third toolkit reviewer at 7.7.1 (workflow, checklist, CLAUDE.md).
- **What it is**: 5.1.2 class 3 (docs and comments) runs `pr-review-toolkit:comment-analyzer` on the sprint's
  changed code files, and its findings are fixed before Manual Validation.
- **Source**: 7.7.1 class "docs or comments that state what the code does not do" and Claude team Category 8.
- **What it prevents and/or catches**: Sprint 87: "Nothing is lost" (a failure the next action hid), "every color"
  (one color is fixed), "the app's compileSdk" (a hand-written 36), "exact names as listed there" (a name not in the
  list), and version rows at +25. Five findings, all reaching 7.7.1.
- **Prevention or control**: control (development stage, before MV instead of after it).
- **Extends**: 5.1.2 class 3 and Sprint 86 i4 (old-name and old-behavior search).
- **Long-term value**: comment rot is caught by a reviewer built for it, a sprint phase earlier.
- **Evidence**: RECURRING: Sprint 84, Sprint 85, Sprint 86 class D (6 findings), Sprint 87 (5). Each costs a fix
  and a commit in Phase 7.
- **Effort**: about 10 min, 2 doc files; each sprint about 5-10 min of agent time. Test time added: +0.
- **Options**:
  - a. (Recommendation) Add it to 5.1.2 now. Pro: an independent read of comments before MV. Con: agent time each
    sprint; it can also report noise.
  - c. Add it to 7.7.1 as a third toolkit reviewer instead. Pro: one review pass. Con: findings still land in Phase 7.
  - e. Skip for this sprint, track.
  - f. Skip.

### i11. The task clock stops during waits and starts for work done beside another task
- **Asked**: Sprint 87 Phase 7.5, 2026-12-12. **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "a". Option a: `task-clock.py finish` warns on a segment over 6 h (test, 2 of 2 mutants KILLED); wait and side-work rule in workflow 3.2.2.3.
- **What it is**: `task-clock.py finish` prints a [WARN] when the open segment is longer than 6 hours, and
  `SPRINT_EXECUTION_WORKFLOW.md` 3.2.2.3 says: `finish` when a task starts waiting on Harold or a vendor; `start` the
  task whose work you are doing, even while another task is open.
- **Source**: Claude team Category 3.
- **What it prevents and/or catches**: numbers that cannot be used. Sprint 87: Task 13 recorded 1 min (its iPad
  analysis ran while Tasks 15-17 were open); Task 12 recorded 131 min across 10 days of waiting on Apple; Tasks 3
  and 4 recorded 1004 and 929 min with an overnight idle span.
- **Prevention or control**: both (the rule prevents, the warning catches).
- **Extends**: F363 task clock and Sprint 86 i6.
- **Long-term value**: the effort numbers that feed estimates are true.
- **Evidence**: 4 of 19 Sprint 87 tasks have unusable numbers. First sprint with waits on a vendor.
- **Effort**: about 30 min, 2 code files (`task_clock.py`, its test) plus 1 doc. Test time added: hook unit tests
  +1 s (estimated: 1 case).
- **Options**:
  - a. (Recommendation) The warning and the rule now. Pro: catches the large errors at `finish`. Con: a small hook
    change in Phase 7.
  - c. The rule only (10 min, docs). Pro: no code. Con: nothing catches a miss.
  - e. Skip for this sprint, track.
  - f. Skip.

### i12. Each Manual Validation step names the code it reaches, on the platform it runs on
- **Asked**: Sprint 87 Phase 7.5, 2026-12-12. **Status**: CLOSED.
- **Answer (Harold, 2026-12-12)**: "a". Option a: `Reaches: <file:line> on <platform>` for every MV step (workflow 5.1.9, checklist).
- **What it is**: each MV step in the plan, including a step marked "not rehearsable", carries
  `Reaches: <file:line> on <platform>`. A step with no code on that platform is removed or rewritten before handover.
- **Source**: Claude team Category 4.
- **What it prevents and/or catches**: Sprint 87 MV-4 step 8 asked for a notification prompt on the iPad. The iPhone
  build has no notification code, so the step could not pass. It was marked "not rehearsable" and so was never traced.
- **Prevention or control**: prevention (sprint process, before handover).
- **Extends**: CLAUDE.md Sprint 75 IMP-5 (trace each MV step) and Sprint 77 IMP-1 (5.1.9 rehearsal).
- **Long-term value**: device-only steps, the costliest to repeat, are traced like the rest.
- **Evidence**: RECURRING for MV steps (Sprints 75, 77, 87). This instance cost one step of Harold's iPad session and
  a follow-up explanation.
- **Effort**: about 10 min, 2 doc files. Test time added: +0.
- **Options**:
  - a. (Recommendation) Add the field now. Pro: prevention; cheap. Con: no mechanical check.
  - b. Field now plus a check in the F193 evidence gate that every MV step has a `Reaches:` line (backlog, about
    45 min, 1 hook plus cases, +1 s to the hook suite, estimated). Pro: enforced. Con: more work.
  - e. Skip for this sprint, track.
  - f. Skip.
