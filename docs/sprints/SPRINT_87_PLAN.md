# Sprint 87 Plan

**Status**: APPROVED 2026-11-30 (Phase 3.7, see "Approval" at the end), with F374, F304 and F67b added.
**Branch**: `feature/20261129_Sprint_87` (from the Sprint 86 branch). **PR**: #590 (draft, to `develop`).
**Cards**: created at 3.7.0 after approval. F67a reuses open card #509, F304 #510, F67b #523.
**Version**: 0.26.1+25 planned at 3.7.0b (PATCH: no card adds a user-facing feature; F371 is a fix). "Last uploaded
to Play" moves to 0.26.0 (versionCode 24) in the same commit only if q18 reports the upload.

## Scope source

- **Harold, 2026-11-30 (verbatim)**: "Sprint 87 Scope should include the below items. Please complete sprint
  planning (/docs/sprint_planning.md) for the below items and present for approval. Note that everything needs to
  take into account the Windows App, Android app and the iPhone app with the ADR stating that everything should be
  functionally and UI the same unless it cannot be - and where it cannot be it should be implemented as a platform
  exception for what is needed -- this applies to all backend code, frontend code, data, architecture, development,
  security, testing, deployment." Items: F365, F366, F367, F373, F371, F349, F372, F370, F369, F67a. On F67a: "I
  believe I am all set with the Apple Developer enrollment".
- **Harold, 2026-11-30, added before approval (verbatim)**: "add to backlog for this sprint: the attached screen is
  unreadable in either dark or light mode (shows as unreadably too light)", with two S24+ screenshots of Account
  setup > Gmail (IMAP) > "How to create a Gmail App Password" (0.25.0, 2026-11-25). Registered as **F374** (Task 11).
- The 280-420m in the recommendation covered eight cards. F373 and F67a are added by Harold's list, and the 3.2.2.1
  checks below raised five estimates, so the total is larger (see Estimates).

## Carried in from the Sprint 86 stub

- **0.26.0 store updates** (Phase 8.3 of the Sprint 86 cycle): MSIX 0.26.0.0 and AAB 0.26.0+24 BUILT and VERIFIED
  2026-11-29, not yet reported uploaded (register q18). Paths: `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`
  and `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.26.0+24\app-prod-release.aab`.
- **Fold check of 0.26.0** (Sprint 86 MV-2): after the closed-test release, a Fold log shows the F346 stop line with
  real device-state values and an F347 connect-failure line. Carried to this sprint's Manual Validation.
- **iPhone**: F67a is in scope (Task 10). F304 #510 and F67b #523 are not selected (register q19).
- **Sprint 86 retrospective carry-ins (Harold, 2026-11-29)**:
  - i1 (live): a card that adds or changes a gate has the DoD line `Empty-input case: <test or hook case name>`.
  - i2 (live): a card that adds a log or diagnostic line has the NFR line `Diagnostic line:` (exit, log off, failed
    read).
  - i3 (live): a code fix added after 5.1.2 runs classes 6 and 3 on its own diff before the MV rebuild; 5.1.2
    records `precheck-head: <hash>`, and 5.4 lists the later commits from it.
  - i4 (live): 5.1.2 class 3 searches the whole repo for every old name and old behavior, one line per term, or
    `Old name/behavior search: N/A -- <reason>`.
  - i5 (tracked): if a 7.7.1 or 5.1.2 fix again edits 4 or more code files (callers included) without asking
    first, propose it again. Checked at 7.5 from the register's Tracked list.
  - i6 (live): the 7.7.1 fix work is a no-card task in the Task 12 shape, clocked with `task-clock.py`, `finish`
    before the fix commit; improvement-review fixes get their own number.

## Sprint objective

Meet the two Google Play deadlines (trader status F365, memory vitals F366) and close the Play compliance group
(F367 permission gate, F373 build toolchain); fix the silent IMAP greeting stall on all three platforms (F371); make
the local test and hook suites give the same answer every run (F349, F372, F370); retire two dead Android helper
scripts (F369); finish the Apple prerequisites so the iPhone build can sign (F67a); and make the Gmail App Password
help readable in both themes (F374).

## Platform parity (ADR-0042, ADR-0050) -- applies to every card

Every card names its effect on the **Windows app, the Android app and the iPhone app**. Shared Dart is the default
and behaves the same on all three. A difference is allowed only where the platform cannot do the same thing, and
then it is a declared platform exception (ADR-0042; iOS exceptions in ADR-0050) with both branches tested. Cards
that change only development tooling (scripts, hooks, docs) say so; tooling runs on the Windows development PC, and
the iPhone build runs on the GitHub `macos-26` runner (`ios.yml`, last run 42916648939 on 2026-11-10, success).

Per card: F371 and F374 are shared Dart (all three, no exception; the app follows the system theme on all three,
`main.dart:708` `ThemeMode.system`). F365 and F366 are store-console work with a store step per
platform where one exists. F367 and F373 are Android build artifacts by necessity; their Windows and iPhone
equivalents are named in each card (F367 parity gates are register q20). F349 is Windows-only by nature (Task
Scheduler; Android uses WorkManager and iPhone BGTaskScheduler, whose tests do not have this defect). F369, F370,
F372 are development tooling. F67a is iPhone prerequisites.

## Model assignment summary (cheapest first)

- Haiku: Task 0 (version), Task 2 (F366 recording), Task 4 (F367), Task 9 (F369), Task 1 docs part (F365).
- Sonnet: Task 3 (F373), Task 5 (F371), Task 6 (F349), Task 7 (F372), Task 8 (F370), Task 11 (F374).
- Opus main session: Task 10 (F67a) and the Harold-console parts of Tasks 1 and 2 -- *why not Haiku*: Harold works
  the consoles live in the main session, and each result is an external-state claim read from his screen.
- Sub-agent tasks run on their assigned tier with the delegation checklist. Main-session work runs on the session
  model; each `Executed-by` line names the model that ran it.

## Estimates

CODING_VELOCITY step-type bands (DOCS and SVC-EDIT at the low end per the Sprint 49 note), adjusted by 3.2.2.2:

- Task 0 10-20m; Task 1 F365 20-30m -> 30-45m (3.2.2.1: Apple requires a trader declaration even without EU
  distribution, so an iPhone step is added); Task 2 F366 20-30m; Task 3 F373 60-120m -> 90-180m [estimate unverified]
  (3.2.2.1: AGP 9 makes built-in Kotlin the default and the local `spamfilter_device_state` Kotlin plugin also
  builds under it); Task 4 F367 45-60m (60-90m with q20 = 1); Task 5 F371 45-60m -> 60-90m (3.2.2.1: the test
  server must finish TLS and then stay silent, and the limit must be injectable); Task 6 F349 45-60m -> 60-90m
  (3.2.2.1: the "existing seam" does not exist); Task 7 F372 30-60m -> 45-75m (3.2.2.1: 15 cases, not 14, and the
  runner rule must exempt 95 command-text cases); Task 8 F370 60-90m; Task 9 F369 15-30m -> 20-40m (30 hits in 11
  files); Task 10 F67a 45-90m plus Harold's console time; Task 11 F374 60-90m (added 2026-11-30).
- **Total: 540-930m** (with q20 = 1: 555-960m). Before F374: 480-840m. The eight recommended cards alone: 335-565m.
- With q19 = 1 (add F304): plus 90-180m and a 120m time-boxed signing setup.

## Phase 3.2.2.1 plan-to-branch verification (2026-11-30)

- **F365**: no trader text in `docs/STORE_RELEASE_PROCESS.md` or `docs/GOOGLE_PLAY_RELEASE_PROCESS.md`, and NO
  country-change procedure exists in either (grep "countr": 0 hits). R-2 therefore creates the procedure. Apple's App
  Store Connect help ("Manage EU Digital Services Act compliance information", developer.apple.com, read 2026-11-30):
  "Even if you don't distribute apps in the EU, you'll still need to declare a trader status." Microsoft Partner
  Center equivalent: unverified. Not done.
- **F366**: Play Console only; nothing in the repo. Not done.
- **F367**: `verify-aab-play-requirements.py` reads `uses-permission` (:162) and fails only on AD_ID (:207); its
  self-test cases are in the script (:307-315). The kept 0.26.0+24 bundle requests 9 permissions: ACCESS_NETWORK_STATE,
  FOREGROUND_SERVICE, FOREGROUND_SERVICE_SHORT_SERVICE, INTERNET, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED,
  VIBRATE, WAKE_LOCK, and the app's own DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION. **None is on the card's list, so the
  gate passes on today's bundle (fires on 0 of 9).** No `BIND_ACCESSIBILITY_SERVICE` and no
  `android.accessibilityservice` meta-data. The manifest has a `NotificationListenerService` intent filter
  (`AndroidManifest.xml:177`); whether Play needs a declaration for it is checked in R-2. No Windows MSIX capability
  gate exists (`pubspec.yaml:160` `internetClient, internetClientServer, privateNetworkClientServer`, no test), and
  the iOS `Info.plist` has no `*UsageDescription` key and no gate (register q20). Not done.
- **F373**: `gradle-wrapper.properties:5` `gradle-8.14-all.zip`; `settings.gradle.kts:22` AGP `8.11.1`, `:23` Kotlin
  `2.2.20`; `.fvmrc` Flutter 3.47.4. The 0.26.0 MSIX build log has no "soon be dropped" warning; the AAB log has
  all three (lines 126, 132, 138). Flutter's "Migrating Flutter Android projects to built-in Kotlin"
  (docs.flutter.dev, read 2026-11-30): built-in Kotlin is the default in AGP 9, a build that applies the
  `kotlin-android` plugin fails, the migrator adds `android.builtInKotlin=false` and `android.newDsl=false` as a
  temporary bridge, and `android.builtInKotlin=true` needs Flutter 3.47 or later. The local plugin
  `mobile-app/packages/spamfilter_device_state/` (Kotlin, F346) builds under the same rules. Not done.
- **F371**: enough_mail 2.1.7 (`pubspec.lock:228`); `connectToServer` returns `_greetingsCompleter.future` with no
  timeout (`client_base.dart:117-121` in the pub cache). The Custom IMAP path ALREADY bounds the greeting
  (`imap_certificate_trust.dart:430-431`, `GreetingAwareImapClient` at :251), so the card is the provider path
  only (`generic_imap_adapter.dart:431` plain `ImapClient`, :456 `connectToServer`). Not done.
- **F349**: the three tests call the real service (`windows_task_scheduler_service_test.dart:108`, :121, :134; each
  first runs `deleteScheduledTask()` for the legacy name). **The card's "existing seam" does not exist**: every call
  runs `Process.run('powershell.exe', ...)` at `windows_task_scheduler_service.dart:517`; the only seam is
  `slotReader` (:242). Not done.
- **F372**: 223 cases carry a `cwd`; 110 point outside `test-cases/fixtures/`. Of those, **15** read repo state
  from it: top-level `allow-1`, `allow-3` to `allow-10`, `violation-4-phase4-plan-exists` (the card missed this one;
  `allow-4` points at the parent folder `D:/Data/Harold/github`), and `closeout/allow-1` to `allow-3`, `violation-1`,
  `violation-2`. The other 95 are command-text guards that read nothing from `cwd` (heredoc, staging and stash guards:
  0 `cwd` reads) or use the runner's placeholders (`{{LOCK_*}}`, `{{REPO_*}}`, `Z:/velocity-warn-no-repo`). One
  JSON file did not parse: `fixtures/taskclock-phase4-corrupt-ledger/.../SPRINT_86_TASK_CLOCK.json`, a deliberately
  corrupt fixture, not a case. Not done.
- **F370**: `task-clock-gate.py` is registered for PreToolUse (`.claude/settings.json:51`, :61), PostToolUse (:67-73)
  and SubagentStop (:79-84); no `PostToolUseFailure`. The official hooks reference (code.claude.com/docs/en/hooks,
  search 2026-11-30) lists `PostToolUseFailure`; re-read its input fields at task start. Stress test absent from
  `.claude/hooks/tests/test_task_clock.py`. Not done.
- **F369**: both scripts exist; 30 hits in 11 files (CHANGELOG.md 1, ALL_SPRINTS_MASTER_PLAN.md 1,
  DECISION_REGISTER.md 4, ADR-0051 1, SPRINT_85_PLAN.md 1, SPRINT_86_BACKLOG_SLATE.md 1, SPRINT_86_PLAN.md 7, the two
  scripts 7, `test_android_helpers.py` 6, `test_no_runs_of_missing_scripts.py` 1). Not done.
- **F67a**: `docs/IOS_SETUP.md` "Results" (:120-126) is unfilled for Parts A-D. Enrollment `R6QG2A9SHS` approval is
  Harold's statement ("I believe I am all set"), not yet read from the Membership page. Card #509 is open.
