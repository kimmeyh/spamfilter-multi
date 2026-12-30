# Sprint 88 Backlog Slate

Generated 2026-12-12 (Sprint 87 cycle, after the Phase 8.2 pass-1 sweep) from `docs/ALL_SPRINTS_MASTER_PLAN.md`,
card text copied verbatim. Harold asked for the next 20 in priority order with the recommendation first, and for
the 0.26.1 Microsoft Store and Google Play release prep before scope selection (Phase 8.4, pass 2). The master plan
holds 49 active and 29 HOLD cards; the index below shows the next 20 active and every HOLD item (one line each), and
the details cover the 20. `BACKLOG_REFINEMENT.md` 1.6 asks for every item; Harold's request for this slate is the
next 20 (the rest are listed on request). Not edited after the selection.

## Recommendation for Sprint 88 (Claude)

Start of sprint (carried in): the 0.26.1 store updates (MSIX 0.26.1.0, AAB versionCode 26) and the first run of the
new CodeQL workflow on the Sprint 88 draft PR (q31). No Manual Validation is carried in.

The iPhone track is unblocked for the first time: Apple enrollment is approved, TestFlight 0.26.1 (26) is installed,
and the device check closed on 2026-12-12. The F67c 7-day observation window is the longest lead time in the backlog,
so it should start in the first days of the sprint.

Recommended scope, about 400-760 minutes in total:

1. **F67c** iOS background scan spike (~120-240m plus 7 days, Priority 8): the highest-priority open card; its
   result decides how much background scanning the iPhone can do and what F67d's store text says. Start day 1.
2. **F383** iOS notifications (~120-240m, Priority 30): MV-4 step 8 was N/A because the iPhone build has no
   notification code; F67c's background result needs it to be visible to the user.
3. **F384** Replace file_picker on iOS (~60-120m, Priority 40): removes the camera and photo-library purpose
   strings added only to satisfy ITMS-90683 (q22). Needs Harold's approval of the dependency change at planning.
4. **F366** Android vitals memory re-read (remainder, ~10-20m, Priority 42; deadline 2027-02-01): re-read the bundle
   explorer on the 0.26.1 bundle uploaded at Phase 8.3. Harold reads the console; Claude records.
5. **F380** Close-out check for fix tasks added after 5.1.2 (~60-90m, Priority 44): the i7 prevention; the same
   class reached 7.7.1 twice in Sprint 87.
6. **F378** GitHub Actions off Node.js 20 (~20-40m, Priority 46): every workflow (now also `codeql.yml`) uses
   `actions/checkout@v4`, which already runs on a forced Node 24 shim; a removal of the shim breaks all CI at once.

Not recommended for Sprint 88:
- F67d (store readiness, ~150-240m plus review): its store and Help text describe background scanning, so it reads
  better after F67c's result. Next sprint.
- F95 (revised) iOS dev and prod side by side: only useful once there is more than one iOS build to compare.
- F375, F337, F338, F339 (Priority 38): one tooling batch of about 400-680 minutes, all estimates unverified; a
  sprint of its own.
- F385 Xcode 27 SDK: its April 2027 date is unverified; confirm on Apple's page first, then size it.
- F377 Android bridges: waits on plugin releases and Harold's approval of the bumps.
- F311 and F313 are research or evaluation work, better as a pair in their own sprint. F213's card says not to start
  it speculatively.

## Candidates at a glance (the next 20 of 49 active, in priority order)

