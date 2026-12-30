# Application Architecture

**Purpose**: Detailed architectural documentation for the spamfilter-multi Flutter application

**Last Updated**: August 20, 2026 (Sprint 61: F161 Android background scheduling via the ADR-0042 platform factory -- BackgroundScanCore shared pipeline, BackgroundScanScheduler adapters, AndroidBackgroundScanWorker; prior: Sprint 60 F144 removal, Sprint 42 F98 per-account scanning per ADR-0039)

## SPRINT EXECUTION Documentation

**This is part of the SPRINT EXECUTION docs** - the authoritative set of sprint process documentation. Reference these documents throughout sprint work:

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
| **ARCHITECTURE.md** (this doc) | System architecture and design | When making architectural decisions or understanding codebase |
| **CHANGELOG.md** | Project change history | When documenting sprint changes (mandatory sprint completion) |

---

## Overview

Cross-platform email spam filtering application built with 100% Flutter/Dart for all platforms (Windows, macOS, Linux, Android, iOS). The app uses IMAP/OAuth protocols to support multiple email providers (AOL, Gmail, Yahoo, iCloud) with a single codebase, SQLite database for rules and scan history, and portable YAML rule export for version control.

**Current Status**: See [CHANGELOG.md](../CHANGELOG.md) for current version, sprint, and test count.

---

## Core Design Principles

### 1. Provider-Agnostic Core
All email filtering logic is independent of email provider implementation. The core business logic works with any email provider through the `SpamFilterPlatform` interface.

**Benefits**:
- Easy to add new email providers
- Business logic tested independently
- No vendor lock-in

### 2. Adapter Pattern (ADR-0002)
Email providers implement the `SpamFilterPlatform` abstract class. Each provider adapter translates provider-specific APIs to the common interface. A `PlatformRegistry` factory manages adapter instantiation.

**Key Interfaces**:
- `SpamFilterPlatform`: Primary abstract class for all email providers (replaces legacy `EmailProvider`)
- `EmailMessage`: Normalized email representation
- `EvaluationResult`: Standardized rule evaluation result with pattern type tracking

### 3. Four Scan Modes (ADR-0006; names modernized -- F181 removed the 50-email cap, Sprint 63)
Progressive scan modes to prevent accidental data loss:
- `readOnly` (default): Scan only, no modifications
- `rulesOnly`: Execute spam rule actions only (revertable); formerly the "testLimit" mode -- its unenforced 50-email cap was removed by F181
- `safeSendersOnly`: Execute safe sender actions only (revertable)
- `safeSendersAndRules`: Production mode - permanent delete/move operations

### 4. State Management (ADR-0009)
Uses Provider pattern (`ChangeNotifier`) for reactive state management with automatic UI updates.

**Key Providers**:
- `RuleSetProvider`: Manages rule sets and safe senders with database persistence (YAML dual-write removed Sprint 20)
- `EmailScanProvider`: Tracks real-time scan progress with throttled UI updates and scan history persistence

### 5. Database Storage (ADR-0004)
SQLite is the sole source of truth for rules and scan data. YAML files are available for import/export via Settings > Data Management.

### 6. Platform-Agnostic Storage (ADR-0012)
`AppPaths` provides unified file system access across all 5 platforms (Windows, macOS, Linux, Android, iOS).

