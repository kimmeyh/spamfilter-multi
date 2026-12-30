# Sprint 88 Plan -- iOS background scans, notifications and App Store readiness; listing refresh; release tooling

**Status**: APPROVED by Harold 2026-12-15 (written 2026-12-13 23:27; Phase 4 execution started 2026-12-15 08:39).
**Branch**: `feature/20261212_Sprint_88` (opened 2026-12-12 from the Sprint 87 branch, Phase 6.6).
**Scope selected by**: Harold, Phase 8.4, 2026-12-13: F67c, F383, F384, F366, F380, F378, F386, F67d.
**Planner model**: Opus 5.5 (top tier, SPRINT_PLANNING.md "Activities Requiring Fable/Opus").
**GitHub cards**: Task 1 #603, Task 2 #604, Task 3 #605, Task 4 #606, Task 5 #607, Task 6 #608, Task 7 #609,
Task 8 #610. (Kept here in the header: the task-clock gate reads card pairs only above the first `##` heading.)

## Objective

Make the iPhone app match the Windows and Android apps for background scans, scan notifications and file
import/export, and get it ready for the public App Store. Refresh all store listing images. Close the Node.js 20
action risk in CI, the Android vitals deadline item, and the own-diff close-out gap.

## Harold's parity directive (verbatim, 2026-12-13) -- applies to every card

> "everything needs to take into account the Windows App, Android app and the iPhone app with the ADR stating that
> everything should be functionally and UI the same unless it cannot be - and where it cannot be it should be
> implemented as a platform exception for what is needed -- this applies to all backend code, frontend code, data,
> architecture, development, security, testing, deployment."

Every card carries a **Parity (ADR-0042)** line: what is the same on Windows, Android and iPhone, and each declared
exception with its `PlatformCapabilities` / `PlatformPolicy` getter and the test of each answer (ADR-0042 as amended
by ADR-0049). Tooling-only cards say "N/A -- tooling only".

## Decisions needed before approval (full text in `docs/DECISION_REGISTER.md`)

- q35. F67c: how a time-boxed iOS background run makes progress (ADR-0050 says "resumes from the existing cursor";
  the code has no such cursor). Recommendation a.
- q36. Build numbers for TestFlight uploads during the sprint. Recommendation a.
- q37. F384: upgrade `file_picker` to 13.x on all three platforms, or replace it. Recommendation a.
- q38. Which Apple devices are available (F67c 7-day window, iPhone and iPad screenshots).
- q39. Keep the iPad in the App Store listing (needs a 13-inch iPad screenshot set) or limit the app to iPhone.
  Recommendation a.
- q40. F67d: how far the App Store step goes this sprint. Recommendation a.