- **F67c. iOS background scan spike on a real iPhone (~120-240m plus a 7-day observation window) Priority 8**
- **F67d. iOS store readiness: privacy manifest, App Privacy, listing, TestFlight, upload (~150-240m plus App Review time) Priority 12**
- **F95 (revised). iOS variants: dev and prod side by side on one iPhone (~60-120m) Priority 24**
- **F383. iOS notifications (~120-240m, estimate unverified) Priority 30**
- **F375. No PowerShell scripts in use: verify, convert or delete every remaining `.ps1`, and justify each exception (~150-240m, estimate unverified) Priority 38**
- **F337. Windows-bound scripts: decide per file, add thin Python entry points where useful (~90-150m, estimate unverified) Priority 38**
- **F338. Audit the rule-data one-off scripts: delete, keep or convert (~45-90m, estimate unverified) Priority 38**
- **F339. Skills: a script for the deterministic part, the skill stays a short `.md` (~120-200m, estimate unverified) Priority 38**
- **F311. Research: known spam and phishing sender sources for delete-rule suggestions (~60-90m research) Priority 39**
- **F263. Background scan spacing: per-worker budget, Test Background Scan, sign-in skip (~60-90m, estimate unverified) Priority 40**
- **F313. Evaluate the No Rule recommender: hide the rules, recommend, compare (~90-150m) Priority 40**
- **F377. Android plugin upgrades: remove the F373 build bridges (builtInKotlin, newDsl, compileSdk override) (~90-180m, estimate unverified) Priority 40**
- **F384. Replace file_picker on iOS (~60-120m, estimate unverified) Priority 40**
- **F385. Xcode 27 SDK requirement for App Store uploads (~30-60m plus the toolchain update, estimate unverified) Priority 40**
- **F376. Prod start-up task clean-up can match the DEV background tasks (~45-75m, estimate unverified) Priority 40**
- **F273. Privacy policy and Data safety revision for the content history and learning (~60m) Priority 40**
- **F240. Body-rule sub-type consistency (~90-150m, estimate unverified) Priority 40**
- **F213. Migrate Android Gmail OAuth off Custom URI schemes to Google Identity Services (~180-300m) Priority 40**
- **F316. Make the fallback export folder visible (~45-90m) Priority 41**
- **F366. Android vitals memory check before February 2027 (~20-30m) Priority 42**

## ON HOLD Candidates (29)