**Platform Paths** (updated Sprint 19 - identity changed from `com.example` to `MyEmailSpamFilter`):
- **Windows**: `C:\Users\{username}\AppData\Roaming\MyEmailSpamFilter\MyEmailSpamFilter\` (development builds use `MyEmailSpamFilter_Dev\`, see ADR-0035)
- **Android**: `/data/user/0/com.myemailspamfilter/files`
- **macOS**: `~/Library/Application Support/MyEmailSpamFilter`
- **Linux**: `~/.local/share/MyEmailSpamFilter`
- **iOS**: `/Library/Application Support/MyEmailSpamFilter`

**Subdirectories**: `rules/`, `credentials/`, `backups/`, `logs/`; SQLite database at root.

**Background Scan Log Convention**: Log files are versioned as `background_scan_v{VERSION}.log` (e.g., `background_scan_v0.5.0.log`) to distinguish logs from different app versions or branches running concurrently. When bumping app version, update the log filename in `background_scan_windows_worker.dart` and `main.dart`.

---

## Component Architecture

### Core Models (`lib/core/models/`)

Immutable data classes representing domain entities.

| Model | Purpose | Key Fields |
|-------|---------|------------|
| **EmailMessage** | Normalized email representation | id, from, subject, body, headers, receivedDate, folderName, **messageIdHeader (RFC 5322 Message-ID, F91 Sprint 39)** |
| **RuleSet** | Collection of spam filtering rules | version, settings, rules |
| **Rule** | Individual spam filtering rule | name, enabled, conditions, actions, exceptions, executionOrder, metadata |
| **RuleConditions** | Rule matching criteria | type (AND/OR), from[], header[], subject[], body[] |
| **RuleActions** | Actions to perform on match | delete, moveToFolder |
| **RuleExceptions** | Exception patterns (skip rule if matched) | Same structure as RuleConditions |
| **SafeSenderList** | Whitelist of trusted senders | safeSenders (regex patterns), findMatch() returns pattern + type |
| **EvaluationResult** | Result of rule evaluation | shouldDelete, shouldMove, targetFolder, matchedRule, matchedPattern, matchedPatternType, isSafeSender |
| **BatchActionResult** | Aggregate result of batch operations | successCount, failureCount, errors[] |
| **ProviderEmailIdentifier** | Unique email ID per provider | Format: `{platformId}-{email}` |

**Safe Sender Pattern Types** (detected automatically from pattern structure):
- `exact_email`: `^user@domain\.com$`
- `exact_domain`: `^[^@\s]+@domain\.com$`
- `entire_domain`: `^[^@\s]+@(?:[a-z0-9-]+\.)*domain\.com$`

**Design Pattern**: Value Objects (immutable, copyWith methods for updates)

---

### Core Services (`lib/core/services/`)

Business logic and domain services.

#### RuleEvaluator

**Purpose**: Evaluates emails against rules to determine actions (ADR-0005)

**Algorithm**:
1. Check safe senders first (whitelist has priority)
2. Evaluate rules in execution order (ascending)
3. Check exceptions before conditions
4. Return first matching rule's action (first match wins, no cascade)
5. Return "no match" if no rules match

**Key Methods**:
- `evaluate(EmailMessage message) -> EvaluationResult`
- `_matchesConditions(EmailMessage, RuleConditions) -> bool`
- `_matchesExceptions(EmailMessage, RuleExceptions) -> bool`

#### PatternCompiler (ADR-0023, SEC-1/SEC-1b Sprint 32-33)

**Purpose**: Compiles and caches regex patterns for efficient matching, with ReDoS protection

**Features**:
- `HashMap<String, RegExp>` cache (see [PERFORMANCE_BENCHMARKS.md](PERFORMANCE_BENCHMARKS.md) for speedup metrics)
- Case-insensitive matching
- Python-style inline flag stripping (`(?i)`, `(?m)`, `(?s)`, `(?x)`)
- Error tracking for invalid patterns (graceful fallback to never-matching regex)
- Cache hit/miss statistics
- **ReDoS detection** (`detectReDoS`): heuristics for nested quantifiers, overlapping alternation, bounded-repetition ReDoS shapes (SEC-1, Sprint 32)
- **Pattern provenance tracking** (SEC-1b, Sprint 33): `PatternProvenance { bundled, user }` enum. `compileWithProvenance(pattern, provenance)` rejects user patterns that match the ReDoS heuristics (caches a never-match fallback and records the rejection in `rejectedUserPatterns`). Bundled patterns skip the check -- curated rules stay on the fast `regex.hasMatch()` path with no per-match overhead
- **Isolate-timeout matching** (`safeHasMatch`): optional async defense-in-depth for callers that want a wall-clock bound even after the compile-time guard

**Key Methods**:
- `compile(String pattern) -> RegExp` (defaults to bundled provenance)
- `compileWithProvenance(String pattern, PatternProvenance provenance) -> RegExp`
- `detectReDoS(String pattern) -> List<String>` (static; warnings list)
- `safeHasMatch(RegExp regex, String input, {Duration timeout}) -> Future<bool>` (static; isolate-timeout wrapper)
- `getStats() -> Map<String, int>`
- `provenanceOf(String pattern) -> PatternProvenance?`
- `rejectedUserPatterns -> Map<String, String>` (read-only)

**Enforcement chokepoints** (SEC-1b): `RuleDatabaseStore.addRule`/`updateRule` and `SafeSenderDatabaseStore.addSafeSender`/`updateSafeSender` call `detectReDoS` before persisting and throw on match, blocking dangerous patterns at the persistence boundary so the scanner hot path never sees them.

**Known Issue**: Cache grows unbounded (Issue #16)

#### EmailScanner

**Purpose**: Orchestrates the full scanning pipeline

**Android build flavors (F94, Sprint 63; ADR-0035 / ADR-0042)**: `dev` / `prod`
productFlavors mirror the Windows APP_ENV split -- `--flavor` and `--dart-define=APP_ENV` are
passed in lockstep (`build-with-secrets.py --env dev|prod`, default `prod` = the registered
package with working Google Sign-In). The applicationId split (`com.myemailspamfilter[.dev]`)
is the DECLARED ADR-0042 platform exception: Android side-by-side install requires distinct
OS-level identity, which Windows achieves with mutex + data-dir suffix alone. The dev flavor
builds against a committed structurally-valid google-services STUB
(`android/ci/google-services.dev-stub.json`, copied to `app/src/dev/` by the build script)
until the Firebase/GCP console registrations for the `.dev` package land; the launcher label
carries the same `[DEV]` suffix as the Windows window title, and each flavor's data lives in
its own OS package sandbox. CI builds the prod flavor. The activity component is always
`<pkg>/com.myemailspamfilter.MainActivity` (the suffix changes the package, not the class
namespace).

**Workflow**:
1. Get platform adapter via `PlatformRegistry.getPlatform(platformId)`
2. Load credentials from `SecureCredentialsStore`
3. Connect to email provider
4. Initialize scan result persistence (database)
5. For each folder: fetch messages **in bounded batches of 20 (F177, Sprint 62), HEADERS-ONLY
   (F180, Sprint 63)** -- IMAP `BODY.PEEK[HEADER]` / Gmail `format=metadata`. Each message is
   evaluated in two stages: `RuleEvaluator.evaluateWithoutBody` (the body-free oracle) decides
   from safe senders + header + subject rules when the outcome provably cannot depend on the
   body; otherwise ONE full body is fetched on demand (`SpamFilterPlatform.fetchFullBody`,
   per-message) and the standard full evaluation runs against the COMPLETE body -- body
   matching is never truncated (Harold, Sprint 63 planning). Stage-B trigger predicate: the
   first rule (in execution order) whose conditions are undecidable without the body (non-empty
   body list not short-circuited by AND/OR on decidable lists) OR whose otherwise-matching
   conditions carry body EXCEPTIONS. Retained records stay body-truncated
   (`kBodyPreviewMaxLength`) exactly as F177 built; at most one full MIME body is in flight
   (the residual ~1.0GB peak lever after F177). Actions are then taken from the evaluated
   records in batch operations (Issue #144 two-phase design preserved)
6. Persist individual email actions to database
7. Update UI progress (throttled per [ADR-0022](adr/0022-throttled-ui-progress-updates.md);
   per-batch fetch progress since F177)
8. Finalize scan results

#### RuleConflictDetector

**Purpose**: Warns users when existing rules or safe senders would prevent a new rule from being evaluated

#### Background Scanning Services

| Service | Purpose |
|---------|---------|
| **BackgroundModeService** | Detects `--background-scan` CLI flag in main.dart |
| **ScanCoordinator** (`scan_coordinator.dart`, F175 Sprint 62) | In-process scan mutual exclusion: EVERY scan type acquires a FIFO lease inside `EmailScanner.scanInbox` (released in its `finally`), so manual/background/test/demo scans never run concurrently within ONE ISOLATE; carries the 30-minute `scanTimeout` used by the background-scan timeout wrap and startup stale-`in_progress` reconciliation; on background-scan timeout the hung scan's lease is force-released (owner-matched, `releaseActiveByOwner`) so queued scans proceed instead of waiting out their own limit. **Scope corrected MV74-2 (Sprint 74)**: the lease is per-ISOLATE, so it sees NO background scan on EITHER platform -- Android runs each background scan in its own FlutterEngine/isolate (`workmanager_android` `BackgroundWorker.kt:101`), Windows in a separate Task Scheduler process. Cross-isolate/process DETECTION and EXCLUSION are therefore database-backed and platform-uniform (no exception): the scanning isolate refreshes `scan_results.last_heartbeat_at` every 30s (`heartbeatInterval`); a row counts as live only with a heartbeat inside `heartbeatFreshness` (5 min). **One scan per account at a time, of ANY type** (Harold Q4, Sprint 74 MV; ADR-0039 amendment): every scan takes the per-account semaphore `ScanResultStore.claimAccountScan` -- one `BEGIN IMMEDIATE` transaction that reaps the account's dead holders (stale heartbeat or older than `scanTimeout`) to `interrupted`, refuses if any `in_progress` row remains, else inserts the scan's row. Manual/demo/background take it in `EmailScanProvider.startScan` (right after the lease, BEFORE connecting); re-processing through `claimInteractive` (a heartbeating `reprocess` row, deleted when it ends, never listed in Scan History). A refusal writes no row and throws `ScanAccountBusyException`: background -> skip, manual -> "A scan is already running", re-process -> "saved, mailbox not changed yet". A database error while claiming refuses (fail closed). **Stop-for-manual (F238, Sprint 75; ADR-0039 amendment)**: when the holder is a BACKGROUND scan, that dialog also offers "Stop the background scan and start mine" (`showScanAlreadyRunningDialog`; a manual, demo or `reprocess` holder keeps OK only). The UI cannot reach the worker's ScanCoordinator, so the request travels through the row: `ScanResultStore.requestCancel` writes `scan_results.cancel_requested_at` (DB v11) on the holder row (`WHERE id = ? AND status = 'in_progress'`); the scanning isolate's existing heartbeat tick (`EmailScanProvider._startHeartbeat`) reads it (`isCancelRequested`) and calls `ScanCoordinator.requestCancel` in ITS OWN isolate, so the scan stops at its next batch boundary through the F224 path -- partial counts kept, lease released and IMAP session closed by the scanner's `finally`, row closed `interrupted` with the reason "Stopped so your manual scan could start" (`cancelScan({reason})`; the tick itself never closes the row, because the row closing is what admits the manual scan). The manual side shows "Stopping the background scan..." and waits, bounded (`waitForScanToClose`, 90 s, polling every 2 s for the row to leave `in_progress` or its heartbeat to go stale -- the same condition the claim reaps on), then starts through the NORMAL path so the claim still decides; on timeout the user is told and nothing starts. The stopped background scan returns `AccountScanOutcome.skipped(..., stopped: true)` from `BackgroundScanCore` (the scanner swallows a cancel), so the worker neither exports nor notifies "scan complete", and it is never retried after the busy wait. Same code on both platforms (cross-isolate on Android, cross-process on Windows; ADR-0042, no exception). `reset()` does not stop the heartbeat -- it is UI state. A background scan that finds its account busy (or the database locked) waits a random 2-6 minutes and tries once more (`BackgroundScanCore.scanAccount`, Harold 2026-09-28; replaces the Windows-only F98 15x1-minute retry). **F243 (Sprint 75): the Windows foreground deferral is GONE** -- a `--background-scan` launch no longer exits because the app is open (BUG-S37-1/F109, Sprint 38); `main.cpp` only logs that the UI was open. Two processes on one DB file are handled by WAL + `busy_timeout` 30 s (`database_helper.dart`) and the claim above, so Windows behaves like Android: a background scan skips only an account a live scan holds. |
| **BackgroundScanCore** (`background_scan_core.dart`, F161 Sprint 61) | The per-account scan orchestration BOTH platforms run (settings resolution with `isBackground: true`, headless EmailScanProvider, shared EmailScanner, persistence) -- extracted verbatim from the Windows worker so background scans are the identical pipeline everywhere |
| **BackgroundScanScheduler** (`background_scan_scheduler.dart`, F161 Sprint 61, ADR-0042 platform factory) | Shared scheduling contract (isSupported/isScheduled/schedule/cancel) with `WindowsSchedulerAdapter` (Task Scheduler), `AndroidSchedulerAdapter` (WorkManager per-account unique work, 15-min floor, network-required, UPDATE policy), and `UnsupportedPlatformScheduler` (explicit named no-op); resolved by `BackgroundScanSchedulerFactory` with a test override seam |
| **AndroidDozeAlarm** (`android_doze_alarm.dart` + Kotlin `DozeAlarmScheduler` / `DozeScanTrigger` / `BootReceiver`, F235 Sprint 73) | Wakes the device in Doze, which WorkManager (JobScheduler) cannot: one inexact `setAndAllowWhileIdle` alarm per account over the `com.myemailspamfilter/doze_alarm` MethodChannel -- deliberately NOT an exact alarm, so no `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` permission and no Play policy exposure; cost is a delivery window of about an hour. On firing, the alarm re-arms itself (alarms do not repeat) and enqueues a one-off WorkManager task built with the plugin's own `buildTaskInputData`, so the scan still runs in the existing worker with its ScanCoordinator lease, F177 memory handling and F175 backoff. `BootReceiver` (`RECEIVE_BOOT_COMPLETED`) restores the alarms after a reboot. The periodic WorkManager task stays registered as a safety net |
| **IosSchedulerAdapter / IosBackgroundScanWorker** (`background_scan_scheduler.dart`, `background_scan_ios_worker.dart`, F67c Sprint 88, ADR-0050 Exception 1) | ONE BGAppRefreshTask for every account (earliest begin = smallest enabled interval); each run resubmits first, then scans one account by turns inside a 25 s limit via `BackgroundScanCore.scanAccount(timeLimit:)`; one `worker/ios` log line per run |
| **AndroidBackgroundScanWorker** (`android_background_scan_worker.dart`, F161 Sprint 61) | WorkManager dispatcher (`@pragma('vm:entry-point')`) + worker mirroring the Windows preamble; completion notification via flutter_local_notifications |
| **BackgroundScanWindowsWorker** | Headless worker for Windows Task Scheduler scans (delegates the per-account scan to BackgroundScanCore since F161) |
| **ScanFrequency** (`scan_frequency.dart`, F144 Sprint 60) | Shared frequency enum for scheduling UI + both schedulers (extracted when the unwired Android WorkManager code -- BackgroundScanManager/Service/Worker/NotificationService -- was removed; the working Android scheduler landed as F161, Sprint 61) |
| **WindowsTaskSchedulerService** | Create/manage Windows Task Scheduler tasks; per-account tasks (ADR-0014, ADR-0039 F98) -- `taskNameFor(accountId)`, enumerate/orphan cleanup |
| **ScanNotificationText** (`scan_notification_text.dart`, F286 Sprint 79) | Shared title, body and per-account notification ID (FNV-1a) for the background-scan completion notification; mode word in the title, struck counts in the HTML body (ADR-0048) |
| **SafeSenderSuggestionService** (`safe_sender_suggestion_service.dart`, F270 v1 Sprint 83) | Finds the "Suggested safe senders" shown on Manage Safe Senders. Reads `unmatched_emails` and `email_actions` (scan results, so it works in prod builds): a sender needs at least 3 stored No Rule emails (`kSuggestionMinCount`), EVERY one with stored auth class green (grey, yellow, red and null mean "could not check" or failed and remove the sender), no `email_actions` delete from it, no `availability_status = 'deleted'` row, no saved safe-sender pattern covering it, and no earlier Reject. `choicesFor` builds Exact Email, Exact Domain and Entire Domain through `RuleQuickActionService.safeSenderPatternFor` and marks the recommended one by the F306 pop-up rule (shared provider -> Exact Email, else Entire Domain on the root domain). Accept runs the existing `addSafeSender`; Reject stores the lowercase address in `app_settings` key `rejected_safe_sender_suggestions` (JSON list, no new table; `SettingsStore.rejectSafeSenderSuggestion`, not written to the debug log). Shared Dart, no platform branch (ADR-0042/0049/0050) |
| **ScanCompleteNotifier** (`scan_complete_notifier.dart`, F287 Sprint 79) | Posts that notification on BOTH platforms through flutter_local_notifications 22.x: Android channel with HTML body, Windows toast with plain body (declared exception, ADR-0048; supersedes ADR-0018). Its `initializationSettings` getter is the ONE source of the app ID and GUID both processes register with. F322 (Sprint 83): `post` also decides WHETHER to notify and returns a `ScanNotificationOutcome` (`posted` / `skippedByChoice` / `failed`): Windows, iOS and Android 7.x read the in-app `ScanNotifyChoice` (`app_settings` key `scan_notify_choice`, default `noRuleOnly`); Android 8.0+ posts every scan on one of two channels by the No Rule count and leaves the choice to Android's settings (declared exception, ADR-0049). The sign-in-needed post is never gated |
| **NotificationTapHandler** (`notification_tap_handler.dart`, Sprint 82 MV-1) | Registers the UI process for notification taps (after `runApp`, never in the background worker). On Windows the plugin delivers a click only to a running process registered under the toast's GUID (no `LocalServer32` is written), so before this a click reached nothing. A tap brings the window forward (desktop only, declared exception, the tray's `bringWindowToFront`) and pops to the first route, Review No Rule Items (all platforms), unless a dialog, or a screen with an editable text field that holds text, is open above it: then it pops nothing, shows a message and writes a `notify/tap` diagnostic line (`RouteStackObserver`, 7.7.1 M-5, Harold Q4 = 2; cautious: a prefilled field such as Settings > General retention days also stops it; empty and read-only fields do not; input outside a text field is not detected). The Store MSIX declares the class in `msix_config.toast_activator` (prod GUID, policy-tested). A click while the app is CLOSED: the Store build starts through its manifest's `com:ExeServer`; the unpackaged DEV build through the `LocalServer32` that `main.cpp` `RegisterDevToastActivator` writes at each UI start (DEV only: the prod class id belongs to the Store manifest). Both start the exe with `-ToastActivated` (a UI start). iOS (F383, Sprint 88): taps register as on Android; the plugin's NO from `initialize` means only that no permission was requested at startup, so `ScanCompleteNotifier.ensureInitialized` counts a returned call as registered |
| **WindowsSystemTrayService** | System tray icon with context menu (ADR-0019). The icon file resolves from the exe folder (`trayIconPath(Platform.resolvedExecutable)` -> `data\flutter_assets\windows\runner\resources\app_icon.ico`), never from the working directory, and a right-click calls `popUpContextMenu()` (Sprint 80 Task 16) |
| **PowershellScriptGenerator** | Generates PowerShell scripts for Task Scheduler |

#### Other Services

| Service | Purpose |
|---------|---------|
| **YamlService** | Load/parse YAML rule files |
| **YamlExportService** | Normalize, sort, deduplicate, export rules to YAML (lowercase, trimmed, single quotes) |
| **SafeSenderEvaluator** | Pattern matching with exception support |
| **EmailBodyParser** | Extract/decode email bodies |
| **EmailAvailabilityChecker** | Check if email provider is reachable |
| **AppLogger** | Keyword-based logging (EMAIL, RULES, EVAL, DB, AUTH, SCAN, ERROR, PERF, UI, DEBUG) |
| **DataDeletionService** (F66, Sprint 33) | Per-account wipe (`deleteAccountData`) and full-app wipe (`wipeAllData`). Account-level clears credentials + scan results + email actions + unmatched emails + rate-limit state (the failed-password count, keyed `platform-address`) + the per-account sign-in state, scan cursors and schedule rows, while preserving global rules/safe-senders/other accounts. F324 (Sprint 83): the address's CHOICES are kept (a 13-key KEEP allowlist: folders, scan modes, days back, target folders, background on/off and frequency, the new-mail trigger), so adding the account again finds them; `refreshForReAdd` clears the old sign-in flags and positions on re-add; full wipe calls `DatabaseHelper.deleteAllData` + `SecureCredentialsStore.deleteAllCredentials`. Used by Account Selection "Delete Account" and Settings > General "Delete All App Data" |
| **DefaultRuleSetService** | Seed bundled rules on first launch; reset to defaults; SEC-1b marks seeded patterns as `bundled` provenance so they skip ReDoS checks. Includes F53 `ensureTldBlockRules` post-seed migration for existing installs, plus the BUG-S37-2 ccTLD gap-fill reconciling the bundled `top_level_domain` set against the ISO 3166-1 list. **Current bundled coverage (BUG-S37-2 audit, Sprint 42): 247 of 248 IANA ccTLDs blocked -- only `.us` is unblocked** (`.uk`/`.ca` ARE blocked; the bundled list is an initial load the user overrides per-account via safe-sender rules). DB v6/v7 migrations remove malformed TLD typos (`.c`, `.giw`, `.sweepss`, ... and Sprint-42 `.sho`/`.sweeps`) |
| **LiveScanLogger** (F90, Sprint 39 warmup) | Persists the live-scan runtime log to `{appDataDir}/logs/`, env-aware path (dev/prod), append-mode. Its setting-gated per-account CSV/XLSX export goes to the EXPORT folder's `scan_exports/` via `ScanSheetExport` since F206 (Sprint 74) -- it used to sit in app-private logs, unreachable on Android |
| **ExportDirectories** (`export_directories.dart`, F206 Sprint 74; F282 Sprint 78) | The ONE place an export's folder is decided: the user's Settings > General folder, used exactly as chosen; else the default `Documents/MyEmailSpamFilter` (prod) or `Documents/MyEmailSpamFilter_Dev` (dev) on BOTH platforms. Documents is the Windows Documents known folder, or Android's public `Documents` (derived from `getExternalStorageDirectory()`, so it works in the WorkManager engine too). Used by the results / rules / safe-senders CSV exports, `ScanSheetExport` (`scan_exports/`), `DiagnosticLogger` (`diagnostics/`, or `diagnostics_Dev` inside a folder the user chose) and the YAML save dialog's start folder. Call sites pinned by `factory_call_site_test` |
| **DiagnosticLogger** (`diagnostic_logger.dart`, F233 Sprint 72; scope widened F248 Sprint 76) | The user-shareable, opt-in log (Settings > General > Privacy & Logging), written to the export folder's `diagnostics` subfolder (Settings shows the exact path). Kinds: re-process / IMAP failures (F233), `SCAN` (every scan type: start, claim, rules loaded, connect begin/done, fetch path and per-folder count/time, action plan and per-batch results, `scan/persist` rows stored, `scan/claim` reaped holders, `scan/reconcile`, `scan/post` export/notify, duration, `scan/error` per counted error, stop request found by the heartbeat, outcome; both background workers' start/exit), `SIGN_IN` (Gmail native steps and the browser fallback), `APP` (app start, logging turned on). Every address is redacted (`Redact`, `scrub`); no subject, body or token. Writes are serialized per isolate; a UI and a worker may interleave lines in one file. `LiveScanLogger` (manual scans, app-private) is not a substitute on Android. |
| **ScanSheetExport / BackgroundScanExport** (`scan_sheet_export.dart`, F206 Sprint 74) | The shared per-scan CSV accumulator + regenerated XLSX, used by live scans AND by BOTH background workers (it used to exist only in the Windows worker, so the Android toggle did nothing). Honors the `export_redacted` setting (sender domain kept; local part, subject and message id masked) |
| **AuthResultsParser** (F89, Sprint 39) | Parses `Authentication-Results` / `Received-SPF` / DKIM / ARC headers (RFC 8601, tolerant of AOL/Yahoo/Gmail variants) into an `EmailAuthResult {spf, dkim, dmarc, raw}`, and classifies to GREEN/YELLOW/RED/GREY. Drives the auth badge + warn-then-confirm dialog on rule / safe-sender quick-add prompts so a user does not whitelist a sender whose mail failed authentication |
| **ManualRulePatternGenerator** (F25, Sprint 40; extended F186, Sprint 64) | Public utility (`lib/core/utils/manual_rule_pattern_generator.dart`) with 6 static methods: `generateTopLevelDomain`, `generateEntireDomain`, `generateExactDomain`, `generateExactEmail`, `generateFromPlaintext` (auto-detect), and `generateBodyPhrase`. Extracted from `ManualRuleCreateScreen`'s previously-private generators so create-flow, edit-flow (F35 `RuleEditScreen`), and rule-test plaintext->regex conversion (F25) all share the same source of truth |
| **Body Phrase rule type** (F186, Sprint 64) | The fifth manual rule type, and the only non-domain one: free text matched literally anywhere in the message body. It writes `condition_body` with `pattern_category='body'` and `pattern_sub_type='keyword'`, where the four domain types write `condition_header`/`header_from`. Three cross-cutting contracts follow from that split and are each pinned by a gate: (1) `source_domain` is the UI DISPLAY value everywhere a rule is listed (`sourceDomain ?? name`), so a body rule stores its plain phrase there rather than NULL; (2) `ManualRuleDuplicateChecker` selects the condition column FROM the category, since comparing `condition_header` for a body rule compares a column that is always NULL; (3) `RuleEditScreen` must map the sub-type in BOTH directions and derive the category from the SELECTED type, or an edited rule silently changes type or lands in the wrong condition bucket. Generated patterns escape spaces as `\ ` to match the 84/85 legacy imported body keyword rules, which is regex-neutral but keeps the text-comparing duplicate check working across both forms |
| **RuleQuickActionService** (F39, Sprint 46) | Screen-agnostic core of the "quick add safe sender" / "quick add block rule" actions (`addSafeSender`, `createBlockRule` -- pattern generation, Issue #154 conflict resolution via `RuleConflictResolver`, DB persist + provider reload, BUG-S39-1 rule-name sanitization). Extracted from `ResultsDisplayScreen`'s previously-inline `_addSafeSender`/`_createBlockRule` so the per-email detail-sheet flow and the F39 cross-account bulk actions share one implementation. Deliberately excludes the re-evaluate/re-process/notify tail, which stays screen-owned (it depends on per-screen in-memory scan state). Companion extraction: `PatternNormalization.extractRootDomain` (subdomain -> registrable-domain heuristic) |

---

### Platform Seam (`lib/core/platform/`, F294 Sprint 80, ADR-0049)

Every Windows / Android (and later iOS) difference is a getter, not a scattered `Platform.isX` check.

- **`PlatformCapabilities`** (`platform_capabilities.dart`): what the code CAN do on this host (SQLite via FFI, system tray, background scan mechanism, Gmail sign-in flow, export location, notification delivery, sockets closing when backgrounded, and so on). Read as `PlatformCapabilities.current.<getter>`.
- **`PlatformPolicy`** (`platform_policy.dart`): what the app SHOULD do on this host (flat Fluent-style surfaces, the Exit button). Read as `PlatformPolicy.current.<getter>`.
- **`detectHostPlatform()`** (`host_platform.dart`) is the ONLY place in `lib/` that reads `Platform.isX`. `test/policy/platform_check_seam_test.dart` fails on any other.
- **One test seam**: set `PlatformCapabilities.debugOverride` / `PlatformPolicy.debugOverride` (a fixed `HostPlatform`, or a subclass that changes one answer) and reset it to null in `tearDown`. It replaced the four ad hoc `debugIsAndroid` / `isAndroidOverride` seams.
- Each getter's doc comment states its answer on Windows, Android and iOS. The per-site mapping is in `docs/adr/0049-platform-capabilities-and-policy.md`.

### Security Services (`lib/core/security/`)

New directory introduced in Sprint 33 for security-cross-cutting services.

| Service | Purpose |
|---------|---------|
| **AuthRateLimiter** (SEC-22) | Tracks up to 10 failed IMAP auth attempts in a rolling 1h window per `{platform}-{email}` account ID; blocks further attempts for 1h once the threshold is hit. State persists in the `auth_rate_limit` table (DB schema v3). `GenericIMAPAdapter.loadCredentials` calls `assertNotBlocked` before network I/O and records failures on `AuthenticationException`; success resets the counter |
| **CertificatePinner** / **PinnedHttpClient** (SEC-8, corrected by SEC-8b Sprint 77, ADR-0046) | Issuing-authority pin for Google OAuth endpoints (`accounts.google.com`, `oauth2.googleapis.com`, `gmail.googleapis.com`, `www.googleapis.com`). A request to a pinned host uses an `HttpClient` whose `SecurityContext(withTrustedRoots: false)` trusts ONLY the five Google Trust Services roots (GTS Root R1-R4, GlobalSign ECC Root CA - R4; PEMs bundled, SHA-256 checked in tests against pki.goog), so EVERY handshake is validated against them on the normal path; a chain outside them (even one the device trusts) throws `CertificatePinMismatchException` and nothing is sent. dart:io exposes only the leaf certificate, so roots (not intermediate SPKI hashes) are what can be enforced. Callers: `GmailWindowsOAuthHandler` token exchange / desktop refresh / userinfo. Kill switch `setEnabled` (Settings > General). Before Sprint 77 the pin layer was inert (callback ran only on device distrust). Does not cover IMAP |
| **ImapTlsConnector** / custom-server certificate trust (SEC-8b, Sprint 77, ADR-0046) | `lib/core/security/imap_certificate_trust.dart`. Custom IMAP only (known providers keep device validation, no pin). Opens the TLS socket itself for SSL/TLS and STARTTLS (enough_mail's STARTTLS passes no certificate callback), hands it to enough_mail via `ClientBase.connect`, waits for the greeting. Trust-on-first-use: device-trusted certificate -> connect and record its SHA-256; untrusted -> connect only if it equals the stored fingerprint, else abort before any command with `ServerCertificateNotTrustedException` (`notTrusted` / `changed`). Fingerprint stored as the `SecureCredentialsStore` side key `imapTrustedCertSha256` (in `CustomImapSettings.paramKeys`). The setup form asks "Trust this server?" (fingerprint, subject, issuer, validity) on Test Connection and Save; background scans fail with the named reason. STARTTLS refuses plaintext injected after the OK |
| **ImapHostPolicy** (SEC-15, F192, Sprint 77) | `lib/core/security/imap_host_policy.dart`: ONE pure function, `classify(host)`, with no DNS lookup, that the Custom IMAP form calls from both Test Connection and Save. A local or private address (10/8, 172.16/12, 192.168/16, 127/8, 169.254/16, 0/8, `::1`, `fc00::/7`, `fe80::/10`, `localhost`, `*.localhost`) allows continuing after ONE warning (`localNetworkWarning`, personal-use wording). Empty or malformed values (a port or path in the name, spaces, all-numeric forms such as `127.1`) are refused with a field message. Not an SSRF control: the user types the host for their own device. Table-tested in `test/unit/security/imap_host_policy_test.dart` |
| **DatabaseEncryptionKeyService** (SEC-11) | Per-device 256-bit key in `flutter_secure_storage`, base64-encoded for SQLCipher's `PRAGMA key`. Infrastructure ships opt-in behind `encrypt_database` setting (default `false`) until dedicated platform QA validates the plaintext→encrypted migration |

---

### Adapters (`lib/adapters/`)

Provider-specific implementations following the adapter pattern.

#### Email Provider Interface

**SpamFilterPlatform** (primary interface):
```dart
abstract class SpamFilterPlatform {
  String get platformId;           // 'gmail', 'aol', 'yahoo', 'imap', 'demo'
  String get displayName;          // Human-readable name
  AuthMethod get supportedAuthMethod;