- **F374**: `_buildAppPasswordInstructions` (`account_setup_screen.dart:1316`) pins the panel to
  `Colors.orange.shade50` (:1329) and pins the headings (`orange.shade900`, :1341, :1358), links (`blue.shade700`,
  :1477) and warning (`red.shade50` / `red.shade900`, :1401, :1416); the prerequisite and step text sets NO color
  (`_buildInstructionItem` :1500-1502, `_buildNumberedStep` :1536, the `Text.rich` at :1467), so it takes the theme's
  text color: light on cream in the dark theme. The app follows the system theme (`main.dart:708`). Both screenshots
  show the dark theme; by the code the light theme gives dark text on cream, so "unreadable in light mode" is
  **unverified** and is settled by T-1 measuring both themes. The F210 gate (`text_contrast_test.dart:428-735`)
  missed it: it reads a 12-line window below the surface, and the colorless `TextStyle`s are in helper methods about
  170 lines below. A coarse sweep of `lib/ui` (97 pinned-surface lines) found the helper shape at 5 other sites; all
  5 are helper calls placed after the panel closes (noise), so this panel is the one confirmed instance. Reusable:
  `contrastRatio` (`test/unit/ui/account_header_contrast_test.dart:64`). Not done.

## Architecture impact check (3.6.1)

- F371 changes the provider connect: `docs/ARCHITECTURE.md` F347 paragraph gets the greeting limit and
  `phase=greeting` on the provider path.
- F373 changes the Android build toolchain: `docs/ARCHITECTURE.md` build section (near :978) and
  `mobile-app/NEW_DEVELOPER_SETUP.md` name the new Gradle, AGP and Kotlin versions and the JDK if it changes.
- F369 deletes two scripts: ADR-0051's classification line gets a dated note naming the deletion.
- F370 adds a hook registration: CLAUDE.md task-clock paragraph and the gate docstring name it.
- F374 is a widget color change and a test-gate extension: no architecture change; `docs/ACCESSIBILITY_STANDARDS.md`
  section 4 names the helper-method shape beside the F197 and F210 shapes.
- No new ADR. No new platform exception (F349 is Windows-only by nature; no shared code changes).

## Tasks

### Task 0 -- Version bump 0.26.1+25 and its release notes (3.7.0b) (#591)

**Value**: This lets a tester tell the Sprint 87 build from the 0.26.0 store build.

**Requirements**:
- R-1: `pubspec.yaml` `version: 0.26.1+25` and `msix_config.msix_version: 0.26.1.0`.
- R-2: provisional `docs/store-assets/RELEASE_NOTES_0.26.1_windows.md` and `_play.md` (shape of the 0.26.0 files).
- R-3: "Last uploaded to Play" in `docs/STORE_VERSION_STATUS.md` moves to 0.26.0 (24) only if q18 reports the upload.

**Acceptance criteria**: AC-1: `version_consistency_test`, `dev_version_ahead_test`, `release_notes_test` pass.
**Tests to write**: none new; T-1 (AC-1) runs the three gates.
**Definition of Done**: default DoD.
**Model**: Haiku -- mechanical.
**Executed-by**: Opus 5.5 main session -- 3 min (task clock 2026-11-30 13:03 to 2026-11-30 13:05, 1 segment(s)); not Haiku as assigned: a three-line bump took less time in the main session than a sub-agent brief; version 0.26.1+25, STORE_VERSION_STATUS rows, provisional 0.26.1 notes; 3 gates 12/12
**Step-types**: DOCS
**Est-Effort**: 10-20m

### Task 1 -- F365: Trader status: record the declarations and gate EEA/UK distribution (Priority 22; DEADLINE 2027-02-01) (#592)

**Value**: This keeps the Play listing lawful under the non-trader choice and prevents an EEA or UK country from being
added without re-deciding trader status.

**Requirements**:
- R-1 (Harold, Play Console): open the trader declaration screen and the country list of every track (production,
  closed testing, internal); Claude records each verbatim in `docs/STORE_VERSION_STATUS.md` with the date. The last
  recorded list (US only) is from 0.14.1.
- R-2: write the missing Play country-change procedure in `docs/GOOGLE_PLAY_RELEASE_PROCESS.md`, and a pre-release
  check in `docs/STORE_RELEASE_PROCESS.md`: adding an EEA or UK country, a price, an in-app product or ads re-decides
  trader status first (register q11 = 1: non-trader because nothing is charged). Read Google's page answer/17594752 in
  the same turn and quote the non-trader condition.
- R-3 (iPhone and Windows parity): Apple requires a trader declaration in App Store Connect (Business > Agreements >
  Compliance) even without EU distribution (developer.apple.com help page, read 2026-11-30). After F67a Part A,
  Harold declares non-trader there; Claude records it and adds the step to `docs/IOS_SETUP.md`. Microsoft Partner
  Center: read Microsoft's own page; record the requirement, or "no equivalent found" with the pages read.

**Affected components / files**: `docs/GOOGLE_PLAY_RELEASE_PROCESS.md`, `docs/STORE_RELEASE_PROCESS.md`,
`docs/STORE_VERSION_STATUS.md`, `docs/IOS_SETUP.md`.

**Platform**: store consoles only; no app code. Windows, Android and iPhone apps unchanged.

**Dependencies / blockers**: Harold at the Play Console (R-1) and App Store Connect (R-3, after Task 10 Part A).

**Acceptance criteria**:
- AC-1: STORE_VERSION_STATUS.md holds the Play declaration and each track's country list, dated, as Harold read them.
- AC-2: both release docs carry the trader re-decision step (grep shows each).
- AC-3: the Apple declaration is recorded, and the Microsoft result is recorded with its source.

**Tests to write**: T-1 (AC-2) grep. No code.

**Definition of Done**: default DoD. Effort for test time (F361): +0.