**Answered (Harold, 2026-12-14)**: q35 a ("to be measured and we may decide later after measure for a couple of
sprints"), q36 a, q37 a, q38 b (iPad only), q39 a, q40 a. Cards corrected for q38 = b: the 7-day run and device
checks are on the iPad (Tasks 2-4); the iPhone screenshots come from the iOS Simulator in the `ios.yml` macOS runner
(Task 6). q35 = a: the round-robin time box is built and MEASURED; the design is revisited after a couple of sprints
of measurements (Task 2 R-9, R-11).

## Harold's actions in this sprint

- Answer q35-q40 (before approval).
- Install each TestFlight build on the iPad, keep the iPad on a charger and locked for the 7-day window, and allow
  notifications when asked (Tasks 2-3). Send the iPad screenshots if its screen size is one Apple accepts (Task 6).
- Play Console screenshots for F366: Android vitals > Memory, and App bundle explorer for versionCode 26 (Task 7).
- App Store Connect: enter the App Privacy answers Claude prepares, the listing text and images, and submit for App
  Review (Task 5). Claude cannot open App Store Connect.
- Upload the refreshed listing images in Partner Center and the Play Console (Task 6). Listing-only change.

## Tasks (in execution order)

GitHub cards: see the header.

Sprint total: 890-1530 min of Claude work (about 15-26 h; +30-60m for the q38 = b Simulator capture step), plus the 7-day F67c observation window and Apple's
review time, both of which run in parallel with later tasks.

Model summary (cheapest-first): Haiku x2 (Tasks 1, 7), Sonnet x5 (Tasks 3, 4, 5, 6, 8), Fable/Opus x1 (Task 2).
Expected to run largely as one interactive session (SPRINT_PLANNING.md "Single-session sprints", option a):
assignments reflect task shape; Tasks 1 and 7 are batched to be delegable. `Executed-by` cites this line when the
session model runs a task.

Upload plan: TestFlight upload 1 after Tasks 2-3 (starts the 7-day window as early as possible); upload 2 after
Tasks 4-5 (the App Review candidate). Each uses a dotted build number under q36 = a: 27.0.1 and 27.0.2 (q41 = d,
Harold 2026-12-29); the Phase 8 release upload is 27.1.
Upload 1 done 2026-12-29: run 52635760022 (commit 235afb88), "EXPORT SUCCEEDED", uploaded CFBundleShortVersionString
0.27.0, CFBundleVersion 27.0.1. The push run 52635732680 on the same commit was cancelled (same jobs, no upload).

---

### Task 1 -- F378: GitHub Actions off Node.js 20, plus an iOS build-number input (Priority 46)

**Value**: This prevents every workflow from breaking at once when GitHub removes the Node.js 20 shim, and lets
mid-sprint TestFlight uploads use their own build numbers (q36).

**Requirements**:
- R-1: Audit first: for each action below, read its release notes IN THE SAME TURN and record the first major
  version that runs on Node 24 (quote and URL). Uses (21 lines): `actions/checkout@v4` at `ci.yml:36,83,126`,
  `codeql.yml:44`, `ios.yml:44,69,238,384`; `actions/setup-java@v4` at `ci.yml:85`;
  `actions/upload-artifact@v4` at `ios.yml:182,359,464`; `github/codeql-action/init@v4` and `/analyze@v4` at
  `codeql.yml:47,54`; `subosito/flutter-action@1a449444... # v2.23.0` at `ci.yml:60,90,141`,
  `ios.yml:46,71,240,386`.
- R-2: Bump every use that runs on Node 20 to the first Node 24 major; keep SHA pinning where it exists.
- R-3: (q36 = a) `ios.yml` gains a `workflow_dispatch` input `build_number` (string, optional). When set, the
  `flutter build ios` step passes `--build-number=<value>`; when empty, the pubspec `+N` is used as today. The
  input is validated as one to three dot-separated integers before the build; anything else fails the job with a
  message naming the input.
- R-4: Run `ci.yml` and `ios.yml` (`testflight=false`, so no build number is spent) by `workflow_dispatch` once.

**Affected components / files**: `.github/workflows/ci.yml`, `codeql.yml`, `ios.yml`;
`docs/SPRINT_EXECUTION_WORKFLOW.md` Phase 8 "Platform scope" iOS bullet (build-number text);
`docs/SPRINT_CHECKLIST.md` 8.3c.

**Existing behavior relied on**: the iOS build number comes from the pubspec `+N` and `ios.yml` has no override --
verified at `ios.yml:122-123,177` (research 2026-12-13).

**Old name search**: N/A -- no file, command or setting is renamed; action versions change in place.

**Parity (ADR-0042)**: N/A -- tooling only (CI).

**Dependencies / blockers**: None.

**Acceptance criteria**:
- AC-1: the R-1 table (action, old major, Node 24 major, quote, URL) is in this card at completion.
- AC-2: both dispatched runs are green and a grep of both logs for "Node.js 20 is deprecated" finds 0 lines; the
  run ids and grep counts are recorded.
- AC-3: an `ios.yml` dispatch with `build_number=abc` fails at the validation step; one with an empty input builds
  with the pubspec number (log line from `ios.yml:177`).

**Tests to write**:
- T-1 (AC-3) -- CI run: the two dispatches above (no unit-test harness exists for workflow YAML).

**Definition of Done**: default task-level DoD PLUS: Empty-input case: `ios.yml dispatch with build_number empty`.

**Model**: Haiku -- mechanical version bumps after R-1 is read; the input is a small, specified YAML change.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Opus 5.5 main session -- 15 min (task clock 2026-12-15 08:43 to 2026-12-16 21:17, 1 segment(s)); evidence recorded after CI runs reported; plan said Haiku, see Executed-by
the target ref (a release note alone did not settle upload-artifact v5, which still defaulted to node20), and
the q41 build-number conflict surfaced during the change; both were faster to handle in the main thread.
**Step-types**: CI, DOCS
**Est-Effort**: 30-60m

**Completion evidence (2026-12-16 21:15)**:
- AC-1, R-1 table (each `runs.using` read from the action's `action.yml` at the ref; quotes from the release):
  - `actions/checkout`: v4 (node20) -> v5 (node24). Quote: "Update actions checkout to use node 24".
    URL: https://github.com/actions/checkout/releases/tag/v5.0.0
  - `actions/setup-java`: v4 (node20) -> v5 (node24). Quote (Breaking Changes): "Upgrade to node 24".
    URL: https://github.com/actions/setup-java/releases/tag/v5.0.0
  - `actions/upload-artifact`: v4 (node20) -> v6 (node24); v5 still defaulted to node20. Quote: "now runs on
    Node.js 24 (`runs.using: node24`)". URL: https://github.com/actions/upload-artifact/releases/tag/v6.0.0
  - `github/codeql-action` init and analyze v4: already `using: node24` (read at ref v4); no change.
  - `subosito/flutter-action` 1a449444 (v2.23.0): `using: composite` (`action.yaml:91`); its
    `actions/cache@v5` (`:123,130`) is `using: 'node24'`; pin kept.
- AC-2: CI dispatch run 49556890288 = success; CodeQL run 49556820005 = success; "Node.js 20" annotations = 0 on
  all 7 jobs of both runs. iOS dispatch runs 49556903135 (empty) and 49556940089 (26.1) = success on all jobs
  (TestFlight job skipped, `testflight=false`).
- AC-3: run 49556923715 (`build_number=abc`) failed at validation: "input build_number 'abc' is not one to three
  dot-separated integers (for example 26.1)". Empty input: "CFBundleShortVersionString: 0.27.0" and
  "CFBundleVersion: 27" (pubspec `+27`). `26.1`: "CFBundleVersion: 26.1".
- Commit d3915754. Open item q41 (mid-sprint TestFlight build numbers) is in the decision register.
_**Risk & rollback**_: a new major changes inputs -> read each release note's breaking changes in R-1; revert the
single commit if a dispatched run fails for a reason not fixable in this task.

---

### Task 2 -- F67c: iOS background scans, measured on the iPad (Priority 8)

**Value**: This enables background scanning on iPhone and iPad, the one platform where the Settings switch today
says "this device cannot run background scans".

**Device (q38 = b)**: the device runs and the 7-day window are on Harold's iPad (iPadOS 26). iPadOS uses the same
`BGTaskScheduler` API; whether it grants refresh as often as an iPhone is UNVERIFIED, so the result is recorded as
"iPad" and an iPhone run stays a later item.

**Requirements**:
- R-1: Audit first (research 2026-12-13, re-check at start): Info.plist already has
  `BGTaskSchedulerPermittedIdentifiers` = `com.myemailspamfilter.backgroundscan` and `UIBackgroundModes` = `fetch`
  (Info.plist:40-47); `PlatformCapabilities.backgroundScanMechanism` already returns `bgAppRefresh` for iOS
  (`platform_capabilities.dart:145-152`); the scheduler factory sends `bgAppRefresh` to
  `UnsupportedPlatformScheduler` (`background_scan_scheduler.dart:146-162`). Build only the gaps.
- R-2: Register plugins in the background engine: `AppDelegate.swift` calls
  `WorkmanagerPlugin.setPluginRegistrantCallback` so sqflite, secure storage and notifications exist in the
  background isolate (`WorkmanagerPlugin.swift:36,56-64,349,383`). Proven by the first device run's log, before the
  7-day window starts.
- R-3: Keep the interval: `AppDelegate.swift:26-27` registers with no earliest begin, and
  `registerLaunchHandlerOnce` (`WorkmanagerPlugin.swift:880-888`) keeps that registration, so every later run is
  rescheduled with no earliest begin (:513). Fix so the user's "Scan every" value is the earliest begin of every
  run, including reschedules after a run and after a change in Settings.
- R-4: An `IosBackgroundScanScheduler` behind the existing `BackgroundScanScheduler` interface: schedule, cancel,
  reschedule on interval change, and `Workmanager().initialize` on iOS (`main.dart:352-362` runs it only for
  `workManager` today).
- R-5: (q35 = a) One iOS run covers the enabled accounts in round-robin order, one account per run, inside a
  time box below the iOS limit (budget constant named, value from the device measurement in R-9, starting at 25 s).
  The account whose turn it is gets a scan; the next run starts at the next account. A run stopped by the time box
  records "stopped at time limit" for that account and the account is retried first next run. Gmail's
  `gmail_history_id` still moves only on a completed scan (`email_scanner.dart:1196-1215`).
- R-6: Declared exceptions (ADR-0042, ADR-0050 Exception 1): (a) one BGTask id for all accounts versus Android's
  per-account unique work (`background_scan_scheduler.dart:447-455`); (b) the time box and round-robin;
  (c) the interval is a floor, not a schedule. Each is a `PlatformCapabilities` getter with a test of each answer.
- R-7: Settings > Background, on iOS, shows a warning when Background App Refresh is off for the app
  (`hasBackgroundRefreshSetting` capability proposed at ADR-0050:77-79). Text: "Background App Refresh is off for
  this app. Turn it on in Settings > General > Background App Refresh, or background scans will not run."
  (Device-neutral wording, because it shows on iPhone and iPad, q38 = b.) A button "Open Settings" opens the app's settings page. Windows and Android do not show it (the capability is
  false).
- R-8: Every iOS background launch writes one line to the diagnostic log (context `worker/ios`): launch time,
  account, result (completed, stopped at time limit, skipped with reason, failed with reason), elapsed ms. Same
  shape as the Android `worker/android` lines (`android_background_scan_worker.dart:125-127,411-413,561-575`).
- R-9: 7-day observation on the iPad (q38 = b), locked and on a charger: two Gmail accounts and one IMAP account.
  Per q35 = a this is a MEASUREMENT: the per-run elapsed time and per-account completion are the data for the design
  review after a couple of sprints. Record per
  day: launches, completed scans, time-limit stops, failures, and whether Gmail renewed while locked
  (`renewsGmailWithStoredRefreshToken`, ADR-0050:66-69). The log is pulled by Harold through the Files app
  (export folder) and read by Claude.
- R-10: Decide `BGContinuedProcessingTask` (iOS 26) for keeping a MANUAL scan alive when the user leaves the app:
  read Apple's page in the same turn, quote it, and record the decision in ADR-0050. Implementing it is a backlog
  card if the decision is yes.
- R-11: Amend ADR-0050 (Exception 1 text to match q35 = a, "to be measured and we may decide later after measure for a
  couple of sprints" -- Harold, 2026-12-14; the two plugin defects; the measured numbers); add a backlog card
  "Review the iOS background slice design with N sprints of measurements" to the master plan; fix the
  stale "Sprint 82" text at ADR-0050:8-9, `background_scan_scheduler.dart:152-154`,
  `platform_capabilities.dart:271-274`, `AppDelegate.swift:9`.

**Affected components / files**: `mobile-app/ios/Runner/AppDelegate.swift`;
`lib/core/services/background_scan_scheduler.dart`; `lib/core/platform/platform_capabilities.dart`;
`lib/main.dart:352-362,594-596`; new `lib/core/services/background_scan_ios_worker.dart` (mirrors the Windows and
Android workers); `lib/core/services/background_scan_core.dart` (time-box parameter); `lib/ui/screens/
settings_screen.dart` (warning row); `docs/adr/0050-ios-parity-exceptions.md`; `docs/ARCHITECTURE.md`.

**Existing abstraction checked**: `BackgroundScanScheduler` (factory at `background_scan_scheduler.dart:146`),
`PlatformCapabilities`, `BackgroundScanCore.scanAccount` / `completeAccount` (`background_scan_core.dart:99`) --
the iOS worker CALLS the core; it does not copy it.

**Existing code reused**: `BackgroundScanCore` -- the new worker calls it (grep: `BackgroundScanCore(`);
`DiagnosticLogger` for R-8; `BackgroundScanEnabler` for the Settings switch path.

**Existing behavior relied on**: the core's spacing and budget are 5 min and 6 min (`background_scan_core.dart:
302,306`) -- the iOS path passes its own time box and must not inherit these.

**Port of existing code**: N/A -- new iOS worker that calls the shared core; no code is translated.

**Callers of any guard being changed**: the scheduler factory's `bgAppRefresh` branch (only caller: `main.dart:
594-596`); `BackgroundScanEnabler` result `unsupported` (callers: `settings_screen.dart:1603-1638`) -- iOS now
returns `enabled`; Windows and Android unchanged.
- Tooling that launches or kills the same executable: N/A -- iOS only; no Windows runner or build script change.
- Sibling sites left unchanged: Android per-account scheduling (`background_scan_scheduler.dart:447-455`) and the
  Windows Task Scheduler block (`main.dart:374`) -- unchanged because the iOS branch is selected by
  `backgroundScanMechanism == bgAppRefresh` (`platform_capabilities.dart:145-152`).
- Catches between any NEW throw (or early exit) and the code meant to handle it: the time-box stop -- listed at
  completion with file:line for each catch in `BackgroundScanCore` and the scanner's per-folder catch.

**User-reachable control**: Settings > Background > "Enable background scanning" switch and "Scan every" (existing),
plus the new Background App Refresh warning with "Open Settings" (iOS only).

**Signal fires on**: Fires when iOS reports `backgroundRefreshStatus` is not `available` for the app; on DEV data
N/A (iOS only, no DEV data source), checked on the iPad (q38 = b) with the switch off and on. Inputs that mean "could not
check": the status call fails or returns an unknown value; for these it shows nothing (no warning).

**Scan-mode reach**: both -- the background worker honors each account's scan mode through
`SettingsStore.getEffectiveScanMode`; live-only paths tested by: `background_scan_ios_worker_test` (live-mode case).

**Observable behavior -- before / after**: BEFORE: on iPhone, turning on background scanning shows "Background
scanning is on, but this device cannot run background scans." and no scan runs. AFTER: the switch turns on
without that message; scans run while the phone is locked (as often as iOS allows, not more often than "Scan
every"); a warning row appears when Background App Refresh is off.

**Parity (ADR-0042)**: same Settings controls, same core scan, same result records and log line shape on all three.
Declared exceptions R-6 (a)-(c) and R-7 (iOS-only warning), each with a capability getter and both-answer tests.

**Dependencies / blockers**: Harold's iPad (q38 = b); Task 1 (build-number input) before upload 1.

**Non-functional requirements**:
- Account-scoping: round-robin order and per-account results keyed by account id.
- Platform: all forks through `PlatformCapabilities`; no `Platform.is*` outside `host_platform.dart:18-20`.
- Diagnostic line: reaches the file before the iOS run ends: flushed before `setTaskCompleted`; with the log off:
  not computed; a failed read inside it: writes "state unavailable: <error type>".

**Acceptance criteria**:
- AC-1: on the iPad, a background run with the app closed completes one account scan and writes its R-8 line
  (log excerpt recorded).
- AC-2: after a run, the next run is scheduled with earliest begin = "Scan every" (log line with the requested
  date, from R-3).
- AC-3: 7-day table (R-9) recorded in this card: launches per day, completed, time-limit stops, failures, Gmail
  renewal while locked yes/no.
- AC-4: Given Background App Refresh is off for the app, When Settings > Background opens on iPad, Then the R-7
  warning and "Open Settings" show; on Windows and Android they never show.
- AC-5: ADR-0050 amended and the four stale "Sprint 82" sites fixed (grep "Sprint 82" in those files = 0).

**Tests to write**:
- T-1 (AC-2, R-3, R-4) -- TEST-UNIT `test/unit/core/services/background_scan_scheduler_ios_test.dart`: schedule,
  reschedule and cancel pass the interval as the earliest begin.
- T-2 (R-5) -- TEST-UNIT `test/unit/core/services/background_scan_ios_worker_test.dart`: round-robin order,
  time-box stop records "stopped at time limit" and retries that account first, live and read-only modes.
- T-3 (R-6, R-7) -- TEST-UNIT `test/unit/core/platform/platform_capabilities_test.dart`: each new getter, each
  platform's answer.
- T-4 (AC-4) -- TEST-WIDGET `test/widget/settings_background_refresh_warning_test.dart`: warning shown only when the
  capability is true and the status is off; nothing on "could not check".
- T-5 (AC-1, AC-3) -- device run on the iPad (TestFlight upload 1), read from the pulled log.

**Definition of Done**: default task-level DoD PLUS: each new test mutation-checked; the 7-day table recorded; the
Gmail-renewal result surfaced to Harold as a Class 2 decision if renewal fails while locked.

**Model**: Fable/Opus -- *why not the cheaper tier*: native iOS plugin-registration and scheduling defects across
Swift and Dart, a time-boxed design that amends an accepted ADR, and a 7-day device result to interpret.
**Delegation checklist included in the sub-agent prompt**: N/A (session model)
**Executed-by**: (filled at completion)
**Step-types**: NATIVE-IOS, SVC-EDIT, UI-MOVE, TEST-UNIT, TEST-WIDGET, DOCS
**Est-Effort**: 240-360m (re-estimated from 120-240m, Phase 3.2.2.2: research found the plugin-registration and
interval defects, no iOS scheduler, and no slice cursor) plus the 7-day window
_**Risk & rollback**_: iOS may launch rarely or never in 7 days -> the result is still recorded and decides the help
text (F67d); rollback: the capability getter returns `unsupported` again (one line), restoring today's behavior.

**iPad evidence (TestFlight 0.27.0 (27.0.1), Harold, recorded 2026-12-29 20:14)**:
- AC-4 PASS: with Background App Refresh off for the app, Settings > Background showed the warning; "Open Settings"
  opened the app's page in the iPad Settings app, where Harold turned Background App Refresh back on. Harold:
  "turned off, MyEmailSpamFilter Background tab. I see warning. ... Open Settings, turned background app refresh
  back on".
- AC-1 / AC-3 (T-5, 7-day run): started 2026-12-29 (recorded 20:22) with ONE account. Harold: "using aol account
  with imap instead of gmail. Did a manual scan for all days. Added an exact email safe-sender. Enabled background
  scanning every 5 minutes." R-9 asks for two Gmail and one IMAP account -> register q46 = b (AOL only; Gmail
  renewal "not measured"; Harold 2026-12-29). Length of the run -> register q47 = b (Harold, 2026-12-30): AC-3's
  table covers 2 days, not 7 (Class 3 change to AC-3, approved); Claude reads the log after day 1 and day 2; the
  longer pattern is F387's measurement. "Scan every": Harold wrote "every 10 minutes" (2026-12-30, in answer to the
  Scan Range request), but the log's last schedule change is "every 5m" (2026-12-29 20:19:28) and every later
  "ensure" line reads 5m, so 10 minutes is NOT verified (re-asked 2026-12-30 08:16; Harold: "already told you it
  was set to one day - consider complete", so closed; the day 2 log shows the interval in use). Scan Range: Harold set it to 1
  day on 2026-12-30 ("set to one day scan range"); before that it was "Scan all emails" (log daysBack=0).
- DAY 1 READ (log pulled 2026-12-30 08:05, `ipad/MyEmailSpamFilter/diagnostics/diag_v0.27.0_2026-12-29.log` and
  `_2026-12-30.log`), 2026-12-29 20:27 to 2026-12-30 08:01: background launches by iOS 20 (20:27 to 01:12, about
  every 8-10 min, then none from 01:12 to 07:59, cause unknown); completed 0; time-limit stops 20 (each re-read the
  whole Inbox, 213-229 emails, 21-33 s for the fetch alone, against the 25 s budget); failures 0; the
  anti-starvation line "second time-limit stop in a row, turn passed on" appears from the 2nd run (one account, so
  the turn returns to it). Test Background Scan with 1 day at 07:59:34: COMPLETED in 16.2 s (Found 57, Processed
  2, Deleted 1, No Rule 1; backlog re-scan from UID 234855), "scan/post notification posted"; IMG_0065 shows the row
  with a green check. AC-1 still needs a completed run LAUNCHED BY iOS (the 07:59 run was the in-app test). The
  "Scan all emails" result is backlog F393 (Sprint 89).
- FIRST iOS BACKGROUND LAUNCH (screenshots IMG_0060, IMG_0061, `validation-screenshots/sprint-88/ipad/`): Scan
  History row "Background, Dec 29 08:27 PM", "In progress" at 8:27, then "Not finished", Found 0, Processed 0,
  "The background time limit ended this scan before it finished. A later background scan tries again." iOS
  launched the task about 10 minutes after background scanning was turned on, and the 25 s budget
  (`platform_capabilities.dart:181`) ended it before the message list was read. The manual scan at 08:16 PM took
  40 s (Found 229, all days). AC-1 NOT met yet. Where the 25 s went (connect, login, folder search) needs the
  `worker/ios` and scan lines from the diagnostic log. The row and reason text are the designed behavior (R-5).
- Test Background Scan at about 08:20 PM did not run: Harold, "said that a live scan had run within 5 minutes"
  (`background_scan_core.dart:250-260`, a time-limited run skips instead of waiting out the 5-minute spacing). No
  notification can come from a skipped or time-limited run (`background_scan_ios_worker.dart:384-393`, posts only
  in `complete`). Log pulled from Files > On My iPad > MyEmailSpamFilter > MyEmailSpamFilter > diagnostics.

**Code-complete evidence (2026-12-15 09:38; the card stays OPEN for T-5 / AC-1 / AC-3, the iPad run and the 7-day table)**:
- Built: `IosSchedulerAdapter` (one task, earliest begin = smallest enabled interval, cancel only when none left);
  `background_scan_ios_worker.dart` (dispatcher, resubmit first, one account per run by turns, `worker/ios` line per
  run, awaited); `BackgroundScanCore.scanAccount(timeLimit:)` (spacing wait -> skip, no busy retry, stop timer ->
  `timeLimited` with `timeLimitReason`); `EmailScanProvider.requestStop`; `AppDelegate.swift` (registrant callback,
  `registerLaunchHandlers()` before `registerPeriodicTask`, channel `com.myemailspamfilter/ios_background`);
  `main.dart` iOS initialize + start-up `ensureScheduled`; `BackgroundRefreshWarningRow` in Settings > Background;
  Test Background Scan on iOS runs `iosRunTestScan` in the app (parity with Windows; it said "not supported").
- Anti-starvation bound (inside q35 = a, to name to Harold at MV): a second time-limit stop in a row passes the turn on.
- R-10: `BGContinuedProcessingTask` NOT used; Apple's request page (iOS 26.0): "The app submits this request from the
  foreground. Submission needs to occur as a result of a person's action". Recorded in ADR-0050; no backlog card.
- R-11: ADR-0050 amended ("Amendment (Sprint 88, F67c R-11)"); master plan F387 added; ARCHITECTURE.md updated.
  AC-5 grep "Sprint 82" in ADR-0050, `background_scan_scheduler.dart`, `platform_capabilities.dart`,
  `AppDelegate.swift` = 0. (`gmail_sign_in_notifier.dart:35` "Wiring is F67c (Sprint 82)" is notification wiring:
  fixed by Task 3, F383.)
- Catch walk for the new stop (Sprint 75 IMP-3): the stop is a `ScanCancelledException` from the scanner's
  `_cancelCheckpoint` (`email_scanner.dart:302, 524, 737`). Catches on the way: `email_scanner.dart:665` per-folder
  (rethrows); `generic_imap_adapter.dart:744` per-folder (rethrows); `email_scanner.dart:2160` No Rule presence
  (rethrows); `email_scanner.dart:1297` scanInbox (records `interrupted` with the pending reason, returns normally).
  `background_scan_core.dart:663` (`ScanAccountBusyException` only) and `:737` (`TimeoutException` only) do not
  match it. The core then returns `timeLimited` (checked before the F238 branch, proven by mutation 2).
- Callers: `BackgroundScanSchedulerFactory.instance` bgAppRefresh -> `IosSchedulerAdapter` (was unsupported):
  `BackgroundScanEnabler.schedule` now returns `scheduled` on iOS; `settings_screen.dart` cancel path calls
  `IosSchedulerAdapter.cancel` (keeps the task while another account is on); `main.dart:601` F264 migration is
  unchanged (its `canSchedule` excludes bgAppRefresh). Windows and Android branches unchanged (no `timeLimit`).
- Tests: T-1 `test/unit/core/services/background_scan_scheduler_ios_test.dart` (10); T-2
  `test/unit/core/services/background_scan_ios_worker_test.dart` (16) and `test/unit/services/f67c_time_limit_test.dart`
  (4, real core with a probe platform); T-3 in `test/unit/platform/platform_capabilities_test.dart` (6 hosts) plus
  the iOS member map in `test/core/platform/platform_capabilities_ios_test.dart`; T-4
  `test/widget/settings_background_refresh_warning_test.dart` (8); policy
  `test/policy/ios_background_task_id_test.dart` (2). Gate counts updated with reasons
  (`background_scan_scheduler_test.dart` 4 -> 7 labelled adapter calls, main.dart labels 1 -> 2).
- Mutation (`scripts/mutation-test.py`): 14 KILLED. Two first-pass results were spec faults, rewritten: removing the
  first `requestStop` SURVIVED because the 1 s retry stops the scan anyway (rewritten: the timer never fires ->
  KILLED); dropping the `couldNotCheck` case was INVALID (non-exhaustive switch; rewritten -> KILLED). The policy
  order check SURVIVED once: it matched `registerLaunchHandlers()` inside the AppDelegate COMMENT; fixed to match the
  `WorkmanagerPlugin.` call statements -> KILLED.
- What the tests do NOT catch: whether iOS launches the task, how long a run really gets, and a stop landing inside
  one long IMAP fetch (T-5 on the iPad).
- DEFECT FOUND LATER (2026-12-16, Task 4 full suite, log written at 22:09; fixed in the Task 4 commit): under suite load,
  `f67c_time_limit_test` "a scan past the limit" read "Cancelled by the user" instead of the time-limit reason. The
  stop landed after the scan took its lease and before `startScan` finished; `_startHeartbeat` cleared the pending
  reason while the coordinator's cancel flag stayed set, so the row lost its reason. On a real iPad this is the
  same race when a run's limit passes during scan start-up (a slow sign-in). Fix: `EmailScanProvider.requestStop`
  returns false until `startScan` has reset its stop state; the 1 s retry then delivers the stop with its reason.
  Callers (grep `.requestStop(`): only `background_scan_core.dart:639` (first try) and `:641` (the periodic retry),
  so a refused call is always asked again.
  New deterministic test in `f67c_time_limit_test.dart`; mutation 2 of 2 KILLED (`scratchpad/race_mutation.json`).
  Passed in isolation before (3 runs), which is why the Task 2 suite did not show it.
_**Decision-class interrupts**_: q35 (Class 1, before approval); Gmail renewal while locked fails -> Class 2, surface
with the 7-day result.

---

### Task 3 -- F383: Scan notifications on the iPhone, same as Windows and Android (Priority 30)

**Value**: This enables the scan-complete notification and its permission prompt on the iPhone, which today has
neither.

**Requirements**:
- R-1: Audit first: `flutter_local_notifications` 22.3.2 supports iOS (`IOSFlutterLocalNotificationsPlugin`); the
  UNUserNotificationCenter delegate is already set (`AppDelegate.swift:19`); `notificationDelivery` returns
  `iosAlert` and `requestsNotificationPermissionAtRuntime` is true for mobile (`platform_capabilities.dart:267,
  276-282`). Build only the gaps below.
- R-2: Add Darwin initialization settings to `scan_complete_notifier.dart:156-164` with all three
  `request*Permission` flags false, so no prompt appears at startup.
- R-3: The permission prompt appears when the user turns on background scanning (the same moment as Android):
  `BackgroundScanEnabler.requestNotificationPermissionIfNeeded` (`background_scan_enabler.dart:58-65`) resolves the
  iOS implementation too. A denied permission shows the same text Android shows today (re-used, not copied).
- R-4: The iOS notification has the same title and body as Android (the rich body, not the Windows plain body):
  replace the `_isAndroid` choice (`scan_complete_notifier.dart:132-134`) with a capability.
- R-5: Tapping the notification opens the same screen as on Android: `notification_tap_handler.dart:103-107`
  returns true for iOS.
- R-6: `_pluginShow` checks "notifications enabled" on iOS as on Android (`scan_complete_notifier.dart:381-395`).
- R-7: Background notifications post from the iOS worker (Task 2) after a run with results, matching ADR-0048.

**Affected components / files**: `lib/core/services/scan_complete_notifier.dart`,
`lib/core/services/background_scan_enabler.dart`, `lib/core/services/notification_tap_handler.dart`,
`lib/core/platform/platform_capabilities.dart`, `docs/adr/0050-ios-parity-exceptions.md` (notification text).

**Existing abstraction checked**: `PlatformCapabilities.notificationDelivery`,
`requestsNotificationPermissionAtRuntime` -- reused; a new getter only if R-4 needs one (`notificationBodyStyle`).

**Existing code reused**: Android permission-denied text and flow in `background_scan_enabler.dart` -- called, not
copied (grep: `requestNotificationPermissionIfNeeded`).

**Existing behavior relied on**: the tap handler returns false for iOS -- verified at
`notification_tap_handler.dart:103-107`.

**Callers of any guard being changed**: `_isAndroid` (`scan_complete_notifier.dart:132-134`) -- callers listed at
completion with what each now does on Windows, Android and iOS.
- Sibling sites left unchanged: Windows plain-body path -- kept for Windows by the new capability answer.

**User-reachable control**: Settings > Background > "Enable background scanning" (prompt on first turn-on); the
notification itself in Notification Center; tap opens the results screen.

**Scan-mode reach**: both; live-only paths tested by: `scan_complete_notifier_ios_test` (live-mode body case).

**Observable behavior -- before / after**: BEFORE: iPhone never asks for notification permission and shows no scan
notification. AFTER: turning on background scanning asks once; after a scan with results, a notification with the
same text as Android appears; tapping it opens the same screen.

**Parity (ADR-0042)**: same text, same trigger, same tap target on all three. Exceptions: Windows keeps its plain
body (existing); iOS prompt timing equals Android's (no exception).

**Dependencies / blockers**: Task 2 (background runs post R-7).

**Acceptance criteria**:
- AC-1: Given a fresh iPhone install, When the user turns on background scanning, Then the iOS permission prompt
  appears once and not at app start.
- AC-2: after a manual scan and after a background run with results, the iPad (q38 = b) shows a notification whose text
  matches the Android text for the same counts (screenshot plus the test).
- AC-3: tapping it opens the same screen as Android.

**Tests to write**:
- T-1 (AC-2, R-4, R-6) -- TEST-UNIT `test/unit/core/services/scan_complete_notifier_ios_test.dart`.
- T-2 (AC-1, R-3) -- TEST-UNIT `test/unit/core/services/background_scan_enabler_test.dart` (iOS case).
- T-3 (AC-3) -- TEST-UNIT `test/unit/core/services/notification_tap_handler_test.dart` (iOS case).
- T-4 -- device check on the iPad (q38 = b) with TestFlight upload 1.

**Definition of Done**: default task-level DoD PLUS: each new test mutation-checked.

**Model**: Sonnet -- *why not the cheaper tier*: a permission flow and a capability change across four shared
services with platform branches.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: (filled at completion) -- running in the Opus 5.5 main session, not Sonnet: R-7 depends on the
iOS worker written in Task 2 in this session, and the plugin-source checks below needed that context.
**Step-types**: SVC-EDIT, TEST-UNIT
**Est-Effort**: 120-240m

**iPad evidence (TestFlight 0.27.0 (27.0.1), Harold, recorded 2026-12-29 20:14)**:
- AC-1 PASS (on iPad; q38 = b, no iPhone): turning on "Enable Background Scanning" brought the iOS notification
  prompt, which Harold allowed. Harold: "Enabled Background Scanning, pop-up to send notifications, allowed". It
  did not appear at app start (it came at the toggle).
- AC-2 / AC-3 (notification text, tap): NOT MET YET. Harold reported "Task 3 - completed" at 20:22, but his later
  report (20:35) shows the Test Background Scan was skipped ("a live scan had run within 5 minutes") and the one
  background run hit the time limit; neither path posts a notification, so no notification was shown. Corrected
  2026-12-29 20:35. Needs a run that completes (see Task 2 first launch).
- 2026-12-30: the 07:59 Test Background Scan completed and the log reads "notification posted"; no screenshot of
  the notification or of a tap yet (asked 2026-12-30 08:16).
- AC-2 / AC-3 disposition (Harold, 2026-12-30, received after 08:19): "went by too fast to get a screen capture -
  popped up, then went away - consider complete". Read as: the banner appeared (AC-2 by Harold's sighting plus the
  log line); AC-3 accepted by Harold without a tap on 27.0.1. The tap fix above ships in 27.0.2; the tap is one
  Manual Validation step on 27.0.2 (Notification Center keeps the notification after the banner goes away).
- DEFECT FOUND (iPad log, recorded 2026-12-30 08:16; fixed in the commit after this line): at app start the log
  reads "[notify/tap] did NOT register (plugin returned false)". The real iOS plugin answers NO to `initialize`
  when no permission is requested (flutter_local_notifications 22.3.2 `FlutterLocalNotificationsPlugin.m:554-556`),
  which R-2 makes the case, while the tap callback is set on the Dart side before the call
  (`platform_flutter_local_notifications.dart:730-731`). `ensureInitialized` read NO as failure, left
  `_pluginInitialized` false, and the next post in the UI process (the in-app Test Background Scan) initialized
  again with no callback, dropping the tap handler. The T-3 test passed because its mocked channel answered true.
  Fix: on iOS a returned call counts as registered; the mock now answers false like the plugin. Callers of
  `ensureInitialized`: `NotificationTapHandler.initialize` (now true on iOS, no false log line), `_pluginShow` and
  `ensureAndroidChannels` (ignore the value; on iOS they now skip re-initializing). Android and Windows unchanged
  (`ok == true` path). Tests: `scan_complete_notifier_ios_test.dart` + `scan_complete_notifier_test.dart` 20 passed;
  analyze clean; mutation 2 of 2 KILLED (`scratchpad/mut_tap.json`). What it does NOT catch: whether iOS delivers
  the tap to the callback, and a cold-start tap (T-4 on 27.0.2). Retro item: a mocked plugin channel must return
  what the plugin source returns for our settings ("correct abstraction, wrong mock").
- Full suite with the tap fix (2026-12-30): plain `flutter test` 3841 passed, 2 failed, both load-only (pass alone):
  (1) `r76_4_scanner_capture_test` "2 stored." -- mechanism: a fixed 300 ms real-time wait for the row's database
  count; fixed to wait up to 10 s and return once the text shows (4 of 4 pass, analyze clean, mutation "switch off
  before the scan" KILLED). (2) `f259_gmail_label_cursor_test` "a folder that is not on the account is skipped",
  30 s test timeout -- cause unknown (the run kept no per-test timing; the Sprint 85 5.2 line records a sibling in
  the same file failing under load, also unproven); settles with a timed run of that file under load. Retro item.
  `python scripts/run-full-suite.py --label s88-tapfix` (08:46-08:52): 3843 passed, 15 skipped, 0 failed, 0 load
  failures.

**Code-complete evidence (2026-12-16 21:39; the card stays OPEN for T-4 / AC-1 to AC-3 on the iPad with TestFlight
upload 1)**:
- R-1 audit result: `notificationDelivery` = `iosAlert` and `requestsNotificationPermissionAtRuntime` = true were
  already in place; the gaps were the Darwin settings, the iOS permission request, the details, the off check and
  the tap registration.
- R-2: `ScanCompleteNotifier.initializationSettings` has `iOS: DarwinInitializationSettings` with the three
  `request*Permission` flags false.
- R-3: `BackgroundScanEnabler.requestNotificationPermissionIfNeeded` also calls
  `IOSFlutterLocalNotificationsPlugin.requestPermissions(alert: true, sound: true)`. Android shows NO in-app text
  on a refusal (only the OS prompt; the refusal is logged), so "the same text Android shows" is none on both.
- R-4 DEVIATION (recorded, not a decision-class change): the card asked for the Android rich (HTML) body on iOS.
  The plugin sets the iOS body as plain text (`content.body = arguments[BODY]`, flutter_local_notifications
  22.3.2 `FlutterLocalNotificationsPlugin.m:720`), so `<s>` would show as literal tags. iOS shows the plain
  body: the same words as Android, the mode word in the title, as on Windows. No new capability getter: the body
  follows `notificationDelivery` (HTML only for `androidChannel`). ADR-0050 records the exception.
- R-4 details: `scanDetailsFor` / `signInDetails` switch on `notificationDelivery`. iOS scan posts have no sound
  (the Android scan channels are Importance.low; the plugin adds sound only when `presentSound` is true,
  `.m:851-852`); the sign-in-needed post has sound (Android default importance).
- R-5: `NotificationTapHandler.registersTaps(iosAlert)` = true. A tap while the app is closed starts it on its first
  route (Review No Rule Items, F135), as on Android; neither platform reads `getNotificationAppLaunchDetails`.
- R-6: `_pluginShow` reads `checkPermissions` on iOS; `notificationsOffReason` turns "off" (not authorized and not
  provisional) into a logged failure, as Android's `areNotificationsEnabled` check does.
- R-7: already met by Task 2: `background_scan_ios_worker.dart:393` posts through `ScanCompleteNotifier.post`.
  Only background workers post on any platform, so AC-2 "after a manual scan" applies to no platform; the iPad
  check uses a background run and the in-app Test Background Scan.
- Found while building R-5: on iOS and Android, `initialize` replaces the plugin's tap callback
  (`platform_flutter_local_notifications.dart:730` iOS, `:157` Android). The iOS Test Background Scan posts in the
  UI process, so its `initialize` would have dropped the tap handler. New `ScanCompleteNotifier.ensureInitialized`
  initializes once per isolate. Windows was never affected: its `initialize` returns early once ready
  (flutter_local_notifications_windows 3.1.1 `ffi.dart:68-70`).
- Callers of the changed guards: `_isAndroid` now only picks channels and the HTML body in `post` (Windows: plain
  body, in-app choice, unchanged; Android: unchanged; iOS: plain body, in-app choice). `postSignInNeeded` uses
  `signInDetails` (Windows and Android details unchanged). `ensureInitialized` callers: `NotificationTapHandler.
  initialize` (with the tap callback; always initializes), `_pluginShow` and `ensureAndroidChannels` (no callback;
  skip once this isolate registered). Android worker isolate: the first call initializes as before.
- Catch walk for the new `StateError` (iOS off): thrown in `_pluginShow`, caught by `_deliver` (logged to the
  diagnostic log, `scan/post`), returned as `ScanNotificationOutcome.failed`; the iOS worker's R-8 line records it.
  Same path as Android.
- Stale text fixed: `gmail_sign_in_notifier.dart` ("Wiring is F67c (Sprint 82)"), `platform_capabilities.dart`
  ("until F383 ... wires it"), `notification_tap_handler.dart` ("Not covered: iOS").
- Tests: `test/unit/core/services/scan_complete_notifier_ios_test.dart` (11; T-1, T-2 and T-3 in one file, because
  all three drive the real iOS plugin through its mocked method channel). Notification and platform suites: 89
  passed. Analyze: no issues.
- Mutation (`scratchpad/f383_mutations.json`): 10 of 10 KILLED (startup prompt, HTML body on iOS, Windows details on
  iOS, scan sound, off check, provisional, `_pluginShow` not asking iOS, enabler without alert, taps not registered,
  re-initialize dropping the callback).
- CORRECTION (2026-12-16, time not recorded): commit 2e495d02's message says "full suite green". It was NOT: the run had 1
  failure (`test/unit/scan_complete_notifier_test.dart:140`, a source gate on the old `_pluginShow` text). The
  background command printed only the shell's exit code (0, from `echo`) and I read that as a pass. Gate updated
  in the Task 4 commit. Retro item: a background suite command must print the summary line, not an exit code.
- What these tests do NOT catch: what iOS does with the calls (the prompt, the banner, the tap reaching the
  callback, a cold-start tap), and a tap on a notification posted by the background engine's separate plugin
  instance being routed to the wrong engine (one notification-center delegate per process). T-4 on the iPad
  settles these.

---

### Task 4 -- F384: file_picker without the camera and photo purpose strings (Priority 40)

**Value**: This removes the camera and photo-library purpose strings that the app does not use, which an App Store
reviewer can question.

**Requirements**:
- R-1: Facts (read 2026-12-13): `file_picker` 8.3.7 is used for YAML export (`saveFile`,
  `yaml_import_export_screen.dart:72-79`), YAML import (`pickFiles(FileType.any)`, :749-751) and the CSV export
  folder (`getDirectoryPath`, `settings_screen.dart:1564`); no media `FileType` is used. Its Swift Package Manager
  manifest hard-codes `PICKER_MEDIA` and depends on DKImagePickerController. In 12.0.0 that dependency chain was
  removed ("Removed DKImagePickerController / DKPhotoGallery dependency chain", pub.dev changelog); 13.6.3's
  `file_picker_darwin/Package.swift` has no media defines, but the photo-library picker is still built in.
- R-2: (q37 = a) Upgrade `file_picker` 8.3.7 -> 13.6.3 on all three platforms; adapt the three call sites to the
  13.x API; keep behavior identical on Windows and Android.
- R-3: Remove `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` (Info.plist:54,56, added in
  c62d6eac).
- R-4: The test is Apple's: TestFlight upload 2 with the strings removed. If Apple raises ITMS-90683 again, restore
  the two strings in the same task and surface the fallback (q37 option b) as a new decision; do not switch
  packages without Harold.
- R-5: Minimum iOS version: 13.x needs iOS 14.0; the project is at 15.0 (`project.pbxproj`) -- no change.

**Affected components / files**: `mobile-app/pubspec.yaml`, `pubspec.lock`,
`lib/ui/screens/yaml_import_export_screen.dart`, `lib/ui/screens/settings_screen.dart`,
`mobile-app/ios/Runner/Info.plist`.

**Existing behavior relied on**: no media picker is used -- verified by grep of `FileType.` in `lib/` (research
2026-12-13: only `custom` and `any`).

**Old name search**: N/A -- the package name stays `file_picker`; only its version changes.

**Port of existing code**: N/A -- version upgrade, not a port.

**Callers of any guard being changed**: N/A -- no guard changes.

**User-reachable control**: Settings > Import/Export (YAML) "Export rules", "Export safe senders", "Import";
Settings > CSV export folder "Choose folder" -- all unchanged in look.

**Scan-mode reach**: N/A -- no scan code changes.

**Observable behavior -- before / after**: BEFORE and AFTER the same on all three platforms (same dialogs, same
files). The only change: the iPhone app no longer declares camera and photo access.

**Parity (ADR-0042)**: one package, one code path on all three; no new exception.

**Dependencies / blockers**: q37 answer (dependency change needs Harold's approval).

**Acceptance criteria**:
- AC-1: `flutter test` green; export, import and folder choice work on Windows (WinWright or manual) and Android
  (emulator) as before.
- AC-2: TestFlight upload 2 is accepted with no ITMS-90683 email (Harold confirms) and Info.plist has 0
  `*UsageDescription` keys for camera and photos.
- AC-3: export and import work on the iPad (q38 = b; Files app shows the exported YAML; import reads it back).

**Tests to write**:
- T-1 (AC-1) -- existing `test/widget/yaml_import_export_screen_test.dart` and settings tests, updated to the 13.x
  API; a test that fails if a media `FileType` is used (policy, `test/policy/file_picker_media_test.dart`).
- T-2 (AC-2, AC-3) -- device check with TestFlight upload 2.

**Definition of Done**: default task-level DoD PLUS: Empty-input case: `file_picker_media_test` on a file with no
`FileType` use passes and reports how many files it read.

**Model**: Sonnet -- *why not the cheaper tier*: a five-major-version upgrade of a plugin used on three platforms.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: (filled at completion) -- running in the Opus 5.5 main session, not Sonnet: the upgrade hit a
`win32` version conflict and two plugin-behavior questions (Windows save writes the file; Android folder path vs
URI) that needed the plugin sources read here.
**Step-types**: SVC-EDIT, UI-MOVE, TEST-WIDGET
**Est-Effort**: 90-180m

**iPad evidence (TestFlight 0.27.0 (27.0.1), which already has file_picker 13.x; Harold, recorded 2026-12-29 20:22)**:
- AC-3 PASS. Export: "did an export or rules and safe senders, replacing the prior files"; IMG_0057 "Exported 426
  safe senders to .../Documents/rules_safe_senders.yaml". Import (IMG_0062 to IMG_0064, 08:32-08:33 PM): "Merged
  safe senders: 0 added, 426 skipped as duplicate, 0 skipped as invalid"; Import Rules dialog read "rules 2.yaml"
  from the Files app (1824 rules), "Merged rules: 0 added, 1824 skipped as duplicate, 0 skipped as invalid".
- AC-2 PASS on 27.0.1 (recorded 2026-12-30 00:37). 27.0.1 already holds file_picker 13.x, so it is a valid AC-2
  build in place of upload 2. Harold read Build Uploads > Complete: "ITMS-90725: SDK version issue... must be built
  with the IOS 27 SDK or later, included in Xcode 27 or later". Read as the only warning, so no ITMS-90683 (Harold
  can correct). Info.plist: 0 `*UsageDescription` keys (counted 2026-12-30). ITMS-90725 is a separate future
  requirement, tracked as F385 (assigned to Sprint 89).

**Code-complete evidence (2026-12-16 22:07; the card stays OPEN for AC-2 / AC-3, TestFlight upload 2 and the iPad)**:
- R-2 dependency facts: every `file_picker` 12.x and 13.x needs `win32` ^6.3.0 (through `windows_file_picker`);
  `package_info_plus` 9.0.1 and `flutter_secure_storage_windows` 4.1.0 pin `win32` ^5 (pub solver output). The
  smallest set that resolves: `file_picker` 13.6.3, `package_info_plus` 9.0.1 -> 10.2.2 (10.0.0's only break is
  the `win32` 6 bump and platform minimums: Flutter 3.41.6, iOS 13; we have 3.47.4 and iOS 15), and
  `flutter_secure_storage_windows` 4.1.0 -> 4.2.2 (4.2.0 "Fix DPAPI FFI calls for compatibility with `win32`
  6.0.0"; 4.2.1 and 4.2.2 fix concurrent-access data loss and locking; no storage-format change).
  `flutter_secure_storage` stays 10.3.1. 16 lock entries change.
- R-2 call sites: (1) `saveYamlExport` takes a `SaveFileDialog` seam (`FilePicker` is a final class of static
  methods since 11.0.0) and passes the bytes on every platform; the plugin writes the file and returns a `Uri`
  (file path shown for `file:`, the URI text otherwise). The YAML filter moves to `saveExtensions` in the Windows,
  Apple and Linux options (`allowedExtensions` on `saveFile` is deprecated in 13.6). (2) Import uses
  `FilePicker.pickFile`; with the default `AndroidOptions` no SAF options are sent, so Android still copies to the
  cache and returns a path (`file_picker_android.dart:119-122`). (3) The export folder keeps
  `FilePicker.getDirectoryPath` (deprecated, ignore comment with the reason): it sends no SAF options and Android
  returns a filesystem path (`FileUtils.kt:110-122`); `pickDirectory` always returns a `content://` URI on Android,
  which the `Directory` check and every export writer cannot use.
- R-2 behavior change on Windows, register q42 (answered a, Harold 2026-12-26: accept): `windows_file_picker` 2.2.0 `saveFile` writes
  the bytes itself (`file_picker_windows.dart:293-296`) and has no path-only option, so the `Archive/` backup of a
  replaced export cannot be made. Built as q42 option a (the dialog's "replace?" question is the guard).
- R-3: `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` removed. `file_picker_darwin` 2.7.1
  references only `PHPickerViewController` (`IOSFilePickerHandler.swift:11,161,333`); no `UIImagePickerController`,
  camera or `PHPhotoLibrary` authorization call. The F367 gate (`platform_permissions_test.dart`) now allows no key.
- R-5: iOS minimum 15.0 is above 13.x's 14.0; no change.
- Tests: `yaml_export_save_test.dart` rewritten for the 13.x contract (10 pass); new
  `test/policy/file_picker_media_test.dart` (2 pass; read 172 files under lib/; a probe proves it fails on a media
  type and skips comments). Mutation (`scratchpad/f384_mutations.json`): 5 of 5 KILLED (camera key back, media
  FileType, empty bytes, Windows filter lost, file URI shown as URI text).
- Stale text fixed: `export_directories.dart` (8.3.7 -> 13.6.3 source line for `EXTRA_INITIAL_URI`).
- What these tests do NOT catch: the real dialogs on each platform, Apple's ITMS scan (AC-2), and the Windows
  credential store under the new plugin (AC-1 Windows run).
- Full suite (2026-12-16): run 1 had 3 failures -- two stale source gates (`scan_complete_notifier_test.dart:140`
  from Task 3, `yaml_service_version_header_test.dart:97` from this task), both updated, and the Task 2 race (see the
  Task 2 card, fixed here). Run 2: 3819 passed, 15 skipped, 1 failed:
  `test/ui/screens/f239_sign_in_again_test.dart` "a flagged Gmail account offers Sign In Again ..." -- "A Timer is
  still pending even after the widget tree was disposed". PRE-EXISTING: the test and `account_selection_screen.dart`
  were last changed in Sprint 86 (8f73ddd5); no Sprint 88 change touches them. Passes 3 of 3 alone; reproduced 2 of
  10 completed runs with six copies in parallel (CPU load). **Cause unknown.** Hypothesis, not proven: the test's
  fixed 300 ms REAL-clock waits after the tap are too short under load, so part of the sign-in work lands in the fake
  zone after the 6 s drain. What would settle it: print the pending timer's creation stack in the failing run. Logged
  for the retrospective (a test-reliability finding); not fixed in this task.
  Run 3 (with Task 5's Settings row, log 2026-12-16 23:07): 3827 passed, 15 skipped, 2 failed -- f239 again, and
  `f248_settings_log_location_test.dart:102` (the reset button still shown after one pump; same class: a fixed
  200 ms real wait, the hook suite was running at the same time). f248 passed alone and now waits for the rebuild,
  bounded to 2 s (fixed in the Task 5 commit). Run 4 (finished by 23:22): **3829 passed, 15 skipped, 0 failed**.
- AC-1 Windows (2026-12-16, finished by 22:47, DEV build from `build-windows.ps1`, exe 22:40, WinWright through UI
  Automation invoke; screenshots `scratchpad/t4_ac1_*.png`):
  - Settings > General > Export folder > "Browse for folder": the native "Select export folder" dialog opened;
    Cancel left the folder unchanged (`getDirectoryPath`).
  - Settings > Import / Export YAML > Export Safe Senders: the save dialog opened IN the export folder
    (`initialDirectory` honored), type filter "Files (*.yaml,*.yml)" (`saveExtensions`), default name
    `rules_safe_senders.yaml`. Saved to a new scratchpad file: 17,604 bytes, header
    `# Exported by MyEmailSpamFilter 0.27.0 on 2026-12-16`, 403 entries, no BOM; the green status panel showed.
  - Import Safe Senders: the open dialog showed "All Files (*.*)" (`FileType.any`); picking the exported file
    brought up the Merge dialog reading "403 safe senders in the file" (`pickFile` path read); Cancelled, no data
    changed.
  - Credentials under `flutter_secure_storage_windows` 4.2.2: Select Account listed all 5 saved accounts; the
    new exe's background scans at 22:43 (Yahoo) and 22:45 (AOL) loaded "5 total accounts" from
    `SecureCredentialsStore` and signed in (AOL: "Processed: 4 ... Errors: 0", `dev_background_scan_*_v0.27.0.log`).
  - Automation note: coordinate mouse clicks did not land (1.25 DPI); invoking by accessible name worked. The
    open dialog's Open button invoke did not submit; Enter in the file-name field did.
- AC-1 Android (2026-12-16, finished by 23:04, debug build from `build-with-secrets.py --build-type debug
  --start-emulator --install-to-emulator --skip-uninstall`, emulator-5554 API 34; driven through `adb input` on the
  emulator only; screenshots `scratchpad/a_0*.png`; Demo Mode, because Settings needs an account):
  - Settings > General > "Browse for folder": the system Documents picker opened; "USE THIS FOLDER" plus the
    "Allow ... access files in Documents?" grant set the folder to `/storage/emulated/0/Documents`, a filesystem
    path (`getDirectoryPath` contract unchanged).
  - Export Safe Senders: the system save dialog opened IN Documents (the chosen folder; `initialDirectory` ->
    `EXTRA_INITIAL_URI` confirmed on a device), name `rules_safe_senders.yaml`; SAVE wrote 18,912 bytes with header
    `# Exported by MyEmailSpamFilter 0.27.0 on 2026-12-16`, 426 entries; the status panel read "Exported 426 safe
    senders to .../primary:Documents/rules_safe_senders.yaml".
  - Import Safe Senders: the picker listed the YAML files; picking the export opened Merge reading "Merge 426 safe
    senders"; Cancelled, no data changed.
  - Restored: export folder reset to "Documents/MyEmailSpamFilter (default)" and the exported file deleted.
  - Not covered here: the privacy row (Task 5) is not in this build; T-2 iPad export waits for TestFlight upload 2.
_**Risk & rollback**_: an API change breaks Windows or Android export -> AC-1 before upload; rollback: revert the
version and Info.plist in one commit.

---

### Task 5 -- F67d: App Store readiness and submission (Priority 12)

**Value**: This enables public App Store users, after Apple's review.

**Requirements**:
- R-1: Audit first: `PrivacyInfo.xcprivacy` already exists (F345, 1bdc8018): tracking false, no collected data,
  `NSPrivacyAccessedAPICategoryFileTimestamp` with `C617.1`. 13 plugins ship their own manifest; battery_plus 5.0.3
  and connectivity_plus 5.0.2 do not. Read the privacy report of a real archive (from the `ios.yml` archive step's
  artifact, or Xcode's report if a Mac is available; record which) and add any missing required-reason entry.
- R-2: In-app privacy policy link, the same on all three platforms: Settings > "Privacy & Logging" gets a row
  "Privacy policy" that opens `https://myemailspamfilter.com/legal/PRIVACY_POLICY.html` in the browser (Apple
  guideline 5.1.1(i): a link in the app and in App Store Connect; F295 Q5).
- R-3: `docs/legal/PRIVACY_POLICY.md` and `docs/index.html:6` name iPhone and iPad beside Windows and Android; the
  policy text covers the iOS facts (no data collected, on-device processing, keychain storage). US English check of
  all customer-facing text changed.
- R-4: App Privacy answers prepared for Harold to enter: "Data Not Collected", with the reasoning from ADR-0030 and
  F295 Q5 (an inference, not an Apple ruling -- say so). ADR-0030 gains an iOS / App Privacy section.
- R-5: App Store listing text in `docs/store-assets/ios/LISTING_COPY.md`: name, subtitle, description, keywords,
  support URL, privacy URL, age-rating answers, review notes. Background scanning is described as running "when
  iOS allows" without a platform caveat elsewhere (ADR-0042 caveat rule), using Task 2's measured result.
- R-6: App Review sign-in path: review notes give an IMAP (AOL) demo account path and Demo Mode; Gmail consent is
  in Testing (F301, ADR-0029). Read guideline 2.1 in the same turn and quote what it requires for demo access.
- R-7: Release notes `docs/store-assets/RELEASE_NOTES_<version>_ios.md` (ADR-0043 shape).
- R-8: (q40 = a) Harold submits upload 2 for App Review with "manual release"; Claude records the submission and
  the result in `STORE_VERSION_STATUS.md`.

**Affected components / files**: `lib/ui/screens/settings_screen.dart` (privacy row),
`mobile-app/ios/Runner/PrivacyInfo.xcprivacy` (if R-1 finds a gap), `docs/legal/PRIVACY_POLICY.md`,
`docs/index.html`, `docs/adr/0030-*.md`, new `docs/store-assets/ios/`, `docs/STORE_VERSION_STATUS.md`.

**Existing code reused**: `url_launcher` (already a dependency) through the app's existing open-link helper (named
at completion; grep `launchUrl(`).

**Existing behavior relied on**: no privacy link exists in the app -- verified by grep of `lib/` for
`PRIVACY_POLICY` and `myemailspamfilter.com` (0 hits, 2026-12-13); F295 Q5 said otherwise and is corrected.

**User-reachable control**: Settings > Privacy & Logging > "Privacy policy" (all three platforms).

**Observable behavior -- before / after**: BEFORE: no privacy link anywhere in the app. AFTER: Settings > Privacy &
Logging shows "Privacy policy"; tapping it opens the policy page in the browser.

**Parity (ADR-0042)**: the privacy row is identical on all three. iOS-only artifacts (privacy manifest, App Privacy
answers) are store requirements, not app behavior differences.

**Dependencies / blockers**: Task 2 result for the background-scan text; Task 4 (upload 2 carries it); Task 6 for
the iPhone and iPad images; q39, q40; Harold's App Store Connect entries and submission.

**Acceptance criteria**:
- AC-1: the archive privacy report is read and every required-reason category it lists is in an app or plugin
  manifest (list recorded).
- AC-2: Given any platform, When the user taps Settings > Privacy & Logging > Privacy policy, Then the browser opens
  the policy URL (widget test plus one manual tap per platform).
- AC-3: policy and index name all four device kinds; no British spelling in changed customer-facing text.
- AC-4: `docs/store-assets/ios/` holds the listing copy, App Privacy answers and review notes; Harold has entered
  them and submitted (his confirmation recorded with the date).

**Tests to write**:
- T-1 (AC-2) -- TEST-WIDGET `test/widget/settings_privacy_link_test.dart`: the row exists and calls the launcher
  with the policy URL.
- T-2 -- extend `test/policy/` with an iOS listing test mirroring `play_listing_assets_test.dart` (copy present,
  length limits read from Apple's page in the same turn, images named).

**Definition of Done**: default task-level DoD PLUS: Empty-input case: the iOS listing test reports PENDING, not
pass, when an image is missing.

**Model**: Sonnet -- *why not the cheaper tier*: store-policy reading with quotes, customer-facing text, and one UI
row on three platforms.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: (filled at completion)
**Step-types**: DOCS, UI-MOVE, TEST-WIDGET, RELEASE
**Est-Effort**: 180-300m plus Apple's review time

**Progress evidence (2026-12-16, time not recorded; card OPEN)**:
- R-1 / AC-1 (source recorded): no Mac, so the archive's manifests were read directly -- the same files Xcode's
  privacy report aggregates. Archive: artifact `ios-archive` of run 48618976494 (2026-12-10, 0.26.x with
  file_picker 8.3.7), downloaded to the scratchpad; `scratchpad/privacy_report.py` parsed all 28
  `PrivacyInfo.xcprivacy` files. Required-reason categories: FileTimestamp (Flutter 0A2A.1 C617.1; app C617.1;
  SDWebImage C617.1), SystemBootTime (Flutter 35F9.1), UserDefaults (flutter_local_notifications, MSAL,
  GoogleSignIn, GoogleUtilities x2, GTMSessionFetcher, workmanager_apple). Every category has a reason in the
  manifest of the code that uses it: **no required-reason gap; `PrivacyInfo.xcprivacy` unchanged.** battery_plus
  and connectivity_plus have no manifest and the report shows no category from them. Re-read on the TestFlight
  upload 1 archive (file_picker 13.x drops SDWebImage, SwiftyGif, TOCropViewController).
- R-1 FINDING -> register q44: GoogleSignIn and MSAL declare collected data types (no tracking). MSAL comes from
  `msal_auth`, used only by the unimplemented `outlook_adapter.dart`. **q44 = a (Harold, 2026-12-26)**: `msal_auth`
  removed from `pubspec.yaml` (no import anywhere; `flutter pub get` dropped msal_auth 3.3.0; AndroidManifest and
  outlook_adapter comments updated); `APP_PRIVACY.md` now lists GoogleSignIn's types; the policy names Google's
  sign-in software (effective date December 26, 2026); ADR-0030 decision 6 updated. Re-read the privacy report on
  the next TestFlight archive before Harold enters the answers.
- R-1 re-check (2026-12-29, TestFlight upload 1, build 27.0.1, run 52635760022, artifact `ios-archive`): 24
  manifests (28 before; MSAL, SDWebImage, SwiftyGif and TOCropViewController gone). Required-reason categories:
  FileTimestamp (Flutter 0A2A.1 C617.1; app C617.1), SystemBootTime (Flutter 35F9.1), UserDefaults
  (GoogleUtilities x2, GTMSessionFetcher, GoogleSignIn, flutter_local_notifications, workmanager_apple), each with
  a reason in its own manifest: no gap, `PrivacyInfo.xcprivacy` unchanged. Collected data: GoogleSignIn only, 8
  types, all linked, none tracking; no manifest sets tracking. `APP_PRIVACY.md` corrected to match: Device ID and
  Other Usage Data are Analytics only (the list had App Functionality too). Check again on the upload 2 archive.
- R-3: `docs/legal/PRIVACY_POLICY.md` (effective date December 16, 2026; iPhone and iPad named; storage per
  platform; iOS keychain-after-deletion text) and `docs/index.html` (meta description, platform list) updated.
  Finding -> register q43 (keychain items can survive app deletion; Apple DTS, forum threads 36442 and 730924).
  **q43 = c (Harold, 2026-12-26)**: policy text only, no code, no card.
- R-4: `docs/store-assets/ios/APP_PRIVACY.md` and ADR-0030 decision 6 (answer per q44 = a, 2026-12-26).
- R-5 / R-6: `docs/store-assets/ios/LISTING_COPY.md` (limits and guideline 2.1(a), 4.8 and 5.1.1(i) quoted from
  Apple, read 2026-12-16). Providers traced to the screen: AOL, Gmail, Yahoo, iCloud and Custom IMAP are all
  phase 1; Gmail worded "invited testers" (ADR-0029 Testing mode). Finding for Task 6: the Play and Windows listing
  copy name only Gmail and AOL and are now stale.
- R-7: `RELEASE_NOTES_0.27.0_ios.md` exists (provisional from Phase 3.7); re-derived at Phase 5.
- T-2: `test/policy/ios_listing_assets_test.dart` passes; it prints PENDING for the 10 iPhone and iPad screenshots
  (Task 6). Its PNG reader is a copy of the Play gate's; Task 6 moves both to one shared helper (Task 6 "Existing code
  reused").
- R-2 / AC-2: Settings > General > Privacy & Logging > "Privacy policy" row (`settings_screen.dart`, key
  `privacy_policy_link`, subtitle "Opens myemailspamfilter.com in your browser"), the same on all platforms;
  `launchUrl(..., LaunchMode.externalApplication)`; a false or thrown launch shows "Could not open the browser. The
  privacy policy is at https://myemailspamfilter.com/legal/PRIVACY_POLICY.html" (SelectableText). T-1
  `test/widget/settings_privacy_link_test.dart`: 4 pass (URL constant, tap opens the URL, false launch shows the
  address, thrown launch shows it). Mutation (`scratchpad/f67d_mutations.json`): 7 of 7 KILLED (row tap removed,
  wrong URL, silent failure, rethrow, subtitle over 30, keywords over 100 bytes, Outlook named). The tap on each
  platform is a Manual Validation step (the Android emulator build at 22:54 predates the row).
- Full suite with the row: see the Task 4 card, run 4 (3829 passed, 0 failed).
- Export compliance key (recorded 2026-12-30 00:37): Harold answered yes to adding
  `ITSAppUsesNonExemptEncryption = false` to `ios/Runner/Info.plist`, so a TestFlight build no longer waits at
  "Missing Compliance" (he had answered "No" by hand on 27.0.1; the app uses only OS-provided TLS). New test in
  `test/policy/platform_permissions_test.dart` ("ITSAppUsesNonExemptEncryption is declared false"): 3 of 3 tests
  pass, `flutter analyze` clean; `scripts/mutation-test.py` 2 of 2 KILLED (key removed, key set true). First build
  with it: upload 2 (27.0.2).
- App Review sign-in (register q51 = a, Harold 2026-12-30): no reviewer mail account exists; Demo Mode only,
  "Sign-in required" unchecked. `docs/store-assets/ios/LISTING_COPY.md` review notes rewritten (the AOL demo
  account text removed). TestFlight external: Harold saved Test Information, added 27.0.1 to the external group and
  submitted; status "Waiting for Review" (2026-12-30, time not recorded). Upload 2 (27.0.2) dispatched 2026-12-30
  08:37, run 52761429897.
_**Risk & rollback**_: App Review rejects -> the rejection text decides a fix card; manual release means nothing goes
public until Harold releases.

---

### Task 6 -- F386: Refresh store listing screenshots on all three stores (Priority 30)

**Value**: This makes each store listing show the app that users install.

**Requirements**:
- R-1: Size rules, quoted 2026-12-13. Microsoft (learn.microsoft.com ".../msix/screenshots-and-images", updated
  2026-08-24): "Desktop 1366 x 768 pixels or larger. Supports 4K images (3840 x 2160)"; ".png"; up to 10. Play
  (ASSET_SPEC.md, accepted 2026-09-08): each side 320-3840 px; 1080 x 2340 accepted. Apple (screenshot
  specifications page, from a fetch summary -- re-read in the same turn before capture): iPhone large display
  1260x2736, 1290x2796 or 1320x2868; iPad 13-inch set required if the app runs on iPad.
- R-2: Windows: 7 images, 1920 x 1080 or the existing 1920 x 1020 window size (both meet the rule), from a
  prod-mode build in Demo Mode, light theme (Windows set to light for the capture and restored after; the app
  follows the system theme, `main.dart:708`), no `[DEV]`, no real mail. Prod data folder backed up before and
  restored after. New `docs/store-assets/windows/ASSET_SPEC.md` with the slot list (today inferred from file names).
- R-3: Play: 5 images from a signed release build on the `pixel34_updated` AVD in Demo Mode, light theme. Slot 3
  stays the results screen filtered to "No rule" (ASSET_SPEC.md:63-78) unless the current Demo Mode reaches the
  Review No Rule Items screen with items; check first.
- R-4: iPhone and iPad sets (q38 = b, q39 = a): the iPhone set is captured by a new `ios.yml` job that runs the app
  in the iOS Simulator (a large-display iPhone model) in Demo Mode, light appearance, and uploads the PNGs as an
  artifact; the iPad 13-inch set comes from Harold's iPad if its screen size is an accepted size (Apple's page re-read
  in the same turn), else from the same Simulator job with a 13-inch iPad model. Demo Mode, light theme, an R-1 size.
  New `docs/store-assets/ios/ASSET_SPEC.md`.
- R-5: Windows gate: `test/policy/windows_listing_assets_test.dart` mirroring the Play gate (7 named files, PNG,
  each side at least 1366 x 768, no alpha).
- R-6: Review each image at full size for real addresses, subjects, `[DEV]` and personal data before commit.

**Affected components / files**: `docs/store-assets/windows/*`, `docs/store-assets/android/phone_0*.png`,
`docs/store-assets/android/ASSET_SPEC.md`, new `docs/store-assets/ios/`, new
`mobile-app/test/policy/windows_listing_assets_test.dart`, `.github/workflows/ios.yml` (Simulator screenshot job,
`workflow_dispatch` only, no upload to App Store Connect).

**Existing code reused**: the Play gate's PNG header reader (`play_listing_assets_test.dart:59`) -- moved to a
shared test helper and called by both gates, not copied.

**User-reachable control**: N/A -- listing images only.

**Observable behavior -- before / after**: BEFORE: listings show 0.5.7 (Windows) and 2026-09 (Play) screens; no iOS
listing. AFTER: all three listings show the current app.

**Parity (ADR-0042)**: the same slots and story on all three stores; sizes differ by store rule only.

**Dependencies / blockers**: Tasks 2-5 (the images show the sprint's screens; capture after upload 2); q38, q39.

**Acceptance criteria**:
- AC-1: the Windows and Play gates are green with the new images; the iOS gate (Task 5 T-2) is green.
- AC-2: the R-6 review is recorded per image (file, checked yes).
- AC-3: Harold uploads the Windows and Play sets (listing-only) and enters the iOS sets in App Store Connect.

**Tests to write**:
- T-1 (AC-1) -- TEST-UNIT `test/policy/windows_listing_assets_test.dart`.

**Definition of Done**: default task-level DoD PLUS: Empty-input case: `windows_listing_assets_test` with the folder
empty reports PENDING for all 7, never pass; mutation-check the gate (a 1366 x 767 image is flagged).

**Model**: Sonnet -- *why not the cheaper tier*: driving three capture paths with data-safety steps (prod backup and
restore, theme restore).
**Delegation checklist included in the sub-agent prompt**: N/A (session model; WinWright and the emulator are driven
interactively)
**Executed-by**: (filled at completion)
**Step-types**: DOCS, TEST-UNIT, NATIVE-WIN
**Est-Effort**: 150-270m (+30-60m for the q38 = b Simulator capture job)
_**Risk & rollback**_: prod data touched by the capture build -> backup verified before launch, restore verified after
(file count and size); a theme left changed -> restore step checked.

**Progress (Windows set, 2026-12-16 to 2026-12-17)**:
- **R-2 Windows capture**: prod build 0.27.0 (`build-windows.ps1 -Environment prod`), Demo Mode, maximized on the
  1920 x 1080 display, driven by WinWright accessible names. 7 window captures (1938 x 1038) cropped to the client
  area, 1920 x 991, saved as 24-bit RGB. Slot 03 is the unfiltered results list ("All: 59"), slot 04 the quick-action
  pop-up for spammer.jones@aol.com, slot 07 Help opened from the account list (first section "Select Account").
- **Data safety**: backup to the session scratchpad `prod_backup_f386` (971 files, 208,510,243 bytes) before the first
  launch. The prod folder was moved aside and an empty folder with only `.migration_complete` used for each capture
  run (two runs). Restored after each run and verified: 971 files, 208,510,243 bytes, aside folder gone (last check
  2026-12-16 23:58).
- **Theme**: `HKCU\...\Themes\Personalize` before: AppsUseLightTheme 0, SystemUsesLightTheme 0. Set
  AppsUseLightTheme 1 for the capture; after: AppsUseLightTheme 0 (read back 23:58). SystemUsesLightTheme not changed.
- **Finding during capture (fixed)**: Help > Scan History said "default 7 days"; the default is 90
  (`settings_store.dart:255`, F114 Sprint 47), and the text was in the 07 screenshot. Prevention: the connected Help
  content gate `test/policy/help_platform_claims_test.dart` now reads the default from `SettingsStore` and fails on
  any other stated default; mutation 2 of 2 KILLED (7-day text; a second stated default). Instance fix in
  `assets/content/help/scan_history.md`; prod rebuilt and slot 07 recaptured (shows "default 90 days").
- **R-5 / AC-1 (Windows)**: `windows_listing_assets_test.dart` 7 of 7 pass on the new set; the old set failed it
  (alpha on all 7, mixed sizes). With the Play, iOS and Help gates: 23 of 23 pass. DoD mutation check: 4 of 4 KILLED
  (767-high accepted, alpha check removed, mixed-size check removed, missing file not reported). Empty folder: 7
  MISSING, never a pass (failure-path test).
- **R-6 / AC-2 (Windows)**, each file opened at full size: 01_choose_provider yes; 02_demo_ready_to_scan yes
  (demo@example.com only); 03_scan_results yes (bundled demo senders); 04_email_quick_actions yes (demo sender);
  05_manage_rules yes (bundled default rules, no personal data); 06_settings_general yes (default export folder, no
  user path); 07_help yes. No real address, real subject, `[DEV]`, personal name or user path in any of them.
- **Dev app**: the running dev instance (PID 61228) was found closed after the second capture run; cause unknown (not
  closed by PID in this task; the Windows Application event log at 23:49-23:58 would settle it). Relaunched as PID
  68564.
- **R-3 Play set (2026-12-17)**: signed release build (`build-with-secrets.py --build-type release
  --install-to-emulator`, prod package, clean install) on `pixel34_updated` (emulator-5554), 1080 x 2340, saved as
  24-bit RGB. Emulator night mode was "yes"; set "no" for the capture, read back "yes" after. Slot 3: Demo Mode still
  cannot reach the Review No Rule Items screen (ASSET_SPEC.md:66-81), so it stays the results list filtered to
  "No rule: 12" -- the filter the results screen opens with. Slot 5: background scanning turned on to show "Scan
  every 15 minutes" (notification permission allowed on the emulator), then turned off again (checked by screenshot).
  Play gate 6 of 6 pass.
- **R-6 / AC-2 (Play)**: phone_01 yes; phone_02 yes (demo senders); phone_03 yes (demo senders); phone_04 yes
  (default rules; the app bar shows "Manage ..." truncated, the current phone layout); phone_05 yes (no account
  address shown). Status bars show only the emulator clock and system icons.
- **Listing copy (finding from Task 5)**: Play short and full descriptions and the Windows long description and
  feature list named only Gmail and AOL; all five providers are phase 1. Both now use the App Store wording (AOL,
  Yahoo, iCloud and IMAP; Gmail for invited testers, ADR-0029) -- wording corrected again in the next bullet; the
  final counts are 78 (short) and 2815 (full). Prevention: the Play and iOS gates now also fail when a phase-1 provider is not named (the
  existing checks caught only over-claiming); mutation 2 of 2 KILLED. The stale 0.5.x screenshot table in
  `docs/STORE_LISTING_ASSETS.md` now points to `docs/store-assets/windows/ASSET_SPEC.md`.
- **Gmail claim corrected (all three stores, 2026-12-17)**: the copy above said Gmail was open only to invited
  testers. `account_setup_screen.dart:854-880` offers every user "App Password (IMAP) (Recommended)" and, second,
  "Google Sign-In"; no platform check. All three copies now say Gmail, AOL, Yahoo, iCloud and IMAP connect by app
  password, and Google Sign-In is open to invited testers (ADR-0029). The App Review notes in the iOS copy got the
  same fix, and their Demo Mode steps now name the real controls ("Try Demo Mode instead", "Start Demo Scan
  (Testing)"; read from the 2026-12-17 emulator capture). Play short description: "Filter spam in Gmail, AOL,
  Yahoo, iCloud and IMAP mail with rules you control." (78 characters; "Offline" dropped to fit, the full
  description keeps the claim). Root cause: the Task 5 trace read the registry and ADR-0029, not the Gmail setup
  screen -- the Sprint 66 lesson in `LISTING_COPY.md` ("trace to the code path a user reaches") applied to the
  provider list but not to the sign-in method.
- **R-4 iPhone and iPad sets, capture path built**: new `integration_test/ios_store_screens_test.dart` (whole app,
  temp DB, Demo Mode, light theme forced, no DEBUG ribbon, device pixel ratio, writes 24-bit RGB PNG under the slot
  names, fails on a size Apple does not accept). `ios.yml` `ios-simulator-screens`: picks "iPad Pro 13-inch (M5)" or
  "iPad Air 13-inch (M4)" with no fallback (runner image 20261207.0551.1, iOS 26.5, read 2026-12-17), boots it, runs
  the test on the iPhone 17 and the 13-inch iPad with `APP_ENV=prod`, checks 5 files each; timeout 100 -> 150 min.
  The `ios-simulator` verdict job skips the file by name, as it does `ios_first_run_screens_test.dart`. Windows
  rehearsal (`-d windows`, label `windows`): 1 of 1 passed, all 5 PNGs written and decoded by PIL as RGB; the light
  theme confirmed by image. Not yet run on macOS.
- **macOS runs (2026-12-17)**: 49986926745 failed in the first-run step (Xcode found no Simulator destination; cause
  unknown) -> added the `flutter build ios --simulator` pre-build the tests job uses. 49993372421: the iPad (A16)
  first-run test hung about 2 hours after its Xcode build (cause unknown) and the 150-minute job limit cancelled the
  job, skipping the store steps -> step limits (first-run 40, store 50) and `!cancelled()` on the store steps.
  50017474932: first-run passed; the 13-inch iPad boot hit its 10-minute limit at "Waiting on System App" (first-boot
  data migration), the store capture still passed -> boot limit 20 minutes.
- **Run 52635760022 (2026-12-29, TestFlight upload 1)**: the screens job failed. BOTH capture steps hung on their
  first `flutter test` (iPhone 17) after "Xcode build done" (first-run 23:54 -> 40-minute limit at 00:26; store
  00:41 -> 50-minute limit at 01:19). Same symptom as 49993372421, now on the iPhone. Cause unknown; what would
  settle it: a `--verbose` run, or a per-test watchdog that dumps `xcrun simctl spawn booted log show` for the app
  when no test output arrives in 10 minutes. No impact on the committed store set (run 52059534094, all passed).
  Not re-run (90 minutes of macOS time for images already committed). Retro item: iOS screens job flakiness.
- **R-4 files committed**: the 10 files from run 50017474932 in `docs/store-assets/ios/`: iPhone 17 1206 x 2622 and
  "iPad Pro 13-inch (M5)" 2064 x 2752, all RGB (PIL decode). `ios_listing_assets_test.dart` passed, no PENDING line.
- **R-6 review, per file** (real address / real subject / `[DEV]` / personal name: none in any file; all rows are
  Demo Mode fixtures): iphone_01 and ipad_01 provider list with Try Demo Mode; iphone_02 and ipad_02 All: 59;
  iphone_03 and ipad_03 No rule: 12, "Showing 12 of 59"; iphone_04 and ipad_04 Manage Rules, 1824 active; iphone_05
  and ipad_05 Background tab, Scan every 15 minutes, Read-Only on. Light theme, no DEBUG ribbon, version 0.27.0.
- **R-6 UI flaws seen (pre-existing, all platforms, not fixed; asked as q45)**: (1) the provider list draws a
  "Coming Soon" header with nothing under it (`platform_selection_screen.dart:175`, header drawn even when no
  provider has phase 2; visible in ipad_01); (2) on a phone the Settings tab label wraps as "Backgrou / nd" and the
  title truncates to "Settin..." (iphone_05; fixed-width `TabBar` at `settings_screen.dart:698`); (3) the Manage
  Rules title truncates to "Manage Rul..." (iphone_04). The iPhone images also have a blank band where the status bar
  sits, because the test renders the app, not the system UI; Apple does not require a status bar.
- **q45 = a (Harold, 2026-12-26), fixed**: the "Coming Soon" header is drawn only when a phase 2 provider exists;
  below 600 logical pixels the Settings tab bar scrolls with label-width tabs (wide windows unchanged, same rule on
  every platform); `AppBarWithExit.fitTitle` scales a short fixed title down instead of an ellipsis (Settings,
  Manage Rules, Manage Safe Senders); a provider name is `Flexible` (the test font overflowed the row at phone
  width). Test: `test/ui/screens/s88_store_screenshot_layout_test.dart` (4 tests, real screens at 402 x 874);
  `scripts/mutation-test.py`: 4 of 4 mutations KILLED. Existing abstraction checked: `AppBarWithExit` (13 callers;
  opt-in flag, so the 10 others, including the two search-field titles, are unchanged).
- **Play recapture after q45 (2026-12-27)**: `phone_04_manage_rules.png` (title "Manage Rules" in full, was
  "Manage ...") and `phone_05_background_scan.png` (title "Settings", tab "Background" on one line, label-width
  tabs). Signed release build of d880a83f (`build-with-secrets.py --build-type release --install-to-emulator`; its
  install step found no device because adb was not answering, so the built `app-prod-release.apk` was installed with
  `adb install` on the emulator). The emulator from 2026-12-16 had lost its system services ("Can't find service:
  window") and was restarted. Night mode set "no" (it read "yes"); background scanning turned on for slot 5 and off
  again (the "Scan every" row gone, read from the UI dump). 1080 x 2340, 24-bit RGB. Play gate 7 of 7 pass. R-6: no
  real address, subject or personal name; Demo Mode and default rules only.
- **iOS recapture after q45 (2026-12-27)**: `ios.yml` run 52059534094 (workflow_dispatch on d880a83f, TestFlight
  off): all jobs passed. The 10 store PNGs are RGB, iPhone 1206 x 2622, iPad 2064 x 2752, all committed. R-6:
  ipad_01 has no "Coming Soon" header; iphone_04 shows "Manage Rules" in full; iphone_05 shows "Settings" and the
  "Background" tab on one line. Same Demo Mode content as the first capture; no real address, subject or name.
- **Remaining**: AC-3 (Harold uploads the Windows, Play and App Store sets and enters all three copies).
  MOVED TO SPRINT 89 by Harold (2026-12-30, Class 3, his decision): "Can you re-provide these at the next upload in
  the next sprint". Claude re-presents the three folders, the listing text and the App Privacy answers at the
  Sprint 89 store upload; the screenshots may need a recapture if Sprint 89 changes the UI (F390 app bar titles).

---

### Task 7 -- F366: Android vitals memory check before 2027-02-01 (Priority 42)

**Value**: This prevents a Play visibility penalty from a memory threshold that nobody checked before the deadline.

**Requirements**:
- R-1: Harold sends two Play Console screenshots: Android vitals > Memory, and App bundle explorer for versionCode
  26 (the first bundle built with AGP 9.0.1).
- R-2: Record the values, dated, in `docs/STORE_VERSION_STATUS.md` "Android vitals memory check (F366)". A value
  within 20 percent of a threshold (Play answer 17492799, re-read in the same turn) opens a fix card.
- R-3: If Memory still reads "Not enough data" (closed test only), record that and keep a dated remainder that
  names the deadline; the card closes only with a reading or with Harold's decision recorded.
- R-4: Equivalent checks on the other platforms: Partner Center Health report and App Store Connect / TestFlight
  metrics -- read if they exist for this app, else recorded "none available" with the screen named.

**Affected components / files**: `docs/STORE_VERSION_STATUS.md`, `docs/ALL_SPRINTS_MASTER_PLAN.md`.

**Parity (ADR-0042)**: the check is per store; R-4 covers the other two.

**Dependencies / blockers**: Harold's screenshots.

**Acceptance criteria**:
- AC-1: values (or "Not enough data") and the bundle explorer numbers recorded with the date; threshold comparison
  written.

**Tests to write**: N/A -- console reading, no code.

**Definition of Done**: None -- default DoD only (no code).

**MOVED TO SPRINT 89 by Harold (2026-12-30, Class 3, his decision)**: "skip until next sprint". The deadline
(2027-02-01) still applies; the Sprint 89 card keeps R-1 to R-4. Minutes logged here (9) were Fold-log and backlog
work charged to this open task, not the vitals check.

**Model**: Haiku -- reading two screenshots and recording numbers.
**Delegation checklist included in the sub-agent prompt**: N/A (screenshots arrive in the session)
**Executed-by**: (filled at completion)
**Step-types**: DOCS
**Est-Effort**: 20-30m

---

### Task 8 -- F380: Close-out check that every fix task added after 5.1.2 ran the own-diff check (Priority 44)

**Value**: This prevents a late fix from skipping the own-diff check, which let two Sprint 87 7.7.1 findings through.

**Requirements**:
- R-1: One place for the line (the docs disagree today: `SPRINT_EXECUTION_WORKFLOW.md:993` and
  `SPRINT_CHECKLIST.md:108` put it on each task's card; Sprint 87 used one plan line at `SPRINT_87_PLAN.md:1002`).
  Chosen: on each card, `**Own-diff check (5.1.2 classes 6 and 3)**: <result>`, because the gate already reads card
  lines (check 3d-4) and a card cannot be missed by a plan-level line. A fix with no card keeps the Manual
  Validation section line. Both docs say the same afterwards.
- R-2: Template field `**Added after 5.1.2**: yes` in `SPRINT_PLANNING.md`.
- R-3: `verify-closeout-complete.py` new check: every card with `Added after 5.1.2: yes` has an
  `Own-diff check (5.1.2 classes 6 and 3)` line with a result (not template text, not bare N/A), using the
  existing `card_result_lines()` / `card_value_problem()` helpers (`:407,441`).
- R-4: Hook cases: block (marked card, no line), allow (marked card, line with result), empty input (a plan with a
  marked card and an unreadable or empty own-diff line BLOCKS), plus "the check did not run" when no card heading is
  found. Fixtures under `.claude/hooks/test-cases/fixtures/`. `python .claude/hooks/run-test-cases.py` green.
- R-5: Mutation-check the check with `scripts/mutation-test.py`.

**Affected components / files**: `.claude/hooks/verify-closeout-complete.py`, `.claude/hooks/test-cases/closeout/`,
`.claude/hooks/test-cases/fixtures/`, `docs/SPRINT_PLANNING.md`, `docs/SPRINT_EXECUTION_WORKFLOW.md:993`,
`docs/SPRINT_CHECKLIST.md:108`.

**Existing abstraction checked**: `card_result_lines`, `card_value_problem`, `TASK_CARD` (`:78,407,441`) -- reused.

**Existing code reused**: the 3d-4 helpers above -- the new check calls them.

**Parity (ADR-0042)**: N/A -- tooling only.

**Dependencies / blockers**: None.

**Acceptance criteria**:
- AC-1: close-out blocks a plan where a marked card has no own-diff line; allows it with a result line; blocks on
  empty input; the hook suite is green (case counts recorded).
- AC-2: the mutation run reports KILLED for the new check.

**Tests to write**:
- T-1 (AC-1) -- HOOK cases `violation-25-own-diff-missing`, `allow-14-own-diff-recorded`,
  `violation-26-own-diff-empty`.

**Definition of Done**: default task-level DoD PLUS: Empty-input case: `violation-26-own-diff-empty`.

**Model**: Sonnet -- *why not the cheaper tier*: a gate change whose failure path must be proven (empty input,
mutation).
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Opus 5.5 (main session) -- 17 min (task clock 2026-12-16 23:07 to 2026-12-16 23:23, 1 segment(s)).
Deviation from Sonnet: done in the main session while the Flutter suite ran for Task 4 (no build or test input
shared), so no hand-off brief was needed; sub-agents do not commit.

**Completion evidence (2026-12-16, finished 23:23)**:
- R-1: one place, the card. `SPRINT_EXECUTION_WORKFLOW.md` 5.4 (the line at :993) and `SPRINT_CHECKLIST.md:108`
  now both name `**Added after 5.1.2**: yes` and the bold `**Own-diff check (5.1.2 classes 6 and 3)**:` line, and
  say check 3d-5 gates it (the workflow line said "Not gated").
- R-2: `SPRINT_PLANNING.md` card template gains both lines (the own-diff line holds `<...>` placeholders, so a
  copied, unfilled line is blocked as template text).
- R-3: `verify-closeout-complete.py` `check_own_diff` (3d-5, Sprint 88+), called after 3d-4; reuses `TASK_CARD`,
  `HTML_COMMENT`, `BOLD_LABEL_LINE` and `card_value_problem(need_evidence=False)`. A card runs from its heading to
  the next level 1-3 heading. Each run prints "check 3d-5 read N task card(s), M marked".
- R-4 / AC-1: cases `allow-14-own-diff-recorded`, `violation-25-own-diff-missing`, `violation-26-own-diff-empty`,
  `violation-27-own-diff-no-cards` (the "did not run" message), and `violation-28-own-diff-borrowed-from-next-card`
  (added after mutation 6 survived: a marked card must not pass on the next card's line). Fixtures
  `own-diff-*-sprint88`. Each block's reason read and confirmed as 3d-5 (`scratchpad/owndiff_reasons.py`); case 27
  is also blocked by 3d-3. `python .claude/hooks/run-test-cases.py`: **244 passed, 0 failed, 244 total**.
- R-5 / AC-2: `scratchpad/f380_mutations.json`, checked by exit code AND 3d-5 reason text
  (`scratchpad/owndiff_assert.py`): **6 of 6 KILLED** (marker never matches, missing line not reported, empty
  accepted, no-cards silent, check not called, card runs to end of plan).
- What this does NOT catch: a marked card whose own-diff line is filled with a plausible sentence for a check that
  never ran; and a late fix whose card was never marked "Added after 5.1.2".
**Step-types**: HOOK, DOCS
**Est-Effort**: 60-90m

---

## Start of sprint (carried from the stub)

- 0.26.1: Play live to testers; Windows in certification (Harold, 2026-12-13 22:35). iOS TestFlight not uploaded for
  0.26.1 (TestFlight already held 0.26.1 (26)).
- **3.7.0b version bump**: the scope contains `feat` cards, so MINOR: 0.26.1 -> 0.27.0 (pubspec `version` and
  `msix_config.msix_version`), provisional release notes for Windows, Play and (new) iOS, and
  `STORE_VERSION_STATUS.md` "Last uploaded to Play" -> versionCode 26. Build number `+27`.
- **3.3.1 CodeQL first run (q31)**: the draft PR into develop is the first run of `codeql.yml`; four Analyze jobs pass
  and the CodeQL ruleset check passes, else fix before Task 1.

## Carry-ins (from the stub)

- Sprint 87 retro: i9 (card lines `Scan-mode reach` and `Sibling sites left unchanged`), i10 (comment-analyzer at
  7.7.1), i11 (task-clock 6-hour warning), i12 (`Reaches:` on every MV step) are live. i8 and i5 are tracked.
- Manual Validation carried from Sprint 87: none.

## Architecture Impact Check (3.6.1)

- ADR-0050: amended (Task 2 R-11; Task 3 notification text).
- ADR-0030: iOS / App Privacy section (Task 5 R-4).
- ADR-0042: no change; every exception declared per its rules.
- ARCHITECTURE.md: iOS background worker and scheduler (Task 2).
- ARSD.md: checked at Task 2 completion for the background-scan requirement wording.

## Phase 3 checklist status (2026-12-13)

- 3.1 Sprint number: 88. DONE.
- 3.2 Scope: Harold, Phase 8.4. DONE.
- 3.2.1 `SPRINT_87_SUMMARY.md`: exists. DONE.
- 3.2.2 this plan. DONE (draft).
- 3.2.2.1 branch-state check: each card's audit-first R-1 records what is already true (research 2026-12-13).
- 3.2.2.2 re-estimate: Task 2 120-240 -> 240-360m (stated on the card); Task 5 150-240 -> 180-300m (privacy link
  and policy update found missing); Task 6 60-90 -> 120-210m (three stores, Windows gate).
- 3.3.1 draft PR: created with this plan.
- 3.4 cards: created for Tasks 1-8.
- 3.6.1: above.
- 3.7: APPROVED by Harold 2026-12-15 ("Sprint plan approved as amended (with any comments I provided), proceed with
  execution. All Sprint tasks and sub-tasks are approved."); q35-q40 answered 2026-12-14.
- 3.7.0: cards #603-#610 verified open (2026-12-15).
- 3.7.0b: 0.26.1+26 -> 0.27.0+27 (msix 0.27.0.0); provisional notes for Windows, Play and iOS; STORE_VERSION_STATUS
  "Last uploaded to Play" and "Live on Google Play" -> 0.26.1 (versionCode 26); version gates 14/14 pass.
- 3.7.1: PR #611 body updated to the approved plan; stays DRAFT.
- Phase 2: `dart pub outdated` -- `js` 0.6.7 discontinued (transitive); no advisories. `file_picker` 8.3.7 vs
  13.6.3 handled by Task 4.

## Phase 5 evidence

- **Android JVM unit tests** (AndroidManifest.xml changed): `gradlew.bat :app:testDevDebugUnitTest` 2026-12-30
  (ended 09:11): BUILD SUCCESSFUL; 3 result files, 26 tests, 0 failures, 0 errors.
- **5.1.2 F-PRECHECK**: run 2026-12-30 by a read-only agent over `git diff origin/develop...HEAD` (56 commits, 133
  files), precheck-head: bca86bf3; `flutter analyze` no issues. Seven classes run with their searches; CHANGELOG
  claims and changed-screen Help re-read as `<claim>: <file:line>`; old name/behavior search for msal, file_picker 8,
  `FilePicker.platform`, `usesSystemFileSheet`, Archive backup, "Coming Soon", camera/photo keys, "until F67c". 15
  findings; fixed in the commit after this line (Task 2 clock), each re-verified by Claude in the source first:
  - F1 HIGH fixed: `background_scan_ios_worker.dart` had no per-account catch; a throwing account ended the run,
    the turn state was never stored, so other accounts were never scanned. Now caught per account (mirrors
    `android_background_scan_worker.dart` "Background scan failed for"), named in the R-8 line, next account tried,
    run returns false. Tests: 2 new in `background_scan_ios_worker_test.dart`; mutation 2 of 2 KILLED.
  - F3 MEDIUM fixed: `getSavedAccounts` returns [] on a keychain read error and the iOS scheduler then cancelled
    its task ("ensure ok ... task cancelled"). New `SecureCredentialsStore.getSavedAccountsOrThrow`, used by the
    scheduler and the iOS worker, so the error reaches `_apply`'s catch (ok false, task kept) / the worker's
    "failed: <reason>". Test `test/unit/storage/saved_accounts_or_throw_test.dart` (3); mutation 2 of 2 KILLED.
    Callers (IMP-1 grep): the strict read has 2 callers, both iOS only (`IosSchedulerAdapter._readEnabledAccounts`
    `background_scan_scheduler.dart:634-639`, the iOS worker `_Env` `background_scan_ios_worker.dart:375`). The
    Windows and Android adapters do not call it. The lenient `getSavedAccounts()` is unchanged for its 10 caller
    files.
  - F4 MEDIUM fixed: Help > Background Scanning said each account has its own scheduled entry, Off removes that
    account's task, 15 minutes or less runs exactly on time, Test verifies the scheduler: false on iOS. Reworded
    to OS-scheduler-neutral text (ADR-0050:43); the Background App Refresh warning row named in the tab order.
  - F9 LOW fixed: Help > Privacy & Logging names the "Privacy policy" row.
  - F11 LOW fixed: the iOS Test Background Scan skip text read "(time-limited run, no wait)"; it now says "Try
    again in N minutes." and the log keeps the internal note. `f67c_time_limit_test` updated; mutation KILLED.
  - F12 LOW fixed (text only): "restricted" text named Low Power Mode, which Apple's pages do not state (fetch
    2026-12-30: the UIBackgroundRefreshStatus pages returned no text; the Low Power Mode guide does not mention the
    status). Text now names no cause. The "Open Settings" button is kept: the Settings app is where a restriction
    is changed.
  - F7 LOW fixed in part: `usesSystemFileSheet` (no caller since F384) removed with its 3 test lines; ADR-0049:104
    corrected. `backgroundScanUsesOneTaskForAllAccounts` and `backgroundIntervalIsEarliestStart` have no runtime
    reader: kept as the declared-exception record (ADR-0050); their use in Settings text is part of F2 (question).
  - F8 LOW fixed: ADR-0042:100 (YAML exception retired), RULE_FORMAT.md:145 (export makes no backup),
    ARCHITECTURE.md:995 and TROUBLESHOOTING.md:711 (msal_auth removed), ARCHITECTURE.md:1056 (F387), the
    ARCHITECTURE.md NotificationTapHandler row (iOS), `platform_capabilities.dart:179` (2-day, F387).
  - F14 LOW fixed: worker test "asks for the next run FIRST" now asserts the order (mutation "scan before schedule"
    KILLED); "whatever its scan mode" renamed (no mode is set; the worker has no mode branch).
  - F15 LOW fixed: CHANGELOG 2026-12-15 "inside a 25-second time limit" -> "each asked to stop after 25 seconds".
  - F5 / F6 MEDIUM, not a code fix: no notification from an iOS-LAUNCHED run, and no tap on one, has been seen;
    the CHANGELOG, iOS release notes and listing promise both. Handled as Manual Validation steps on 27.0.2; if
    they fail, the copy is narrowed before the App Store submission.
  - F2 (per-account interval not honored on iOS; may be decision-class), F10 (three iOS failures reach only the
    log while the switch stays on; adds a Settings status line), F13 (open-link code copied in 3 files; a shared
    helper is 4 code files): questions at the Manual Validation handover (register q52-q54).
- **5.1.5 WinWright sweep**: 2026-12-30 10:20, `run-winwright-tests.ps1` on the DEV build of 5d9f2495 (built
  10:09): 3 scripts, 3 passed, 0 failed (test_f124_rule_labels, test_f320_no_rule_review, test_s75_new_controls;
  test_f37 and the two test_f56 scripts excluded by the runner, as documented in its header); tray icon PASS; input
  desktop unlocked; mouse steps skipped 0; DB drift none. An earlier run at bca86bf3 also passed 3 of 3 (test_f124 on
  retry). Coverage gap: the sprint changed `settings_screen.dart` (privacy link, iOS warning row),
  `platform_selection_screen.dart`, `yaml_import_export_screen.dart` (F384 export), `app_bar_with_exit.dart` and the
  Rules / Safe Senders titles, and no script exercises them. Sprint 89 carry-in: "Add WinWright coverage for
  Settings > General privacy link, platform selection, YAML export, and the Rules / Safe Senders titles".
  sweep-head: 5d9f2495
- **Targeted test run after the fixes (2026-12-30, before 5d9f2495 was committed)**: `flutter test` over 7 test
  folders at once had 2 failures, `f266_unmatchable_pattern_test` ("DB v13: the REAL upgrade repairs ...") and
  `notification_tap_handler_test` ("7.7.1 H-2: a failed raise ..."). Run alone, both files passed (38 tests). Cause
  unknown: neither file is touched by this sprint's last commit; the run was not on an idle machine and was not the
  repo runner. What would settle it: the same failure in the 5.2 runner on an idle machine. Retro item.
- **5.2 full suite**: `run-full-suite.py` on an idle machine (emulator stopped, no build). Run 1 `s88-5.2-5d9f`
  (11:03, 5 min): 3847 passed, 15 skipped, 1 failed, 0 load failures: `f324_background_off_test` "A Timer is still
  pending even after the widget tree was disposed" (passed alone, 9 of 9). Cause: fixed waits (600 + 3 x 500 ms)
  after Turn on; under load the work ended late and its SnackBar (`account_selection_screen.dart:858`) started its
  4 s display timer after the last fake-time pump. Fixed: the test waits for the end state (scheduled, line gone, up
  to 15 s real time), then runs fake time past the SnackBar. Mutation "Turn on does nothing" KILLED
  (`scratchpad/mut_f324.json`). Same class as r76_4 earlier today (fixed wait under load): retro item, recurring
  class. Run 2 `s88-5.2-f324fix` (4 min): RESULT exit=0, 3848 passed, 15 skipped, 0 failed, 0 load failures.
- **5.1.6 runtime launch gate**: 2026-12-30 10:58, AndroidManifest.xml changed this sprint. Release APK built from
  5d9f2495 by `build-with-secrets.py --build-type release` (10:46, 67.1 MB), installed on the `pixel34_updated`
  emulator (`adb install -r`, Success; versionName 0.27.0, versionCode 27). `logcat -c`, launch, 10 s: pid 4989
  alive (and still alive after the rehearsal); 0 `FATAL EXCEPTION`, 0 `E AndroidRuntime` lines. The workflow's grep
  `FATAL EXCEPTION|AndroidRuntime: ` counted 5, all from the `monkey` launcher process (uid 2000, "VM exiting with
  result code 0"), not the app: retro item (the pattern needs the E level or the app's pid).
  - Emulator start, found on the way: `pixel34_updated` hung before adb saw it, 3 times (qemu stayed at about 180 MB;
    the log ended after "Storing crashdata"), with host and with software GPU. A crash report from 2026-12-29 17:13
    was still pending in `%TEMP%\AndroidEmulator\emu-crash-36.2.12.db`. With that folder renamed to `.bak` (not
    deleted) and the window not minimized, the emulator booted in 30 s. The exact mechanism (a hidden prompt about
    the pending report) was not observed: inference. Retro item, with the 12-29 "emulator lost system services".
- **5.1.9 MV rehearsal**: 2026-12-30, 7 steps handed over (MV-1 to MV-7). 2 rehearsed on Harold's build (MV-1,
  MV-2: WinWright on DEV 5d9f2495); 1 more rehearsed on the emulator release build of 5d9f2495 and not handed over
  (Demo Mode 59 / 26); MV-4 rehearsed on the Android emulator as its closest case; 5 not rehearsable on device (MV-3
  to MV-7: iPadOS, no iOS device for Claude), each naming its closest test. Guard tests and verdicts:
  `background_scan_ios_worker_test` (2 new tests + order assertion) KILLED 3 of 3 (`scratchpad/mut_f1.json`);
  `saved_accounts_or_throw_test` KILLED 2 of 2 (`scratchpad/mut_f3.json`); `f67c_time_limit_test` skip text KILLED
  (`scratchpad/mut_f3.json` item 3); `scan_complete_notifier_ios_test` KILLED 2 of 2 (`scratchpad/mut_tap.json`);
  `r76_4_scanner_capture_test` wait KILLED; `settings_background_refresh_warning_test` not mutated: a test-name and
  constant-text change only.
- **iOS upload 3 (27.0.3)**: dispatched 2026-12-30 at 16:02 UTC from 5d9f2495, run 52787135560 (`testflight=true`,
  `build_number=27.0.3`), so the iPad Manual Validation steps run on the build that holds the 5.1.2 fixes. 27.0.2
  (run 52761429897, from 8c5f5702) holds the tap fix but not F1, F3, F4, F11 or F12. Its TestFlight upload succeeded;
  its "iOS Simulator screens" job failed ("Unable to find a device matching the provided destination specifier",
  the simulator was gone when the build finished) and was re-run.

## Manual Validation (Phase 5.3) -- written at Phase 5

- **Standing facts (Harold)**: iPad Background Scan Range is 1 day ("already told you it was set to one day",
  2026-12-30); export compliance is done; App Review uses Demo Mode only (q51 = a); 27.0.1 is in TestFlight external
  review ("waiting for Review", 2026-12-30).
- **Builds**: Windows DEV 0.27.0 built from 5d9f2495 (running). iPad: TestFlight 27.0.3 (run 52787135560), installed
  only AFTER MV-3. Android: rehearsed by Claude on the emulator release build of 5d9f2495; no phone step (0.27.0 is
  not on the Play closed test until the release upload).
- **Anti-starvation bound (q35 = a, named here as promised)**: on iOS, an account whose scan is stopped by the time
  limit is retried first on the next run, once; a second stop in a row passes the turn to the next account.

- **MV-1 (Windows) Privacy link**: in the DEV app, Select Account > pick any account > Settings (gear) > General tab
  > scroll to "Privacy & Logging" > tap "Privacy policy" (subtitle "Opens myemailspamfilter.com in your browser").
  Expect: your browser opens a page titled "MyEmailSpamFilter Privacy Policy".
  Reaches: `settings_screen.dart:2584` (`launchUrl`, external browser) on Windows.
  Rehearsed: 2026-12-30 between 10:20 and 10:58, WinWright `ww_invoke` on the row in DEV 5d9f2495; Chrome's window
  title became "MyEmailSpamFilter Privacy Policy | spamfilter-multi - Google Chrome" (the tab is still open).
  Precondition: an account exists (with none, the Settings icon does nothing: F394, Sprint 89): DEV has 5 accounts,
  read from Select Account in the 5.1.5 sweep.
- **MV-2 (Windows) Help text**: in Settings, tap Help (?). Expect: (a) under "Background Scanning", the "Scan every"
  bullet ends "The operating system decides the exact moment a background scan runs, so treat the interval as a
  target, not a promise. On iPhone and iPad, iOS runs background work when it chooses ..."; (b) under "General >
  Privacy & Logging", a line starting 'The "Privacy policy" row opens the app's privacy policy'.
  Reaches: `assets/content/help/background_scanning.md:8`, `assets/content/help/general_privacy_logging.md:7`,
  shown by `help_screen.dart` on Windows.
  Rehearsed: 2026-12-30, WinWright tree read in DEV 5d9f2495: both texts found as Text elements; screenshot
  `C:\Users\kimme\AppData\Local\Temp\claude\b424cccfff3dbe28\02bde5dd-834b-413c-8fca-1d4562734c62\scratchpad\s88_mv_help_background.png`.
- **MV-3 (iPad, current build, before installing 27.0.3) Day-2 log copy**: on 2026-12-31 after 20:17, connect the
  iPad and copy the whole `MyEmailSpamFilter` folder (Files > On My iPad) to
  `validation-screenshots\sprint-88\ipad\` as on 2026-12-30. Do not install 27.0.3 before this, so the 2-day table
  (Task 2 AC-3) is one build. Expect: Claude reads it and fills the AC-3 table and AC-1 (a COMPLETED run launched by
  iOS, not by Test).
  Reaches: `background_scan_ios_worker.dart:156` (the R-8 `worker/ios` line) and `:307` on iPadOS.
  Rehearsed: not rehearsable (no iOS device for Claude). Closest: the day-1 read of 2026-12-30 (20 launches, 0
  completed) and `background_scan_ios_worker_test.dart` (18 pass; mutations 3 of 3 KILLED).
- **MV-4 (iPad 27.0.3) Privacy link**: Settings (gear) > General > "Privacy & Logging" > "Privacy policy". Expect:
  Safari opens the MyEmailSpamFilter Privacy Policy page.
  Reaches: `settings_screen.dart:2584` on iPadOS.
  Rehearsed: not on iPad. Closest: the same row on the Android emulator release build of 5d9f2495, from inside
  Demo Mode, opened Chrome at `myemailspamfilter.com/legal/...` showing "Who we are" (screenshot
  `C:\Users\kimme\AppData\Local\Temp\claude\b424cccfff3dbe28\02bde5dd-834b-413c-8fca-1d4562734c62\scratchpad\emu_privacy.png`);
  `settings_privacy_link_test.dart` 4 pass (mutations 7 of 7 KILLED, Task 5).
- **MV-5 (iPad 27.0.3) Test Background Scan, twice**: Settings > Background > (your AOL account) > "Test Background
  Scan". Expect: the first run completes and a notification banner appears. Tap the button again within 5 minutes.
  Expect: "Test scan did not run: the last scan of this account finished less than 5 minutes ago. Try again in N
  minutes." (N is 1 to 5).
  Reaches: `background_scan_core.dart:252-263` (reason text) shown by `settings_screen.dart:2007` on iPadOS.
  Rehearsed: not on iPad. `f67c_time_limit_test.dart` "a spacing wait becomes a skip" asserts "Try again in 5
  minutes." and no "no wait" (mutation KILLED). The first-run notification was seen on 27.0.1 at 07:59 (IMG_0065).
  Precondition: no scan of this account in the 5 minutes before the first tap (else the first tap shows the skip
  text); Scan Range 1 day (standing fact; with "Scan all emails" the run cannot finish in 25 s, F393).
- **MV-6 (iPad 27.0.3) Tap from Notification Center**: right after MV-5's first run, swipe down from the top of the
  screen to open Notification Center and tap the MyEmailSpamFilter scan notification. Expect: the app opens on
  Review No Rule Items.
  Reaches: `scan_complete_notifier.dart:170-176` (iOS registration) and `notification_tap_handler.dart:226`
  (`popUntil` first route) on iPadOS.
  Rehearsed: not on iPad. `scan_complete_notifier_ios_test.dart` with the plugin's real NO return (20 pass, mutations
  2 of 2 KILLED); the defect it fixes was found in the iPad day-1 log.
- **MV-7 (iPad 27.0.3) A notification from a run iOS started**: leave the app closed, Background on, for several
  hours (overnight is best). Then open Notification Center. Expect: a MyEmailSpamFilter scan notification you did not
  cause with Test; tap it: Review No Rule Items opens. Then copy the diagnostics folder as in MV-3 so Claude can
  confirm the run was launched by iOS (F5/F6: until this is seen, the CHANGELOG and store text promising a
  background notification are not proven, and the copy is narrowed before the App Store submission).
  Reaches: `background_scan_ios_worker.dart:156,307` and `scan_complete_notifier.dart:420-434` on iPadOS.
  Rehearsed: not rehearsable (iOS decides when it runs). Closest: the 07:59 test run posted its notification.
- **Not handed over (rehearsed by Claude, nothing for Harold to do)**: Demo Mode review path on the Android emulator
  release build of 5d9f2495: No Accounts Yet > "Try Demo Mode instead" > "Start Demo Scan (Testing)" > Processed 59,
  Deleted (not processed) 26, Safe 21, No rule 12 (uiautomator read, 2026-12-30 about 11:01 emulator clock;
  screenshot `C:\Users\kimme\AppData\Local\Temp\claude\b424cccfff3dbe28\02bde5dd-834b-413c-8fca-1d4562734c62\scratchpad\emu_demo_results.png`).
  Matches the App Review notes in `docs/store-assets/ios/LISTING_COPY.md` (59 / 26). Same Dart code on iPadOS
  (`account_selection_screen.dart:1050`, `empty_state.dart:124`).