  Future<void> loadCredentials(Credentials credentials);
  Future<List<EmailMessage>> fetchMessages({required int daysBack, required List<String> folderNames});
  Future<void> takeAction({required EmailMessage message, required FilterAction action});
  Future<void> moveToFolder({required EmailMessage message, required String targetFolder});
  void setDeletedRuleFolder(String? folderName);
}
```

Note: The legacy `EmailProvider` abstract class still exists but is only used for the `Credentials` class definition.

#### Platform Implementations

| Adapter | Protocol | Auth | Factory | Key Details |
|---------|----------|------|---------|-------------|
| **GmailApiAdapter** | Gmail REST API | OAuth 2.0 | `PlatformRegistry.getPlatform('gmail')` | Uses `googleapis` package, batch operations via `BatchOperationsMixin`, Gmail labels |
| **GenericIMAPAdapter** | IMAP | Username/password | `.aol()`, `.yahoo()`, `.icloud()`, `.custom()` | Uses `enough_mail` package, UID-based operations (not sequence IDs), reconnects every 50 ops. **Custom IMAP (F192, Sprint 77)**: `.custom()` is a shell; the server comes per ACCOUNT from `Credentials.additionalParams` (`imapHost`, `imapPort`, `imapEncryption`, `imapUsername`, defined once in `custom_imap_settings.dart`). `SecureCredentialsStore` saves them as side keys beside the credentials, returns them from `getCredentials`, and deletes them with the account, so every reconnect path (manual scan, Windows and Android background workers, folder picker, connection test) needs no call-site change. Only `platformId == 'imap'` reads those keys. Encryption is `ImapEncryption.sslTls` or `.startTls`; the type has no plaintext member. `_connectAndLogin` is the single connect path (first connect and the 50-op reconnect); for STARTTLS the password is never sent if the upgrade fails. SEC-8b (Sprint 77, ADR-0046): for `platformId == 'imap'` `_connectAndLogin` connects through `ImapTlsConnector` (trust-on-first-use, `imapTrustedCertSha256` side key); the fixed-host providers keep `connectToServer` with device validation. `probeServerCertificate` checks a custom server's certificate without LOGIN (used by Save) |
| **MockEmailProvider** | None (in-memory) | None | `PlatformRegistry.getPlatform('demo')` | Synthetic test emails (see [ADR-0020](adr/0020-demo-mode-synthetic-emails.md) for details) |

**PlatformRegistry** (Factory Pattern):
```dart
static final Map<String, SpamFilterPlatform Function()> _factories = {
  'aol': () => GenericIMAPAdapter.aol(),
  'gmail': () => GmailApiAdapter(),
  'yahoo': () => GenericIMAPAdapter.yahoo(),
  'icloud': () => GenericIMAPAdapter.icloud(),
  'imap': () => GenericIMAPAdapter.custom(),
  'demo': () => MockEmailProvider(),
};
```

**Junk Folder Config** (ADR-0024):
- AOL: `['Bulk Mail', 'Spam']`
- Gmail: `['Spam', 'Trash']`
- Outlook: `['Junk Email', 'Spam']`
- Yahoo: `['Bulk', 'Spam']`
- iCloud: `['Junk', 'Trash']`

#### Batch Operations (BatchOperationsMixin)

Both `GmailApiAdapter` and `GenericIMAPAdapter` implement `BatchOperationsMixin` for efficient bulk operations:
- `batchDelete()`: Delete multiple emails in one IMAP/API call
- `batchMove()`: Move multiple emails in one call
- `batchMarkAsRead()`: Mark multiple emails as read

Uses IMAP UID sequence sets to reduce round-trips from 3N to ~3 batch operations.

**Sprint 39 IMAP capability additions** (`GenericIMAPAdapter`, default no-op on non-IMAP platforms via `SpamFilterPlatform`):
- `searchByMessageId(folder, messageId)` (F91): `UID SEARCH HEADER Message-ID <id>` in a folder; used by the post-safe-sender-move source-folder dedup to find AOL re-injected copies.
- `firstUidSince(folder, since)` (S38-CI-4): `UID SEARCH SINCE <date>` returning the smallest UID newer than `now - daysBack`; used to cap the `oldest_no_rule_uid` cursor at the retention window (cached once per folder per scan).

**Sprint 79 IMAP command timeouts**: both `ImapClient` constructions (`generic_imap_adapter.dart`,
`imap_certificate_trust.dart`) set `kImapResponseTimeout` (120 s) and `kImapWriteTimeout` (60 s) as client defaults,
so a command whose reply never comes fails with `ImapException('timeout')` (classified as "server unavailable")
instead of waiting forever. enough_mail 2.1.7 applies the default only to LOGIN, SELECT, LIST, STORE, NOOP and
EXPUNGE; UID SEARCH and UID FETCH get the limit per call through `GenericIMAPAdapter._uidSearch` / `_uidFetch`
(7.7.1 review C-1, source-gated). **UID MOVE has no response limit in the library** (no parameter for it), so
`GenericIMAPAdapter._uidMove` applies `kImapResponseTimeout` as a Dart `.timeout` on the call (7.7.1 Q1). A failure
in the full-fetch path reaches the scanner's per-folder handler, which counts it as a folder error (7.7.1 H-1).

**Sprint 86 F347 connect-failure line**: both connect paths go through `ImapConnectDiagnostics.traceConnect`
(`lib/core/security/imap_connect_diagnostics.dart`): the provider path wraps `connectToServer`
(`generic_imap_adapter.dart`, one 20 s enough_mail timer, so its step is the combined `tcp+tls`), and the Custom
IMAP path (`ImapTlsConnector`) marks `tcp`, `starttls`, `tls` and `greeting` separately for STARTTLS; for SSL/TLS
(the Custom IMAP default) it marks `tcp+tls` (one `SecureSocket.connect`, `imap_certificate_trust.dart:452-467`)
and then `greeting` (corrected 2026-11-24 from the Task 15 emulator run, which logged `phase=tcp+tls`). On a network error or
timeout it writes one diagnostic-log line with the in-flight step, the network type (`connectivity_plus`) and a DNS
recheck of the host; `phase=dns` only when that recheck fails, `dns-recheck=timeout` when it could not finish. The
report runs in the background AFTER the original exception is rethrown unchanged, so the caller's error and its
timing do not depend on the diagnostic; with the diagnostic log off (`DiagnosticLogger.isEnabled()`) nothing is
looked up. The two paths that end the process or isolate right after a scan wait for that report first:
`ImapConnectDiagnostics.flush()` runs before `exit()` in the Windows Task Scheduler background run (`main.dart`,
success and exception branches) and before the Android WorkManager task returns
(`android_background_scan_worker.dart`). It waits at most 3 s, never throws, and returns at once when nothing is
pending (Sprint 86 7.7.1 M-2). A report still running after 3 s, or a process killed outright, can still lose the
line. A connect whose own `SocketException` says the name lookup failed is labeled `phase=dns` even when the later
recheck passes (7.7.1 M4). A TLS handshake failure on the provider
path is not split from `tcp+tls`.

**Sprint 87 F371 provider greeting limit**: the provider path builds a `GreetingAwareImapClient` and calls
`connectAndAwaitGreeting` (`imap_certificate_trust.dart`), which keeps `connectToServer` (library connect limit
20 s, normal platform certificate validation; splitting it into `Socket.connect` plus `SecureSocket.secure` hung
integration tests in Sprint 86) and then bounds the greeting with `greetingReceived.timeout`
(`GenericIMAPAdapter.providerGreetingTimeout`, default `kImapGreetingTimeout` = 20 s; tests shorten it). Before this,
enough_mail 2.1.7 `connectToServer` waited for the greeting with no limit (`client_base.dart:117-121`) and a close
during it never ended that wait (`imap_client.dart:331-336`), so a server that accepted the connection and never greeted
stalled the account with no error and no F347 line. Now a stall is a `TimeoutException` (the socket is closed first)
and a close is `SocketException('IMAP connection closed before the greeting')`; the F347 line says `phase=greeting`.
Since 7.7.1 q26 (Harold, 2026-12-12) the adapter then converts either one, OUTSIDE `traceConnect` and only when the
trace's phase is `greeting`, into `ImapGreetingStallException` (`spam_filter_platform.dart`; a
`ConnectionException` subtype, NOT session-fatal, so the reconnect retry stays, q27 = 1).
`ErrorMessages.humanize` shows "The email server accepted the connection but did not respond. Try again later."
`loadCredentials` and the mid-scan reconnect (`_checkAndReconnect`) rethrow it unchanged; a failure in any other
phase keeps the "check your internet connection" text. The Custom IMAP path (`ImapTlsConnector`) is unchanged.
Shared Dart: identical on Windows, Android and iPhone (ADR-0042, no exception).

**One timeout ends the session** (7.7.1 Q2 and Q1, Harold): every command with a limit (SELECT, UID SEARCH, UID
FETCH, UID STORE, LIST, UID MOVE) goes through `GenericIMAPAdapter._endSessionOnTimeout`. A response timeout (`ImapException('timeout')`)
or a write timeout (`TimeoutException`) discards the client (`_discardClient`, socket close bounded at 10 s) and
throws `ImapServerNotRespondingException`, a `UserFacingConnectionException`. `isSessionFatal` is therefore true, so
every per-item catch on the path rethrows it (the adapter's batch and cursor helpers, the scanner's per-folder and
per-batch handlers, and the content-history capture) and the scan fails once, with "The email server stopped
responding, so this scan stopped. The next scan will try again." Before this, the scan moved on to the next folder or
message on the same dead connection, and each later command waited its own 2 minutes. Same on both platforms.

#### Auth Adapters

**GoogleAuthService** (ADR-0011):
- **Android/iOS**: `google_sign_in` native SDK
- **Windows/macOS/Linux**: Browser-based OAuth with PKCE + loopback redirect (localhost:8080)
- Scopes: `gmail.modify`, `userinfo.email`
- Token refresh with automatic retry via `getValidAccessToken({accountId})` -- always for a named account, never `accounts.first` (F239)
- Renewal that needs the user (F239, ADR-0011 amendment): `GmailSignInRequiredException`, per-account setting `gmail_sign_in_required`, "Sign In Again" in the account list; a background scan never signs in interactively and records a skip (`AccountScanOutcome.needsSignIn`). `signIn({expectedAccountId})` refuses a different Google account before saving tokens.
- IMAP accounts (F324, Sprint 83): when the provider rejects the password, `GenericImapAdapter._recordSignInFailure` sets the same `gmail_sign_in_required` flag (the name is historical) and a successful login clears it. The account list then shows "<Provider> rejected the sign-in. Enter your password again." with "Sign In Again", which opens the add-account form with the address filled in and keeps the scan positions; `BackgroundScanCore` skips the account on `AuthenticationException` with one notice a day ("<Provider> sign-in needed for <masked address>") instead of retrying a bad password into the provider's lockout.

**SecureCredentialsStore** (ADR-0008):
- Platform-native encrypted storage via `flutter_secure_storage`
- Windows: one DPAPI-encrypted file, `flutter_secure_storage.dat`, in the executable's support folder
  (`flutter_secure_storage_windows` 4.1.0; not Credential Manager). DEV builds carry ProductName
  `MyEmailSpamFilter_Dev`, so DEV and production keep separate files (F354, Sprint 85,
  [ADR-0035](adr/0035-production-development-side-by-side.md) "Sprint 85 Update"). Android: Keystore, iOS: Keychain,
  Linux: libsecret
- Methods: `getCredentials()`, `saveCredentials()`, `deleteCredentials()`, `getSavedAccounts()`
- Legacy migration: `migrateFromLegacyTokenStore()`

#### Storage Adapters

**AppPaths** (ADR-0012):
- Lazy initialization with safety guards
- Subdirectories: `rules/`, `credentials/`, `backups/`, `logs/`
- SQLite database at root

**LocalRuleStore**:
- YAML file persistence (secondary write target)
- Timestamped backups before overwrite

---

### Database Layer (`lib/core/storage/`)

#### Schema (ADR-0010)

SQLite database schema. See [ADR-0010](adr/0010-normalized-database-schema.md) for the authoritative table count and schema definition. Key tables:

| Table | Purpose | Key Fields |
|-------|---------|------------|
| **accounts** | Account metadata tracking | account_id (PK), platform_id, email, display_name, date_added, last_scanned |
| **scan_results** | Aggregate scan results per scan | id (PK), account_id (FK), scan_type, scan_mode, started_at, completed_at (also set when a scan ends in `error`, Sprint 78 MV-6, so Scan History never shows a failed scan as "In progress"), total_emails, processed/deleted/moved/safe/no_rule/error counts, status, folders_scanned, last_heartbeat_at (v9, nullable -- cross-isolate liveness, MV74-2), cancel_requested_at (v11, nullable -- cross-isolate stop request, F238) |
| **email_actions** | Individual email results within a scan | id (PK), scan_result_id (FK), email_id, email_from, email_subject, email_folder, action_type, matched_rule_name, matched_pattern, is_safe_sender, success, **rfc5322_message_id (DB v6, F91)** |
| **rules** | Imported rules (dual-write from YAML) | name (UNIQUE), enabled, execution_order, condition_type, condition_from/header/subject/body, action_delete, action_move_to_folder, exception fields, metadata, **created_with_auth_state (DB v6, F89)** |
| **safe_senders** | Whitelist patterns (dual-write from YAML) | pattern (UNIQUE), added_date, source, enabled, **created_with_auth_state (DB v6, F89)** |
| **account_folder_cursors** (DB v5, Sprint 38) | Per-(account, folder) IMAP incremental-scan cursors, incl. the `oldest_no_rule_uid` cursor capped at the daysBack window (S38-CI-4, Sprint 39) | account_id, folder_name, cursor_type, cursor_value, updated_at (PK: account_id, folder_name, cursor_type) |
| **app_settings** | Global app settings | key-value pairs |
| **account_settings** | Per-account setting overrides (ADR-0013) | account_id, setting key-value pairs |
| **Gmail history cursor timing** (F314, Sprint 82) | The per-(account, folder) Gmail `historyId` (F259) is read by `_fetchFolderMessagesGmail` but is NOT saved there. The fetch reports the new id to `EmailScanner.scanInbox`, which holds it in memory per folder (only for a folder whose fetch and evaluation finished) and saves it after `completeScan()` has stored the results, and only when `completeScan()` returns true (it returns false when storing them failed, shows "Scan complete, but its results could not be saved" and writes a `scan/persist` diagnostic line; Sprint 82 7.7.1 H-1). A scan that is cancelled, fails, or is killed earlier leaves the old cursor, so the next scan re-reads and re-evaluates the same delta (safe: the No Rule upsert keeps one row per email). Only the clear of an expired cursor stays immediate. | `account_folder_cursors` (cursor_type for Gmail history) |
| **background_scan_log** | Background scan execution logs | timestamp, account_id, status, stats |
| **unmatched_emails** | Emails captured by scans that did not match any rule. Body previews truncated to 100 chars at insert (SEC-14); rows pruned by `UnmatchedEmailStore.deleteOlderThan` on startup + after each scan (default 90d, configurable; the cut is on `last_seen_at`, F245) | id (PK), scan_result_id (FK), provider_identifier_type/value, from_email, subject, body_preview, folder_name, availability_status, processed, created_at (first seen), last_seen_at (v12, last scan that saw the email). ONE row per email: identity = (account via `scan_results`, provider_identifier_type, provider_identifier_value, folder_name), written only by `UnmatchedEmailStore.upsertUnmatchedEmails` (F245, ADR-0045). `availability_status` (F276, Sprint 80): after each folder fetch the scanner asks the adapter (`MessagePresenceChecker`: IMAP `UID SEARCH UID ...`, Gmail `messages.get` labels) whether the folder's listed rows still exist (`no_rule_presence_reconciler.dart`, at most once an hour per row) and writes `available` / `deleted` / `moved`; Review hides `deleted` and `moved`; every sighting (insert or re-sighting) writes `available` with the sighting time, so a row that comes back is listed again and a row the scan just saw is not re-checked within the hour |
| **auth_rate_limit** (DB v3, SEC-22 Sprint 33) | Tracks failed IMAP auth attempts per account for rate limiting | account_id (PK), window_start, attempts, block_until |

**Schema version history**:
- v1: Initial schema (Sprint 12)
- v2: Pattern classification columns on rules (Sprint 20)
- v3: `auth_rate_limit` table for failed-auth throttling (SEC-22, Sprint 33)
- v4: `last_history_id` on accounts for Gmail historyId incremental scans (F6c, Sprint 37)
- v5: `account_folder_cursors` table for IMAP incremental-scan UID cursors (Sprint 38)
- v6: `email_actions.rfc5322_message_id` (F91 AOL copy-not-move dedup); `created_with_auth_state` on `rules` + `safe_senders` (F89 auth-state snapshot); one-time cleanup removing 6 malformed bundled TLD rules (BUG-S37-2) (Sprint 39)
- v7: removes two more malformed bundled TLD block rules (.sho, .sweeps) from existing installs; data-only (BUG-S37-2, Sprint 42)
- v8: `auth_classification` on `email_actions` + `unmatched_emails` -- SPF/DKIM/DMARC snapshot at scan time (F96, Sprint 43)
- v9: `scan_results.last_heartbeat_at` -- cross-isolate/process scan liveness heartbeat (MV74-2, Sprint 74)
- v10: data only -- subject rules reclassified `pattern_sub_type` `exact_domain` -> `keyword` (Sprint 74 MV; all three creators now write `keyword`)
- v11: `scan_results.cancel_requested_at` -- the cross-isolate/process stop request a manual scan writes onto a background scan's row; the scanning isolate reads it on its heartbeat tick (F238, Sprint 75)
- v12: `unmatched_emails.last_seen_at` plus the non-unique lookup index `idx_unmatched_identity`; the migration dedups existing rows to one per email within an account (F245, Sprint 77, ADR-0045)
- v13: data only -- repairs stored safe-sender patterns, `safe_senders.exception_patterns`, and rule `condition_from`, `exception_from`, `condition_header` and `exception_header` patterns that carry a stray second literal `@` after the domain wildcard and so could never match (header columns get only this narrow repair, never the general unmatchable check); a repair that would duplicate an existing row deletes the broken row instead. A row with unreadable JSON, and an unmatchable pattern of any other shape, are logged by row id and counted in the summary line, never silently skipped (F266, Sprint 77)
- v17: `unmatched_emails.suggestion_kind`, `suggestion_type`, `suggestion_value`, `suggestion_pattern`, `suggestion_reason` (all nullable TEXT) -- the one rule suggested for a No Rule row, computed at scan time by `RuleSuggestion.suggest` (`lib/core/services/rule_suggestion.dart`, F306, Sprint 82). The only basis is auth class YELLOW -> block (Block Email for a shared-provider sender, else Block Entire Domain on the root domain). The pattern comes from `RuleQuickActionService.safeSenderPatternFor` / `blockPatternFor`, the same builders the quick actions save with, and `suggest` never returns a safe-sender result for a RED email. `suggestion_reason` is a CODE; the sentence is built at display time. The five columns are rewritten on every sighting (a pure function of the stored sender and auth class). Review No Rule Items passes the stored suggestion to the shared pop-up (`showEmailDetailPopup(suggestion:)`); the Results screen computes it with the same function for a No Rule result. F323 (Sprint 83) adds, with no new column: (1) a guard before any basis, `suggest(authResult:)` (required), which returns a NOTE (kind `none`, type `note`, value `auth_check`, pattern sentinel `-`, reason `auth_could_not_check`) when SPF, DKIM or DMARC is temperror or permerror, and the pop-up shows "Could not check this sender (the mail server's check did not finish)" in place of the "Suggested" mark; (2) a sender-shape basis, `news_` plus 4 to 6 digits at any domain, checked before the YELLOW basis: since Sprint 83 Manual Validation (Q9 = 2) it SUGGESTS Block Entire Domain on the email's own domain (Block Email at a shared provider) with reason `sender_shape`, and the pop-up OFFERS, not suggests, "Block sender pattern" (type `senderShape`, value `news_digits`) whenever `RuleSuggestion.isNewsShapeSender` is true; (3) Block Body, which is NOT stored (the body is never persisted, SEC-14): the pop-up reads the body once when it opens through `PopupBodyFetcher` (after `emailPopupBodyReadDelay`, 400 ms, and only if the pop-up is still open; then scan lease and per-account claim, then the adapter's content text), and `firstOutsideLinkDomain` picks the first link domain that is not the sender's domain and not a safe sender; the saved rule is a `body` keyword rule. The rule path's body (`fetchFullBody`) selects the same text as the pop-up (text/plain, else the HTML part as text, each link keeping its http(s) or www address after the link text; `content_text_extractor.dart` `selectBodyText` and `htmlToText`, Sprint 83 7.7.1 Q1 = 1 and improvement review Q5 = 1), so the rule matches the email it was made from. An IMAP account flagged "Sign In Again" is not read and gets no background login until the user signs in again (7.7.1 Q2 = 1); (4) a Reply-To basis, last in order, used only when the caller passes `replyToMismatch: true` (the Reply-To address is on a different domain than the sender): a sender block with reason `reply_to_mismatch`. A saved scan opened from Scan History has no message headers, so it shows no "Suggested" mark. Additive; rollback means ignoring the columns. (Versions v14 to v16 are described in the `databaseVersion` doc comment in `database_helper.dart`.)

**Indexes**: 10+ targeted indexes for fast lookups (by platform, account, completion time, scan ID, folder, no-rule matches).

**Settings Inheritance** (ADR-0013): Three-tier fallback: account_settings -> app_settings -> hardcoded defaults.

**Folder settings add a PROVIDER tier** (F202, Sprint 74; ADR-0013 amendment): the four folder settings -- Manual Scan folders, Background Scan folders, Safe Senders folder, Deleted Rule folder -- resolve account override -> provider default -> overall default, via `SettingsStore.getEffectiveFolders`, `getEffectiveSafeSenderFolder` and `getEffectiveDeletedRuleFolder`. Provider defaults live in `SettingsStore.providerFolderDefaults`, keyed by the account's stored PLATFORM id (not the brand), because `gmail` (API, labels: `SPAM`; Deleted Rule left to the adapter's trash) and `gmail-imap` (IMAP names: `[Gmail]/Spam`, `[Gmail]/Trash`) speak different folder vocabularies. Every value is Harold-confirmed; an unconfirmed value is absent and falls through. A null Deleted Rule result means "the adapter's own default". The scan and re-process call sites are pinned to the resolvers by `test/policy/f202_folder_resolver_gate_test.dart`.

**Missing folder vs failed folder** (F202 R-6, refining F174): when a folder fetch throws, the scanner lists the account's folders once; a folder ABSENT from that list is skipped and logged as not-an-error (a provider default can name a folder some accounts lack), while a folder that exists and failed still increments `errorCount` (F174). If the listing itself fails, the error is counted.

#### Store Classes

| Store | Purpose |
|-------|---------|
| **DatabaseHelper** | SQLite singleton, table definitions, migrations |
| **MigrationManager** | Transaction-wrapped schema migrations (ADR-0021) |
| **RuleDatabaseStore** | CRUD for rules table |
| **SafeSenderDatabaseStore** | CRUD for safe_senders table |
| **ScanResultStore** | Persist/query scan results and history |
| **EmailActionStore** | Persist individual email actions per scan |
| **SettingsStore** | App and account settings persistence |
| **AccountStore** | Account metadata |
| **BackgroundScanLogStore** | Background scan execution logs |
| **UnmatchedEmailStore** | Track emails with no rule match |
| **LocalRuleStore** | YAML import/export (file-based, secondary to database) |

#### Dual-Write Pattern (ADR-0004)

```
User adds rule in UI
    |
    v