**Model**: Haiku for R-2 docs; Opus main session for R-1 and R-3 (Harold's console, live).
**Executed-by**: Haiku sub-agent for R-2 docs; Opus 5.5 main session for R-1/R-3 (Harold's console readings) -- 21 min (task clock 2026-11-30 13:09 to 2026-12-02 00:17, 6 segment(s))
**Step-types**: DOCS
**Est-Effort**: 30-45m

### Task 2 -- F366: Android vitals memory check before February 2027 (Priority 42; DEADLINE before 2027-02-01) (#593)

**Value**: This finds a memory problem before Google's February 2027 memory thresholds start to affect the listing.

**Requirements**:
- R-1 (Harold, same Play Console sitting as Task 1): Android vitals > overview > "Memory", and the App bundle
  explorer. Claude records the 90th-percentile values per state and the optimization percentage, or "insufficient
  data", in `docs/STORE_VERSION_STATUS.md` with the date.
- R-2: read the threshold page (answer/17492799) in the same turn; if any value is within 20 percent of a threshold,
  open a backlog fix card (shared Dart, all platforms).
- R-3 (parity): Windows (Partner Center health reports) and iPhone (no App Store build yet) have no memory deadline;
  record "N/A -- no store memory requirement found" with the page read, or the requirement if one is found.

**Affected components / files**: `docs/STORE_VERSION_STATUS.md`; backlog card in `docs/ALL_SPRINTS_MASTER_PLAN.md`
only if R-2 fires.

**Platform**: Play Console only; a fix, if needed, is shared Dart and gets its own card.

**Dependencies / blockers**: Harold at the Play Console.

**Acceptance criteria**: AC-1: the values (or "insufficient data") and the threshold comparison are recorded, dated.
**Tests to write**: none (no code).
**Definition of Done**: default DoD. Effort for test time (F361): +0.
**Model**: Haiku for the record; Opus main session reads with Harold.
**Executed-by**: Opus 5.5 main session (Harold read the console; Claude recorded) -- 7 min (task clock 2026-12-01 10:10 to 2026-12-02 00:08, 4 segment(s))
**Step-types**: DOCS
**Est-Effort**: 20-30m

### Task 3 -- F373: Android build toolchain to Gradle 9.1.0, AGP 9.0.1 and Kotlin 2.3.20 (Priority 44) (#594)

**Value**: This prevents an Android build from failing on the Flutter release that drops the current versions,
which would block a Play release.

**Requirements**:
- R-1: re-read, in the same turn, Flutter's "Migrating Flutter Android projects to built-in Kotlin" (app developer
  page), "Migrating ... to Android Gradle Plugin 9.0.0", and the AGP 9.0 release notes (JDK requirement). Record the
  minimums and the JDK.
- R-2: upgrade exactly these three in one commit: Gradle wrapper `gradle-9.1.0-all.zip` (or the newest 9.x the
  pages require), AGP `9.0.1`, Kotlin `2.3.20` -- at least the versions the 0.26.0 build log names. No `pubspec`
  dependency changes; if a plugin needs a newer version to build, STOP and surface it (an unplanned dependency
  change is always-confirm).
- R-3: migrate to built-in Kotlin (remove `org.jetbrains.kotlin.android` from the plugins blocks, `kotlinOptions` to
  `kotlin { compilerOptions { ... } }`) in `android/app/build.gradle.kts`, `android/settings.gradle.kts` and
  `packages/spamfilter_device_state/android/`. If a third-party plugin cannot build with built-in Kotlin, fall back
  to `android.builtInKotlin=false` (and `android.newDsl=false` if needed) in `android/gradle.properties`, name the
  plugin, and open a backlog card to remove the flag (Flutter states the bridge is temporary).
- R-4: build with the scripts only: dev debug APK and prod release AAB through `build-with-secrets.py`; the release
  build log has no "will soon be dropped" line; run `scripts/run-integration-tests.py` on the emulator (F359 cases).
- R-5 (parity): Windows and iPhone builds do not use Gradle. Record that the 0.26.0 MSIX log had no toolchain
  warning, and run `ios.yml` (workflow_dispatch) on the branch once and grep its log for a "soon be dropped" or
  deprecation line; a hit becomes a backlog card.

**Affected components / files**: `android/gradle/wrapper/gradle-wrapper.properties:5`, `android/settings.gradle.kts:22-23`,
`android/app/build.gradle.kts`, `android/gradle.properties`, `packages/spamfilter_device_state/android/build.gradle*`,
`docs/ARCHITECTURE.md` (build section), `mobile-app/NEW_DEVELOPER_SETUP.md`.

**Existing behavior relied on**: the release build injects the OAuth client ID and signs with the upload key
through `-P` properties (`docs/ARCHITECTURE.md:978-981`, `build.gradle.kts:70` SEC-9 gate) -- verified at task start
that both still work after the upgrade (Task 4's script and `verify_aab.py`-style manifest check: versionName, no
`.dev`, OAuth scheme present).

**Old name search**: `8.11.1`, `2.2.20`, `gradle-8.14` -- hits recorded at completion.

**Platform**: Android build only; Windows and iPhone builds unchanged (R-5).

**Dependencies / blockers**: before Task 4 (the permission gate runs on the new bundle). Never at the same time as a
Windows build, and no build-input edits while any build runs.

**Acceptance criteria**:
- AC-1: the release AAB builds with no "soon be dropped" warning; the manifest check passes (versionName, no `.dev`,
  OAuth scheme present, targetSdk 36, AD_ID absent).
- AC-2: the dev debug APK installs on the emulator and the integration tests pass.
- AC-3: `flutter test` and `flutter analyze` unchanged (Dart is not touched).
- AC-4: `ios.yml` run on the branch is green and its warning grep is recorded.

**Tests to write**: T-1 (AC-1, AC-2) -- the build and emulator runs above; no new test file (Effort for test time:
+0 tests; one extra Android build, about 15 min).

**Definition of Done**: default DoD; CHANGELOG `chore` line.

**Model**: Sonnet -- *why not Haiku*: a Gradle major-version migration with plugin compatibility judgment and a
fallback decision.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Sonnet sub-agent (toolchain upgrade, bridges, builds, emulator tests); Opus 5.5 main session (review: comment fixes, policy tests, ios.yml AC-4, F377/F378) -- 1004 min (task clock 2026-11-30 18:21 to 2026-12-01 11:07, 2 segment(s))
**Step-types**: BUILD-TOOLCHAIN `[no-history]` (no taxonomy row: Gradle/AGP/Kotlin build config), DOCS
**Est-Effort**: 90-180m [estimate unverified]

_**Risk & rollback**_: risk: a plugin or the local Kotlin plugin does not build under AGP 9, or the signing or OAuth
injection breaks silently. Mitigation: R-3 fallback flags and the AC-1 manifest check. Rollback: revert the one
toolchain commit; the 0.26.0 bundle in `dist/` stays the shippable artifact.

### Task 4 -- F367: Fail the bundle check on a Play-restricted permission (Priority 44) (#595)

**Value**: This prevents a plugin upgrade from adding a Play-restricted permission that ships with no declaration.

**Requirements**:
- R-1: extend `mobile-app/scripts/verify-aab-play-requirements.py` to FAIL when the bundle requests a permission on
  the restricted list: ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, ACCESS_BACKGROUND_LOCATION, ACCESS_LOCAL_NETWORK,
  READ_CONTACTS, WRITE_CONTACTS, MANAGE_CONTACTS (verify the name exists), the SMS and call-log groups (exact names
  copied from Google's "Use of SMS or Call Log permission groups" page, read in the same turn), MANAGE_EXTERNAL_STORAGE,
  READ_MEDIA_IMAGES, READ_MEDIA_VIDEO, QUERY_ALL_PACKAGES, USE_EXACT_ALARM, SCHEDULE_EXACT_ALARM. Each list entry
  cites its Google page.
- R-2: an accessibility service is a `<service>` with `android.permission.BIND_ACCESSIBILITY_SERVICE`, not a
  `uses-permission`: the reader also collects service `permission` attributes and fails on that one. Check on Google's
  pages whether a `NotificationListenerService` (present, `AndroidManifest.xml:177`) needs a Play declaration; record
  the answer with its source (add it to the list only if it does, after asking Harold, since today's bundle has it).
- R-3: the check names each restricted permission found; the existing AD_ID and "INTERNET not found = list not read"
  rules stay.
- R-4 (parity, register q20 = 1, Harold 2026-11-30): add `test/policy/platform_permissions_test.dart`: the MSIX `capabilities`
  in `pubspec.yaml` equal the allowed set (today's three), and the iOS `Info.plist` holds no `NS*UsageDescription` key
  outside an allowed set (today empty), so a new Windows capability or iPhone permission fails the suite.

**Affected components / files**: `mobile-app/scripts/verify-aab-play-requirements.py` (reader :146-164, check
:192-211, self-test :307-315); `docs/GOOGLE_PLAY_RELEASE_PROCESS.md` Step 4 text; with q20 = 1 the new policy test.

**Existing code reused**: `get_manifest_facts` and the in-script crafted-manifest cases (`build_manifest`, :259) --
the new checks CALL them; no second manifest reader.

**Signal fires on**: Fires when the bundle requests a listed permission or declares an accessibility service; on the
kept 0.26.0+24 bundle it fires on 0 of 9 permissions (list in 3.2.2.1). Inputs that mean "could not check": a
permission list that does not include INTERNET (existing rule: FAIL "the permission list was not read"), and a
manifest that does not parse (FAIL, never pass).

**Platform**: the bundle check is Android-only by necessity (it reads the Android manifest). Windows and iPhone
equivalents: R-4 (q20).

**Dependencies / blockers**: after Task 3 (run the check on the new bundle).

**Acceptance criteria**:
- AC-1: a crafted manifest with each listed permission FAILS, naming it; one with a BIND_ACCESSIBILITY_SERVICE
  service FAILS.
- AC-2: the 0.26.0+24 bundle and the Task 3 bundle PASS.
- AC-3 (q20 = 1): the policy test fails when a capability or usage key is added (mutation-checked).

**Tests to write**:
- T-1 (AC-1) -- in-script cases at :307-315, one per list group plus the service case.
- T-2 (AC-2) -- run the script on both bundles.
- T-3 (AC-3) -- TEST-UNIT `test/policy/platform_permissions_test.dart`.

**Definition of Done**: default DoD; mutation-checked (remove one list entry: its case must fail).
- Empty-input case: the in-script case with NO permissions read (`crafted NO permissions read fails`, :312) still
  fails, and a new case with an empty service list does not pass the accessibility check vacuously.

**Model**: Haiku -- *the script extension and test are mechanical once the list is copied from Google's pages*.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Haiku sub-agent (restricted list, reader, self-test, policy test, mutations); Opus 5.5 main session (review: service reader fix, AC-2 on both bundles) -- 929 min (task clock 2026-11-30 18:24 to 2026-12-01 09:52, 3 segment(s)); review fixed a reader that read <service> at the manifest root (real bundles hold it in <application>)
**Step-types**: HOOK (script gate), TEST-UNIT
**Est-Effort**: 60-90m (q20 = 1)

### Task 5 -- F371: Time limit on the IMAP server greeting for AOL, Gmail (IMAP), Yahoo and iCloud (Priority 46) (#596)

**Value**: This ends the silent wait when a mail server accepts the connection and never greets, so the scan fails
fast with a reason instead of hanging on that account.

**Requirements**:
- R-1: on the provider path (`generic_imap_adapter.dart:431`), build a `GreetingAwareImapClient` instead of a plain
  `ImapClient` (same constructor arguments), keep `connectToServer` (the Sprint 86 split into `Socket.connect` +
  `SecureSocket.secure` hung 3-8 integration tests), and bound the greeting with `greetingReceived.timeout(limit)`.
- R-2: the limit is 20 s (the connect default), injectable for tests (a `@visibleForTesting` parameter or static),
  so tests do not wait 20 s.
- R-3: a greeting timeout throws `TimeoutException`; a close during the greeting throws the existing
  `SocketException('IMAP connection closed before the greeting')`. Both reach the existing mapping at
  `generic_imap_adapter.dart:276` unchanged in type, so the user sees the same connect-failure text as a connect
  timeout.
- R-4: the F347 diagnostic line gets `phase=greeting` on the provider path (`ImapConnectDiagnostics.traceConnect`
  already knows a `greeting` phase on the STARTTLS path).
- R-5: on timeout, the abandoned socket is closed (`client.disconnect()` or the socket destroyed); a test proves no
  open socket remains.
- R-6: re-read enough_mail 2.1.7 `client_base.dart` and `imap_client.dart` in the pub cache at the version
  `pubspec.lock` resolves, in the same turn, before editing; cite file:line in the commit.

**Affected components / files**: `lib/adapters/email_providers/generic_imap_adapter.dart` (:431-456, the L8 comment at
:446-451 rewritten); `lib/core/security/imap_connect_diagnostics.dart` (provider `phase`); tests beside
`generic_imap_adapter` and `imap_connect_diagnostics_test.dart`; `docs/ARCHITECTURE.md` F347 paragraph.

**Existing code reused**: `GreetingAwareImapClient` (`imap_certificate_trust.dart:251`) -- the adapter CALLS it; its
`greetingReceived` already completes with an error on a close (:274-279). No copy of its completer logic.

**Existing behavior relied on**: the Custom IMAP path already bounds the greeting (`imap_certificate_trust.dart:430-431`);
`connectToServer` returns the library's greeting future and never completes it on a close (`client_base.dart:117-121`,
`imap_client.dart:331-336`) -- verified 2026-11-25 (register q17) and re-read at R-6.

**Callers of any guard being changed**: every AOL, Gmail-IMAP, Yahoo and iCloud connect, foreground and background,
goes through this connect; a healthy server greets in well under 20 s, so their behavior is unchanged except that a
stall now ends.
- Tooling that launches or kills the same executable: N/A (no process change).
- Catches between any NEW throw and the code meant to handle it: `generic_imap_adapter.dart:276` (`SocketException ||
  TimeoutException` mapped as a connect failure); the scanner's per-account handling above it -- listed with file:line
  at completion, and each confirmed to treat the greeting timeout like a connect timeout (not swallowed as an empty
  folder, the Sprint 73 class).

**User-reachable control**: N/A (no new control). **Observable behavior -- before / after**: BEFORE: a scan waits on an
account whose server never greets, with no message, until the scan's own limits end it. AFTER: after 20 s that
account fails with the same connect-failure message a connect timeout shows, and the scan continues.

**Platform**: shared Dart, the same on Windows, Android and iPhone; no exception.

**Non-functional requirements**:
- Diagnostic line: reaches the file at process exit the same way as the F347 line (the Sprint 86 M-2 flush, which the
  background worker already runs); with the log off: not computed (traceConnect reports after the rethrow and does
  nothing with the log off, Sprint 86 C6-1); a failed read inside it: `network=unknown`, as today.
- No email address or host secret in the line (`scripts/check-log-redaction.py`).

**Dependencies / blockers**: none.

**Acceptance criteria**:
- AC-1: a local server that completes the TLS handshake and then stays silent ends in `TimeoutException` within the
  injected limit, with a `phase=greeting` line (proves the greeting branch, not `tcp+tls`).
- AC-2: a server that completes TLS and closes before greeting ends in the `SocketException` above at once.
- AC-3: a server that greets connects normally (no regression).
- AC-4: after AC-1, no socket stays open.

**Tests to write**:
- T-1..T-4 (AC-1..AC-4) -- TEST-INTEGRATION-style unit tests with a local TLS test server (self-signed, trusted in the
  test) in `test/adapters/generic_imap_greeting_timeout_test.dart`.

**Definition of Done**: default DoD; mutation-checked (remove the `.timeout`: T-1 must fail; skip the socket close:
T-4 must fail); `ios.yml` run on the branch green (shared Dart on iPhone).

**Model**: Sonnet -- *why not Haiku*: the connect path every provider account uses, with a TLS test server.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Sonnet sub-agent (greeting limit, tests, mutation); Opus 5.5 main session (review, IMAP test set, iOS CI run 46509590294 green) -- 57 min (task clock 2026-11-30 13:07 to 2026-11-30 17:00, 1 segment(s))
**Step-types**: IMAP, TEST-UNIT
**Est-Effort**: 60-90m

### Task 6 -- F349: Windows Task Scheduler tests time out on the dev machine (Priority 44) (#597)

**Value**: This makes the local full suite pass with no standing exception, so a red run means a real defect.

**Requirements**:
- R-1 (audit first): re-time a missing-task `Get-ScheduledTask` with and without a PowerShell start; record both.
- R-2: time-box the cause hunt at 30 min (Task Scheduler service state, the event log, a COM query compared with the
  cmdlet). Record the cause, or "cause unknown" plus what would settle it.
- R-3: the three "task does not exist" tests (`windows_task_scheduler_service_test.dart:108`, :121, :134) test LOGIC
  (a missing task gives `exists=false`, `null`, `false`), so they run against a new `@visibleForTesting` runner seam
  around `_executePowerShellScript` (`windows_task_scheduler_service.dart:510-517`) that returns a "not found"
  result, and they no longer delete or query real tasks.
- R-4: the `powershell_script_generator_test` "real New-ScheduledTaskTrigger" test stays REAL (it proves the
  PowerShell behavior); give it a timeout sized from the R-1 measurement, with the measurement and date in a comment.
- R-5: no test touches the real per-account DEV tasks (checked: their names, before and after the run).

**Affected components / files**: `lib/core/services/windows_task_scheduler_service.dart` (seam);
`test/unit/services/windows_task_scheduler_service_test.dart`; `test/.../powershell_script_generator_test.dart`.

**Existing abstraction checked**: `slotReader` (:242) is the only seam in the service; the new runner seam follows
its shape (`@visibleForTesting static ... Function`, production default unchanged).

**Callers of any guard being changed**: `_executePowerShellScript` has five callers (:140, :181, :271, :308, :490);
the seam's default is the current `Process.run`, so none changes behavior.

**Platform**: Windows-only by nature (Task Scheduler); no Android or iPhone code; shared Dart unchanged.

**Dependencies / blockers**: none.

**Acceptance criteria**:
- AC-1: the full suite (`--concurrency=4`) on the dev machine has 0 failures in these files, three runs in a row.
- AC-2: the three logic tests run in under 1 s each and call no real PowerShell (the seam records the calls).
- AC-3: the real-trigger test passes with its measured timeout.

**Tests to write**: T-1 (AC-2) -- the rewritten three tests; T-2 (AC-1, AC-3) -- the full-suite runs.

**Definition of Done**: default DoD; mutation-checked (make the seam return "found": the three tests must fail).
Effort for test time: about -60 to -90 s off the local full suite (three real PowerShell queries removed); +0 in CI.

**Model**: Sonnet -- *why not Haiku*: a cause-unknown slowness and a new seam in a service with five callers.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Sonnet sub-agent (powerShellRunner seam, fake-runner tests); Opus 5.5 main session (AC-1 suite runs) -- 310 min (task clock 2026-11-30 13:07 to 2026-11-30 18:16, 3 segment(s)); agent segment stayed open until finish (lost write, agent_id null; F370 fixed the cause); minutes include that idle span
**Step-types**: TEST-UNIT, SVC-EDIT
**Est-Effort**: 60-90m

### Task 7 -- F372: Hook test cases that read the live repo instead of a fixture (Priority 46) (#598)

**Value**: This makes the hook suite give the same result whatever the sprint state, so a red hook run is a real
regression.

**Requirements**:
- R-1: point the 15 cases listed in 3.2.2.1 at fixtures under `test-cases/fixtures/` that hold the plan and
  `sprint_status.json` shape each case needs (one fixture per distinct state, shared where the state is the same).
- R-2: add a runner check in `run-test-cases.py`: a case for a hook that reads repo state from `cwd`
  (sprint-auto-advance, verify-closeout-complete, require-sprint-cards, task-clock-gate; the list lives in the runner)
  FAILS when its `cwd` is not under `test-cases/fixtures/` and is not a runner placeholder. The command-text guards
  (heredoc, staging, stash; 0 `cwd` reads) are exempt by name.
- R-3: before the change, capture the 5 cases that failed on 2026-11-29 by running the suite with a task open (the
  live state then); record the names.

**Affected components / files**: `.claude/hooks/test-cases/*.json` (15), `.claude/hooks/test-cases/fixtures/`,
`.claude/hooks/run-test-cases.py`, `.claude/hooks/tests/test_run_test_cases.py`.

**Existing abstraction checked**: the runner's placeholders (`{{REPO_*}}`, `{{LOCK_*}}`, :35-38) and its fixture rule
(:33); the new check extends that rule rather than adding a second mechanism.

**Platform**: development tooling only; no app code.

**Dependencies / blockers**: before Task 8 (same folder).

**Acceptance criteria**:
- AC-1: `python .claude/hooks/run-test-cases.py` passes with a task open AND with none open (both states run).
- AC-2: a case for a state-reading hook with `cwd` at the repo root FAILS the runner, naming the case.

**Tests to write**: T-1 (AC-2) -- in `test_run_test_cases.py`; T-2 (AC-1) -- the two runs.

**Definition of Done**: default DoD; hook suite run after the change (CLAUDE.md rule).
- Empty-input case: a case file with no `cwd` key for a state-reading hook FAILS the new check (it would otherwise
  run in the runner's working directory, the live repo).

**Model**: Sonnet -- *why not Haiku*: deciding which hooks read repo state and building fixtures for each state.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Sonnet sub-agent (fixtures, runner check, tests); Opus 5.5 main session (review, suite runs) -- 82 min (task clock 2026-11-30 13:07 to 2026-11-30 15:17, 2 segment(s))
**Step-types**: HOOK, TEST-UNIT
**Est-Effort**: 45-75m

### Task 8 -- F370: Task clock robustness: ledger write race and failed Agent launches (Priority 46) (#599)

**Value**: This keeps task minutes true when agents launch together or a launch fails.

**Requirements**:
- R-1: stress test first: 20 processes append segments to one ledger at once through `.claude/hooks/lib/task_clock.py`;
  record segments written vs expected. Add a lock file around the read-modify-write ONLY if a segment is lost.
- R-2: register `PostToolUseFailure` for the Agent tool in `.claude/settings.json` (re-read the event's input fields on
  code.claude.com/docs/en/hooks in the same turn) and close the pending segment, so a failed launch stops counting.
- R-3: a permission DENIAL fires neither PostToolUse nor PostToolUseFailure (docs); name that known gap in the gate
  docstring.

**Affected components / files**: `.claude/hooks/task-clock-gate.py`, `.claude/hooks/lib/task_clock.py`,
`.claude/settings.json`, `.claude/hooks/tests/test_task_clock.py`, `.claude/hooks/test-cases/` (failure-event cases),
CLAUDE.md task-clock paragraph.

**Existing abstraction checked**: the gate's PostToolUse and SubagentStop handlers (`settings.json:67-84`); the failure
handler reuses their segment-close function.

**Platform**: development tooling only; no app code.

**Dependencies / blockers**: after Task 7. The `.claude/settings.json` edit is shared tooling inside the plan.

**Acceptance criteria**:
- AC-1: the stress test reports 20 of 20 segments (with the lock if R-1 found a loss).
- AC-2: a PostToolUseFailure payload for an Agent closes its pending segment (hook case).

**Tests to write**: T-1 (AC-1) -- `test_task_clock.py` stress test; T-2 (AC-2) -- hook case under `test-cases/`.

**Definition of Done**: default DoD; hook suite run.
- Empty-input case: a PostToolUseFailure payload with no `tool_name` or no matching pending segment changes nothing
  and exits 0 (never closes another task's segment).

**Model**: Sonnet -- *why not Haiku*: concurrency and a new hook event.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Sonnet sub-agent (lock, failure event, tests, investigation); Opus 5.5 main session (review) -- 52 min (task clock 2026-11-30 15:45 to 2026-11-30 16:40, 2 segment(s))
**Step-types**: HOOK, TEST-UNIT
**Est-Effort**: 60-90m

### Task 9 -- F369: Retire `setup-android-oauth.py` and `export-tokens-for-android.py` (Priority 46) (#600)

**Value**: This removes two scripts whose premise is false (the app stores tokens in a DPAPI file, not Credential
Manager; register q13) so no one follows them.

**Requirements**:
- R-1: delete both scripts and their tests (`SetupOauthTests` :382, `ExportTokensTests` :490 in
  `scripts/tests/test_android_helpers.py`).
- R-2: update every live reference (30 hits in 11 files, 3.2.2.1); historical sprint docs and the register are kept
  as records; ADR-0051 gets a dated note naming the deletion.
- R-3: move any still-true printed guidance to `docs/OAUTH_SETUP.md`.
- R-4: keep the shared key constants in `android_support.py` and the Sprint 86 Task 12 test that every Gmail key in the
  secrets templates is read by `lib/`.

**Old name search**: `setup-android-oauth`, `export-tokens-for-android`, `setup_android_oauth`, `export_tokens_for_android`
-- hits at completion (2026-11-30): `scripts/tests/test_android_helpers.py` updated (header and docstring name the
deletion); `docs/adr/0051-python-for-deterministic-tooling.md` updated (dated F369 note);
`scripts/tests/test_no_runs_of_missing_scripts.py:3` kept because it records the F335 defect; `docs/DECISION_REGISTER.md`
q13 kept because it is the decision record; `docs/sprints/SPRINT_85_PLAN.md`, `SPRINT_86_PLAN.md`,
`SPRINT_86_BACKLOG_SLATE.md` and this plan kept because they are sprint records; `docs/ALL_SPRINTS_MASTER_PLAN.md`
F369 entry kept until close-out prunes shipped cards; `CHANGELOG.md` kept because it is a history entry.

**Platform**: development scripts only; no app code.

**Dependencies / blockers**: none.

**Acceptance criteria**:
- AC-1: the old-name grep shows only historical records (sprint docs, register, CHANGELOG history) and the ADR note.
- AC-2: `test_no_runs_of_missing_scripts.py` and the remaining `test_android_helpers.py` tests pass.

**Tests to write**: T-1 (AC-2) -- run both test files.

**Definition of Done**: default DoD.
**Model**: Haiku -- grep and delete.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Haiku sub-agent -- 33 min (task clock 2026-11-30 13:25 to 2026-11-30 14:01, 1 segment(s)); two scripts and their tests deleted; ADR-0051 dated note; Playground guidance moved to OAUTH_SETUP.md; old-name hits left only in historical records; tests 69 passed 1 skipped, missing-scripts gate 6/6 with the deletion staged
**Step-types**: DOCS
**Est-Effort**: 20-40m

### Task 10 -- F67a: iOS prerequisites remainder: enrollment confirmed, iOS OAuth client, API key, secrets (Priority 2) (#509)

**Value**: This gives the iPhone build the Apple and Google identities it needs to be signed and to sign in to Gmail.

**Requirements** (Harold performs each console step; Claude records results and never sees a secret value):
- R-1 (Part A steps 5-6): Harold opens developer.apple.com/account > Membership details and reads: status, the
  approval date, the seller name shown, and the Team ID. Claude records them in `docs/IOS_SETUP.md` "Results" (the
  Team ID is an identifier, not a secret) and settles whether `LC644S5URF` is the Team ID.
- R-2 (Part B): iOS OAuth client in Google Cloud Console, bundle ID `com.myemailspamfilter`; record the date and the
  restricted-scope status shown.
- R-3 (Part C): App Store Connect API key, name `GitHub iOS build`, role App Manager; record the date and role. The
  `.p8` file is saved outside the repo.
- R-4 (Part D): the six GitHub secrets; Claude verifies with `gh secret list` (names and dates only).
- R-5: Apple trader declaration (Task 1 R-3) in the same App Store Connect sitting.
- R-6: the walkthrough text for each part is re-presented in full in the message that asks Harold to do it.

**Affected components / files**: `docs/IOS_SETUP.md` (Results), `docs/ALL_SPRINTS_MASTER_PLAN.md` (F67a status).

**Platform**: iPhone prerequisites. Windows and Android unchanged (the Google Cloud project is shared, so the
consent screen and its Test users are the same on all three, ADR-0029).

**Dependencies / blockers**: Harold at Apple, Google Cloud and App Store Connect. If R-1 shows the enrollment is NOT
approved, the task stops on stopping criterion 2 and the rest moves on.

**Acceptance criteria**:
- AC-1: IOS_SETUP.md "Results" Parts A-D filled with dates, no secret value written.
- AC-2: `gh secret list` shows the six names.

**Tests to write**: none (console work). F304 (not selected, q19) is what proves the secrets work.

**Definition of Done**: default DoD; card #509 closed by the PR.
**Model**: Opus main session -- *why not Haiku*: live console work with Harold, every result an external-state claim.
**Executed-by**: Opus 5.5 main session (Harold at Apple, Google Cloud, App Store Connect, GitHub; Claude recorded) -- 3 min (task clock 2026-12-01 22:55 to 2026-12-02 00:36, 5 segment(s))
**Step-types**: DOCS

**Execution notes**:
- 2026-12-01 22:55, R-1 DONE from Harold's two screenshots: enrollment approved (Free Apps Agreement Active from
  Nov 24, 2026; renewal Nov 24, 2027), Individual, **Team ID `8Z9UL4G525`**; `LC644S5URF` is not the Team ID.
  Recorded in IOS_SETUP.md "Results" Part A (no address or phone written). The enrollment is approved, so stopping
  criterion 2 does not apply; R-2 to R-5 continue.
- Found on the Business page: an updated Apple Developer Program License Agreement waits for the Account Holder.
  Apple's banner says it blocks updating apps and submitting new apps; whether it also blocks a TestFlight upload is
  unverified -- accepting it before Task 12 removes the question. The EU trader status (R-5) is not yet declared.
- 2026-12-01 23:09, from Harold's screenshots: the updated agreement is accepted (Free Apps Agreement Active from
  Dec 1, 2026, no "New Agreement Available"); R-5 DONE: Digital Services Act compliance Active, 27 countries, Dec 1,
  2026 (recorded in STORE_VERSION_STATUS.md). R-2 DONE except the restricted-scope status: iOS client created
  22:59 with the right bundle ID and Team ID (IOS_SETUP.md Part B).
**Est-Effort**: 45-90m plus Harold's console time

### Task 11 -- F374: Gmail App Password help panel is unreadable in the dark theme (Priority 46) (#601)

**Value**: This makes the App Password steps readable in both themes, so a Gmail (IMAP) user can follow them.

**Requirements**:
- R-1: in `_buildAppPasswordInstructions` (`account_setup_screen.dart:1316`) make every color theme-derived: the
  panel surface (`colorScheme.surfaceContainerHighest`, the F210 precedent), the two headings, the link text
  (`colorScheme.primary`), and the warning box (`colorScheme.errorContainer` / `onErrorContainer`). The body text
  keeps inheriting `onSurface`. ~~The numbered circles (`orange.shade700` with white, pinned on both halves) stay.~~
  **Corrected 2026-11-30 (execution):** the circles were measured at 2.70:1 (white on `orange.shade700`), which fails
  AC-1; a pinned pair is not safe by being pinned. They now use `colorScheme.primary` / `onPrimary` (6.44:1 to
  7.74:1 in the four themes measured). The leading help icon stays orange (an icon, not text). Mutant M7 (circle back
  to orange) is KILLED by T-1.
- R-2: the same theme-derived colors in `_buildInstructionItem`, `_buildNumberedStep` and
  `_buildNumberedStepWithLink` where they set a color.
- R-3: move `contrastRatio` (`test/unit/ui/account_header_contrast_test.dart:64`) to a shared test helper
  (`test/helpers/contrast.dart`); both tests call it.
- R-4 (prevention, extends the connected gate): the F210 group in `text_contrast_test.dart` also follows same-file
  `_build*(` calls made INSIDE the pinned surface's bracket span (not a line window) and checks each called method's
  `TextStyle`s with the existing `textStyleDeclaresColour`.
- R-5: `docs/ACCESSIBILITY_STANDARDS.md` section 4 names the helper-method shape.

**Affected components / files**: `lib/ui/screens/account_setup_screen.dart` (:1316-1542);
`test/policy/text_contrast_test.dart` (F210 group); `test/unit/ui/account_header_contrast_test.dart` (calls the
helper); new `test/helpers/contrast.dart`; new `test/ui/screens/app_password_help_contrast_test.dart`;
`docs/ACCESSIBILITY_STANDARDS.md`; `CHANGELOG.md`.

**Existing abstraction checked**: the F210 gate group (`text_contrast_test.dart:428`) -- extended, not copied.
**Existing code reused**: `contrastRatio` -- moved and CALLED by both tests; `textStyleDeclaresColour` -- called by
the gate extension.
**Existing behavior relied on**: the app follows the system theme on all three platforms -- verified at
`main.dart:708` (`ThemeMode.system`).

**User-reachable control**: N/A (no new control).
**Signal fires on**: the extended gate fires on 1 of 97 pinned-surface lines in `lib/ui` before the fix (this panel;
coarse sweep 2026-11-30); 0 after. Inputs that mean "could not check": a helper defined in another file, or called
through a variable -- the gate does not follow those and says so in its doc comment.
**Observable behavior -- before / after**: BEFORE: with the phone in dark mode, the expanded "How to create a Gmail
App Password" panel shows light gray steps on a cream panel. AFTER: the panel follows the theme (dark panel with light
text in dark mode, light panel with dark text in light mode); every text line meets 4.5:1.

**Platform**: shared Dart, the same on Windows, Android and iPhone; no exception.

**Non-functional requirements**:
- Accessibility: WCAG 2.1 AA 4.5:1 for all text in the panel, both themes (ADR-0037).

**Dependencies / blockers**: none.

**Acceptance criteria**:
- AC-1: rendered in `ThemeData.dark()` and `ThemeData.light()`, every `Text` in the expanded panel measures at
  least 4.5:1 against the panel surface (the link and warning against their own backgrounds).
- AC-2: the extended F210 gate fails on the pre-fix panel and passes after.
- AC-3: the light-theme measurement before the fix is recorded (settles the "unreadable in light mode" report).

**Tests to write**:
- T-1 (AC-1, AC-3) -- TEST-WIDGET in `test/ui/screens/app_password_help_contrast_test.dart`: pumps the panel
  expanded in both themes, reads each `RenderParagraph`'s resolved color and the panel color, calls `contrastRatio`.
- T-2 (AC-2) -- self-check cases in the F210 group: a surface whose bracket calls a same-file helper with a
  colorless style (flags), with a colored style (passes), and a helper called after the surface closes (passes).

**Definition of Done**: default DoD; T-1 mutation-checked (restore `orange.shade50`: dark-theme case fails); the
extended gate mutation-checked the same way; Windows build viewed in dark mode at 5.1.5.
- Empty-input case: `helper call with no matching definition in the file` (the gate reports it as not followed, never
  as a pass on a found helper).

**Model**: Sonnet -- *why not Haiku*: the gate extension edits bracket-walk heuristics that had three review
regressions in F210.
**Delegation checklist included in the sub-agent prompt**: yes
**Executed-by**: Sonnet sub-agent (panel, gate, tests); Opus 5.5 main session (step circles, 10 min) -- 108 min (task clock 2026-11-30 13:08 to 2026-11-30 15:04, 2 segment(s))
**Step-types**: UI-WIDGET, TEST-POLICY
**Est-Effort**: 60-90m

### Task 12 -- F304: iPhone signed build and first TestFlight upload (Priority 4) (#510)

**Value**: This puts a signed build of the app on Harold's iPhone, which every later iPhone card needs.

**Requirements**:
- R-1: after Task 10 Part D, start `gh workflow run ios.yml --ref feature/20261129_Sprint_87 -f testflight=true`
  (the `ios-testflight` job, written in Sprint 82). The workflow runs by hand only from the default branch
  (`ios.yml` header, verified 2026-10-23); if it is not on `develop` in its current form, compare and record.
- R-2: signing setup is discovery, time-boxed at 120m from the first run. Each failed run's error is read from the
  log and fixed in `ios.yml` or the Xcode project; no secret is printed.
- R-3: Harold adds himself as an internal tester in App Store Connect > TestFlight and installs the build.
- R-4: `docs/IOS_SETUP.md` records the run id, build number and date.

**Affected components / files**: `.github/workflows/ios.yml`; possibly `mobile-app/ios/Runner.xcodeproj` signing
settings; `docs/IOS_SETUP.md`.
**Existing code reused**: the `ios-testflight` job -- run as written first; changed only where a run fails.
**Platform**: iPhone build tooling. Windows and Android unchanged.
**Dependencies / blockers**: Task 10 (enrollment, API key, six secrets). If the enrollment is not approved, stopping
criterion 2.
**Acceptance criteria**:
- AC-1: one `ios-testflight` run green, with the upload step reporting success.
- AC-2: the build shows in TestFlight and installs on Harold's iPhone.
**Tests to write**: none (the workflow run is the test); `flutter_version_sync_test` stays green if `ios.yml` changes.
**Definition of Done**: default DoD; card #510 closed by the PR.
**Model**: Opus main session -- *why not Sonnet*: discovery against live Apple signing with Harold at the console.
**Executed-by**: Opus 5.5 main session -- 131 min (task clock 2026-12-02 00:37 to 2026-12-12 12:37, 8 segment(s))
**Step-types**: BUILD-TOOLCHAIN [no-history]
**Est-Effort**: 90-180m plus a 120m time-boxed signing setup

### Task 13 -- F67b remainder: iPhone device check from the first TestFlight build (Priority 6) (#523)

**Value**: This shows the app works on a real iPhone the same way it does on Windows and Android (ADR-0042, ADR-0050).

**Requirements**:
- R-1: Harold runs on his iPhone (iOS 27.1): smoke test (app opens, Accounts screen), an IMAP scan of one account
  (read-only), Gmail sign-in, rules list, Review No Rule Items, Scan History, export to Files, and the notification
  permission prompt.
- R-2: each step is recorded PASS or FAIL with evidence (screenshot) and a disposition; a FAIL is a backlog card
  with the iPhone platform, unless it is a stopping-criterion 4 defect.
- R-3: settles the three ADR-0050 UNVERIFIED items: custom-scheme browser fallback, Files app visibility,
  `drawsUnderSystemBars`.
- R-4: the step list is re-presented in full in the message that asks Harold to run it; it is part of Manual
  Validation (MV-4).

**Affected components / files**: `docs/sprints/SPRINT_87_PLAN.md` (MV results); ADR-0050 (UNVERIFIED items
settled, dated note).
**Platform**: iPhone. Windows and Android are the reference behavior.
**Dependencies / blockers**: Task 12 (a TestFlight build). If Task 12 ends its time box without a build, this task
stops on stopping criterion 2 and is reported at Manual Validation.
**Acceptance criteria**:
- AC-1: every R-1 step has PASS or FAIL with evidence and a disposition.
- AC-2: the three ADR-0050 items each read verified or failed, with the date.
**Tests to write**: none (device check).
**Definition of Done**: default DoD; card #523 closed by the PR if every step has a disposition.
**Model**: Opus main session -- *why not Sonnet*: reading Harold's device evidence; every result is an
external-state claim.
**Executed-by**: Opus 5.5 main session -- 1 min (task clock 2026-12-12 12:36 to 2026-12-12 12:37, 1 segment(s))
**Step-types**: MANUAL-VALIDATION
**Est-Effort**: 30-60m plus Harold's device time

### Task 14 -- Phase 5 fixes: 5.1.2 self-review and 5.1.9 rehearsal findings (no card)

**Value**: This fixes what the Phase 5 checks find before Harold validates.
**Requirements**: each 5.1.2 or 5.1.9 finding fixed under the 7.7.1 rule (prevention first, sibling grep), or
asked as a numbered question at handover when decision-class or 4+ code files / 600+ lines.
**Acceptance criteria**: AC-1: the 5.1.2 and 5.1.9 evidence lines name every finding and its fix commit.
**Model**: Opus 5.5 main session -- *why not Sonnet*: the fixes follow the main session's own review.
**Executed-by**: Opus 5.5 main session (5.1.2 finding: CHANGELOG class 7 narrowing) -- 46 min (task clock 2026-12-01 11:32 to 2026-12-01 12:17, 1 segment(s))
**Step-types**: DOCS, FIX
**Est-Effort**: 15-60m [estimate unverified]

### Task 15 -- Manual Validation fixes: setup dialog step text and provider page scroll bar (no card)

**Value**: Harold's MV-5 feedback (2026-12-09): the numbered setup steps in every provider's Setup dialog are hard
to read in dark mode, and the Choose Your Email Provider page has no visible scroll bar on Windows.
**Requirements**: R-1: the step text in `_SetupInstructionsDialogState._buildStep` uses the theme's on-surface
color (white in dark mode, as the text above and below), not the fixed `Colors.grey[700]`. R-2: the provider page
shows an always-visible scroll bar, mirroring the existing Help screen pattern (`help_screen.dart`,
`Scrollbar(thumbVisibility: true)` with a shared `ScrollController`).
**Acceptance criteria**: AC-1: a widget test opens a Setup dialog in the dark theme and asserts the step text color
equals `colorScheme.onSurface`. AC-2: a widget test finds a `Scrollbar` with `thumbVisibility: true` on the
provider page. AC-3: Harold sees both on the Windows DEV app (Setup dialog for AOL, Yahoo, iCloud, Gmail, Custom
IMAP; the provider page scroll bar).
**Model**: Opus 5.5 main session -- *why not Haiku*: a fix in the middle of Manual Validation, one file, done
in-line with Harold's feedback.
**Executed-by**: Opus 5.5 main session -- 29 min (task clock 2026-12-09 09:00 to 2026-12-12 12:37, 1 segment(s))
**Step-types**: FIX, TEST
**Est-Effort**: 15-45m [estimate unverified]

### Task 16 -- Manual Validation fix q23: store the account's platform when it is saved (no card)

**Value**: a new Gmail App Password (IMAP) account scans `[Gmail]/Spam` on its FIRST scan, and the Manual Scan
screen shows the folders the scan will use (MV-4 iPad finding, Harold q23 = 1, 2026-12-11).
**Requirements**: R-1: the `accounts` row (with `platform_id`) is written when an account is saved, and updated
when an existing account's sign-in is replaced with a different method (IMG_0051-0052: Google Sign-In replaced
the App Password account). R-2: the Manual Scan folder display reads the stored platform, not only the email
heuristic. R-3: grep every caller of `_ensureAccountRow`, `providerDefaultFolders` and the account-save path, and
record in this card what the change does to each (IMP-1). Existing abstraction checked first (`AccountStore`).
**Acceptance criteria**: AC-1: a test saves a `gmail-imap` account with a bare `@gmail.com` id and asserts
`getEffectiveFolders` returns `[Gmail]/Spam` before any scan. AC-2: a test asserts a replaced account's stored
platform is the new one. AC-3: the mutation of the save-time write turns AC-1 red. AC-4: Harold sees "Folders:
INBOX, [Gmail]/Spam, Unwanted" on the Manual Scan screen for a newly added Gmail (IMAP) account.
**Signal fires on**: N/A (no new signal).
**Callers and abstractions (R-3, done 2026-12-11)**: existing abstraction `AccountStore` (used only by two tests)
extended with `upsertPlatform` (update `platform_id` if the row exists, else insert; history columns kept).
Called from `account_setup_screen.dart` `_finishAccountAdded`, awaited before the scan screen opens. Every save
path ends there: App Password (:672), Google Sign-In (:772, which also covers its WebView and manual-token
fallbacks, reached only from `GmailOAuthScreen`), and Sign In Again (same screen, `signInAgainFor`). Unchanged:
`EmailScanProvider._ensureAccountRow` and the Windows worker's `_ensureAccountInDatabase` (both insert-if-missing;
they now find the row and do nothing); `refreshForReAdd` runs at the same time and touches only
`last_history_id` on this row. `providerDefaultFolders` has no caller in `lib/` (the Manual Scan "Folders:" line
reads `getEffectiveFolders`, `scan_progress_screen.dart:145`, :384), so R-2 needs no separate change. A failed
write is logged and not fatal; a wrong folder name then shows on Results as "Folder not found" (existing chip).
Not covered: an account-level folder override saved under the old sign-in method still wins (tier 2, by design).
Unverified: whether IMG_0052 ("Folder not found: [Gmail]/Spam", completed 16:41) came from the stored platform or
from such an override; the iPad database was not read.
Tests: `q23_platform_at_save_test.dart` (6 tests: the baseline bug, first-scan folders, replace, history kept,
wiring). Mutation KILLED: never inserts; never updates the platform; the save path does not await the write.
**Model**: Opus 5.5 main session -- *why not Sonnet*: a development-decision change (when the row is written)
made in the middle of Manual Validation, in-line with Harold's answer.
**Executed-by**: Opus 5.5 main session -- 12 min (task clock 2026-12-11 17:20 to 2026-12-11 17:32, 1 segment(s))
**Step-types**: FIX, TEST
**Est-Effort**: 30-60m [estimate unverified]