- F265. Android Gmail native one-pick sign-in -- revisit only when a second device reproduces the failure Priority HOLD
- F274. On-device GenAI rule explanations (~240m) Priority HOLD
- F275. Cloud GenAI classification (~360m) Priority HOLD
- F246. Android Gmail background renewal through a server-side token exchange (~30m scope-matched spike retry; the server path is a Class-1 decision, not estimated) Priority HOLD
- F165. Cross-device rules-DB sharing -- user cloud storage (iCloud/OneDrive/Box/Google Drive) exploration + hosted-tier option (~half-day exploration) Priority HOLD
- F173. Periodic "Test Coverage and Appropriate Testing" Deep Dive (~4-8h per review) Priority HOLD
- F183. Upstream civyk-winwright request: script-runner replay support for ww_wait (~15m to file, then external) Priority HOLD
- F179. Subject-blocking phrase picker -- user selects (or GenAI recommends) the blocking SUBSET of a subject (~3-5h) Priority HOLD
- F152. Periodic User-Centric First-Run Evaluation (~2-3h per review, plus fix-item time if findings warrant) Priority HOLD
- F189. Periodic Skills Audit -- what tooling would make sprints, development, recovery and prevention measurably better (~4-8h per review, research-led) Priority HOLD
- GP-4. Gmail API OAuth Verification / CASA -- THE SUBMISSION ITSELF (~40-80h) Priority HOLD
- F199-b. Partner Center publisher display name -- the last surface of the LLC rename (~15m once reopened) Priority HOLD
- F285. Re-ask: keep or delete `email_detail_view.dart` (~5m) Priority HOLD
- F289. WinWright default sweep with no mouse steps (~30-60m) Priority HOLD
- F111. Periodic Windows App Store upload readiness verification (~110-175m per review) Priority HOLD
- F139. Local-install smoke test for a release-candidate MSIX (~30-50m per review) Priority HOLD
- F70. Periodic Security Deep Dive (~4-8h per review) Priority HOLD
- F130. Periodic Process-Docs Consistency Deep Dive ([no-history] -- unbounded discovery; see estimating note) Priority HOLD
- F71. Periodic Architecture Deep Dive (~4-8h per review) Priority HOLD
- F201. Periodic Web Property Accuracy Re-Review -- myemailspamfilter.com + GitHub Pages (~1-2h per review, plus fix time if findings warrant) Priority HOLD
- F63. Responsive design framework -- [SUPERSEDED 2026-08-03 by Sprint 54 F141's per-screen findings] Priority HOLD
- F6. Provider-Specific Optimizations (~10-12h) Priority HOLD
- SEC-11b. Database-at-rest encryption via SQLite3MultipleCiphers (sqlite3mc) + plaintext-to-encrypted migration (~8-12h) Priority HOLD
- F106. SEC-11b verification-window cleanup (~30m) Priority HOLD
- H1. GenAI Pattern Suggestions - Crowdsourced Spam Intelligence (TBD) Priority HOLD
- H2. Rule Pattern Consistency - Domain Matching Standards (~4-6h) Priority HOLD
- H3. Requirements Documentation System (TBD) Priority HOLD
- H4. Sent Messages Scan for Safe Senders (~12-16h) Priority HOLD
- H5. Outlook.com / Office 365 email provider adapter (~16-20h) Priority HOLD

## Details

**F67c. iOS background scan spike on a real iPhone (~120-240m plus a 7-day observation window) Priority 8**
- Phase: Multi-Platform Readiness
- Platform: iOS
- Scope: `BGAppRefreshTask` per the ADR-0050 exception (interval is a floor; a time-boxed scan slice that resumes
  from the cursor; confirm the `workmanager_apple` `frequency` finding and pass the interval as the earliest start);
  locked-phone run with two Gmail accounts and one IMAP account; log every background launch for 7 days; completion
  notification from the background engine; Background App Refresh "off" warning in Settings; decide whether
  `BGContinuedProcessingTask` keeps a manual scan alive (iOS 26).
- Settles UNVERIFIED items: real refresh frequency, multi-account Gmail renewal while locked, Google Sign-In SDK
  keychain accessibility, background notification.
- Depends on: F67b; a test iPhone. Start the 7-day window early in Sprint 82. Outcome may change the Gmail renewal design (a Class 2 decision to surface).

**F67d. iOS store readiness: privacy manifest, App Privacy, listing, TestFlight, upload (~150-240m plus App Review time) Priority 12**
- Phase: Build and Release Infrastructure
- Platform: iOS
- Scope: Xcode privacy report on an archive; app `PrivacyInfo.xcprivacy` with the required-reason entries the report
  finds; App Store Connect App Privacy answers (expected "Data Not Collected", ADR-0030); privacy policy link in app
  and metadata; release notes per ADR-0043; TestFlight internal group, then an external group (first build goes
  through App Review); help and store text that describe background scanning as best effort on iOS without a
  platform caveat (ADR-0042 rule on caveats).
- App Store Connect listing: iPhone screenshots at the required sizes, description, age rating, review notes.
- App Review sign-in path: the Gmail consent screen is in Testing and unverified (F301, ADR-0029), so a reviewer
  cannot sign in with Gmail unless listed as a test user. Give the reviewer an IMAP (AOL) demo account. Whether
  App Review requires demo credentials is UNVERIFIED; read guideline 2.1 at submission.
- Settles UNVERIFIED items: required-reason API set, plugin manifests.
- Depends on: F67b. (Relaxed from F67c on 2026-10-23: F67c's result changes only the help and store text that
  describe background scanning, so it does not block the upload.)

**F95 (revised). iOS variants: dev and prod side by side on one iPhone (~60-120m) Priority 24**
- Phase: Build and Release Infrastructure
- Platform: iOS
- Scope: separate bundle IDs for dev and prod (ADR-0035 on iOS), so both install on one device; separate OAuth iOS
  clients or URL schemes per variant; separate keychain items and app data by construction (separate bundle IDs);
  TestFlight as the "store" channel. The cross-store multi-variant polish for Windows and Android stays on the
  existing F95.
- Shipping iOS prod-only first departs from ADR-0035 side-by-side for a short period; that is Harold's call.
- Depends on: F67b.

**F383. iOS notifications (~120-240m, estimate unverified) Priority 30**
- Phase: iOS parity (ADR-0050)
- Platform: iPhone.
- Why: the iPhone build has no notification code, so no permission prompt and no scan-result notification. MV-4
  step 8 asked for a prompt that cannot appear.
- Do: scope with F67c (iOS background scanning), since most notifications come from background scans; add the
  ADR-0050 entry for what differs.
- Depends on: F67c for background notifications.

**F375. No PowerShell scripts in use: verify, convert or delete every remaining `.ps1`, and justify each exception (~150-240m, estimate unverified) Priority 38**
- Phase: Process / Tooling
- Platform: Development tooling on the Windows PC; no app code. Absorbs F337 and F338 (run as one card).
- Inventory 2026-11-30 (`git ls-files '*.ps1'`, `archive/` excluded): 19 tracked `.ps1` files. The `.ps1` copies
  under `.claude/worktrees/` are untracked leftovers of old agent worktrees; the card deletes those folders too.
  - Windows-only API that Python's standard library cannot reach (ADR-0051: no pip installs), so a STRONG reason to
    stay PowerShell: `scripts/pull-phone-screenshots.ps1` (MTP through the Windows Shell COM object),
    `mobile-app/scripts/create-test-cert.ps1` (`New-SelfSignedCertificate` into the Windows certificate store),
    `mobile-app/scripts/launch-msix.ps1` (`Add-AppxPackage`). A Python wrapper would only call PowerShell.
  - Windows-bound but NO strong reason (Python can run the same tools): `build-windows.ps1` (flutter and the MSVC
    build), `run-winwright-tests.ps1` (runs the WinWright exe), `winwright-db-snapshot.ps1` (file copies),
    `generate-appinstaller.ps1` (writes XML), `check_task.ps1` (Task Scheduler: `schtasks.exe` works from Python),
    `scripts/enable-crash-dumps.ps1` (registry: stdlib `winreg`).
  - Deprecated: `build-msix.ps1` (CLAUDE.md: do not use). Delete and fix references.
  - Wrappers of Dart tools: `mobile-app/tool/rule_eval/rule_eval.ps1` (F267), `tool/rule_miner/rule_miner.ps1`
    (F268). Convert to `.py`.
  - One-off fixes, last changed January to March 2026 and very likely dead: `create-github-issues.ps1` (repo root),
    `mobile-app/fix_dangling_docs.ps1`, `fix_library_directives.ps1`, `fix_test_unused.ps1`, `fix_unused_imports.ps1`,
    and (F338) `cleanup-url-body-rules.ps1`, `fix-header-patterns.ps1`. Delete if no caller.
- "In use" also covers callers, not only files: grep `.claude/settings.json`, `.github/workflows/`, CLAUDE.md, the
  skills, `docs/` and the Python scripts for `powershell`, `pwsh` and `.ps1`. Known caller outside the repo: the
  status footer (`~/.claude/scripts/status-footer.ps1`, named in the user-level CLAUDE.md); the card records it and
  proposes a Python version to Harold, because the user-level file is his.
- Do: per file, convert (ADR-0051 port rules: review the original for defects first, real failing-command test),
  delete (with the old-name search), or keep with a written reason in ADR-0051. Add a policy test that fails on a
  NEW tracked `.ps1` not on the ADR's kept list (empty-input case: an empty kept list blocks every `.ps1`).
- AC: `git ls-files '*.ps1'` lists only the kept files, each with its reason in ADR-0051; the caller grep shows no
  call to a converted or deleted script; the policy test is green and mutation-checked.
- Depends on: none. F369 (Sprint 87) deletes two Python helpers and does not touch these files.
- Input, process start-up cost measured 2026-11-30 on the dev PC (Harold asked which language is fastest; median of
  11 timed runs of an EMPTY program after 1 warm-up, from PowerShell): Go 378 ms, C++ (MSVC /O2) 407 ms, Rust 418 ms,
  Dart compiled exe 466 ms, pwsh 7 `-NoProfile` 917 ms, Python 3 `-I` 1,075 ms, PowerShell 5.1 `-NoProfile`
  1,244 ms, `dart run` (JIT) 24,635 ms. Go, C++ and Rust are tied within run-to-run noise. This PC's process-start
  floor is high (an empty C++ exe 342 ms through `Process.Start`; `cmd /c exit` 1,179 ms; cause unverified, security
  software is a candidate). Use: a converted script that runs ONCE per command costs Python about 0.2 s more than
  pwsh 7 and less than PowerShell 5.1, so start-up time is no reason to keep a `.ps1`. Where start-up cost does add
  up is the HOOKS (`py -3.14` per tool call, several hooks per call): a compiled hook runner would save about 0.7 s
  per launch. That is a separate decision, not part of this card. Toolchains installed for the measurement: Go
  1.27.4, Rust 1.100.1. Script: session scratchpad `startup_bench.ps1` (not kept).

**F337. Windows-bound scripts: decide per file, add thin Python entry points where useful (~90-150m, estimate unverified) Priority 38**
- Phase: Process / Tooling
- Platform: Windows only by nature (MSIX, WinWright, Windows Error Reporting, MTP through the Windows shell).
- Files: `mobile-app/scripts/build-windows.ps1` (577), `build-msix.ps1` (238; DEPRECATED, CLAUDE.md says do not use:
  delete), `launch-msix.ps1` (68), `create-test-cert.ps1` (24), `generate-appinstaller.ps1` (126),
  `run-winwright-tests.ps1` (962), `winwright-db-snapshot.ps1` (435); `scripts/enable-crash-dumps.ps1` (72),
  `scripts/pull-phone-screenshots.ps1` (286).
- Do: per file, record "stays PowerShell" (with the reason) or "Python entry that calls PowerShell on Windows and
  exits with a clear message elsewhere". Delete `build-msix.ps1` and update its references. No conversion of the
  Windows tool calls themselves.
- AC: every file has a recorded decision in the ADR-0051 classification; the deleted script has no remaining
  reference (grep).

**F338. Audit the rule-data one-off scripts: delete, keep or convert (~45-90m, estimate unverified) Priority 38**
- Phase: Process / Tooling
- Platform: Development process.
- Files: `mobile-app/scripts/cleanup-url-body-rules.ps1` (129), `fix-header-patterns.ps1` (42); Dart one-offs
  `cleanup_body_rules.dart`, `dedup_rules.dart`, `fix_tld_rules.dart`, `fix_wildcard_tld.dart`,
  `remove_ambiguous_tld_rules.dart`, `repair_safe_sender_types.dart`, `split_rules.dart`, `tld_audit_and_gapfill.dart`;
  Python `rebuild_rules_yaml.py`; `split_edge_cases.txt`. Rules are in the database since Sprint 20, so most one-offs
  may be dead.
- Do: for each, grep for a caller; delete the dead ones, convert none that nothing calls. Record the result.
- AC: a list of kept and deleted files with the evidence (no caller found, or the caller named).

**F339. Skills: a script for the deterministic part, the skill stays a short `.md` (~120-200m, estimate unverified) Priority 38**
- Phase: Process / Tooling
- Platform: Development process.
- Skills: deterministic `startup-check` (130 lines), `full-test` (40), `validate-rules` (31), `deploy-debug` (32); hybrid
  `phase-check` (71) and `memory-save` (139: the script gathers the facts, the model writes the resume string).
  `plan-sprint`, `backlog-refinement` and `first-principles` are GenAI and stay `.md` (no work).
- Do: one Python script per skill under `scripts/`, and the skill `.md` runs it and keeps only the instructions about
  what to do with the output. `startup-check` keeps the staleness checks of `sprint_status.json`.
- AC: each skill produces the same report as before on the current repo (compare outputs); the skills still load.

**F311. Research: known spam and phishing sender sources for delete-rule suggestions (~60-90m research) Priority 39**
- Phase: Core App Quality (research only)
- Platform: All (the result would feed F306)
- Harold (2026-10-25): *"should we add an item to the backlog for a compliment to F309 for known spam/phishing
  senders - do some research?"*
- Leads found 2026-10-25 (search results only; verify terms on each vendor's own page at card time):
  - Spamhaus DBL (domain blocklist, DNS query): free only under fair use for non-commercial use; the official page
    sets no number; commercial use needs the paid Data Query Service. Whether a Store app counts as commercial use is
    the first question.
  - abuse.ch URLhaus (malicious URLs): free under fair use (terms effective 2025-11-04); whether the API needs a key
    is reported both ways.
  - OpenPhish community feed (phishing URLs, updated about every 12 hours) and PhishTank (Cisco Talos; free with
    registration): from secondary sources only.
- Also research a most-abused TOP-LEVEL-DOMAIN list (for F306 TLD idea (a), Harold Q1 = 1, 2026-10-26): candidate
  sources, update cadence, license for a shipped app. A static list shipped in the app sends nothing off the device.
- Questions: coverage of the senders and body URLs in the content history, licence for a shipped app, and privacy.
- Decision class: a lookup sends the sender domain or a body URL off the device. That is Class 1 and a privacy-policy
  change. A downloaded list checked on the device avoids the per-email disclosure but needs a licence for
  redistribution.

**F263. Background scan spacing: per-worker budget, Test Background Scan, sign-in skip (~60-90m, estimate unverified) Priority 40**
- Phase: Core App Quality
- Platform: All (shared `BackgroundScanCore`); the 10-minute run limit is Android WorkManager's, so Android is where it bites
- Effort and Phase/Platform added 2026-11-29 (Sprint 86 cycle pass 1; the card had none): SVC-EDIT in one shared file plus tests.
- (Harold, 2026-10-06: "3. a" -- confirmed as backlog.) The 5-minute spacing and 6-minute busy cap are per ACCOUNT, so one Android worker scanning several accounts in sequence can exceed WorkManager's ~10-minute run limit and leave an `in_progress` row. Test Background Scan also waits out the spacing (up to 5 minutes with nothing visible), and an account that needs sign-in still waits before it is skipped. Prevention: one spacing budget per worker run in `BackgroundScanCore` (extends the existing `cappedBusyWait` cap), the test trigger exempt, and the sign-in check before the wait.

**F313. Evaluate the No Rule recommender: hide the rules, recommend, compare (~90-150m) Priority 40**
- Phase: Core App Quality
- Platform: Windows DEV (developer tool, extends F267)
- Harold (2026-10-25, verbatim): *"we are trying to build a "best in class"/"World's finest" recommendation system for
  emails marked "no rule" so that the user has a very good idea (still they decide) if the no rule is likely to be a
  safe sender, delete rule and specifically what rule we are recommending they apply. To some extent we can test
  using the kimmeyharold.com emails by assuming no rules on any emails and use the recommendation system to recommend
  and then compare to known rules."*
- R-1: run every content-history email through the recommender as though no rule matched. Compare the suggestion with
  the rule that actually matched: right class (safe or delete), right type (email, domain, entire domain, subject,
  body), and the regex covers the same mail.
- R-2: prevent a self-graded score. Patterns mined (F308, F310) from the same emails they are tested on score too
  high, so train on older mail and test on newer mail (a time split), or hold out one rule at a time.
- R-3: report agreement per class and per type, and list each disagreement. Agreement with the current rules means
  the recommender REPRODUCES them, not that it is right. Harold's own decisions in the content history (69 rows on
  2026-10-25) are the stronger check, and they are reported apart.
- R-4: rerun after each recommender change; record the scores in the sprint plan.
- Depends on: F267, F306; the miners F308, F310.

**F377. Android plugin upgrades: remove the F373 build bridges (builtInKotlin, newDsl, compileSdk override) (~90-180m, estimate unverified) Priority 40**
- Phase: Build toolchain (Android)
- Platform: Android build only; no runtime change intended. Windows and iPhone do not use Gradle.
- Why: Flutter states the `android.builtInKotlin=false` bridge is temporary ("Flutter plans to remove support for
  applying KGP in a future version"); the F373 release build log already warns "Future versions of Flutter will
  fail to build if your app uses plugins that apply KGP". A Flutter upgrade can therefore break the Play build.
- Three bridges in place since F373 (Sprint 87), each with its evidence in the file comment:
  - `android.builtInKotlin=false` (`android/gradle.properties`): with it on, `:battery_plus` failed to apply
    `kotlin-android`; plugins that still apply KGP: battery_plus 5.0.3, google_sign_in_android, msal_auth,
    package_info_plus, webview_flutter_android, workmanager_android, plus the app and our spamfilter_device_state.
  - `android.newDsl=false`: Flutter 3.47.4's own Gradle plugin fails under the new DSL; removable only with a
    Flutter release that supports it.
  - `android/build.gradle.kts` `subprojects { afterEvaluate { ... } }`: raises library modules below compileSdk 36
    to 36 (battery_plus declares 33 and failed `:battery_plus:checkReleaseAarMetadata` under AGP 9.0.1).
    Register q29 = 3 (Harold 2026-12-12): 36 is written by hand while the app reads `flutter.compileSdkVersion`.
    If this bridge must stay, read the value from `project(":app")`'s android extension instead, proven by a
    release AAB build in that sprint. (The comment was corrected in Sprint 87 Task 19.)
- Do: per plugin, check the newest version on pub.dev (changelog plus its `android/build.gradle` at that version in
  the pub cache) for compileSdk >= 34 and no KGP; propose the `pubspec` bumps to Harold (a dependency change is
  always-confirm); then turn `builtInKotlin` on, remove `kotlin-android` from the app and spamfilter_device_state,
  remove the compileSdk override; build the dev APK and the release AAB with `build-with-secrets.py`, run the
  emulator integration tests and the bundle check.
- AC: the release build log has no KGP or "soon be dropped" warning; the three bridges are gone (or each remaining
  one names its blocker); integration tests and the bundle check pass.
- Depends on: Harold's approval of the dependency bumps; `newDsl` also on a Flutter release.

**F384. Replace file_picker on iOS (~60-120m, estimate unverified) Priority 40**
- Phase: iOS build
- Platform: iPhone.
- Why: `file_picker` forces the camera and photo library purpose strings in Info.plist (q22: Apple rejected the
  upload until both keys were added), although the app never uses the camera or photos.
- Do: find what the app uses `file_picker` for (rule import and export), choose a document-only picker or a share
  sheet for iOS, remove the two purpose strings, and confirm with a TestFlight upload that Apple raises no
  ITMS-90683.
- Depends on: Harold's approval of the dependency change.

**F385. Xcode 27 SDK requirement for App Store uploads (~30-60m plus the toolchain update, estimate unverified) Priority 40**
- Phase: iOS build
- Platform: iPhone (the macOS build machine and the `ios.yml` workflow).
- Why: UNVERIFIED -- Apple has required the newest Xcode SDK for uploads each April; if it does again, uploads built
  with the current Xcode stop being accepted around April 2027.
- Do: read Apple's "Upcoming requirements" page first and record the date and wording; then size the update of the
  CI runner image and the local Xcode, and run a TestFlight upload with it.
- AC: the requirement and its date are quoted from Apple's page; the upload path builds with the required SDK
  before that date.

**F376. Prod start-up task clean-up can match the DEV background tasks (~45-75m, estimate unverified) Priority 40**
- Phase: Bug fix (Windows background scanning)
- Platform: Windows Desktop only (Task Scheduler). Android and iPhone do not use it. Customer impact: none known,
  because a Store install has no DEV build beside it; the risk is to the DEV machine's read-only background scans.
- Defect (code, verified): `WindowsTaskSchedulerService.enumerateAccountTasks`
  (`lib/core/services/windows_task_scheduler_service.dart:474-484`) matches `SpamFilterBackgroundScan*` when the
  environment suffix is empty (Prod). That pattern also matches every DEV task (`SpamFilterBackgroundScan_<id>_Dev`).
  Its doc comment says "a dev build never enumerates prod tasks and vice-versa"; the second half is false. The Prod
  start-up reconciliation (`lib/main.dart:541-555`, release builds, MSIX included since F148) deletes each enumerated
  name that is not in its wanted set, and with background off on every Prod account that set is empty.
- Observed 2026-11-30, NOT consistent with the code: the Prod app started 20:13:16 and DEV background scans still
  ran at 20:17, 20:18 and 20:40, so the DEV tasks were not deleted that time. Cause unknown. A candidate, untested:
  the MSIX-packaged app's PowerShell does not see tasks it did not create (the Claude Code shell, same user, also
  lists none of them). Settles it: the Prod diagnostic log line "start-up reconciliation done: N task(s) wanted"
  plus a deletion trace, or a Prod run with the diagnostic log on and a DEV task count before and after.
- Fix: in Prod, exclude names that end with a known non-empty suffix (`_Dev`) from the enumeration (and correct the
  doc comment). Test through the Task 6 (F349) `powerShellRunner` seam: a fake listing a `_Dev` name, Prod
  environment, reconciliation deletes nothing. Mutation: restore the old pattern, the test fails.
- Depends on: none.

**F273. Privacy policy and Data safety revision for the content history and learning (~60m) Priority 40**
- Phase: Core App Quality
- Platform: All (one policy; Play and Microsoft Store)
- Value: keeps the published policy true before any build stores more content or learns from it.
- Scope: the rewrites listed in Section 4.7 "Exactly what would change"; cite the Workspace policy; re-run
  `data_safety_declarations_test.dart`; Play Data safety stays "No" while nothing leaves the device.
- Control and screen: N/A (documents and the website).
- Depends on: Harold's Class-1 decision on R76-4 (and on F272 if it is selected); it is written before
  either ships.

**F240. Body-rule sub-type consistency (~90-150m, estimate unverified) Priority 40**
- Phase: Core App Quality
- Platform: All (shared rule creators and the rules database)
- Effort and Phase/Platform added 2026-11-29 (Sprint 86 cycle pass 1; the card had none): a decision, two creator edits and a stored-row reclassification (DB migration).
- Note 2026-11-29: the "Create rule" page was removed in Sprint 86 (F307), but quick-add code remains (`lib/core/services/rule_quick_action_service.dart`); re-check which creators write body rules before planning.
- Quick-add and the default rule-set split store body rules as `entire_domain`; manual and imported body rules use `keyword`. Same shape as the subject-rule label fix (DB v10). Decide per body pattern kind (URL/domain vs phrase), then align the creators and reclassify stored rows.

**F213. Migrate Android Gmail OAuth off Custom URI schemes to Google Identity Services (~180-300m) Priority 40**
- Phase: Android / Google Play Store Readiness
- Platform: Android only (Windows uses a loopback redirect and is unaffected)
- **Not urgent. Filed so it is not rediscovered under pressure**, which is exactly how F211
  arrived -- as a tester-blocking surprise.
- Google now disables Custom URI schemes BY DEFAULT on newly-created Android OAuth clients,
  because the scheme can be claimed by another app on the device (app impersonation). F211's
  fix re-enables the setting on the existing client, which works today and required no code
  change.
- **But Google describes this as the legacy path.** Verbatim from their developer blog: *"In
  the future, we may disallow Custom URI scheme methods."* The recommended replacement is the
  **Google Identity Services for Android SDK**, which delivers the OAuth 2.0 response directly
  to the app instead of via a registered URI scheme.
- **No cutoff date has been published.** That is the reason to file rather than schedule: there
  is nothing to race, but if Google does set a date, the migration becomes urgent on their
  timetable rather than ours, and it touches the sign-in path every tester uses first.
- **What it would touch**: `flutter_appauth` is built on the custom-scheme mechanism, so this
  is a dependency swap, not a settings change -- `AndroidManifest.xml`'s
  `${appAuthRedirectScheme}` intent filter, `build.gradle.kts:96`'s placeholder derivation, and
  `google_auth_service.dart`. A new Play submission would be required.
- **Do NOT start this speculatively.** Re-check Google's stated position before scheduling; the
  recommendation may change again, and the current setup is working.
- Depends on: nothing. Blocks nothing.
- Source: found 2026-09-11 while verifying Google's current wording for F211 R-2. Sources:
  developers.googleblog.com "Improving user safety in OAuth flows through new OAuth Custom URI
  scheme restrictions"; developers.google.com/identity/protocols/oauth2/native-app.

**F316. Make the fallback export folder visible (~45-90m) Priority 41**
- Phase: Core App Quality
- Platform: All (shared Dart, `export_directories.dart`; Settings > General)
- Defect: when the DEFAULT export folder (`Documents\MyEmailSpamFilter[_Dev]` on Windows,
  `/storage/emulated/0/Documents/MyEmailSpamFilter[_Dev]` on Android) fails its write probe, `ExportDirectories.resolve`
  switches to the app's own folder (Windows: the app-support folder, for DEV
  `%APPDATA%\MyEmailSpamFilter\MyEmailSpamFilter\MyEmailSpamFilter_Dev`; Android:
  `/storage/emulated/0/Android/data/com.myemailspamfilter[.dev]/files/MyEmailSpamFilter[_Dev]`) and logs it to the
  console only, which a release build does not keep. The diagnostic log and per-scan exports then go somewhere the
  user does not look, with no message. A folder the user chose in Settings is never replaced.