RuleSetProvider.addRule()
    |
    v
Writes to: RuleDatabaseStore (PRIMARY - used by rule evaluator)
Writes to: LocalRuleStore.exportRules() (SECONDARY - for version control)
    |
    v
Database rules updated immediately
YAML rules exported for git tracking
```

---

### State Management (`lib/core/providers/`)

Reactive state using Provider pattern (ADR-0009).

#### RuleSetProvider

**Purpose**: Manages rules and safe senders with caching and database persistence

**State**:
- `ruleSet`: Current loaded RuleSet
- `safeSenderList`: Current Safe Sender List
- `loadingState`: RuleLoadingState (loading, success, error)
- App root (`RulesReadyGate`, `lib/ui/widgets/rules_ready_gate.dart`, Sprint 78 MV-3): the loading or error screen
  shows only until the FIRST successful load. Later reloads (every quick-action rule calls `loadRules()`) keep the
  current screen, so the home screen is never rebuilt and its list never blanks; a later reload error is logged, not
  shown full-screen. Same on both platforms (ADR-0042, no exception).
- Stores: `RuleDatabaseStore` (primary), `SafeSenderDatabaseStore`, `LocalRuleStore` (secondary YAML), `PatternCompiler`
- `reloadFromDatabase()` (Sprint 79, F297): the ONE reload used after anything writes rules or safe senders outside
  the provider -- YAML import, scan completion, quick actions, Results rule updates. Returns false when either load
  failed (each load catches its own error), so a caller can report it. Shared code, both platforms (ADR-0042, no exception). Since
  F298 (Sprint 80) every screen that writes straight to storage -- Manage Rules, Edit Rule, Manage Safe Senders, both
  quick-add screens, Manual Rule Create, Settings > Reset to Defaults -- calls it through `reloadRulesAfterWrite`
  (`rule_quick_action_service.dart`), which appends "saved, but not yet in effect" when the reload fails. The gate
  `test/policy/f298_rule_write_reload_gate_test.dart` fails any `lib/ui/` file that writes rules without reloading.
  A Merge import stopped part-way reloads what it added before the error (`ImportMergeInterruptedException`).

**Methods**:
- `initialize()`: Load rules from database + run YAML-to-DB migration if needed
- `addRule(Rule)`, `deleteRule(name)`: CRUD with dual-write
- `addSafeSender(pattern)`, `deleteSafeSender(pattern)`: Whitelist management
- `exportToYaml()`: Export to YAML for version control

**Lifecycle**: Initialized in `main.dart` within MultiProvider

#### EmailScanProvider

**Purpose**: Tracks real-time scan progress with throttled UI updates and scan history persistence

**State**:
- `status`: ScanStatus (idle, scanning, paused, completed, error)
- `totalEmails`, `processedCount`: Progress tracking
- `deletedCount`, `movedCount`, `safeSenderCount`, `noRuleCount`, `errorCount`: Categorized counts
- `currentEmail`, `currentFolder`, `statusMessage`: Current scan context
- `scanResultStore`, `currentScanResultId`: Persistence handles

**Methods**:
- `startScan(totalEmails, scanType, foldersScanned)`: Initialize scan with persistence
- `updateProgress(email, message)`: Report progress (throttled per [ADR-0022](adr/0022-throttled-ui-progress-updates.md))
- `completeScan()`: Finalize results and persist
- `setCurrentFolder(folderName)`: Track folder being scanned
- `initializePersistence()`: Setup database stores for scan history

**UI Binding**: UI screens use `context.watch<EmailScanProvider>()` for reactive updates

#### SelectedAccountProvider

**Purpose**: The account chosen during this session (F135, Sprint 51). The account picker is lazy: it opens only when
no account is selected AND the destination needs one (Settings > Account, Manual Scan and Background tabs, Manual /
Live Scan). Settings > General, Review No Rule Items and Scan History are cross-account and never prompt.

**Persistence**: the session selection is NOT persisted; it resets when the app closes (F135, Harold 2026-07-30).
**One exception, implemented in Sprint 85** ([ADR-0052](adr/0052-default-account-persisted.md), card F352): an
optional default account, stored once as `default_account_id` in `SettingsStore` and set or removed only on Select
Account (each row has a star control and the default row is marked; Settings > Account shows a read-only "Default
account" label). At startup `main()` calls `SelectedAccountProvider.createSeeded`, which copies the default into the
provider once, before the first screen is built, only when that account still exists (a stale id is cleared). The
start screen does not change; picking another account changes only the session. Since Sprint 86 Task 14 (ADR-0052
decision 3 amended, register q14 = 1) the default also applies during the session: setting it on Select Account
makes it the session selection, and both resolvers (`_resolveAccountForScopedDestination` on Select Account,
`_resolveAccountForScopedTab` in Settings) use the stored default when the session has no selection, before the
single-account rule and the picker. `DataDeletionService.deleteAccountData`
clears the default in the same transaction that deletes the account; there is no automatic default for a single
account; background scans do not read it. All platforms use the same shared code (ADR-0042; no platform exception).

---

## Data Flow

### Application Initialization (main.dart)

```
main.dart
  1. WidgetsFlutterBinding.ensureInitialized()
  2. sqfliteFfiInit() [desktop platforms only]
  3. BackgroundModeService.initialize(args)
  4. IF --background-scan flag:
       -> BackgroundScanWindowsWorker.executeBackgroundScan()
       -> exit(0)
  5. SecureCredentialsStore.migrateFromLegacyTokenStore()
  6. WindowsSystemTrayService.initialize() [Windows only; returns whether the icon was added and
     writes "[tray] icon added" or "icon NOT added -- <reason>" to the diagnostic log]
  7. (removed Sprint 79: no notification start-up step; ScanCompleteNotifier initializes the plugin when it posts, ADR-0048)
  8. MultiProvider
        |- RuleSetProvider
        |- EmailScanProvider
  9. runApp(SpamFilterApp)
        -> MainNavigationScreen [Entry point]
  10. _reconcileWindowsBackgroundTasks() [Windows release only, incl. MSIX -- F148; AFTER runApp since Sprint 80, not awaited]
        -> holds WindowsTaskSchedulerService.runExclusive for the whole run
        -> F98 migration, F264 conversions, then per account:
           verifyAndRepairTaskPath() + ensureTaskExists() (or delete if disabled)
        -> enumerateAccountTasks(): delete the legacy global task and orphans