### Task 17 -- Manual Validation fix q24: show only the latest Results confirmation (no card)

**Value**: a burst of safe-sender or rule actions no longer leaves confirmations showing for minutes on later
screens (MV-4 iPad finding, Harold q24 = 1, 2026-12-11).
**Requirements**: R-1: `hideCurrentSnackBar()` before each Results action confirmation. R-2: correct the two
comments that say each confirmation REPLACES the current one (IMP-2 mechanism-comment class). R-3: sibling grep
of `showSnackBar` call sites that can fire in a burst, with the result recorded here.
**Acceptance criteria**: AC-1: a widget test fires two confirmations quickly and finds one SnackBar, showing the
second. AC-2: the mutation that removes the hide call turns AC-1 red.
**Sibling grep (R-3, done 2026-12-11)**: `results_display_screen.dart` has 7 `showSnackBar` sites. Routed through
the new `showLatestSnackBar` helper: the action outcome (`_showActionOutcome`) and the two per-item failure
messages (add safe sender, create block rule), which fire in the same bursts. Not changed: export failure (one
per export), Stop scan (already hides first), re-process summary (one per run). Tests:
`q24_latest_snackbar_test.dart` (behavior with a real ScaffoldMessenger, plus the three call sites); mutation
KILLED for "helper without the hide" and "block-rule failure bypasses the helper".
**Model**: Opus 5.5 main session -- *why not Haiku*: one-file fix in the middle of Manual Validation, done in-line.
**Executed-by**: Opus 5.5 main session -- 8 min (task clock 2026-12-11 17:10 to 2026-12-11 17:18, 1 segment(s))
**Step-types**: FIX, TEST
**Est-Effort**: 15-30m [estimate unverified]