- Causes: Windows Controlled Folder Access on Documents; Android 7-10 (no storage permission requested); Android 11+
  refusing a folder left by an earlier install. Sprint 81 Task 9 fixed the one observed cause (probe race).
- R-1: write a `DiagnosticLogger` line when the fallback is used, naming both folders.
- R-2: Settings > General, export folder line: when the fallback is in use, show "Writing to <fallback> (the default
  folder cannot be written)".
- AC: with the probe forced to fail (`debugWritableOverride = false`), the diagnostic line is written and the Settings
  line shows the fallback path. Mutation-verified. Paths above are from the code; confirm on disk at card time.

**F366. Android vitals memory check before February 2027 (~20-30m) Priority 42**
- Phase: Release Readiness (Google Play)
- Platform: Android (Play Console); a fix, if one is needed, is shared Dart code
- Sprint 87: Task 2 recorded the Memory values as "Not enough data for the selected configuration" (closed test only,
  100 or fewer installs), the DEX and bundle explorer values, and the Windows and iPhone "N/A" results, dated
  2026-12-02, in `docs/STORE_VERSION_STATUS.md` "Android vitals memory check (F366, Sprint 87)". No fix card was needed.
- Remainder: re-read Android vitals > Memory when the app has production installs, and re-read the bundle explorer
  on the first bundle uploaded from 0.26.1 (AGP 9.0.1). A value within 20 percent of a threshold (answer/17492799)
  opens a fix card. Must be done before 2027-02-01.
- Depends on: none.