```

**Why step 10 runs after `runApp` (Sprint 80, Harold Q4 = 2)**: each Task Scheduler call is
one PowerShell process of about 3 s. Awaited before `runApp`, the 9 calls of a 4-account DEV
install kept the window hidden for 30.9 s; after the move the window appears at 1.8 s and the
same 9 calls finish about 26 s later. Settings' `schedule` and `cancel` (through
`WindowsSchedulerAdapter`) take the same in-process lock, `runExclusive`, and since PR #490 7.7.1
so does the Background tab's stored value (enable switch and Scan every, written and rescheduled
in one locked section), so a change made in Settings during those seconds lands wholly before or
after the reconciliation, and the F264 conversion cannot write back over it. Without the lock,
step 3 could delete a task Settings created after step 2 had read the account's setting. The
lock is reentrant (the F264 conversion schedules through the adapter from inside the
reconciliation). It is in-process only: the background-scan process exits at step 4 and never
changes tasks.

### Email Scanning Flow

```
User clicks "Start Live Scan"
  |
  v
ScanProgressScreen
  |- EmailScanner.scanInbox(daysBack, folderNames, scanType)
  |    |- PlatformRegistry.getPlatform(platformId)
  |    |- SecureCredentialsStore.getCredentials(accountId)
  |    |- platform.loadCredentials(credentials)
  |    |- EmailScanProvider.initializePersistence()
  |    |- EmailScanProvider.startScan(totalEmails, scanType, folders)
  |    |- FOR EACH folder:
  |    |    |- EmailScanProvider.setCurrentFolder(folderName)
  |    |    |- platform.fetchMessages(daysBack, [folder])
  |    |    |- Increment found count
  |    |- FOR EACH message:
  |    |    |- RuleEvaluator.evaluate(message) -> EvaluationResult
  |    |    |- platform.takeAction(message, action) [if not readonly]
  |    |    |- EmailScanProvider.addEmailAction() [persist to database]
  |    |    |- EmailScanProvider.updateProgress() [throttled UI update]
  |    |- EmailScanProvider.completeScan()
  |
  v
Navigate to ResultsDisplayScreen
```

### Background Scanning Flow (Windows, ADR-0014 + ADR-0039 per-account, F98 Sprint 42)

Background scanning is **per account** (ADR-0039): there is one Windows Task
Scheduler task per enabled account, named
`SpamFilterBackgroundScan_<sanitizedAccountId><envSuffix>`, whose action launches
the executable with `--background-scan --account-id=<accountId>`. A one-time migration
(`PerAccountBgMigration`) seeds per-account `background_enabled` / `background_frequency`
overrides from the legacy global flag on first launch; `main.dart` startup
reconciles per-account tasks and cleans up the legacy global + orphaned tasks.

**Interval** (F264, Sprint 77; ADR-0039 amendment; both platforms): the per-account
interval is a number of MINUTES, 5 to 5940 (99 hours), chosen with ONE control
(Settings > Background > "Scan every": a Minutes/Hours dropdown then a 2-digit
number). `lib/core/services/scan_interval.dart` owns the range, conversion, label
and the conversion of stored values; the fixed `ScanFrequency` list is gone.
Windows emits one trigger shape for every interval: `-Once -At <start>
-RepetitionInterval (New-TimeSpan -Minutes <n>) -RepetitionDuration (New-TimeSpan
-Days 365)` (Task Scheduler accepts 1 minute to 31 days). For intervals over 15
minutes the trigger starts 5 minutes early with `-RandomDelay` 10 minutes (plus
or minus 5 minutes around the nominal time). At 15 minutes or less there is no
random delay; instead each account has a fixed stagger (Sprint 77 MV-Q2,
ADR-0039 amendment). Its saved schedule slot (`schedule_slot`, from
`SettingsStore.getOrAllocateScheduleSlot`, allocated once and never moved) sets
the start to that many minutes after midnight (`ScanInterval.staggerMinutes`),
so accounts on the same short interval start 1 minute apart. Slots are
allocated across ALL accounts inside one transaction (two first allocations
cannot take the same slot), so accounts whose slots are equal modulo the
interval still share a start minute. A slot read that fails is retried once;
if it fails again the registration reports failure (the Settings failure
message shows) and no task is created, never a fallback to slot 0.
`verifyAndRepairTaskPath` takes the interval from its caller. A one-time,
sentinel-guarded migration (`BackgroundIntervalMigration`, run at startup on both
platforms) converts stored values to the nearest one the control can express and
re-registers every enabled account's schedule; startup reconciliation uses the
same conversion (`reconcileAccountInterval`).

```
Windows Task Scheduler fires the PER-ACCOUNT task
  --background-scan --account-id=<accountId>
  |
  v