### Task 18 -- 7.7.1 final code review fixes (no card)

**Value**: This fixes the 7.7.1 findings (Copilot, code-reviewer, silent-failure-hunter) before the PR is set ready.
**Requirements**: each finding fixed prevention first (extend the connected gate, helper or test), under the size
limit (fewer than 4 code files and fewer than 600 lines per finding), or asked as a numbered question.
**Acceptance criteria**: AC-1: the 7.7.1 evidence line names every finding, its disposition, and each fix's code-file
and line count. AC-2: analyzer clean, full suite green, mutation check for each fix that guards a bug.
**Model**: Opus 5.5 main session -- *why not Sonnet*: disposition analysis is top tier by the 7.7.1 rule.
**Executed-by**: Opus 5.5 main session -- 27 min (task clock 2026-12-12 12:47 to 2026-12-12 13:13, 1 segment(s))
**Step-types**: FIX, TEST
**Est-Effort**: 60-120m [estimate unverified]

### Task 19 -- 7.7.1 answered findings: q25, q26, q29 (no card)

**Value**: This applies Harold's answers to the 7.7.1 questions (2026-12-12: "q25. 1 q26 2 q27. 1 q28. 1 q29 3").
**Requirements**: R-1 (q25 = 1): the Play bundle check no longer lists `CALL_PHONE`; `SCHEDULE_EXACT_ALARM` is a WARN
that does not fail the build; `USE_EXACT_ALARM` stays a FAIL. R-2 (q26 = 2): a provider server that connects but never
sends its greeting shows its own message ("The email server accepted the connection but did not respond. Try again
later."), and the F347 diagnostic line still records `phase=greeting`. R-3 (q29 = 3): the root Gradle comment says the
value must match `flutter.compileSdkVersion`; backlog card for reading it. q27 = 1 (N/A) and q28 = 1 (backlog card)
are recorded.
**Acceptance criteria**: AC-1: tests for each of R-1 and R-2, mutation-checked. AC-2: analyzer, Flutter suite, hook and
script tests green.
**Model**: Opus 5.5 main session -- *why not Sonnet*: follows the main session's own review analysis.
**Executed-by**: Opus 5.5 main session -- 14 min (task clock 2026-12-12 20:45 to 2026-12-12 20:58, 1 segment(s))
**Step-types**: FIX, TEST, DOCS
**Est-Effort**: 30-60m [estimate unverified]

### Task 20 -- Retrospective improvements i7-i12 and q30 (no card)

**Value**: Applies Harold's improvement answers (2026-12-12: "i7 b, i8 e, i9 a, i10 c, i11 a, i12 a, q30 a").
**Requirements**: R-1 (i9 a): card template `Scan-mode reach:` line and sibling-reason line. R-2 (i10 c):
`pr-review-toolkit:comment-analyzer` is a third toolkit reviewer at 7.7.1. R-3 (i11 a): `task-clock.py finish` warns
on a segment longer than 6 hours, plus the wait and side-work rule in 3.2.2.3. R-4 (i12 a): each MV step carries
`Reaches: <file:line> on <platform>`. R-5: i7 b and q30 a become backlog cards; i8 e goes to the Tracked list.
**Acceptance criteria**: AC-1: the i11 warning has a test, mutation-checked. AC-2: hook tests and hook suite green.
**Model**: Opus 5.5 main session -- *why not Haiku*: edits the process docs this session's retrospective produced.
**Executed-by**: Opus 5.5 main session -- 7 min (task clock 2026-12-12 21:07 to 2026-12-12 21:13, 1 segment(s))
**Step-types**: DOCS, FIX, TEST
**Est-Effort**: 45-75m [estimate unverified]

### Task 21 -- Phase 7.7.1 improvement-review fixes (no card)

**Value**: Fixes the 7.7.1 improvement-review findings on `5872b267..HEAD` (Tasks 19 and 20).
**Requirements**: R-1 (SF M-1): a greeting stall on the mid-scan reconnect keeps `ImapGreetingStallException`. R-2
(SF L-1): the exception's doc states only what the code knows. R-3 (SF L-2, L-3): the task-clock warning names the
correction, and a segment with no start or end is reported, not skipped. Plus any code-reviewer finding under the
size limit.
**Acceptance criteria**: AC-1: a reconnect test asserts the stall sentence, mutation-checked. AC-2: suites green.
**Model**: Opus 5.5 main session -- *why not Sonnet*: follows the review analysis in this session.
**Executed-by**: Opus 5.5 main session -- 13 min (task clock 2026-12-12 21:16 to 2026-12-12 21:29, 1 segment(s))
**Step-types**: FIX, TEST
**Est-Effort**: 30-60m [estimate unverified]

## Execution order

1. Task 0 (version), then Tasks 1, 2 and 10 R-1 in one Harold console sitting early (Play Console, then Apple).
2. Tasks 7 then 8 (same hook folder), in parallel with Task 5 (F371), Task 6 (F349) and Task 11 (F374) as
   sub-agents.
3. Task 3 (F373) Android builds, alone on the build folder; then Task 4 (F367) on the new bundle.
4. Task 9 (F369); Task 10 R-2 to R-5 when Harold is ready; then Task 12 (F304) and Task 13 (F67b) at Manual
   Validation.
Windows and Android builds are never run at the same time.

## Phase 5 evidence

- **5.1.2 F-PRECHECK**: 2026-12-01, precheck-head: a7c435b9, over `git diff origin/develop...HEAD` (67 files).
  Findings: 1, fixed in Task 14 -- class 7: the CHANGELOG line for #595 promised the policy test fails when "a
  Windows MSIX capability or an iPhone usage-description key is added", while the test's own note says a key a
  plugin adds is not read; the CHANGELOG now says "added to the app's own MSIX config or Info.plist (a key that a
  plugin adds is not checked)". Per class:
  - 1 Mirror sites: provider connect (`generic_imap_adapter.dart:459-466`) and Custom IMAP (`ImapTlsConnector`) both
    bound the greeting through `GreetingAwareImapClient`; both new policy tests read files only (no `Platform.is`
    gate), so the Windows host and the CI Linux host see the same input. Existing code reused: `GreetingAwareImapClient`
    is CALLED, not copied (`generic_imap_adapter.dart:433`).
  - 2 Helper on the runtime path: `providerGreetingTimeout` is passed at the real connect
    (`generic_imap_adapter.dart:464`); `powerShellRunner` defaults to `_runPowerShellProcess` and all five callers go
    through `_executePowerShellScript` (`windows_task_scheduler_service.dart:510-521`).
  - 3 Doc vs code: the comment "same constructor arguments as before" verified (`imap_certificate_trust.dart:256-261`).
    CHANGELOG claims: greeting limit 20 s: `imap_certificate_trust.dart:247`; "same connection-failure message as a
    connect timeout": `generic_imap_adapter.dart:276-277`; panel colors from the theme:
    `app_password_instructions.dart:20`; restricted permissions: `verify-aab-play-requirements.py` RESTRICTED_GROUPS;
    toolchain versions: `settings.gradle.kts:22,26`, `gradle-wrapper.properties:5`. Help page `account_setup.md`
    (the only changed screen): "Test Connection" verifies without saving: `account_setup_screen.dart:480,1163`;
    "Too many failed sign-in attempts": `error_messages.dart:48`; never a password without encryption:
    `generic_imap_adapter.dart:437-439`; App Password (IMAP) recommended: `account_setup_screen.dart:834`.
    Old name/behavior search (`git grep -n -E '<term>'` excluding docs/sprints, archive, CHANGELOG, 0*):
    `setup-android-oauth` -> 9 hits, `export-tokens-for-android` -> 7 hits, all historical (F369 card, ledger,
    register q13, ADR-0051 dated note, test docstring); `kotlinOptions` -> 1 hit (`android_legacy_20251130_135344/`,
    a frozen copy); `8\.11\.1` and `2\.2\.20` -> 1 hit each (F373 card text); `gradle-8\.14` -> 0 hits; old greeting
    behavior "greeting stall ... no exception" -> 1 hit, the new past-tense comment (`generic_imap_adapter.dart:450`).
  - 4 Fragile parsing: no new `split`/`indexOf` on id- or user-shaped input; the AAB check reads manifest attributes
    by name.
  - 5 API scope: no new external API call.
  - 6 Silent failure (search over every changed file type): `connectAndAwaitGreeting` catch closes the socket and
    rethrows (the user sees "Network connection failed" on Account Setup or the scan error; mapped at
    `generic_imap_adapter.dart:276-277`); its inner `disconnect` catch: need not know, the original error is what is
    rethrown. `task_clock.py` catches (Task 8) retry or raise `LedgerError`, which the gate prints. Scripts: the AAB
    check fails its self-test when the real bundle reports 0 service permissions (Task 4 review).
  - 7 "Does NOT catch" notes against promises: the platform-permissions note (finding, fixed above); greeting test
    "partial greeting line" (not promised); text-contrast notes (gradients, custom themes; not promised). Test names
    read against their checks for the new greeting, platform and contrast tests (e.g. T-3 "signs in normally":
    `loginCount == 1`): no gap.
