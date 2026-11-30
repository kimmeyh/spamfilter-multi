# Sprint 87 Backlog Slate

Generated 2026-11-29 (Sprint 86 cycle, after the Phase 8.2 pass-1 sweep) from `docs/ALL_SPRINTS_MASTER_PLAN.md`,
card text copied verbatim. Harold asked for the next 20 in priority order with the recommendation first, and for
the 0.26.0 Microsoft Store and Google Play release prep before scope selection (Phase 8.4, pass 2). The master plan
holds 47 active and 29 HOLD cards; the index below shows the next 20 active and every HOLD item (one line each), and
the details cover the 20. `BACKLOG_REFINEMENT.md` 1.6 asks for every item; Harold's request for this slate is the
next 20 (the rest are listed on request). Not edited after the selection.

## Recommendation for Sprint 87 (Claude)

Start of sprint (carried in): the 0.26.0 store updates and the Fold check of 0.26.0 (F346 stop line and F347 line on
a real phone). iPhone F67a, F304, F67b stay blocked on Apple's approval of enrollment `R6QG2A9SHS`.

Recommended scope, about 280-420 minutes in total:

1. **F365** Trader status (~20-30m, Priority 22): deadline 2027-02-01; the highest-priority card that is not blocked.
2. **F366** Android vitals memory check (~20-30m, Priority 42): deadline before 2027-02-01; Harold reads the same
   Play Console in the same sitting as F365.
3. **F367** Fail the AAB check on a Play-restricted permission (~45-60m, Priority 44): completes the Play compliance
   group from F364; a plugin upgrade could otherwise add a restricted permission without notice.
4. **F371** Time limit on the IMAP server greeting (~45-60m, Priority 46): a real defect on all three platforms; a
   server that never greets leaves the connect waiting with no error and no F347 line.
5. **F349** Windows Task Scheduler test timeouts (~45-60m, Priority 44): the local full suite has shown these 3
   failures since Sprint 83 (recorded in Sprints 83, 84 and 86), so each Phase 5.2 result carries an exception (register q15 deferred it once).
6. **F372** Hook cases that read the live repo (~30-60m, Priority 46): makes the hook suite give the same result
   whatever the sprint state (Sprint 86 saw 232/237, then 237/237 with no file changed).
7. **F370** Task clock robustness (~60-90m, Priority 46): stress-test first; a fix only if a segment is lost.
8. **F369** Retire two Android helper scripts (~15-30m, Priority 46): small, already decided (register q13 = 1).

Optional, if Harold wants more: **F348** (~45-60m, Priority 42), which puts the stale integration test back into the
iOS Simulator gate.

Why not strictly in priority order:
- F67a-F67d and F95 (revised) are blocked on Apple.
- F337, F338 and F339 (Priority 38) are one tooling batch of 255-440 minutes with unverified estimates. That alone
  would fill the sprint; they fit a later tooling sprint.
- F311 and F313 are research or evaluation work, better as a pair in their own sprint.
- F213's card says not to start it speculatively.
- The recommended cards have a deadline (F365, F366), are a user-visible defect (F371), or keep the test suites
  trustworthy (F349, F372, F370).

If Harold prefers strict priority order instead, the first unblocked cards are F365, then F337, F338, F339, F311.

## Candidates at a glance (the next 20 of 47 active, in priority order)

- **F67a. iOS prerequisites: Apple Developer enrollment, build machine, test iPhone, iOS OAuth client (~45-90m plus Apple lead time) Priority 2**
- **F304. iOS build machine and signed build pipeline to TestFlight (~90-180m plus a 120m time-boxed signing setup) Priority 4**
- **F67b. iOS first build and foreground parity validation (~180-300m) Priority 6**
- **F67c. iOS background scan spike on a real iPhone (~120-240m plus a 7-day observation window) Priority 8**
- **F67d. iOS store readiness: privacy manifest, App Privacy, listing, TestFlight, upload (~150-240m plus App Review time) Priority 12**
- **F365. Trader status: confirm the Play Console declaration and gate EEA/UK distribution (~20-30m) Priority 22**
- **F95 (revised). iOS variants: dev and prod side by side on one iPhone (~60-120m) Priority 24**
- **F337. Windows-bound scripts: decide per file, add thin Python entry points where useful (~90-150m, estimate unverified) Priority 38**
- **F338. Audit the rule-data one-off scripts: delete, keep or convert (~45-90m, estimate unverified) Priority 38**
- **F339. Skills: a script for the deterministic part, the skill stays a short `.md` (~120-200m, estimate unverified) Priority 38**
- **F311. Research: known spam and phishing sender sources for delete-rule suggestions (~60-90m research) Priority 39**
- **F263. Background scan spacing: per-worker budget, Test Background Scan, sign-in skip (~60-90m, estimate unverified) Priority 40**
- **F313. Evaluate the No Rule recommender: hide the rules, recommend, compare (~90-150m) Priority 40**
- **F273. Privacy policy and Data safety revision for the content history and learning (~60m) Priority 40**
- **F240. Body-rule sub-type consistency (~90-150m, estimate unverified) Priority 40**
- **F213. Migrate Android Gmail OAuth off Custom URI schemes to Google Identity Services (~180-300m) Priority 40**
- **F316. Make the fallback export folder visible (~45-90m) Priority 41**
- **F366. Android vitals memory check before February 2027 (~20-30m) Priority 42**
- **F360. WinWright runner: restore the screen-reader flag, and find why F124 fails only through the runner (~60-120m) Priority 42**
- **F348. Update the stale sprint62_surfaces integration tests (~45-60m) Priority 42**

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