main.dart detects BackgroundModeService.isBackgroundMode +
  reads BackgroundModeService.backgroundAccountId
  |
  v
BackgroundScanWindowsWorker.executeBackgroundScan(accountId: <id>)
  |- Initialize AppPaths, DatabaseHelper (WAL + busy_timeout=30s), RuleSetProvider
  |- Get saved account IDs; narrow to the ONE named account (legacy: all accounts
  |    when accountId is null -- backward compatibility for un-migrated tasks)
  |- For that account (retry-on-DB-lock: 1 min x 20):
  |    |- Load per-account settings (folders, scan mode, frequency)
  |    |- scanInbox(daysBack, folders, scanType='background')
  |    |- Log results to BackgroundScanLogStore + per-account log file
  |       ({prefix}background_scan_<sanitizedAccountId>_v{VERSION}.log)
  |    |- Post the completion toast via ScanCompleteNotifier (completed scans only; ADR-0048)
  |- Exit with code 0 (success) or 1 (failure)
```

**Android** (ADR-0039): one WorkManager unique periodic task per enabled account
(`background_scan_task::<accountId>`) carrying the accountId in `inputData`;
`callbackDispatcher` routes it to a single-account scan. First-run `initialDelay`
is randomized (1..N min) for the same anti-collision reason. The WorkManager
registration uses the user's interval but never less than WorkManager's documented
15-minute minimum (F264); the Doze alarm below is armed with the user's own minutes
(5 to 5940), with up to 5 minutes of jitter either way applied natively on each arm
for intervals over 15 minutes (`AlarmJitter`).

**Android in Doze** (F235, Sprint 73; amends ADR-0039): WorkManager runs on
JobScheduler, which Doze suspends, so the periodic task alone often did not fire
while the phone was idle. Each account ALSO gets an inexact
`AlarmManager.setAndAllowWhileIdle` alarm. The alarm only WAKES the device: on
firing it re-arms itself and enqueues a one-off WorkManager task for that account,
so the scan itself still runs in the same worker as above. `BootReceiver` re-arms
all alarms after a reboot, because alarms (unlike WorkManager work) are not
persisted. The periodic WorkManager task remains registered as a safety net.
Sprint 78 MV-7: a Doze-alarm run skips an account whose most recent scan started
within two-thirds of its interval (`recentScanShouldSkip`), so outside Doze the
alarm no longer doubles the periodic scans. Sprint 79: the periodic run applies the
same rule to COMPLETED scans, and a run that waited for another scan of the account
asks again after the wait (`skipAfterWait`). When WorkManager stops a running worker,
the worker logs `stopped by WorkManager before it finished: reason=<AndroidX name>
raw=<n>` (needs workmanager_android 0.10.9+, which delivers the stop on the main
thread). F342 (Sprint 84): the same stop handler (`onWorkerStopped`,
`android_background_scan_worker.dart`) then closes the `in_progress` `scan_results`
row of any scan running in that worker as `interrupted`, BEFORE it writes the
diagnostic log (Sprint 84 7.7.1: the log write can hold its lock for 2 seconds and the
process may die). The reason shown in Scan History is "The phone stopped this
background scan before it finished. The next scan will try again.", or, for the
AndroidX raw stop reason 1 (`CANCELLED_BY_APP`: background scanning turned off),
"Background scanning was turned off while this scan ran." F346 (Sprint 86): the handler
starts the device-state read beside the row close (so it does not delay the close, 7.7.1
M5), and the stop line ends `powerSave=<v> deviceIdle=<v> thermal=<v>` (`unknown` when a
value cannot be read; the read is bounded to 500 ms and never throws). With the diagnostic
log off the read does not run and the line ends `deviceState=not-read (diagnostic log off)`;
a log check that throws still reads the state (7.7.1 Copilot). The read goes through a LOCAL
plugin, `mobile-app/packages/spamfilter_device_state/` (Kotlin `DeviceStatePlugin`,
channel `com.myemailspamfilter/device_state`), not through MainActivity: the stop
handler runs in the WorkManager background engine, which the plugin creates itself
(`BackgroundWorker.kt:132`, workmanager_android 0.10.9) and which never sees
MainActivity's channels; a plugin is registered on every engine. iPhone has no stop
event (`workmanager_apple` 0.9.11 never calls `onTaskStopped`), a declared ADR-0042
exception. The raw value is used
because the plugin's Dart `StopReason` enum numbers the reasons differently
(`workmanager_platform_interface` 0.10.5 `stop_reason.dart:21`). The write is bounded
to 2 seconds and is conditional on `in_progress`
(`BackgroundScanCore.closeInFlightScansAsInterrupted`, reading the `_inFlightScans`
registry), so the busy retry no longer waits out the heartbeat window. Not proven on a
phone: whether the restart that follows at once now runs (Fold check after 0.24.1); a
Doze-alarm restart is still held by the recent-scan check. The claim's heartbeat
reaper stays the backstop when the write does not finish. Every schedule and cancel writes a `[scheduler/<platform>]` line, naming a
Doze alarm that failed to arm or cancel.

**Measuring and enabling unattended scans** (F252, Sprint 76; Android only, a
declared ADR-0042 exception): the alarm passes its fire time and source
(`triggerSource`, `triggerAtMs`) in the worker payload, and the worker's
diagnostic start line reads `trigger=doze-alarm delay=Ns` (or `periodic` /
`test`) -- the evidence for whether an alarm produces a scan while the phone is
idle. Settings > Background shows "Keep background scans running": the
battery-optimization state read through `com.myemailspamfilter/battery`
(`PowerManager.isIgnoringBatteryOptimizations`) and a button that opens the
app's Android settings page. An exempt (Unrestricted) app keeps network access
in Doze and is outside the App Standby bucket limits. The app does not declare
`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (restricted by Google Play); the user
chooses Unrestricted.

**Sprint 76 Manual Validation decisions** (ADR-0039 amendment): the Doze
one-off uses `ExistingWorkPolicy.KEEP` (REPLACE cancelled RUNNING scans); a
background scan waits until 5 minutes after the account's last completed scan
(never skipped; spacing + busy retry share a 6-minute budget); a scan where
every existing folder failed ends as an error (`ScanFetchFailedException`), not
"completed". On Android a failed native Gmail renewal falls back to the refresh
token the browser sign-in stored, refreshed with the Android OAuth client
(`GmailWindowsOAuthHandler.refreshAccessTokenMobile`). The diagnostic log
appends each line as one write under an exclusive OS file lock, best effort
(`DiagnosticLogger.appendLocked`), so concurrent isolates cannot interleave.

**Scan when new mail arrives** (F253, Sprint 76, ADR-0044; Android only):
`MailNotificationListener` (a `NotificationListenerService`) reads only the
posting package name and time. A notification from an allowlisted mail app
(`MailNotificationPolicy`) enqueues ONE one-off worker
(`DozeScanTrigger.enqueueAllAccounts`, unique work + KEEP, network required,
at most one per 2 minutes). The 2-minute throttle and the unique work name are
kept PER PROVIDER SET (`MailNotificationPolicy.decide`, `throttlePrefKey`,
`newMailWorkName`; Sprint 77 Phase 5.1.2), so a Gmail trigger never drops an
AOL one; turning the feature off cancels every set by the work tag
`f253_new_mail_scan`. Per account since F264 (Sprint 77): each account has
its own switch in the app database (`account_settings` key `new_mail_trigger`);
the native flag in preferences (channel `com.myemailspamfilter/new_mail_trigger`)
is now only "any account has it on", kept in step by
`NewMailTrigger.syncAnyAccountOn`. The listener passes the providers the posting
app maps to in the payload (`triggerProviders`: Gmail app -> Gmail accounts, AOL
app -> AOL, Yahoo Mail -> Yahoo, Samsung Email and Outlook -> every account with
the switch on) and the worker scans an account only when that provider matches
AND the account's own switch is on AND its background switch is on
(`accountSelectedByNotification`). Off by default; needs Android Notification
access. Hidden on Windows (declared ADR-0042 exception, ADR-0044 amendment).
Diagnostics (Sprint 80 Task 17): at every foreground start `main.dart` writes
one `new-mail-diagnostics` line (channel method `diagnostics`, formatted by
`NewMailTrigger.formatDiagnostics`): notification access, the native flag, the
listener component state, the last listener connect and disconnect, the last
ignored notification and its reason (`MailNotificationPolicy.ignoredReason`),
the installed mail apps, and the launch reason. The installed-app check needs
the five `MAIL_APPS` packages declared in the manifest `<queries>` block
(Android 11+ package visibility); a policy test keeps the two lists equal.

### Rule Evaluation Flow (ADR-0005)

```
RuleEvaluator.evaluate(EmailMessage)
  |- Check SafeSenderList.findMatch(email.from)
  |    -> If match: Return EvaluationResult.safeSender(pattern, patternType)
  |- Sort rules by executionOrder
  |- For each enabled rule:
  |    |- Check exceptions first
  |    |    -> If matched: Skip rule
  |    |- Check conditions (AND/OR logic)
  |    |    |- Match from patterns
  |    |    |- Match subject patterns
  |    |    |- Match body patterns
  |    |    |- Match header patterns
  |    -> If matched: Return EvaluationResult(action, matchedRule, matchedPattern)
  -> If no match: Return EvaluationResult.noMatch()
```

---

## UI Layer (`lib/ui/`)

### Screens

| Screen | Purpose |
|--------|---------|
| **main_navigation_screen.dart** | Entry point after auth - bottom nav, tab-based UI |
| **platform_selection_screen.dart** | Select email provider (Gmail, AOL, Yahoo, etc.) |
| **account_setup_screen.dart** | Configure account credentials |
| **account_selection_screen.dart** | Switch between accounts |
| **account_maintenance_screen.dart** | Manage accounts (add/remove/edit) |
| **folder_selection_screen.dart** | Choose which folders to scan (dynamic discovery) |
| **scan_progress_screen.dart** | Real-time scan progress (Manual Scan screen) |
| **results_display_screen.dart** | Scan results summary with filter chips |
| **process_results_screen.dart** | Review results before finalizing |
| **scan_history_screen.dart** | Historical scan results (manual + background) with retention |
| **background_scan_log_screen.dart** | Background scan execution logs |
| **background_scan_progress_screen.dart** | Background scan progress display |
| **rules_management_screen.dart** | View/edit/delete rules |
| **safe_senders_management_screen.dart** | View/edit/delete whitelist |
| **safe_sender_quick_add_screen.dart** | Quick-add safe sender from email |
| **email_detail_view.dart** | Full email details display |
| **settings_screen.dart** | App configuration (General, Account, Manual Scan, Background tabs). General tab hosts Privacy & Logging toggles (auth logging, unmatched retention, cert pinning) and the "Delete All App Data" action (F66) |
| **gmail_oauth_screen.dart** | Gmail OAuth flow (legacy WebView) |
| **help_screen.dart** (F54, Sprint 33) | Scrollable single-page Help screen with one anchored section per primary screen. `HelpSection` enum + `openHelp(context, section)` helper; every primary AppBar has a Help icon that deep-links to that screen's section. F75 (Sprint 40) added the `walkthrough` section: end-to-end first-use guide as Markdown asset per ADR-0038 (6 steps + recommendation hierarchy Entire Domain > Exact Email > TLD) |
| **rule_edit_screen.dart** (F35, Sprint 40) | Full-screen rule editor mirroring `ManualRuleCreateScreen`'s structure but pre-populating from an existing `Rule` and calling `RuleSetProvider.updateRule()` instead of insert. Dual-mode: guided plaintext-to-regex (via `ManualRulePatternGenerator`) OR direct-regex with ReDoS + IANA validation. Reached via the "Edit" button in the Manage Rules `_showRuleDetails` AlertDialog, alongside F25's "Test" button. `updateRule` rethrows on UNIQUE-violation per BUG-S39-2 discipline |
| **folder_selection_screen.dart** (F37, Sprint 40 enhancement) | Two-level folder presentation: in multi-select mode (Default Folders), folders are grouped into depth-2 `ExpansionTile`s by parent path using each folder's `FolderInfo.hierarchyDelimiter` (`groupFoldersForTree` pure fn); parent rows are expand-only (no checkbox -- IMAP `\NoSelect` rationale). In single-select mode (Safe Sender / Deleted Rule target), `reorderForSingleSelect` places `CanonicalFolder.inbox` first, `CanonicalFolder.trash` second, rest alphabetical |
| **no_rule_review_screen.dart** (F39, Sprint 46; rebuilt F283, Sprint 78) | Cross-account "Review No Rule Items" screen: every UNPROCESSED `unmatched_emails` row of every saved account (`UnmatchedEmailStore.getUnprocessedForAccount`, F245), swept on every load against the current rules and safe senders. Since F283 it is built from the Results pieces (`lib/ui/widgets/result_list_pieces.dart`: Sort and Folders chips, the "Showing X of Y" bar, the row tile, the display order; `lib/ui/widgets/email_detail_popup.dart`: the detail pop-up). Rows convert to the shared `EmailActionResult` model. Summary card with a fixed "No rule (N)" chip and an always-shown account drop-down; Ctrl+F search; a row tap opens the shared pop-up naming the row's account; a quick action creates the rule or safe sender through `RuleQuickActionService`, marks the row (`NoRuleMarkReason.popupAction`) and auto-advances to the next uncovered row. Multi-select and bulk actions removed (MV-Q16). F319 (Sprint 82): the screen observes the app lifecycle and reloads quietly on `resumed` (`shouldReloadOnLifecycle`: resumed, mounted, no own quick action in flight), so rows a background scan wrote from another process (Windows worker) or isolate (Android WorkManager) show when the user returns, for example from the scan-complete notification. Shared on Windows, Android and iOS |
| **ContentHistory / ContentHistoryStore** (`content_history.dart`, `content_history_store.dart`, R76-4 Sprint 78, ADR-0047) | DEV BUILDS ONLY: a labeled history of scanned email for future heuristics/ML work. Gate = `AppEnvironment.isDev` AND Settings > General switch (off by default; `ContentHistoryRow` builds nothing in prod). Captured from `EmailScanner.evaluateBatch` before the safe-sender skip: one identity lookup per batch (SHA-256 of account + Message-ID, else provider id + folder), body text fetched only for NEW emails through `SpamFilterPlatform.fetchContentText` (IMAP and Gmail; named no-op elsewhere; HTML converted, nested parts walked, 64 KB cap; the rule path `fetchFullBody` unchanged). Own file `content_history.db` beside `spam_filter.db`; `INSERT OR IGNORE` on a UNIQUE index; deleted with the account and by delete-all |
| **result_list_pieces.dart / email_detail_popup.dart** (`lib/ui/widgets/`, F283 Sprint 78) | The ONE copy of the list pieces and the email detail pop-up shared by `ResultsDisplayScreen` and `NoRuleReviewScreen`. The pop-up only REPORTS the choice (`QuickActionRequest`: kind, type, value, covers-predicate); each screen runs its own pipeline -- Results its re-evaluate / re-process / auto-advance pipeline (unchanged), Review create-rule / mark / reload. The pop-up's date row names the account email (MV-Q17). F306 (Sprint 82): an optional `RuleSuggestion` (`lib/core/services/rule_suggestion.dart`; stored on No Rule rows in the v17 `suggestion_*` columns, computed for Results No Rule rows by `suggestionForResult`) marks the one button whose kind, type and value match with a 2 px border and the text "Suggested", and shows the regex and reason under it; the regex comes from the same `RuleQuickActionService` builders the tap saves through |