- **5.1.5 WinWright sweep**: 2026-12-01 11:47-12:12, DEV build of a7c435b9 from `build-windows.ps1` (11:43-11:54,
  exit 0), workstation unlocked, 0 mouse steps skipped, DB drift none, tray icon PASS. 3 scripts: test_f320_no_rule_review
  PASS (retry); test_f124_rule_labels and test_s75_new_controls FAIL 8 of 8 at step 2 "No main window found" -- backlog
  F360 (not a sprint regression: no script touches a sprint-changed screen, and a direct CLI run also fails; new evidence
  added to the F360 card). Sprint-touched UI (Task 11, Gmail App Password panel) has no script; it was checked by
  looking: Windows in dark mode (AppsUseLightTheme 0), Select Account > Add Account > Gmail > Continue > App Password
  (IMAP) (Recommended) > "How to create a Gmail App Password": light text on the dark panel, blue step circles, white
  text on the red warning box (screenshot scratchpad `mv5_1_panel_dark.png`). Found there: the Gmail (IMAP) setup back
  button has no accessible name; 7 such IconButtons in `lib/`, all older than this sprint -> backlog F379. Sprint N+1
  carry-in: WinWright coverage for the Account Setup App Password panel (F379 adds the named back button it needs).
  sweep-head: a7c435b9
- **5.1.6 Runtime launch gate**: N/A -- Task 3 changed the Android toolchain only (Gradle wrapper, AGP and Kotlin
  versions, `kotlin { compilerOptions }`, gradle.properties flags, a library compileSdk override); no
  `res/xml`, AndroidManifest, buildTypes, signing, minify or R8 change. The dev APK of the new toolchain was launched on
  the emulator and the integration tests passed (Task 3 AC-2, 5 passed), and the release AAB manifest was read (AC-1).
- **5.2 suite**: 3,730 passed, 15 skipped, 0 failed (11:10-11:16, quiet machine); `flutter analyze` no issues.
- **5.1.9 MV rehearsal**: 2026-12-01, 3 steps rehearsed (MV-1 by a DEV-database copy and the DEV background log;
  MV-3 by the Task 3 emulator run; MV-5 dark half by looking at the DEV build, light half by widget test), 2 not
  rehearsable (MV-2 needs the Fold; MV-4 needs a TestFlight build, blocked on Task 10 and 12). Guard tests with their
  mutation verdicts: F371 greeting tests KILLED (Task 5 card); `platform_permissions_test` 2 of 2 KILLED (Task 4);
  AAB service reader M1 KILLED (Task 4 review); `app_password_help_contrast_test` KILLED by restoring
  `orange.shade50` (Task 11 DoD); text-contrast gate extension KILLED (Task 11); task-clock lock and failure-event
  tests KILLED (Task 8 card); hook fixture checks KILLED (Task 7 card).