**F67a. iOS prerequisites: Apple Developer enrollment, build machine, test iPhone, iOS OAuth client (~45-90m plus Apple lead time) Priority 2**
- Sprint 81 status: walkthroughs DONE (`docs/IOS_SETUP.md` Parts A-D). AC-2/AC-3 (enrollment, iOS OAuth client, App
  Store Connect API key) moved to Sprint 82 by Harold, 2026-10-26: *"move to next sprint"*. Creating a new Apple
  Account on the web failed about six times 2026-10-26/27 (Apple's generic refusal). Harold 2026-10-27: enroll with his
  EXISTING Apple ID (the iCloud test email account). The Apple Developer Program License Agreement PDF is dated
  2026-10-27 and kept outside the repo (path in `docs/IOS_SETUP.md`). Sprint 82 starts with Part A.
- Phase: Multi-Platform Readiness
- Platform: iOS
- **Harold 2026-10-23**: Individual (Q1 = 1); build machine = GitHub `macos-26` runner (Q2 = 1); he has an iPhone on iOS 26 (Q3 = 1). Selected for Sprint 81 with F304 and the F67b code.
- Scope: enroll in the Apple Developer Program (99 USD per year) on the account type Harold chooses. Individual needs
  no D-U-N-S Number. Organization needs one: D&B "allow up to 5 business days", then "allow up to 2 business days"
  for Apple (developer.apple.com/help/account/membership/D-U-N-S/, read 2026-10-23), plus a domain website and
  domain email the LLC does not have (`docs/LEGAL_ENTITY.md`). Choose the build machine (F304). Confirm a test
  iPhone on iOS 26. Create the iOS OAuth client in Google Cloud Console with bundle ID `com.myemailspamfilter`
  (mirrors the Android applicationId; ADR-0026) and record the restricted Gmail scope verification status for it.
- Claude writes the console walkthroughs and records the results; Harold performs the console steps.
- Settles UNVERIFIED items: enrollment processing time, seller name shown for the chosen account type, Gmail
  verification for the iOS client.
- Depends on: none (Harold's go decision 2026-10-23; ADR-0050 accepted 2026-10-22).
- Source: target Sprint 81 (OFF HOLD 2026-10-23) -- REMAINDER TO SPRINT 83 (waits on Apple's enrollment approval `R6QG2A9SHS`; card open)

**F304. iOS build machine and signed build pipeline to TestFlight (~90-180m plus a 120m time-boxed signing setup) Priority 4**
- Sprint 81 status: the unsigned `macos-26` compile job is DONE (run 40012148625 green). Signing and the first
  TestFlight build moved to Sprint 82 with F67a (they need the Apple account and API key).
- Phase: Build and Release Infrastructure
- Platform: iOS (build tooling)
- Value: the project has no Mac. Without a build machine nothing in F67b-F67d can run.
- Scope, by Harold's build-machine answer: (a) a GitHub Actions `macos-26` runner (the runner-images README, read
  2026-10-23, lists macOS 26.6.2 with Xcode 26.6 as default) with a `workflow_dispatch` job that builds, signs with
  an App Store Connect API key, and uploads to TestFlight; certificate, provisioning profile and API key live in
  repository secrets, never in the tree; or (b) an owned or rented Mac with interactive Xcode.
- UNVERIFIED: whether macOS runner minutes are free on this public repository. GitHub's billing page says Actions is
  free "for public repositories that use standard GitHub-hosted runners" and does not say whether macOS is one.
- Signing setup is discovery: time-box it at 120m; do not estimate it.
- AC: one command produces a signed build that installs on Harold's iPhone through TestFlight internal testing.
- Depends on: F67a (enrollment and account type).
- Source: target Sprint 81 (NEW 2026-10-23) -- REMAINDER TO SPRINT 83 (waits on Apple's enrollment approval `R6QG2A9SHS`; card open)

**F67b. iOS first build and foreground parity validation (~180-300m) Priority 6**
- Sprint 81 status: code DONE (#511 closed: project, Info.plist, AppDelegate, `PlatformCapabilities` iOS answers;
  unsigned build green, run 40012148625). REMAINDER: the device check (smoke test, IMAP scan, Gmail sign-in, rules,
  review screens, export to Files, notification permission) once F304 delivers a TestFlight build.
- Phase: Multi-Platform Readiness
- Platform: iOS
- Scope: generate the iOS project first (`flutter create --platforms=ios`; whether this runs on Windows is
  UNVERIFIED), bundle ID `com.myemailspamfilter`. The plist, AppDelegate and `PlatformCapabilities` work below needs
  no Mac to write, only to compile, so it lands in Sprint 81.
- `flutter build ios` on Xcode 26 with Swift Package Manager; deployment target iOS 14 (plugin floor);
  Info.plist (`GIDClientID`, reversed-client-ID URL scheme, background modes `fetch`, `BGTaskSchedulerPermittedIdentifiers`,
  `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`); AppDelegate lines for notifications and workmanager;
  fill every `PlatformCapabilities` iOS answer from ADR-0050; smoke test, IMAP scan, Gmail sign-in, rules, review
  screens, export to Files, notification permission.
- Settles UNVERIFIED items: custom-scheme browser fallback, Files app visibility, `drawsUnderSystemBars`.
- Depends on: F67a; F304 for the device check; F294 seam (merged Sprint 80).
- Source: target Sprint 81 (code), Sprint 83 (device check, waits on the first TestFlight build; #523 open) (OFF HOLD 2026-10-23)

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
- Source: target: the sprint after Apple approves enrollment `R6QG2A9SHS` (was Sprint 82; not started, it needs the F67b device check) (OFF HOLD 2026-10-23)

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
- Source: target: after the F67b device check, which waits on Apple's enrollment approval `R6QG2A9SHS` (was Sprint 83) (OFF HOLD 2026-10-23)

**F365. Trader status: confirm the Play Console declaration and gate EEA/UK distribution (~20-30m) Priority 22**
- Phase: Release Readiness (Google Play)
- Platform: Android (Play Console); no app code
- Decided: stay NON-TRADER (register q11 = 1). Harold, 2026-11-24: "I am not charging for the app, therefore a
  non-trader". On Google's page (answer/17594752) no charge meets the profit criterion; the condition the page
  states for a non-trader is no distribution in the EEA or the UK.
- R-1: Harold opens the Console declaration screen and the Play country list for every track; record both. The last
  recorded list (US only) is from 0.14.1 and was not re-checked.
- R-2: add a step to `docs/STORE_RELEASE_PROCESS.md` and the Play country-change procedure: adding an EEA or UK
  country, a price, an in-app product or ads re-decides trader status first.
- Windows and iPhone: no shared code. A Microsoft Store or Apple App Store trader equivalent is unverified.
- Depends on: none.
- Source: NEW 2026-11-24 (Harold, register q12 = 1); DEADLINE 2027-02-01

**F95 (revised). iOS variants: dev and prod side by side on one iPhone (~60-120m) Priority 24**
- Phase: Build and Release Infrastructure
- Platform: iOS
- Scope: separate bundle IDs for dev and prod (ADR-0035 on iOS), so both install on one device; separate OAuth iOS
  clients or URL schemes per variant; separate keychain items and app data by construction (separate bundle IDs);
  TestFlight as the "store" channel. The cross-store multi-variant polish for Windows and Android stays on the
  existing F95.
- Shipping iOS prod-only first departs from ADR-0035 side-by-side for a short period; that is Harold's call.
- Depends on: F67b.
- Source: after the first upload (OFF HOLD 2026-10-23)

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
- Source: NEW 2026-11-01 (Sprint 83 Task 10, F321 R-6)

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
- Source: NEW 2026-11-01 (Sprint 83 Task 10, F321 R-6)

**F339. Skills: a script for the deterministic part, the skill stays a short `.md` (~120-200m, estimate unverified) Priority 38**
- Phase: Process / Tooling
- Platform: Development process.
- Skills: deterministic `startup-check` (130 lines), `full-test` (40), `validate-rules` (31), `deploy-debug` (32); hybrid
  `phase-check` (71) and `memory-save` (139: the script gathers the facts, the model writes the resume string).
  `plan-sprint`, `backlog-refinement` and `first-principles` are GenAI and stay `.md` (no work).
- Do: one Python script per skill under `scripts/`, and the skill `.md` runs it and keeps only the instructions about
  what to do with the output. `startup-check` keeps the staleness checks of `sprint_status.json`.
- AC: each skill produces the same report as before on the current repo (compare outputs); the skills still load.
- Source: NEW 2026-11-01 (Sprint 83 Task 10, F321 R-6)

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
- Source: NEW 2026-10-25 (Harold)

**F263. Background scan spacing: per-worker budget, Test Background Scan, sign-in skip (~60-90m, estimate unverified) Priority 40**
- Phase: Core App Quality
- Platform: All (shared `BackgroundScanCore`); the 10-minute run limit is Android WorkManager's, so Android is where it bites
- Effort and Phase/Platform added 2026-11-29 (Sprint 86 cycle pass 1; the card had none): SVC-EDIT in one shared file plus tests.
- (Harold, 2026-10-06: "3. a" -- confirmed as backlog.) The 5-minute spacing and 6-minute busy cap are per ACCOUNT, so one Android worker scanning several accounts in sequence can exceed WorkManager's ~10-minute run limit and leave an `in_progress` row. Test Background Scan also waits out the spacing (up to 5 minutes with nothing visible), and an account that needs sign-in still waits before it is skipped. Prevention: one spacing budget per worker run in `BackgroundScanCore` (extends the existing `cappedBusyWait` cap), the test trigger exempt, and the sign-in check before the wait.
- Source: backlog (7.7.1 review M-1, M-2, silent-failure LOW)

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
- Source: NEW 2026-10-25 (Harold)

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
- Source: backlog (Sprint 74 retro Category 14a)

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
- Source: (NEW, 2026-09-11 -- found while fixing F211)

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
- Source: NEW 2026-10-26 (Sprint 81 7.7.1 silent-failure L-6b, Harold Q5 = 3)

**F366. Android vitals memory check before February 2027 (~20-30m) Priority 42**
- Phase: Release Readiness (Google Play)
- Platform: Android (Play Console); a fix, if one is needed, is shared Dart code
- Harold opens Play Console > Android vitals > overview > "Memory", and the App bundle explorer. Record the
  90th-percentile values per state and the optimization percentage, or "insufficient data". If a value is near a
  threshold (answer/17492799), open a fix card.
- Depends on: none.
- Source: NEW 2026-11-24 (Harold, register q12 = 1); DEADLINE before 2027-02-01

**F360. WinWright runner: restore the screen-reader flag, and find why F124 fails only through the runner (~60-120m) Priority 42**
- Phase: Process / Testing
- Platform: Windows Desktop
- The runner turns the Windows screen-reader flag on (`run-winwright-tests.ps1:507`) and never turns it off; restore
  the state it found when it ends (`enable-screen-reader-flag.py` has status, enable and disable).
- `test_f124_rule_labels` failed 6 of 6 through the runner at step 2 ("No main window found") and passed 29 of 29
  eight times run directly on the same build (Sprint 85 5.1.5). Ruled out: a background scan, a second window with
  the same title, the window state, the flag, the script. Remaining suspect: WinWright does not retry the main-window
  lookup. Investigate with WinWright's own log.
- Depends on: none.
- Source: NEW 2026-11-18 (Harold, Sprint 85 q11 = 1)

**F348. Update the stale sprint62_surfaces integration tests (~45-60m) Priority 42**
- Phase: Core App Quality
- Platform: All (shared integration test); found on the iOS Simulator, stale on every platform by code reading.
- Evidence (`docs/research/F345_IOS_SIMULATOR_S84.md` section 2): two F175 cases (lines 121 and 150) expect the dialog
  "Background scan in progress" and the button "Wait and start"; the app shows "A scan is already running" with OK
  (`scan_progress_screen.dart` showScanAlreadyRunningDialog), and the check is per account since Sprint 74 while the
  test seeds the row under another account. The F175 negative case (line 182) passes for a weak reason. The F178/F176
  case fails at line 271 (`AccountEmailLabel` text not found); stale or iOS-only is unknown: run it on Windows first.
- Do: rewrite the F175 cases to the current dialog and per-account rule; make the negative case seed the same account;
  settle the F178/F176 cause; then put `sprint62_surfaces_test.dart` back in the iOS Simulator gate.
- Source: NEW 2026-11-06 (Sprint 84 F345 iOS Simulator run 1)