### Widgets (`lib/ui/widgets/`)

| Widget | Purpose |
|--------|---------|
| **app_bar_with_exit.dart** | AppBar with Exit button and confirmation dialog |
| **empty_state.dart** | Empty state placeholder |
| **error_display.dart** | Error display component |
| **skeleton_loader.dart** | Loading skeleton UI |
| **list_selection_controller.dart** (S38-CI-3, Sprint 39) | `ListSelectionController<T>` mixin: multi-row selection model for list screens -- Shift+Click range-extend (anchor preserved), Ctrl/Cmd+Click disjoint toggle, Ctrl-drag swept range. Used by Manage Rules + Manage Safe Senders |
| **email_auth_badge.dart** + **auth_warning_dialog.dart** (F89, Sprint 39) | GREEN/YELLOW/RED/GREY auth badge computed from `EmailAuthResult`; RED-state warn-then-confirm dialog (per-protocol plain-English explanation + alternatives) gating safe-sender quick-add on authentication-failed mail |

### Adapter Model Extensions (Sprint 40)

`FolderInfo.hierarchyDelimiter` (String, default `'/'`) added to `lib/adapters/email_providers/spam_filter_platform.dart` for F37. Populated per adapter:
- **GenericIMAPAdapter**: live from `enough_mail` `Mailbox.pathSeparator` (the IMAP LIST response delimiter; e.g., AOL returns `'/'`, some providers return `'.'`)
- **GmailApiAdapter**: hardcoded `'/'` (Gmail labels use `/` for nesting; no delimiter exposed by the Labels API)
- **MockEmailProvider**: hardcoded `'/'` for test consistency
- **OutlookAdapter**: unset (listFolders is UnimplementedError; default `'/'` will apply when implemented)

Consumed by `folder_selection_screen.dart`'s `groupFoldersForTree(folders)` -- no hardcoded `/` in the tree-grouping logic.

### Test Tooling (Sprint 40)