- **Own-diff check (5.1.2 classes 6 and 3)**: Task 14 (CHANGELOG text only; no catch, no user-visible app text).
- **7.7.1 final code reviews**: 2026-12-12 (HEAD 1523fe17, draft PR #590), clocked as Task 18. Copilot COMMENTED,
  2 findings (SnackBar queue; unawaited `launchUrl`); files given 79 / confirmed read 66 (code-reviewer), 22 plus 3
  partly (silent-failure-hunter; the rest docs, fixtures and tests with no error handling, named in its report).
  code-reviewer 1 HIGH, 4 MEDIUM, 4 LOW; silent-failure-hunter 2 HIGH, 2 MEDIUM, 5 LOW. Fix now (prevention first):
  (1) SnackBar queue in live mode (CR H-1 = SF H1 = Copilot 1): prevention `showLatestSnackBar` uses
  `clearSnackBars` and a source gate allows ONE plain `.showSnackBar(` in the Results screen (the helper's); all 5
  sites routed through it; 1 code file. (2) rule-save failures not recorded (CR M-1 = SF H2): shared
  `_showRecordedFailure` records then shows, 8 s; comment corrected; same file. (3) platform-write failure only
  logged (SF M1): extends the `refreshFailed` warning to `platformFailed`; 1 code file. (4) AAB service guard ran
  only in self-test (SF M2): guard in `check_aab`, crafted test bundles carry a service, plus a zero-service test; the
  self-test test was already red (stand-in bundle had no service; pinned OK count 8 was stale) and is fixed; 1 code
  file. (5) step-number contrast (CR M-2): `onPrimary` plus a test; 1 code file. (6) version records at +25 (CR M-4):
  prevention extends `dev_version_ahead_test` (Dev worktree row must equal pubspec) and `release_notes_test` (Play
  versionCode line); row, notes and CHANGELOG fixed; 0 code files. (7) false "every color" comment (CR L-1): comment
  corrected (the icon was validated as is in MV-5). (8) greeting handler error hidden as a 20 s stall (SF L2):
  try/catch passes the real error; 1 code file. (9) lock takeover race and foreign release (CR L-2 = SF L4): nonce
  release plus atomic rename takeover with an mtime re-check, plus a test; 1 code file. (10) hook cases pass only
  from the main checkout (CR L-4): `{{FIXTURES}}` placeholder, 130 cases rewritten, isolation checked on the expanded
  payload; 1 code file. (11) unawaited `launchUrl` (Copilot 2): awaited with try/catch and a message, plus policy test
  `launch_url_awaited_test`; 1 code file. Mutation: 8 of 8 KILLED (H1 helper, H1 summary, H2 record, M1, M-2,
  Copilot link, M2 guard, lock nonce). Asked (register q25-q29): CR M-3 Play gate CALL_PHONE / SCHEDULE_EXACT_ALARM,
  SF L1 greeting-stall text, SF L3 dead client (recommend N/A), SF L5 same-task clock segment, CR L-3 compileSdk.
  Note only: the non-atomic update-then-insert in `upsertPlatform` (CR, a UNIQUE error would be shown by fix 3).
  Class: the Task 17 sibling grep wrote "re-process summary (one per run)" and missed that a run is one per action in
  live mode; MV ran read-only, which never reaches that line. Commits: 5872b267 (both Copilot threads answered and
  resolved); Task 19 applies Harold's q25-q29 answers ("q25. 1 q26 2 q27. 1 q28. 1 q29 3", 2026-12-12): q25 and q26
  fixed (5 of 5 mutants KILLED), q29 comment fixed, q28 and q29 follow-ups in F370 and F377, q27 N/A; full suite
  3757 passed, 15 skipped; improvement review 2026-12-12 on `5872b267..HEAD` (Tasks 19 and 20; Task 19's code had
  no other review): code-reviewer 0 C / 0 H / 2 M / 2 L (files given 18 / read 18), silent-failure-hunter 0 C / 0 H /
  1 M / 3 L (8 / 8). All fixed in Task 21, none over the size limit (2 code files): the mid-scan reconnect kept
  wrapping a greeting stall as "check your internet connection" (CR M-2 = SF M-1; rethrow plus a reconnect test);
  the adapter comment repeated the "written first" claim Sprint 86 M-2 corrected (CR M-1); the exception doc said
  the user's internet works (SF L-1); the i11 test never ran `finish` (CR L-1); the warning named no correction (SF
  L-2); a malformed segment was skipped silently (SF L-3); the docs still said three reviewers (CR L-2). 3 of 3
  mutants KILLED. Not reviewed again (rule); CI run 1 (49055263983, 2026-12-13 02:14Z on 10292c33) FAILED, two causes,
  both fixed in Task 21: (1) Analyze and Test, `progress_and_restart_block_test` anchor "into both toolkit prompts"
  no longer matched after the i10 doc edit (3746 + 1 failed; anchor updated); (2) Windows Build Verification,
  `unzip: command not found` (exit 127) in flutter-action's setup.sh: Windows runner image 20261207.335.1 dropped
  unzip from PATH (actions/runner-images#15504, open; subosito/flutter-action#408). ci.yml now installs unzip only
  when missing. Android Build Verification passed. Run 1 again after the fix:
  49056628931 (workflow_dispatch on 564ea791), all three jobs success (3,749 passed / 23 skipped; unzip installed by
  the new step). CI run 1: green.

## Manual Validation (Phase 5.3) -- drafted at 5.1.9

- MV-1 (F371): no user-visible change on a healthy server; the scan still completes on all accounts (Windows DEV).
  Rehearsed: 2026-12-01 12:15, DEV-database copy (`scan_results`): rows 45585-45595, 11:56-12:13, AOL, Gmail and
  Yahoo `background` all `completed` on the 0.26.1 build (built 11:54); DEV log `dev_background_scan_v0.26.1.log`
  "Background scan completed: SUCCESS" 11:57, 12:02, 12:03, 12:05. One AOL `reprocess` row 11:58 "interrupted": the
  5.1.5 runner closed the app during its start-up re-check (sweep side effect, not F371). iCloud is off by intent.
  Precondition: DEV app running: launched 12:07, left on Review No Rule Items. Precondition: rows inside the history
  window: today's rows.
- MV-2 (carried, Sprint 86): Fold log of the 0.26.0 closed-test build shows the F346 stop line and an F347 line.
  Not rehearsable (the Fold). Precondition: 0.26.0 installed on the Fold: the 2026-11-30 pull shows the 0.26.0 log
  (19:24-19:28). Both lines are written only when their event happens (Android stops the worker; a connect fails), so
  a pull can come back with neither.
  Result (pull 2026-12-06 00:00, `pull-phone-screenshots.ps1 -Sprint 87 -Days 7`, 8 logs 2026-11-29 to 12-05):
  - F347: PASS. Two `phase=tcp+tls` lines (`diag_v0.26.0_2026-12-03.log` 16:31:35, network=wifi;
    `diag_v0.26.0_2026-12-05.log` 18:09:17, network=vpn), each beside its AOL "Connection reset by peer" error.
  - F346: NOT OBSERVED. 0 `[worker/android]` stop lines and 0 `powerSave=` lines in all 8 logs: Android did not stop
    a background scan in 7 days, so the line had no event to record. Register q21 answered "a" (option 1,
    Harold, 2026-12-09 08:42): MV-2 CLOSED. F347 validated on the Fold; F346 validated by unit tests. Standing
    check: every later Fold pull greps for `powerSave=`, and the first stop line found is checked then.
  - Health (`phone-log-health.py`): AOL 833 starts, 779 completed, 43 refused, 0 unfinished, 11 errors. 9 of the 11
    are on 0.25.0 (2026-11-29, 20 s connect timeouts and one TLS handshake drop); 2 on 0.26.0 (the two F347 lines
    above). Gmail 6 of 6 completed.
- MV-3 (F373): the Sprint 87 dev APK runs on the emulator (the phone takes no DEV build). Rehearsed: Task 3 AC-2,
  `run-integration-tests.py` 5 passed, 0 failed. Nothing for Harold to do.
- MV-4 (F67b, Task 13): the iPhone device check from the TestFlight build. Not rehearsable; blocked on Task 10
  (Harold's console steps) and Task 12 (first TestFlight build).
  - **Result so far (2026-12-11 16:51, iPad, TestFlight 0.26.1 (26))**: 18 screenshots, `validation-screenshots/
    sprint-87/IMG_0021.PNG` to `IMG_0038.PNG` (pulled over MTP from the iPad folder `202612_a`; the script's default
    `DCIM` folder does not exist on an iPad). PASS: AOL IMAP read-only scan (235 found, 124 processed, 46 s, IMG_0021,
    0034); Gmail added by App Password (IMAP) and scanned (IMG_0025-0029); Results, Review No Rule Items (IMG_0033),
    Scan History (IMG_0030), Help (IMG_0035), Safe Senders 457 (IMG_0036), Rules 1824 (IMG_0037), Settings with the
    diagnostic log writing (IMG_0038), demo scan (in Scan History); no content under the status bar on any screen.
    NOT YET RUN: step 1 Accounts screen, step 3 Google Sign-In, step 7 Export to Files, step 8 notification prompt,
    step 9 browser fallback. Findings: register q23 (a new Gmail IMAP account's first scan uses the Google Sign-In
    folder list: "Folder not found: SPAM", IMG_0027) and q24 (safe-sender confirmations keep showing on later screens,
    IMG_0023-0025). Minor: Settings "Pin Google OAuth certificates" text speaks only of Android (IMG_0038).
  - **Second batch (2026-12-11 17:04, IMG_0039-0056)**: step 1 Accounts screen PASS (IMG_0039: AOL and Gmail
    (IMAP), both "Background scanning is off"). Step 3 Google Sign-In PASS: the iOS sign-in prompt "Wants to Use
    accounts.google.com to Sign In" (IMG_0041, 0047), the Google pages in the system sign-in sheet (IMG_0042-0046),
    the testing-mode warning (IMG_0048) and the Gmail access page (IMG_0049-0050), then the app's "Account already
    added (Gmail, App Password) ... Replace" dialog (IMG_0051). Step 7 Export to Files PASS: Files > Recents shows
    the two exported YAML files at 4:45 pm (IMG_0053), so app exports are visible in Files. Step 8 notification
    prompt: no prompt (Harold: "no notification pop-up appeared"). That is what this build's code does: the only
    permission request is Android's (`background_scan_enabler.dart:64`), it runs only after a background schedule is
    supported (:82; the iPad showed "Background scanning is on, but this device cannot run background scans",
    IMG_0055), and `InitializationSettings` has no iOS entry (`scan_complete_notifier.dart:157-159`). The step
    expected a prompt the code cannot show: the step was written without tracing the code (Sprint 75 IMP-5 class;
    recorded for 7.5). Disposition: N/A on this build; iOS notifications come with iOS background scanning (backlog).
    Seen also: on iOS the Background toggle can be turned on although nothing runs (IMG_0055), and Test Background
    Scan says "not supported on this platform" (IMG_0056); both are honest messages, backlog with iOS background
    scanning. IMG_0052 (Results, completed 16:41) shows "Folder not found: [Gmail]/Spam"; see Task 16.
  - **Step 9 (Harold, 2026-12-12 12:36 read)**: "9 - took Browser oAuth". The iPad sign-in took the browser OAuth
    route. Recorded as Harold's observation; no screenshot shows which code path ran.
  - **ADR-0050 items (R-3), 2026-12-12**: browser fallback: observed by Harold (step 9). Files app visibility:
    verified (IMG_0053). `drawsUnderSystemBars`: verified, no content under the status bar on any screen of the
    first batch (IMG_0021-0038). Dated note added to ADR-0050.
  - **MV-4 CLOSED**: every step has a disposition (steps 1-7 and 9 PASS; step 8 N/A on this build).
- MV-5 (F374): the App Password help panel on the Windows DEV build with Windows in dark mode, then light mode.
  Rehearsed: dark mode by looking, 2026-12-01 12:12 (scratchpad `mv5_1_panel_dark.png`, path in 5.1.5 above); light
  mode by `app_password_help_contrast_test` (every text in the panel readable in the light theme, passes in the 5.2
  run). Precondition: Windows dark mode now: AppsUseLightTheme 0 (registry read 11:39).
  Result (Harold, 2026-12-09, images 53-58): the provider Setup dialogs (AOL, Yahoo, Gmail, iCloud, Custom IMAP)
  are "a little hard to read in dark mode. Can you make the text for #1-#5 white like the other text above and
  below." Also: "for Windows app, can you add a scroll bar on the right hand side for the Choose Your Email
  Provider page". Both fixed in Task 15; re-check on the rebuilt DEV app.
  Re-check (Harold, 2026-12-12, Windows DEV built with Tasks 15-17, dark mode, 10 images): the provider page shows
  the scroll bar (image 9); the Gmail Setup dialog step text is white (image 1); "4. yes" (setup dialogs); the Gmail
  App Password help panel is readable (image 10); light mode "OK". MV-5 PASS.
- q23 / q24 re-check (Harold, 2026-12-12): Harold added a Gmail account by Google Sign-In (browser OAuth, images
  1-5), not by App Password, so the gmail-imap path of Task 16 was not run on a device; its 6 unit tests cover it.
  The Gmail API path shows "Folders: INBOX, SPAM, Unwanted" (image 6), correct for `gmail`. The scan completed with
  "Folder not found: Unwanted" (image 8): the account has no "Unwanted" label and the default list includes it
  (`settings_store.dart:163`); an honest, pre-existing message, not Task 16. q24: after Results, Add Account shows no
  queued confirmation (image 9). PASS.
- MV-1 result (Harold, 2026-12-09): "mv-1 working as expected". PASS.
- Steps are rehearsed at 5.1.9 and re-presented in full at handover.
- 5.1.2 open findings: none.

## Standing facts (Harold)

- 2026-12-12: the three GitHub repository-setting items (Codex Connector ruleset 1144995 trigger; "require code owner
  review"; the CodeQL rule) -- Harold: "mark these as closed and do not show them again". Closed; not re-presented.

## Open questions (register)

- none. q18 = 1, q19 = 3, q20 = 1 (Harold, 2026-11-30, with plan approval).

## Approval (Phase 3.7)

- **Harold, 2026-11-30 (verbatim)**: "q18. 1 q19. 3 q20. 1" and "Sprint plan approved as amended (with any comments I
  provided), proceed with execution. All Sprint tasks and sub-tasks are approved."
- q18 = 1: MSIX 0.26.0.0 and AAB 0.26.0+24 both uploaded and submitted; "Last uploaded to Play" moves to 0.26.0
  (versionCode 24) at 3.7.0b; the Fold check (MV-2) runs once the closed-test release reaches the Fold.
- q19 = 3: F304 (Task 12) and the F67b device check (Task 13) added.
- q20 = 1: Task 4 includes `test/policy/platform_permissions_test.dart` (Windows MSIX capabilities and iPhone
  `*UsageDescription` keys), 60-90m.
- Total with all answers: 555-960m for Tasks 0-11, plus Task 12 90-180m and a 120m signing box, plus Task 13
  30-60m: **675-1200m plus the signing box**.

## Execution notes (retrospective input)

- **Task clock: one background-agent segment did not close at handback (2026-11-30).** `task-clock.py status` at
  15:15 showed Task 6 "running (agent)" for 141 min although its agent reported before 14:15. First written here as
  "all four agent tasks"; the Task 8 investigation CORRECTED that: SubagentStop closed Tasks 5, 7, 9 and 11 at the
  right times (ledger `agents` map ids matched). Only Task 6's segment has `agent_id: null`: its PostToolUse
  `async_launched` write never landed. Probable cause (circumstantial, no hook log): a lost update when Tasks 5, 6, 7
  and 11 launched within one minute (13:07-13:08) and each hook did an unlocked load-change-save of the ledger; the
  Task 8 stress test showed 8 of 20 concurrent writes surviving without a lock. Fixed by Task 8 (lock plus a
  Windows `os.replace` retry, 20 of 20). Task 6's minutes include the idle span up to its `finish`; not corrected
  by hand (times are never typed). Lesson for 7.5: I wrote "all four" from one status line without reading the
  ledger -- a claim about a recorded state is read from the record.
- **Task 11 R-1 corrected in execution:** the kept orange step circles failed AC-1 (2.70:1); see the card.
- **Task 6 AC-1 met, but the full suite was red in all three runs (2026-11-30).** Three back-to-back
  `flutter test --concurrency=4` runs (15:44-16:55, 16:55-17:42, 17:42-18:09) had 0 failures in the two card files
  (`windows_task_scheduler_service_test`, `powershell_script_generator_test`; also 0 in
  `windows_task_scheduler_exclusive_test` and `background_scan_scheduler_test`). Other files failed: 111, 56 and 17 tests,
  almost all `Test timed out after 30 seconds` or `database is locked`, plus `PathAccessException: Access is
  denied` deleting test temp folders. Only one test failed in all three runs (`f245_export_dedup_test` T-4, a
  timeout); that file passes alone with its tests done in 4 s. Earlier sprints at the same flag had only the
  F349 failures (Sprint 84: 3). The counts fell as the runs got shorter (71, 47, 27 min), and run 1 overlapped the
  Go/Rust installs and the startup benchmark (process-start floor: `cmd /c exit` 1,179 ms). Cause **unverified**:
  machine load and a file-holding process on `%TEMP%` (Norton is installed) fit the evidence; a code cause is not
  excluded until the Phase 5.2 suite runs on a quiet machine. Settles it: the Phase 5.2 run green, or a red run
  whose failures repeat by name. Logs: scratchpad `t6_suite1-3.txt` (UTF-16).
- **5.2 full suite (2026-12-01): GREEN on a quiet machine; the red runs are load-sensitive timeouts, not a code
  defect.** Run A, 10:53-11:05 at a7c435b9's code (`flutter test`, default concurrency), was red: 64 failures, 56
  of them `Test timed out after 30 seconds`, mostly in `test/unit/storage/`; it took 11 min 45 s, and every
  failure came at minute 7 or later. Run B, 11:10:56-11:16:23 with nothing else started and a `typeperf` sampler
  (CPU, disk, free memory every 10 s), was green: 3,730 passed, 15 skipped, 0 failed, 3 min 50 s; CPU peaked at
  71 percent, free memory never below 24.7 GB. Across Task 6's three runs and run A (110, 51, 9 and 64 failures)
  no test failed in all four, and `test/unit/storage/` alone passes (408 tests, 20 s). Settles the Task 6 note:
  the 30 s per-test timeout trips when the machine is loaded. What loaded it in run A is **unknown**: no
  emulator, Flutter build or Gradle daemon was running at 11:08 (tasklist), and the main-session work in that
  window was a git commit whose hooks took over 2 minutes and two documentation-lookup sub-agents. Not
  investigated further: the gate is the quiet-machine run, and this card class (timeouts that vary by name with
  load) is recorded for 7.5.
- **Task 4 review found the accessibility rule could never fire on a real bundle (2026-11-30).** The Haiku agent's
  reader collected `<service>` elements from the manifest ROOT; in a real manifest they sit inside
  `<application>`. Its crafted manifests put the service at the root, so all 38 self-test expectations passed and
  two mutants were KILLED, while the real 0.19.0 bundle reported "0 services" in the agent's own output. Fixed in
  the main session: reader walks `<application>`, crafted manifests nest services there, and a new self-test line
  requires the real bundle to report at least one service permission (0.26.0+24: 3 found); mutant M1 (root-only
  reader) KILLED. Class: a test fixture built in a shape the real input never has (checklist item 3, "prove the
  test can fail on the real path"); the tell was a real-input count of 0 in the agent's report. Also: the agent's
  worktree was created from `develop`, not the sprint branch, so its copy of this plan was the Sprint 86 stub; it
  worked from the brief. R-2 answer: no Play declaration requirement for a NotificationListenerService was found
  on Play Console answers 16909972 and 16558241 (agent report; a negative result on two pages, unverified as
  complete), so it is not on the list.
- **Task clock: Task 4's ledger says 929 min; the work took about 43 (2026-12-01).** The agent segment opened at
  18:24 and closed only at `finish 4` (09:52 next day). The harness reported the agent as "waiting on its own
  background work" after its hand-back, so SubagentStop never fired; F370 (Task 8) covers a failed launch and a
  lost write, not this case. Evidence of the real span: the harness's own agent duration, 2,097,470 ms (35 min,
  18:24 to about 18:59), plus main segments 19:01-19:06 and 09:49-09:52. Not corrected by hand (times are never
  typed). Candidate fix for 7.5: close an agent segment on its hand-back (SubagentHandback) as well as on
  SubagentStop.
- **Task 3 (F373) execution notes (2026-12-01).** R-1: AGP 9.0 needs Gradle 9.1.0, JDK 17 and KGP 2.2.10 or
  newer; local JDK 17.0.16, Flutter 3.47.4. R-3 fallback taken: `android.builtInKotlin=false` (battery_plus 5.0.3
  failed to apply kotlin-android under built-in Kotlin, "this and base files have different roots", Pub cache on
  C:, project on D:) and `android.newDsl=false` (Flutter 3.47.4's Gradle plugin casts to the legacy
  `AbstractAppExtension`). Also added: a `subprojects` override in `android/build.gradle.kts` that raises a
  library's compileSdk below 36 to 36 (battery_plus declares 33; `checkReleaseAarMetadata` failed). No pubspec
  change. Backlog F377 removes all three bridges with plugin upgrades (needs Harold's approval of the dependency
  bumps). AC-1: prod AAB `mobile-app/dist/android-0.26.1+25/app-prod-release.aab`, 0 "soon be dropped" lines;
  manifest 0.26.1, package `com.myemailspamfilter`, OAuth scheme present, targetSdk 36, AD_ID absent. AC-2: dev
  APK installed on the emulator, integration tests 5 passed, 0 failed. AC-3: `flutter analyze` no issues; the 6
  policy tests that read Gradle or platform files pass (24 of 24). AC-4: ios.yml run 46675043646 on the branch
  (e2fd2a1f) green; log grep: 0 "soon be dropped" lines; deprecation hits are GitHub's Node.js 20 warning for
  `actions/checkout@v4` and `actions/upload-artifact@v4` (3 jobs) plus Node `punycode`/`url.parse()` warnings in
  the upload step, filed as backlog F378. The 0.26.0 MSIX record (`STORE_VERSION_STATUS.md`) lists no
  toolchain warning; the toolchain warnings were recorded for the AAB only. Review in the
  main session corrected two new comments that said built-in Kotlin was on. Old-name hits (`8.11.1`, `2.2.20`,
  `gradle-8.14`): historical records and card text only. AGP auto-installed Build-Tools 36.0.0. CLAUDE.md names
  `mobile-app/NEW_DEVELOPER_SETUP.md`, which does not exist (the file is `mobile-app/docs/DEVELOPER_SETUP.md`);
  recorded for 7.5. Clock: the agent segment again stayed open after the hand-back (same cause as Task 4), so the
  ledger overstates the minutes.
- **UserPromptSubmit hook timeouts from the security-guidance plugin (Harold, 2026-12-09, for 7.5).** On two
  prompts in Manual Validation, Claude Code reported: "UserPromptSubmit hook [bash
  "${CLAUDE_PLUGIN_ROOT}/hooks/sg-python.sh" "${CLAUDE_PLUGIN_ROOT}/hooks/security_reminder_hook.py"] did not
  finish within 30 seconds of the message. Claude's tools no longer wait for it, so its work may not be done."
  The hook comes from the `security-guidance@claude-plugins-official` plugin, not from this repo's
  `.claude/hooks/`. Effect: each prompt waits 30 s, and the security reminder may not run. Cause **unknown**.
  Candidates, not checked: slow Python start (the 2026-11-30 process-start floor was 1,179 ms for `cmd /c exit`),
  a Norton scan of the script, or the hook's own work. Settles it: time the hook by hand with a sample payload,
  or start Claude Code with `--debug` and read its output. 7.5 options to weigh: fix the cause, raise the
  plugin hook timeout, or turn off the plugin hook if the repo hooks already cover its checks.
- **Task 15: a fixed dim grey in the Setup dialogs passed the F374 contrast gate (2026-12-09, for 7.5).** The step
  text in `platform_selection_screen.dart` `_buildStep` was `Colors.grey[700]` on the theme's dark dialog surface.
  The Task 11 text-contrast gate checks text inside a PINNED-color surface; a fixed text color on a THEME surface is
  outside what it reads, so Harold found it by eye. Sibling count: 24 `Colors.grey[600|700|800]` uses in 8 files
  under `lib/ui/` (Grep 2026-12-09), not reviewed one by one. Candidate for 7.5: extend the gate to flag a fixed
  grey text color in any widget that is shown in the dark theme, or a backlog card to sweep the 24.
- **Task 12: Apple's binary scan flagged purpose strings that the Info.plist gate cannot see (2026-12-09, for
  7.5).** Build 25 uploaded, then App Store Connect returned ITMS-90683 for camera and photo library: the code is in
  `file_picker` 8.3.7, not in the app's own Info.plist, and the q20 gate states it does not read what a plugin adds.
  The failure was found after a 17-minute signed run and an upload. Candidate for 7.5: a check that lists the
  privacy-sensitive frameworks each iOS plugin links (or a dry-run validation with `xcrun altool --validate-app`
  before upload, unverified that it reports ITMS-90683). Harold q22 = 1 (2026-12-10): both purpose strings added,
  build 0.26.1+26 re-run. Phase 7 backlog item: replace `file_picker` on iOS with a document-only picker before a
  public App Store release (q22 option 3), so the two unused permissions can be removed.