| Tool | Purpose |
|------|---------|
| **mobile-app/scripts/run-winwright-tests.ps1** (F79, Sprint 40 enhancement) | Unattended WinWright sweep runner. Extends Sprint 34's runner with `-SnapshotDb` / `-DryRun` / `-TestSnapshotOnly` / `-FailOnDrift` params and a pre/post dev-DB snapshot guard. Exits non-zero on either WinWright script failure OR detected DB drift |
| **scripts/winwright-db-snapshot.ps1** (F79, Sprint 40) | DB-snapshot helper (dot-sourced into the runner). Snapshots `rules`, `safe_senders`, `settings` tables via `sqlite3` (uses Android SDK's `sqlite3.exe`; no new dep). `Compare-DbSnapshots` reports any row added/removed/modified as `[LEAK] table '<t>' added/removed row: <row>`. `-SelfTest` mode injects a synthetic bogus row, verifies drift detection, then cleans up -- no running app or WinWright required for self-verification |

### UI Standards (ADR-0037)

| Standard | Requirement |
|----------|-------------|
| **Accessibility target** | WCAG 2.1 AA |
| **Semantics labels** | Required on all interactive elements (buttons, text fields, tappable list items) |
| **Touch target minimum** | 48dp (`AccessibilityHelper.minTouchTargetSize`) |
| **Text selectability** | `SelectionArea` at Scaffold body level for copyable content |
| **Typography** | Material 3 type scale via `Theme.of(context).textTheme` |
| **Colors** | Theme colors only (no hardcoded values) for dark mode support |
| **Responsive breakpoints** | Phone < 600dp, Tablet 600-900dp, Desktop > 900dp |
| **Helper utilities** | `lib/ui/utils/accessibility_helper.dart` |

---

## Directory Structure

```
mobile-app/
|- lib/
|   |- core/                    # Business logic (provider-agnostic)
|   |   |- models/             # Domain entities (EmailMessage, RuleSet, etc.)
|   |   |- services/           # Business logic (RuleEvaluator, EmailScanner, background services)
|   |   |- providers/          # State management (RuleSetProvider, EmailScanProvider)
|   |   |- storage/            # Persistence (DatabaseHelper, Store classes, MigrationManager)
|   |   |- utils/              # Utilities (AppLogger, PatternNormalization)
|   |- adapters/                # Provider implementations
|   |   |- email_providers/    # Email adapters (Gmail, IMAP, Mock, PlatformRegistry)
|   |   |- storage/            # Storage adapters (AppPaths, LocalRuleStore, SecureCredentialsStore)
|   |   |- auth/               # Auth adapters (GoogleAuthService, SecureTokenStore)
|   |   |- gmail/              # Gmail API client wrapper
|   |- ui/                      # Flutter screens and widgets
|       |- screens/            # Full-screen pages
|       |- widgets/            # Reusable components
|       |- theme/              # AppTheme (Material Design)
|       |- utils/              # Accessibility helpers
|- test/                        # Tests (run `flutter test` for current count)
|   |- unit/                   # Unit tests (models, services)
|   |- integration/            # Integration tests (adapters, workflows)
|   |- adapters/               # Adapter-specific tests
|   |- core/                   # Core logic tests
|   |- ui/                     # UI tests
|   |- fixtures/               # Test data and mocks
|- android/                     # Android-specific configuration
|- scripts/                     # Build automation (PowerShell)
```

---

## Technology Stack

| Layer | Technology | Purpose |
|-------|------------|---------|
| **UI Framework** | Flutter / Dart | Cross-platform UI and application logic |
| **State Management** | Provider | Reactive state via ChangeNotifier ([ADR-0009](adr/0009-provider-pattern-state-management.md)) |
| **Local Storage** | SQLite (sqflite/sqflite_ffi) | Persistent data ([ADR-0010](adr/0010-normalized-database-schema.md)) |
| **Secure Storage** | flutter_secure_storage | Credentials, tokens (OS-native keystores) |
| **Networking** | http, googleapis | REST APIs (Gmail) |
| **Email** | enough_mail | IMAP protocol (AOL, Yahoo, iCloud) |
| **OAuth** | google_sign_in (mobile), flutter_appauth (desktop) | Gmail authentication |
| **System Tray** | system_tray, window_manager | Windows desktop integration |
| **Logging** | logger | Keyword-based logging via AppLogger |

**Package versions**: See `mobile-app/pubspec.yaml` for current dependency versions.

---

## Design Patterns

| Pattern | Where Used | Purpose |
|---------|------------|---------|
| **Adapter** | SpamFilterPlatform implementations | Unify different email provider APIs |
| **Factory** | PlatformRegistry.getPlatform() | Provider instantiation by platform ID |
| **Provider (State)** | RuleSetProvider, EmailScanProvider | Reactive UI updates via ChangeNotifier |
| **Dual-Write** | RuleDatabaseStore + LocalRuleStore | SQLite primary, YAML secondary for version control |
| **Repository** | Store classes (RuleDatabaseStore, etc.) | Abstract storage layer |
| **Strategy** | RuleEvaluator | Pluggable pattern matching (AND/OR conditions) |
| **Observer** | ChangeNotifier listeners | Real-time progress updates |
| **Singleton** | DatabaseHelper, PatternCompiler | Single instance per app lifecycle |
| **Mixin** | BatchOperationsMixin | Batch delete/move/mark-as-read for adapters |

---

## Platform-Specific Considerations

### Android
- Uses native `google_sign_in` SDK for Gmail OAuth
- Requires Firebase configuration (`google-services.json`) for Google Sign-In
- Emulator must use "Google APIs" image (NOT AOSP) for Google Sign-In
- Multi-account support via unique accountId (`{platformId}-{email}`)
- Background scanning via WorkManager -- per-account unique tasks (ADR-0039 / F98, Sprint 42)
- Doze delivery via per-account inexact `setAndAllowWhileIdle` alarms that enqueue the WorkManager scan; re-armed on boot (F235, Sprint 73)

#### Android build toolchain (F373, Sprint 87)

Gradle 9.1.0 (`android/gradle/wrapper/gradle-wrapper.properties`), Android Gradle Plugin
9.0.1 and Kotlin Gradle plugin 2.3.20 (both pinned in `android/settings.gradle.kts`),
JDK 17 minimum (AGP 9.0 release notes: Gradle 9.1.0, JDK 17, KGP 2.2.10 minimums). Kotlin
is NOT yet built in for this app: `android/gradle.properties` keeps
`android.builtInKotlin=false` and `android.newDsl=false` (temporary bridge). Reasons: six
plugins applied the Kotlin Gradle plugin (`battery_plus`, `google_sign_in_android`,
`msal_auth` (removed Sprint 88, F67d), `package_info_plus`, `webview_flutter_android`, `workmanager_android`; with
`builtInKotlin=true` the build failed at `:battery_plus` "Failed to apply plugin
'kotlin-android'"), and Flutter 3.47.4's own Gradle plugin cannot apply under the new DSL
(`ApplicationExtensionImpl cannot be cast to AbstractAppExtension`). So the app and
`packages/spamfilter_device_state` still apply `kotlin-android`; their Kotlin options use
`kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }`, which also works under
built-in Kotlin. `settings.gradle.kts` pins AGP and the Kotlin plugin version.
`android/build.gradle.kts` raises any Android library module whose `compileSdk` is below 36
to 36 after evaluation (`battery_plus` 5.0.3 declares 33, which fails
`:battery_plus:checkReleaseAarMetadata` under AGP 9.0.1); remove it when the plugin
versions declare 34 or later.

#### Android release-build chain (Sprint 64: SEC-9, GP-2/ADR-0027, GP-9, SEC-4)

Release builds are produced by `build-with-secrets.py --build-type release` (`--output aab`
for the Play bundle) and differ from debug builds by four injected/enabled layers, all
declared ADR-0042 platform exceptions (Android store/build infrastructure; the Windows
analogue is the MSIX pipeline):

1. **OAuth client id injection (SEC-9)**: the appauth redirect scheme and the Dart-side
   client id both source from the single `ANDROID_GMAIL_CLIENT_ID` key in `secrets.*.json`
   -- gradle gets `-PandroidGmailClientId`, Dart gets the dart-define. A RELEASE build
   without the value fails at configuration (F119 lesson); a debug/CI build warns and uses
   an obviously-fake placeholder (F127 alignment). Gate: `test/policy/android_client_id_test.dart`.
2. **Upload-key signing (GP-2, executes ADR-0027 Option B)**: gradle reads four `-P`
   signing properties (env-var fallback) that the script supplies from
   `%USERPROFILE%\.myemailspamfilter\android-signing.json`; the keystore and signing JSON
   live OUTSIDE the repository (no key.properties -- the ADR's rejected option). A Release
   task without them throws; debug keeps the historical debug-signing fallback. Play App
   Signing is enrolled at first Play upload (our key = upload key). Gate:
   `test/policy/android_signing_test.dart`.
3. **R8 + resource shrinking + Dart obfuscation (GP-9)**: release builds minify with ONE
   reasoned keep rule (`workmanager` -- WorkManager instantiates the background worker by
   class name via reflection; every other plugin was audited rule-free). Dart side builds
   with `--obfuscate --split-debug-info`, symbols retained outside the repo under
   `.myemailspamfilter\symbols\<version>-<flavor>`. Measured effect: -12.8% APK size.
   Gate: `test/policy/android_minify_test.dart`.
4. **TLS-only network policy (SEC-4)**: `res/xml/network_security_config.xml` disables
   cleartext app-wide (no exceptions -- the loopback OAuth redirect is Windows-only; the
   Android flow uses the custom-scheme redirect). Gate:
   `test/policy/android_network_security_test.dart`.

The four layers converge on ONE signed-minified artifact per release; verification of the
merged manifest, signature fingerprint, target SDK, and permission set happens against that
artifact (GP-8/GP-3 verifies, Sprint 64 chain validation).

### Windows (Primary Development Platform)
- Browser-based OAuth with PKCE + loopback redirect (localhost:8080)
- Requires Desktop OAuth client credentials in `secrets.dev.json`
- Build via `build-windows.ps1` script (injects secrets via `--dart-define-from-file`)
- System tray integration with context menu (ADR-0019)
- Background-scan completion toast via flutter_local_notifications 22.x, shared with Android (ADR-0048; supersedes ADR-0018)
- Background scanning via Windows Task Scheduler (ADR-0014)
- Task registration uses a stable MSIX App Execution Alias for Store installs (F148, Sprint 56) -- Windows resolves `%LOCALAPPDATA%\Microsoft\WindowsApps\myemailspamfilter.exe` to whichever version is CURRENTLY installed, so tasks survive Store version updates without repair. Non-MSIX (dev) builds still use `Platform.resolvedExecutable` directly.
- Task Scheduler auto-repair on app startup (`verifyAndRepairTaskPath()`): for MSIX installs, its main remaining purpose is one-time migration of a stale VERSIONED-path task (from before F148 shipped) to the new alias-based registration; for dev builds it still fixes the executable path after a rebuild.

### iOS (Sprint 81, F67b code; ADR-0050)
- **Project**: `mobile-app/ios/` (generated from the Flutter 3.47.4 template, Sprint 81). Bundle ID
  `com.myemailspamfilter` (mirrors the Android applicationId, ADR-0026); deployment target iOS 15.0.
- **Platform answers**: every iOS answer lives in `PlatformCapabilities` / `PlatformPolicy` (ADR-0049) and cites its
  ADR-0050 section; `platform_capabilities_ios_test.dart` fails on any undecided iOS answer. Members that need a device
  (`renewsGmailWithStoredRefreshToken`, `drawsUnderSystemBars`) keep the safe answer until F387 (Sprint 88 F67c did not measure Gmail renewal: register q46 = b, AOL only).
- **Gmail sign-in**: native `google_sign_in` with an iOS OAuth client. `GIDClientID` and the reversed-client-ID URL
  scheme in `Info.plist` come from the gitignored `ios/Flutter/Secrets.xcconfig` (`#include?`, template in
  `Secrets.xcconfig.example`), never from the tree.
- **Background** (F67c, Sprint 88; ADR-0050 Exception 1 and its Sprint 88 amendment): ONE BGAppRefreshTask,
  `com.myemailspamfilter.backgroundscan` (`Info.plist`, `AppDelegate.swift`, `kIosScanTaskIdentifier`), for every
  account. `IosSchedulerAdapter` (`background_scan_scheduler.dart`) recomputes it from the saved settings: earliest
  begin = the smallest enabled "Scan every"; cancelled only when no account is left. `IosBackgroundScanWorker`
  (`background_scan_ios_worker.dart`, dispatcher `iosBackgroundScanDispatcher`) resubmits first, then scans ONE
  account per run by turns through `BackgroundScanCore.scanAccount(timeLimit:)` (25 s from launch; no spacing wait,
  no busy retry; a stop at the limit reuses the F238 cancel path), and writes one `worker/ios` diagnostic line per run.
  `AppDelegate` sets the plugin registrant callback for the headless engine, registers the launch handler before
  `didFinishLaunching` returns, and serves the `com.myemailspamfilter/ios_background` channel
  (`backgroundRefreshStatus`, `openAppSettings`) used by `BackgroundRefreshWarningRow` in Settings > Background.
  Best effort only; no new-mail trigger (exception 2, as Windows).
- **Storage**: the database stays in Application Support (not visible in the Files app); exports go to the app
  Documents folder, shown in the Files app (`UIFileSharingEnabled`, ADR-0050 Q7b), folder `MyEmailSpamFilter`.
- **Build path**: `.github/workflows/ios.yml` on a GitHub `macos-26` runner (no project Mac). First increment: unsigned
  compile (`flutter build ios --no-codesign`); signing with an App Store Connect API key and TestFlight upload follow
  (F304, `docs/IOS_SETUP.md`). Its Flutter version comes from `.fvmrc` (F296 gate covers it). It reads its own
  repository secrets; `ci.yml` stays secret-free (F127).
- **iOS Simulator test level** (Sprint 84, F345): two more jobs in `ios.yml`, `ios-simulator` (builds for the Simulator,
  checks `PrivacyInfo.xcprivacy` is inside the built `.app`, runs each shared `integration_test` file on an iPhone
  Simulator) and `ios-simulator-screens` (captures the five first-run screens on an iPhone and an iPad Simulator).
  One stale file is excluded from the verdict (`EXCLUDED_TESTS`: sprint62_surfaces, F348); see `docs/TESTING_STRATEGY.md`
  "iOS test level" and ADR-0050 "What the Simulator does not prove".
- **Privacy manifest** (F345 R-4): `mobile-app/ios/Runner/PrivacyInfo.xcprivacy` declares no tracking, no collected data
  types and one required-reason category (`NSPrivacyAccessedAPICategoryFileTimestamp`, reason `C617.1`, for app-container
  file timestamps); each plugin ships its own manifest. iOS-only by Apple's rule (ADR-0050).
- Keychain for secure storage.

### macOS
- Not yet validated but architecture supports
- OAuth flow via native browser
- Keychain for secure storage

### Linux
- Not yet validated but architecture supports
- OAuth flow via native browser
- libsecret for secure storage

---

## Security Considerations

### Credentials Storage (ADR-0008)
- **Never commit secrets**: secrets.dev.json, google-services.json, client_secret_*.json are gitignored
- **Encrypted storage**: All credentials stored via flutter_secure_storage (OS-native keystores)
- **Platform-native**: Keychain (iOS/macOS), Keystore (Android), Credential Manager (Windows), libsecret (Linux)

### OAuth Tokens (ADR-0011)
- Access tokens cached in-memory only
- Refresh tokens stored encrypted in SecureCredentialsStore
- Automatic token refresh before expiry via `getValidAccessToken()`
- PKCE used for desktop OAuth flows (public client, no client secret)
- No tokens logged (log "token refreshed" not token value)

### Sprint 33 Security Layers
- **ReDoS protection** (SEC-1/1b): user-supplied regex patterns pass `PatternCompiler.detectReDoS` before persisting to the `rules` / `safe_senders` tables; dangerous patterns are rejected at the storage boundary so the evaluator hot path stays on the fast direct-`hasMatch` route. Bundled patterns in `assets/rules/*.yaml` are trusted and skip the check.
- **Failed-auth rate limit** (SEC-22): `AuthRateLimiter` blocks an account for 1h after 10 failed IMAP sign-ins in a rolling 1h window; state persists in the `auth_rate_limit` table so blocks survive app restart. UI surfaces a "Try again at HH:MM" message in place of the generic auth error.
- **Certificate pinning** (SEC-8, corrected by SEC-8b Sprint 77, ADR-0046): `PinnedHttpClient` restricts Google OAuth endpoints to the Google Trust Services roots on every connection. Runtime kill switch in Settings > General > Privacy & Logging. Known IMAP providers use device validation only (no leaf pins); Custom IMAP servers use trust-on-first-use with a one-time "Trust this server?" confirmation (`ImapTlsConnector`).
- **Auth logging suppression** (SEC-19): Settings toggle makes `Redact.logSafe` a no-op even in debug builds.
- **Logging & Redaction invariant** (F102, narrowed by F110, Sprint 43): never log the **app user's own** account ids / configured-account email / tokens / email content in the clear -- use the `Redact` utility (`Redact.accountId/token`, and `Redact.senderForLog` for sender/recipient addresses). **F110 narrowing**: third-party sender/recipient email addresses ARE logged in the clear (they are the anti-phishing security signal); only the user's own configured-account addresses are masked. Account ids / tokens / secrets stay strict. Applies to `Logger`, the headless `_bgLog`, and generated artifacts (PowerShell scripts, Task Scheduler task names). Enforced by `mobile-app/scripts/check-log-redaction.py` + `test/policy/log_redaction_test.dart` (build-failing; post-F110 they flag account ids / tokens / secrets, NOT the email-address family) + a Phase 5 checklist grep. Policy: ADR-0030 §5 "Logging & Redaction".
- **Unmatched email retention** (SEC-14): rows pruned on startup + after each scan; body previews capped at 100 chars at insert.
- **User data deletion** (F66): per-account wipe + full-app reset via `DataDeletionService`.
- **DB-at-rest encryption infrastructure** (SEC-11, opt-in): `DatabaseEncryptionKeyService` ships (256-bit key in secure storage). The actual encrypting-driver swap is **SEC-11b, deferred to Post-MVP** -- cipher switched from SQLCipher to **SQLite3MultipleCiphers** (cross-platform: Windows + Android + iOS). The Settings "Encrypt database" toggle is hidden until SEC-11b ships (Sprint 43). See ALL_SPRINTS_MASTER_PLAN.md -> HOLD Items (Post-MVP) -> SEC-11b.

### Email Safety (ADR-0006, ADR-0007)
- Four progressive scan modes with boolean enforcement flags
- Default mode is `readonly` (no modifications)
- All "delete" actions move to trash (recoverable), not permanent delete
- Gmail: `trash()` API; IMAP: `UID MOVE` to Trash folder
- IMAP uses UIDs (not sequence IDs) to prevent the "100-delete limit" bug

### Rule Patterns (ADR-0003)
- All patterns are regex-only (legacy wildcard mode removed)
- Invalid patterns logged, tracked, and replaced with never-matching fallback
- Python-style inline flags automatically stripped for Dart compatibility
- No user input directly executed as code

---

## Testing Strategy

**Current State**: Run `flutter test` for current count. See [CHANGELOG.md](../CHANGELOG.md) for test history.

### Unit Tests
- Models: Immutability, copyWith, serialization
- Services: RuleEvaluator, PatternCompiler, RuleConflictDetector, PowershellScriptGenerator
- Providers: State transitions, notifications, persistence

### Integration Tests
- Adapters: Email provider operations, batch operations
- Workflows: End-to-end scanning flow, scan result persistence
- Storage: Database operations, YAML persistence, settings inheritance

### Manual Integration Tests
- Platform-specific OAuth flows
- Email operations on real accounts (AOL, Gmail)
- UI workflows on target devices (Windows desktop, Android emulator)

### Automated Desktop E2E Tests -- TWO complementary harnesses (Sprint 27+; F99 Sprint 42)

**1. WinWright (out-of-process UIA).**
- **Tool**: civyk-winwright MCP server (v2.0.0) at `C:\Tools\WinWright\`
- **Method**: Windows UI Automation (UIA3/MSAA) — reads the accessibility tree of the running Flutter Desktop app
- **Scope**: Read-only screen navigation, accessibility-tree coverage on the real window (the 6 green scripts)
- **Limitation**: Flutter Windows exposes MSAA (not full UIA); flaky on Flutter dialog/picker-**settle** boundaries (the `run` runner has no wait/assert primitive) -- create/save (F56) and folder-picker (F37) scripts were therefore moved to the integration_test lane
- **Runner**: `mobile-app/scripts/run-winwright-tests.ps1` (6 read-only scripts + pre/post DB-snapshot drift guard)

**2. Flutter `integration_test` (in-VM) -- F99, Sprint 42, pre-MVP.**
- **Method**: drives the real widget tree in the Dart VM by `Key`/`Finder` with `pumpAndSettle()` -- deterministic; immune to UIA-exposure / DPI / cursor / dialog-settle flakiness
- **Scope**: create/delete lifecycle (rules + safe senders), folder picker, layout-bounds regression (the F76 goal WinWright's CLI could not deliver)
- **DB isolation**: isolated temp DB per test via the `AppPaths.testOverrideBaseDir` test seam (null in production); never touches the dev DB. Modes: `bootDbOnly` (seeded temp DB) / `bootAppWithDevDbCopy` (copy dev DB, delete on teardown)
- **Runner**: `mobile-app/scripts/run-integration-tests.py` -- **one `flutter test` process per file** (isolates process-wide singletons); within a file, multiple `testWidgets` share one process with no app shutdown between them
- **Reference**: See TESTING_STRATEGY.md "Two E2E Harnesses" for which to use when, the per-file execution model, and the test seams

**Target Coverage**: 95%+ for core business logic

---

## Performance Optimization

### Pattern Caching (ADR-0023)
- `PatternCompiler` uses `HashMap<String, RegExp>` cache
- See [PERFORMANCE_BENCHMARKS.md](PERFORMANCE_BENCHMARKS.md) for detailed speedup metrics
- Cache hit/miss statistics for monitoring

### Throttled UI Updates (ADR-0022)
- Dual-threshold notify (see [ADR-0022](adr/0022-throttled-ui-progress-updates.md) for thresholds)
- Separate throttle for result recording
- Reset counters on scan start to prevent accumulation

### Batch Operations
- `BatchOperationsMixin` reduces IMAP round-trips via batch operations
- Uses IMAP UID sequence sets for bulk delete/move/mark-as-read

### Asynchronous Operations
- All I/O operations are async (file, network, database)
- Folder-by-folder progressive scanning with throttled UI refresh

---

## Future Architecture Enhancements

### Browser / Flutter Web (Excluded)

A browser target has been evaluated and excluded. The app's IMAP-based email providers (AOL, Yahoo, iCloud, custom IMAP) require raw TCP socket connections, which browsers block via the Same-Origin Policy. The only viable workaround -- a server-side IMAP proxy (the approach used by browser-based email clients such as Outlook Web) -- would route user credentials and email content through a backend server, directly contradicting the local-only, zero-telemetry privacy architecture ([ADR-0030](adr/0030-privacy-and-data-governance-strategy.md)). Chromebook users are served by the existing Android (Play Store) and Linux (Crostini) targets. See [ARSD.md](ARSD.md) Section A1 for full rationale.

### Rule Sync (Future)
- Cloud sync for rules across devices
- Conflict resolution for multi-device editing

### Plugin Architecture (Future)
- Extensible rule actions (custom scripts)
- Third-party email provider plugins

### Google Play Store Readiness

Product readiness decisions documented as ADRs (0026-0034). See [ADR Index](adr/README.md) for current status of each.

### Gmail Authentication Strategy

The app supports dual Gmail access paths. See [ADR-0029](adr/0029-gmail-api-scope-and-verification-strategy.md) and [ADR-0034](adr/0034-gmail-access-method-for-production.md) for the phased strategy and CASA trigger thresholds.

---

## Architecture Decision Records

All architectural decisions are documented as ADRs in `docs/adr/`. See [ADR Index](adr/README.md) for the complete list with current status.

---

**Document Version**: 2.0
**Created**: January 30, 2026
**Major Revision**: February 21, 2026 (updated to reflect Sprint 17 completion, all 12 identified gaps resolved)
**Update**: February 24, 2026 (ADR-0026/0029/0030/0034 accepted, Gmail auth strategy documented)
**Related Documents**:
- `docs/RULE_FORMAT.md` - YAML rule specification
- `docs/adr/README.md` - Architecture Decision Records index
- `CLAUDE.md` - Primary development guide
- `docs/SPRINT_PLANNING.md` - Development methodology
- `CHANGELOG.md` - Project change history
