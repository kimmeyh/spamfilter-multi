# Store Version Status

**This file is a CACHE, not a source of truth.** The dev version below is
authoritative (it mirrors `mobile-app/pubspec.yaml`, which lives in git). The
STORE versions are NOT authoritative here -- **Microsoft Partner Center and the
Google Play Console are the only sources of truth** for what is actually
certified/live on their respective stores, and git has no visibility into
either. This file is a timestamped snapshot of the last time someone actually
looked.

**Two stores since 2026-09-09** (ADR-0043: one version across platforms, which
may advance without being submitted everywhere). The two rows can legitimately
disagree, and a version live on one store says nothing about the other.

**Before treating the Store row below as current fact, re-verify in Partner
Center**: https://partner.microsoft.com/dashboard/products/9N5QK9G904C0/submissions
This exact failure already happened once -- a stale value in
`.claude/sprint_status.json` was read and repeated as present-tense fact for a
full day before being caught. Do not repeat it here. If this file's date is
more than a few days old, or a submission may have completed since, check
Partner Center before saying anything about the Store version.

| | Version | Last verified | Notes |
|---|---|---|---|
| **Live/certified on Store** (cache) | 0.23.0.0 | 2026-11-06 (Harold's report: 0.23.0 live on the Microsoft Store; 0.24.0.0 submitted and in certification; Partner Center not observed by Claude) | Previous: 0.21.0.0 (2026-10-24, Harold's report); 0.21.0.0 was built from the prod worktree at `main` 2d81264a; self-test PASS 6/6. Previous: 0.19.0.0 (2026-10-19, Harold); 0.18.0.0 (2026-10-10, installed-build screenshot). Step 4.2 Gmail sign-in URL check on the installed build not yet reported. |
| **Live on Google Play** (cache) | 0.26.1 (versionCode 26) | 2026-12-13 (Harold's report: "Google Play update occurred and updated on phone"; the installed version was not read by Claude; Play Console not observed by Claude). Previous: 0.23.0 (versionCode 20), 2026-11-04 (Fold screenshots 115712, 115744 and 115825 show 0.23.0; Harold's standing fact, SPRINT_83_PLAN.md: a phone screenshot showing the version proves the Play update installed; Play Console not observed by Claude) | **Closed testing (Alpha) only -- NOT production.** Previous: 0.21.0 (versionCode 18, 2026-10-24); 0.22.0 was never uploaded. Earlier: 0.19.0 (versionCode 16, DEVICE-VERIFIED 2026-10-13); 0.20.0 (versionCode 17) was uploaded 2026-10-18. |
| **Last uploaded to Play (any track)** | 0.26.1 (versionCode 26) | 2026-12-15 | Updated 2026-12-15 (Sprint 88 Phase 3.7.0b, in the bump commit to 0.27.0+27) from Harold's report that the 0.26.1 AAB is live to testers and installed on his phone ("Google Play update occurred and updated on phone", 2026-12-13). Previous: 0.26.0 (versionCode 24), updated 2026-11-30 (Sprint 87 Phase 3.7.0b, in the bump commit to 0.26.1+25) from Harold's report that the 0.26.0 MSIX and AAB are both uploaded and submitted (register q18 = 1). Previous: 0.25.0 (versionCode 23), updated 2026-11-24 (Sprint 86 Phase 3.7.0b, in the bump commit to 0.26.0+24) from Harold's report that the 0.25.0 AAB is submitted and in rollout ("store and play are in rollout", 2026-11-23); the Fold screenshots of 2026-11-23 show 0.25.0 running. Previous: 0.24.1 (versionCode 22), updated 2026-11-10 (Sprint 85 Phase 3.7.0b, in the bump commit to 0.25.0+23) from Harold's report that 0.24.1 is submitted to Play ("store and play updates in process"). Previous: 0.24.0 (versionCode 21), updated 2026-11-06 (Sprint 84 Phase 3.7.0b, in the bump commit to 0.24.1+22) from Harold's report that 0.24.0 (versionCode 21) is uploaded to closed testing; the Fold screenshot of 2026-11-06 shows Version 0.24.0 installed. Previous: 0.23.0 (versionCode 20), updated 2026-11-05 from the 0.23.0 Fold screenshots. Previous update 2026-10-27 from Harold's 2026-10-24 report that 0.21.0 is installed from Play (an install proves the upload). The pubspec was already bumped to 0.22.0+19 at Sprint 81 3.7.0b, so this follows the bump, as required. 0.22.0 (versionCode 19) AAB built 2026-10-27, upload not yet reported. Closed testing (Alpha). Previous: 0.20.0 (versionCode 17). Sprint 76 retro IMP-2: Play refuses a versionCode it has already received on ANY track, so this row -- not the Live row -- is what the next build must exceed. UPDATE IT in the same commit that bumps `pubspec.yaml` after Harold reports an upload (never before the bump, or the suite goes red on the current build). Enforced by `dev_version_ahead_test` and by `build-with-secrets.py --output aab`. |
| **Dev worktree** (authoritative -- mirrors `pubspec.yaml`) | 0.27.0+27 | 2026-12-15 | 0.27.0+27, bumped at Sprint 88 plan approval (Phase 3.7.0b). MINOR: the scope contains `feat` cards (F67c iOS background scans, F383 iOS notifications, F67d privacy link). versionCode 27 and iOS build 27 (mid-sprint TestFlight uploads use 27.0.1, 27.0.2 and the iOS release upload uses 27.1, register q36 = a and q41 = d). "Last uploaded to Play" moved to 0.26.1 (versionCode 26) in the same commit. Previous: 0.26.1+26. Build number 25 -> 26 on 2026-12-10 (commit c62d6eac, register q22 = 1): App Store Connect rejected TestFlight build 25 (ITMS-90683), so the iOS re-upload needed a new build number. Not uploaded to Play; Android versionCode 26 is the next Play upload. Before that: 0.26.1+25, bumped at Sprint 87 plan approval (Phase 3.7.0b). PATCH: no card adds a feature (F371 and F374 are fixes). versionCode 25. "Last uploaded to Play" moved to 0.26.0 (versionCode 24) in the same commit. Previous: 0.26.0+24, bumped at Sprint 86 plan approval (Phase 3.7.0b). MINOR by Harold's choice (register q10 = 2): the "Create rule" page is removed (F307). versionCode 24. "Last uploaded to Play" moved to 0.25.0 (versionCode 23) in the same commit. Previous: 0.25.0+23, bumped at Sprint 85 plan approval (Phase 3.7.0b). MINOR: F352 (default email account) is a `feat` (Harold Q1 = 1). versionCode 23. "Last uploaded to Play" moved to 0.24.1 (versionCode 22) in the same commit. Previous: 0.24.1+22 (Sprint 84). Gates: `version_consistency_test`, `dev_version_ahead_test`. |

## Trader status and distribution (F365, Sprint 87)

Re-decide before adding an EEA or UK country, a price, an in-app product, a subscription or ads:
`docs/GOOGLE_PLAY_RELEASE_PROCESS.md` "Changing countries, price, purchases or ads". Each line below is
recorded as Harold read it on the console screen, with the date.

- **Google Play declaration** (Manage account > Account details > About you): NON-TRADER, declared 2026-11-23
  (register q4 = 2, q11 = 1). Screen re-read in Sprint 87 (Harold's screenshot 2026-12-01, Manage account >
  Developer account > About you): Trader status **Non-trader**; account type Personal.
- **Google Play countries, per track** (last recorded: United States only, at 0.14.1):
  - Production: **no release and no access** (read 2026-12-01): "You don't have access to production yet. ...
    When you're ready, you can apply for production access on the Dashboard." Submission activity (read 2026-12-01, IDs 13-22, Oct 6 to Nov 30, 2026)
    lists only "Closed testing - Alpha" submissions.
  - Closed testing (Alpha): **United States** only ("Targeted (1)", "Includes 7 locations"), read 2026-12-01;
    track Active, release 24 (0.26.0) released Nov 30 2:06 PM, testers email list "ClosedTest14-day" (12 users).
    Closed testing has no other active track.
  - Internal testing: **Inactive, no releases** (read 2026-12-01; the page has Releases and Testers tabs only).
  - Result: the app reaches no EEA or UK country on any track today.
- **App Store Connect** (Business > Agreements > Compliance): Apple asks for a declaration "even if you don't
  distribute apps in the EU" (Apple help page, read 2026-11-30). Declared 2026-12-01 by Harold (non-trader per
  register q11 = 1; the choice itself is not shown on the Business page). Business page read 2026-12-01 (Harold's
  screenshot): Compliance row "Digital Services Act", 27 Countries or Regions, last updated Dec 1, 2026, status
  **Active**; banner "Digital Services Act Compliance -- You have completed all regulatory requirements at this
  time." Agreements on the same page: Free Apps Agreement **Active**, Dec 1, 2026 - Nov 23, 2027 (the updated
  License Agreement accepted the same day); Paid Apps Agreement **New**, not signed (the app is free with no
  purchases; sign it only if that changes).
- **Microsoft Partner Center**: no trader self-declaration exists. Microsoft Learn "Company account
  verification requirements" (updated 2026-03-09) describes the EU Digital Services Act check for company
  accounts only and says nothing about individual accounts. The status is at Account Settings > Legal Info >
  Developer tab, field "EU Digital Service Act compliance status": **not present** on this account (Harold's
  screenshots 2026-12-02). The Developer tab shows Account type **Individual**, Account status **Active**, and no
  DSA field; its Verification Summary page shows "Legal Business Profile Verification", Verification Status
  **Authorized**, "Business verification document: Provided". Consistent with Microsoft Learn describing the DSA
  check for company accounts only. Nothing to declare; re-check if the account type changes to Company.

## Android vitals memory check (F366, Sprint 87)

Google's page "Play Console technical quality requirements" (support.google.com answer/17492799, read
2026-12-01; no updated date shown; announced August 26, 2026) says: "From February 2027, apps and games on Play
will need to meet new bad behavior thresholds." Two new core vitals, under "Memory" in the Android vitals
overview, are evaluated at the 90th percentile over the last 28 days, on Android 13 and later, phones and tablets
only. Consequence (FAQ): "Not meeting a requirement can affect an app's visibility and publishing capabilities on
Google Play."

- **Thresholds for an app (not a game), Memory usage (Anonymous RSS + Swap), P90**, as foreground /
  user-perceived services / background (cached and the 0-4 GB and above-16 GB tiers have none): 4 GB tier
  2 / 1 / 1 GB; 6 GB 2.25 / 1.25 / 1.25 GB; 8 GB 2.25 / 1.5 / 1.5 GB; 12 GB 3.25 / 1.75 / 1.75 GB; 16 GB 4.25 / 2 /
  2 GB. **Bitmap memory usage, P90**: user-perceived services above 200 MB, background above 200 MB, cached above
  400 MB (no foreground limit).
- **Values for this app** (Android vitals > Overview > Android vitals details, read by Harold 2026-12-02, Last 28
  days, daily): "Memory usage (anonymous RSS and swap)" and "Bitmap memory usage", app state Foreground, both read
  **"Not enough data for the selected configuration."** No value exists to compare, so no fix card. Re-read when the
  app has production installs (closed test only today, install base 100 or fewer). A value within 20
  percent of its threshold opens a backlog fix card (shared Dart, all platforms).
- **Other platforms (Sprint 88 Task 7 R-4, 2026-12-26)**:
  - Microsoft Store: Partner Center > Apps and games > MyEmailSpamFilter > Application overview (screenshot from
    Harold, 2026-12-26) has no Health report entry; its only performance link is Analytics > "View analytics", which
    was not opened. Recorded as **none available on the overview page**.
  - App Store: **none available** -- Harold, 2026-12-26: "I am the only user, there won't be any" (TestFlight and
    App Analytics metrics need more than one user's data).
- **DEX optimization (same page, also February 2027)**: 25 percent optimization, obfuscation and shrinking,
  but only for apps with more than 10 MB of DEX code. The 0.26.1+25 prod bundle has 5.2 MB of DEX (`classes.dex`
  5,044,088 bytes plus `classes2.dex` 203,072, read from the AAB 2026-12-01), so the rule does not apply today;
  R8 is on for release builds (`isMinifyEnabled = true`, `isShrinkResources = true`). App bundle explorer
  optimization percentage (read by Harold 2026-12-02 on bundle 23 (0.25.0), uploaded Nov 23, the last bundle
  built before the Task 3 toolchain change, like 24 (0.26.0)): DEX code optimization **High**; Optimization
  percentage "-"; Obfuscation percentage **65%**; Shrinking percentage "-"; Total uncompressed DEX size **5.34 MB**
  (agrees with the 5.2 MB read from the 0.26.1 AAB); R8 configuration: Full Mode yes, Resource Shrinking yes,
  Resource Shrinking Optimized no, Repackage Classes no, with the note "Upgrade to AGP version 9.0 to get the best
  performance". Size for new installs 13 MB. Sprint 87 Task 3 moves the build to AGP 9.0.1, so the first bundle
  uploaded from 0.26.1 is the one to re-read for this note and the two "no" lines.
- **Windows (parity)**: N/A -- no store memory requirement found. Microsoft Learn "Health report"
  (learn.microsoft.com/en-us/windows/apps/publish/health-report, metadata updated 2026-03-19) counts "memory
  failures" as an event type and states no memory threshold and no effect on Store listing.
- **iPhone (parity)**: N/A -- no store memory requirement found. Apple "App Review Guidelines" sections 2.4 and
  2.5 (read 2026-12-01) state no memory threshold; the nearest text is 2.4.2, apps should not "put unnecessary
  strain on device resources". No App Store build exists yet.

## 0.26.1 -- Sprint 87 cycle Phase 8.3 (2026-12-12)

**Play: LIVE to testers; Windows: IN CERTIFICATION** (Harold, 2026-12-13, read 22:35: "Google Play update occurred
and updated on phone ... Windows load is complete but still watiing on certification to complete"). Before that:
**UPLOADED** (Harold, 2026-12-13: "both packages uploade[d]"). Claude cannot open Partner Center or the Play Console;
the installed phone version was not read by Claude. Earlier state: **BUILT + VERIFIED, NOT SUBMITTED.** The table rows above are unchanged:
"Last uploaded to Play" moves to 0.26.1 (versionCode 26) only in the Sprint 88 bump commit, after Harold reports the
upload. Claude cannot open Partner Center or the Play Console.

- **MSIX 0.26.1.0 -- BUILT + VERIFIED** (2026-12-12 22:28-22:40): prod worktree pulled (60 commits behind, no local
  changes) to `main` 3d43d272 (tag `v0.26.1`, annotated, pushed); release policy gates (`version_consistency_test`,
  `dev_version_ahead_test`, `release_notes_test`) 14/14 at Phase 8.2; `flutter clean`, `pub get`, `msix:create`;
  build log shows `flutter build windows --dart-define=APP_ENV=prod --dart-define-from-file=secrets.prod.json`;
  `--release-self-test --expected-version=0.26.1` RESULT: PASS (6/6); manifest Identity `Version="0.26.1.0"`; 17.8 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Pre-release: the Sprint 87 5.1.5 WinWright sweep ran unlocked, 0 mouse steps skipped. Open: the Step 4.2 Gmail
  sign-in URL check on the installed Store build.
- **AAB 0.26.1 (versionCode 26) -- BUILT + VERIFIED** (2026-12-12 22:41-22:59): dev worktree on
  `feature/20261212_Sprint_88` (`git diff origin/main -- mobile-app/lib mobile-app/android mobile-app/pubspec.yaml`
  empty, so the app code is identical to `main` 3d43d272); the script's IMP-2 check "versionCode 26 is above the last
  uploaded (24)"; bundle check: targetSdkVersion 36, `AD_ID` absent (9 permissions read), no Play restricted
  permission (8 groups), no accessibility service (3 services); read from the artifact: versionName 0.26.1, no `.dev`
  package, Gmail OAuth scheme present; 68.4 MB. First Play bundle from the F373 toolchain (AGP 9.0.1): the F366
  bundle-explorer re-read is due on it. Build warnings: the plugins that still apply the Kotlin Gradle Plugin (F377).
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.26.1+26\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.26.1_windows.md` and `_play.md` (both cover the changes after
  0.26.0, the last version each store received); re-derived at Phase 8.2 from the final CHANGELOG.

## 0.26.0 -- Sprint 86 cycle Phase 8.3 (2026-11-29 / 2026-11-30)

**SUBMITTED** (Harold, register q18 = 1, 2026-11-30: both uploaded and submitted). Earlier state: **BUILT + VERIFIED, NOT SUBMITTED.** Both packages waited for Harold's upload. The table rows above are unchanged:
"Last uploaded to Play" moves to 0.26.0 (versionCode 24) only in the Sprint 87 bump commit, after Harold reports the
upload. The Live rows are older than the 0.25.0 rollout (2026-11-23) and were not re-checked: Claude cannot open
Partner Center or the Play Console.

- **MSIX 0.26.0.0 -- BUILT + VERIFIED** (2026-11-29 23:23-23:38): prod worktree pulled (40 commits behind) to `main`
  c5786cab (tag `v0.26.0`, annotated, pushed); release policy gates 26/26 (`msix_config_test`,
  `version_consistency_test`, `dev_version_ahead_test`, `release_notes_test`); `secrets.prod.json` holds the 5
  expected keys, none empty or malformed (names checked, no values printed); build log shows `flutter build windows
  --dart-define=APP_ENV=prod --dart-define-from-file=secrets.prod.json`; `--release-self-test
  --expected-version=0.26.0` RESULT: PASS (6/6); manifest Identity `Version="0.26.0.0"`; 17.8 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: the Step 4.2 Gmail sign-in URL check on the installed Store build.
- **AAB 0.26.0 (versionCode 24) -- BUILT + VERIFIED** (2026-11-29 23:43-23:59): dev worktree on
  `feature/20261129_Sprint_87` at 5ff0eb02 (`git diff origin/main HEAD -- mobile-app` empty, so the app code is
  identical to `main` c5786cab); the stale `GeneratedPluginRegistrant.java` (2 `integration_test` references from
  the Sprint 86 emulator runs) deleted first; the script's IMP-2 check "versionCode 24 is above the last uploaded
  (23)"; F204 checks targetSdkVersion 36 and `AD_ID` absent (9 permissions read); read from the artifact:
  versionName 0.26.0, no `.dev` package, Gmail OAuth scheme present; 68.4 MB. Three toolchain warnings (Gradle,
  Android Gradle Plugin, Kotlin support "will soon be dropped") filed as F373.
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.26.0+24\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.26.0_windows.md` and `_play.md` (both cover the changes after
  0.25.0, the last version each store received); re-derived at Sprint 86 Phase 7.7, `release_notes_test.dart` passes
  in the gate run above.

## 0.25.0 -- Sprint 85 cycle Phase 8.3 (2026-11-22)

**SUBMITTED, IN ROLLOUT (Harold, 2026-11-23: "store and play are in rollout").** Both the MSIX 0.25.0.0 (Partner
Center) and the AAB 0.25.0 versionCode 23 (Play closed testing) are submitted. MSIX not yet confirmed live.
**Android 0.25.0 running on the phone (Harold's screenshots, 2026-11-23 19:05-19:08, phone clock)**: every screen
shows "Version 0.25.0"; manual scans of the yahoo, icloud, gmail and dev gmail accounts and an AOL background scan
completed at 19:06-19:07 with Errors 0. Evidence: `validation-screenshots/sprint-86/Screenshot_20261123_1905*`
to `_190800.png` (gitignored). The install source (Play or side-load) is not shown on these screens.
"Last uploaded to Play" moves to 0.25.0 (versionCode 23) in the same commit as the Sprint 86 version bump (Phase
3.7.0b), never before it.

- **MSIX 0.25.0.0 -- BUILT + VERIFIED** (finished 15:37): prod worktree pulled (49 commits behind) to `main` 8f2e6f5c
  (tag `v0.25.0`, annotated, pushed); release policy gates 27/27 (`msix_config_test`, `version_consistency_test`,
  `dev_version_ahead_test`, `release_notes_test`); build log shows `flutter build windows --dart-define=APP_ENV=prod
  --dart-define-from-file=secrets.prod.json`; `--release-self-test --expected-version=0.25.0` RESULT: PASS (6/6; the
  run took about 2-3 minutes, cause not investigated); manifest Identity `Version="0.25.0.0"`; 17.9 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: the Step 4.2 Gmail sign-in URL check on the installed Store build.
- **AAB 0.25.0 (versionCode 23) -- BUILT + VERIFIED** (16:07): dev worktree on `feature/20261122_Sprint_86` at
  d19fdb4d (`git diff origin/main HEAD -- mobile-app` empty, so the app code is identical to `main` 8f2e6f5c); the
  script's IMP-2 check "versionCode 23 is above the last uploaded (22)"; F204 checks targetSdkVersion 36 and `AD_ID`
  absent; read from the artifact: versionName 0.25.0, no `.dev` package, Gmail OAuth scheme present; 68.4 MB.
  Replaces the Manual Validation bundle of the same version built from 42b56afc (never uploaded).
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.25.0+23\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.25.0_windows.md` and `_play.md` (both cover the changes after
  0.24.1, the last version each store received); `release_notes_test.dart` passes in the gate run above.

## 0.24.1 -- Sprint 84 cycle Phase 8.3 (2026-11-08 / 2026-11-09)

**SUBMITTED to both stores** (Harold's report, 2026-11-10: *"store and play updates in process"*). Not yet observed
live. "Last uploaded to Play" moves to 0.24.1 (versionCode 22) in the same commit as the Sprint 85 version bump
(Phase 3.7.0b), never before it. Originally: BUILT + VERIFIED, NOT YET SUBMITTED.

- **MSIX 0.24.1.0 -- BUILT + VERIFIED** (finished 23:58 on 2026-11-08): prod worktree pulled (59 commits behind) to
  `main` 962a1b25 (tag `v0.24.1`, annotated, pushed); release policy gates 26/26; build log shows `APP_ENV=prod` and
  `secrets.prod.json`; `--release-self-test --expected-version=0.24.1` RESULT: PASS (6/6); manifest Identity
  `Version="0.24.1.0"`; 17.8 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: the Step 4.2 Gmail sign-in URL check on the installed Store build.
- **AAB 0.24.1 (versionCode 22) -- BUILT + VERIFIED** (finished 01:09 on 2026-11-09): dev worktree on
  `feature/20261108_Sprint_85` at 53670f58 (`git diff origin/main HEAD -- mobile-app` empty, so the app code is
  identical to `main` 962a1b25); the script's IMP-2 check "versionCode 22 is above the last uploaded (21)"; F204
  checks targetSdkVersion 36 and `AD_ID` absent; read from the artifact: versionName 0.24.1, no `.dev` package, Gmail
  OAuth scheme present; 68.4 MB.
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.24.1+22\app-prod-release.aab`.
  Build note: the first three builds failed in the `sqlite3` 3.1.4 native-asset hook. GitHub answered its download
  of the prebuilt Android libraries (`github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.1.4/`) with an
  HTTP 504 page about half the time (checked by direct requests 00:35-00:50; the API path served the same file with
  the right hash; githubstatus.com said "All Systems Operational"). The hook does not check the HTTP status
  (`description.dart:183-197`), so it saved the 92-byte error page and its hash check stopped the build. A bounded
  retry (delete the failed `.tmp` download folders, rebuild) succeeded on its first attempt. No code or dependency
  change.

## 0.24.0 -- Sprint 83 cycle Phase 8.3 (2026-11-05)

**SUBMITTED to both stores** (Harold's report, 2026-11-06): Microsoft Store in certification; Google Play closed
testing in review. Not yet observed live. "Last uploaded to Play" moves to 0.24.0 (versionCode 21) in the same commit
as the Sprint 84 version bump (Phase 3.7.0b), never before it. Originally: BUILT + VERIFIED, NOT YET SUBMITTED.

- **MSIX 0.24.0.0 -- BUILT + VERIFIED** (finished 20:17): prod worktree pulled (60 commits behind) to `main` 0a65fd22
  (tag `v0.24.0`, annotated, pushed); release policy gates 27/27; `--release-self-test --expected-version=0.24.0`
  RESULT: PASS (APP_ENV=prod, NATIVE_APP_ENV=prod, no display or data-dir suffix, no `[DEV]` title, version 0.24.0);
  manifest Identity `Version="0.24.0.0"`; 17.8 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: the Step 4.2 Gmail sign-in URL check on the installed Store build.
- **AAB 0.24.0 (versionCode 21) -- BUILT + VERIFIED** (finished 20:40): dev worktree on `feature/20261105_Sprint_84`
  at 4f9bca43 (`git diff origin/main HEAD -- mobile-app` empty, so the app code is identical to `main` 0a65fd22); the
  script's IMP-2 check "versionCode 21 is above the last uploaded (18)" (it ran before this file moved the row to 20;
  21 is above 20 as well); F204 checks targetSdkVersion 36 and `AD_ID` absent; read from the artifact: versionName
  0.24.0, no `.dev` package, Gmail OAuth scheme present on AppAuth's `RedirectUriReceiverActivity`; 68.4 MB.
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.24.0+21\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.24.0_windows.md` and `_play.md`; `release_notes_test.dart`
  passes (5/5). The Windows notes cover the changes after 0.23.0, which is correct: 0.23.0 is live on the Microsoft
  Store (Harold, 2026-11-06).

## 0.23.0 -- Sprint 82 cycle Phase 8.3 (2026-10-31)

**LIVE on both stores**: Google Play closed testing (Fold screenshots, 2026-11-04); Microsoft Store (Harold's report,
2026-11-06).
Originally: **BUILT + VERIFIED, NOT YET SUBMITTED** (waiting for Harold's uploads). The Live rows stay at 0.21.0 until Harold
reports each install; "Last uploaded to Play" moves to 0.23.0 (versionCode 20) in the same commit as the Sprint 83
version bump (Phase 3.7.0b), never before it.

- **MSIX 0.23.0.0 -- BUILT + VERIFIED**: prod worktree pulled (43 commits behind) to `main` 8f588043 (tag `v0.23.0`,
  annotated, pushed); release policy gates 27/27 (`msix_config`, `version_consistency`, `dev_version_ahead`,
  `release_notes`); build log shows `APP_ENV=prod` and `secrets.prod.json`; `--release-self-test
  --expected-version=0.23.0` RESULT: PASS (6/6); manifest Identity `Version="0.23.0.0"`; 17.8 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: the Store toast click owner step (app open and closed) and the Step 4.2 Gmail sign-in URL check, both on the
  installed Store build.
- **AAB 0.23.0 (versionCode 20) -- BUILT + VERIFIED**: dev worktree on `feature/20261031_Sprint_83` at f70e44bd
  (`git diff origin/main HEAD -- mobile-app` empty, so the app code is identical to `main`); the script's IMP-2 check
  "versionCode 20 is above the last uploaded (18)"; F204 checks targetSdkVersion 36 and `AD_ID` absent; read from the
  artifact: versionName 0.23.0, no `.dev` package, Gmail OAuth scheme present; 68.2 MB. This rebuild replaces the
  2026-10-30 AAB, which predates the notification-click fix.
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.23.0+20\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.23.0_windows.md` and `_play.md`; `release_notes_test.dart`
  passes. Neither claims the notification click yet.

## 0.22.0 -- Sprint 81 cycle Phase 8.3 (2026-10-27)

**NOT SUBMITTED -- superseded by 0.23.0 (Harold, 2026-10-30: "no plan to upload 0.22.0 and will wait for 0.23.0").**
The 0.23.0 release notes combine 0.22.0 and 0.23.0. "Last uploaded to Play" stays 0.21.0 (versionCode 18).

**BUILT + VERIFIED, NOT YET SUBMITTED** (waiting for Harold's uploads). The Live rows stay at 0.21.0 until Harold
reports each install; "Last uploaded to Play" moves to 0.22.0 (versionCode 19) in the same commit as the Sprint 82
version bump (Phase 3.7.0b), never before it.

- **MSIX 0.22.0.0 -- BUILT + VERIFIED**: prod worktree pulled (42 commits behind) to `main` 763753be (tag `v0.22.0`,
  annotated, pushed); `msix_config_test` 12/12; build log shows `APP_ENV=prod` and `secrets.prod.json`;
  `--release-self-test --expected-version=0.22.0` RESULT: PASS (6/6); manifest Identity `Version="0.22.0.0"`; 18.7 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: Step 4.2 Gmail sign-in URL check on the installed Store build.
- **AAB 0.22.0 (versionCode 19) -- BUILT + VERIFIED**: dev worktree at 317e1f90 (`git diff 763753be HEAD -- mobile-app`
  empty, so the app code is identical to `main`); the script's IMP-2 check "versionCode 19 is above the last uploaded
  (17)" (run before this file moved the row to 18); F204 checks targetSdkVersion 36 and `AD_ID` absent; read from the
  artifact: versionName 0.22.0, package `com.myemailspamfilter` with no `.dev`, Gmail OAuth scheme present; 68.1 MB.
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.22.0+19\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.22.0_windows.md` (963 / 1,500) and `_play.md` (418 / 500);
  `release_notes_test.dart` passes.

## 0.21.0 -- Sprint 80 cycle Phase 8.3 (2026-10-23)

**LIVE on both stores (Harold's report, 2026-10-24).** Originally: BUILT + VERIFIED, NOT YET SUBMITTED (waiting for Harold's uploads). The Live rows and "Last uploaded to Play" stay
unchanged until Harold reports each upload; "Last uploaded to Play" moves to 0.21.0 (versionCode 18) in the same
commit as the Sprint 81 version bump (Phase 3.7.0b), never before it.

- **MSIX 0.21.0.0 -- BUILT + VERIFIED**: prod worktree pulled from ff58da3 (48 commits behind) to `main` 2d81264a (tag
  `v0.21.0`); release gates 24/24; build log shows `APP_ENV=prod` and `secrets.prod.json`;
  `--release-self-test --expected-version=0.21.0` RESULT: PASS (6/6); manifest Identity `Version="0.21.0.0"`,
  publisher display name `Kimmey Consulting - Ohio`; 17.8 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: Step 4.2 Gmail sign-in URL check on the installed Store build.
- **AAB 0.21.0 (versionCode 18) -- BUILT + VERIFIED**: dev worktree at eb9f0b82 (app code identical to `main`
  2d81264a); the script's IMP-2 check "versionCode 18 is above the last uploaded (17)"; F204 checks targetSdkVersion 36
  and `AD_ID` absent; read from the artifact: versionName 0.21.0, no `.dev` package, Gmail OAuth scheme present;
  68.0 MB. `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.21.0+18\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.21.0_windows.md` and `_play.md`; `release_notes_test.dart` passes.
- Still open from 0.20.0: whether 0.20.0 went live on either store (submitted 2026-10-18, not observed).

## 0.20.0 -- Sprint 79 cycle Phase 8.3 (2026-10-18)

**SUBMITTED to BOTH stores, in process (Harold, 2026-10-18 ~11:39pm ET: "both store updates are in process")** --
Harold's report; the consoles were not observed by Claude, and neither build is yet seen live. The Live rows stay
unchanged until observed. "Last uploaded to Play" moves to 0.20.0 (versionCode 17) in the same commit as the Sprint 80
version bump (Phase 3.7.0b), never before it.

- **MSIX 0.20.0.0 -- BUILT + VERIFIED**: prod worktree pulled to `main` ff58da3 (tag `v0.20.0`); build log shows
  `APP_ENV=prod` and `secrets.prod.json`; `--release-self-test --expected-version=0.20.0` RESULT: PASS (6/6); manifest
  Identity `Version="0.20.0.0"`; 17.7 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: Step 4.2 Gmail sign-in URL check on the installed Store build.
- **AAB 0.20.0 (versionCode 17) -- BUILT + VERIFIED**: read from the artifact: versionName 0.20.0, no `.dev` package,
  Gmail OAuth scheme present, `AD_ID` absent; 67.8 MB.
  `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.20.0+17\app-prod-release.aab`.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.20.0_windows.md` and `_play.md`; `release_notes_test.dart` passes.
- Still open from 0.19.0: whether 0.19.0.0 went live on the Microsoft Store (the Store row above still reads 0.18.0.0).

## 0.19.0 -- Sprint 78 cycle Phase 8.3 (2026-10-13)

Record a submission only after seeing it in each console.

**SUBMITTED to BOTH stores, certification in process (Harold, 2026-10-13 ~13:30: "both uploads and re-certifications
in process")** -- Harold's report; the consoles were not observed by Claude, and neither build is yet seen live.
Leave the Live rows and "Last uploaded to Play" unchanged until then; the latter moves to versionCode 16 in the same
commit as the Sprint 79 version bump. **Update 2026-10-13 (Sprint 79 3.7.0b)**: Play side DONE -- the Fold runs 0.19.0
from Play (device log, 14:16:49), so the Play Live row and "Last uploaded" read 0.19.0 / 16. Microsoft Store side still
OPEN: the Store row stays 0.18.0.0 until Partner Center or an installed Store build shows 0.19.0.0.

- **MSIX 0.19.0.0 -- BUILT + VERIFIED, not yet uploaded**: prod worktree pulled to `main` 757d6a0 (it was 51 commits
  behind); `msix_config_test` 12/12; `msix:create` log shows `--dart-define=APP_ENV=prod
  --dart-define-from-file=secrets.prod.json`; `--release-self-test --expected-version=0.19.0` RESULT: PASS (6/6);
  manifest Identity `Version="0.19.0.0"`; 17.7 MB.
  `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`.
  Open: Step 4.2 Gmail sign-in URL check on an installed build.
- **AAB 0.19.0 (versionCode 16) -- BUILT + VERIFIED, not yet uploaded** (third attempt, 2026-10-13 ~13:20):
  read FROM THE ARTIFACT: versionName 0.19.0, no `.dev` package, Gmail OAuth scheme present, `AD_ID` absent;
  67.7 MB; the script's IMP-2 check: "versionCode 16 is above the last uploaded (15)". App code identical to `main`
  757d6a0. `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.19.0+16\app-prod-release.aab`.
  After upload, update "Last uploaded to Play (any track)" to 0.19.0 (versionCode 16).
  - Attempt 1 (12:43): the Gradle daemon died -- `hs_err_pid86688.log` "insufficient memory" (a native malloc of
    ~2 MB refused). Cause: the COMMIT limit, not RAM -- commit 86 of 94 GB while 13.7 GB of RAM was free (Gradle
    reserves `-Xmx8G` + metaspace). Harold closed Claude sessions and windows (commit 77.6 GB) and enlarged the page
    file (effective after a reboot).
  - Attempt 2: `Target build_hooks failed` -- the sqlite3 native-asset hook could not write
    `.dart_tool\hooks_runner\sqlite3\608d99f9ad\hook.dill` ("Unable to open file ... for writing snapshot"). Cause
    unknown (candidates: Norton scanning the new file; concurrent hook builds); it did not recur on attempt 3.
- Release notes: `docs/store-assets/RELEASE_NOTES_0.19.0_windows.md` (1,246 / 1,500) and `_play.md` (448 / 500);
  `release_notes_test.dart` passes.

## 0.18.0 -- LIVE on both (Harold, 2026-10-10); built + verified 2026-10-09 (Sprint 77 cycle Phase 8.3)

Record a submission only after seeing it in each console.

- **MSIX 0.18.0.0**: prod worktree pulled to `main` b8d2aa2 (it was 71 commits behind); `msix:create` log shows `--dart-define=APP_ENV=prod --dart-define-from-file=secrets.prod.json`; `--release-self-test --expected-version=0.18.0` RESULT: PASS (6/6); manifest Identity `Version="0.18.0.0"`; 17.6 MB. `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`. Open: Step 4.2 Gmail sign-in URL check on the installed Store build. Precondition for upload: Submission 31 (0.17.6.0) finished certification -- unverified here (last seen "in certification" 2026-10-07); the Windows notes cover the range after 0.17.6.
- **AAB 0.18.0 (versionCode 15)**: built from the dev worktree (app code identical to `main` b8d2aa2) with `build-with-secrets.ps1 -BuildType release -Output aab`; read FROM THE ARTIFACT: versionName 0.18.0, no `.dev` package, Gmail OAuth scheme present, `AD_ID` absent; 67.6 MB. versionCode 15 from the script's IMP-2 check (above the last uploaded, 14). `D:\Data\Harold\github\spamfilter-multi\mobile-app\dist\android-0.18.0+15\app-prod-release.aab`. After upload, update "Last uploaded to Play (any track)" to 0.18.0 (versionCode 15).
- Release notes: `docs/store-assets/RELEASE_NOTES_0.18.0_windows.md` and `_play.md` (gate `release_notes_test.dart` passes).

## 0.17.0 -- RELEASE HOLD (Harold, 2026-09-27)

**0.17.1 (versionCode 9) -- GOOGLE PLAY CLOSED TESTING: SUBMITTED 2026-10-05 ~12:45am ET** (Harold's Publishing overview screenshot: "Changes in review", Closed testing - Alpha, 9 (0.17.1) Start full rollout, quick checks running; managed publishing off). Sprint 76 diagnostic build (F248 log, F249 part 1). Artifact verified from the file: versionName 0.17.1, versionCode 9, targetSdk 36, no `.dev`, OAuth scheme present, AD_ID absent, 67.2 MB. Not yet observed live. Microsoft Store: not submitted (Harold's call at release).

**MICROSOFT STORE: SUBMITTED FOR CERTIFICATION 2026-10-04 ~10:40pm ET** (Harold's report; not yet observed live -- the public Store product API still showed the 0.16.0 listing, LastUpdateDateUtc 2026-09-24T12:51:35Z, at 10:41pm). **Google Play: upload not yet reported.**

**BUILT + VERIFIED (2026-10-04, Sprint 75 cycle Phase 8.3)** -- record a submission only after seeing it in each console:
- **MSIX 0.17.0.0**: prod worktree pulled to `main` e724faa (it was 74 commits behind); `msix:create` log shows `--dart-define=APP_ENV=prod --dart-define-from-file=secrets.prod.json`; `--release-self-test --expected-version=0.17.0` RESULT: PASS (6/6); manifest Identity `Version="0.17.0.0"`; 18.4 MB. `D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix`. Open: Step 4.2 / Check C (Gmail sign-in URL and About screen on an installed build).
- **AAB 0.17.0 (versionCode 8)**: built from the dev worktree (app code identical to `main`); read FROM THE ARTIFACT: versionName 0.17.0, versionCode 8, targetSdk 36, minSdk 24, package `com.myemailspamfilter` (no `.dev`), Gmail OAuth scheme present, `AD_ID` absent; 67.2 MB. `D:\Data\Harold\github\spamfilter-multi\mobile-app\build\app\outputs\bundle\prodRelease\app-prod-release.aab`. Open: confirm versionCode 8 is unused in Play Console's App bundle explorer (the superseded 2026-09-25 AAB also carried +8).

**HOLD SATISFIED (2026-10-04)**: F238 shipped in Sprint 75 (PR #448, Manual Validation PASS on Windows). 0.17.0 may be built from `main` after #448 and the develop -> main merge. Build a NEW AAB; the 2026-09-25 one stays superseded. Release notes re-derived: `docs/store-assets/RELEASE_NOTES_0.17.0_windows.md` and `_play.md`.

**0.17.0 is NOT submitted to either store until F238 (Issue #441, Sprint 75) ships** -- the
"stop the background scan and start mine" action. Harold: *"0.17.0 cannot ship without a fix"*,
*"it is the largest bug that we have."* **No AAB is built until BOTH the Sprint 74 and Sprint 75
PRs are merged.** The 0.17.0+8 AAB built on 2026-09-25 is superseded and must not be uploaded.

**VERSION EXCEPTION (Harold, 2026-10-02)**: Sprint 75 does NOT bump the version -- *"no store release was done after the last sprint, so keep 0.17.0 for this sprint (note as an exception)"*. The release carrying F238 is therefore **0.17.0**, not 0.18.0 (this supersedes the 0.18.0 wording below).

**Re-confirmed by Harold, 2026-10-02 (option 1): keep the hold.** The next store release ships AFTER Sprint 75, with F238 included, under Sprint 75's version (0.18.0 after the plan-approval bump). The 0.17.0 notes carry forward into it. Weighed against: 0.16.0 (live) still has colliding scans, failing rule adds from saved scans, Gmail "Missing credentials" and the Android YAML export failure; 0.17.0 fixes those but has the F238 dead end on BOTH platforms.

## msix_version convention (which worktree's value ships)

## 0.15.2 release -- COMPLETE ON BOTH STORES (2026-09-21)

**Microsoft Store: CERTIFIED AND LIVE 2026-09-21 as Submission 28.** Partner Center shows
"Congrats! Your product is now updated" and Store presence = Submission 28. The installed
Windows app reads "Version 0.15.2" in its title bar, so this is installed-build verified
rather than console-reported. Certification took ~2 days -- the slowest observed, against a
measured 20-30 min band -- with no reason ever surfaced by the console. MSIX built from the prod worktree at `a3f2031` after Step 3.0
found it **33 commits behind** -- the fourth consecutive sprint that check has caught a stale
worktree, and the failure is silent: everything builds and the new version number wraps old code.
Release self-test 6/6 PASS (APP_ENV=prod, NATIVE_APP_ENV=prod, both suffixes empty, no [DEV]
marker, version matches 0.15.2). Publisher reads "Kimmey Consulting - Ohio", so the Submission 26
rejection cause is absent.

**Google Play: PUBLISHED 2026-09-20, DEVICE-VERIFIED 2026-09-21.** **Step 6 COMPLETE** -- the
Galaxy S24+ Settings > General reads "Version 0.15.2", and a real testing session on that build
confirmed F212, F220 and F221 all behaving correctly. One new defect found: F228 (the
"could not be applied" footer contradicts the mailbox after a batch-level exception).

Observed on the 0.15.2 build during a real testing session, 2026-09-20 22:21-22:26:

- **F212 works**: "No rule" went 12 -> 10 -> 0, the emails were deleted, and the new block rules
  were named on each row. This was the sprint's headline fix and it holds on a Play-signed build.
- **F220 / F221 work**: a live manual scan progressed normally ("Scanning... 0 of 115"), with no
  wedge and no stuck in-progress rows. Background scans completed and posted notifications.
- **Per-scan Errors: 0.** The Scan History screen shows a cumulative **"Errors: 111"**, which is a
  LIFETIME counter and not a current fault. Recorded because it reads alarming at a glance; do not
  re-diagnose it as a defect.
- **Version confirmation needed a purpose-taken screenshot**, because none of the 26 screenshots
  from the session showed a version at phone width. That is now filed as F229.

Build provenance, verified before upload:

- Path: `D:\Data\Harold\github\spamfilter-multi\mobile-app\build\app\outputs\bundle\prodRelease\app-prod-release.aab`
- 66.9 MB, valid bundle (548 entries, base module present)
- **versionCode 5, versionName 0.15.2** -- read from the bundle's own protobuf manifest, not
  inferred from pubspec. Live Play is versionCode 3, so 5 is correctly ahead. Play permanently
  consumes a versionCode once uploaded, which is why this must be verified before upload rather
  than after a rejection.
- Signed with the **UPLOAD** key (`META-INF/UPLOAD.RSA`). Correct: Play re-signs with the app
  signing key on ingest. Do not confuse the two fingerprints -- that mistake was nearly made in
  Sprint 69 and was caught only because Harold sent the Console page showing both.
- Package `com.myemailspamfilter` (prod flavor, NOT the `.dev` suffix).
- **`integration_test` entries in the release bundle: 0.** Worth stating, because the F218
  workaround re-adds that dependency to the release classpath and the whole point of the card was
  that it was shipping a test-only library to testers. It is not in this bundle.

**Store MSIX builds ALWAYS come from the PROD worktree** (`D:\Data\Harold\github\spamfilter-multi-prod\`), whose `msix_config.msix_version` is bumped **locally and uncommitted** at each release (F139-template Step 1) and verified by the release checks (build-log dart-defines + `--release-self-test --expected-version`). The DEV worktree's committed `msix_version` is therefore **never a Store build input** -- which is how it sat harmlessly stale at `0.6.0.0` from the 0.6.0 release until Sprint 59 refreshed it to `0.8.1.0` (matching the dev app version, per `STORE_RELEASE_PROCESS.md` Step 1 row 2). Concretely: Submission 14 shipped `0.7.0.0` and Submission 15 shipped `0.8.0.0`, both from prod-worktree-local values, regardless of the dev worktree's committed number. Neither `check-version-consistency.py` nor the version gate watches `msix_version` today -- tracked as backlog (metadata-under-gates item, Sprint 59 cowork review).

## Update this file every time

- **A Store submission certifies** -- update the Store row: version, date verified, submission number, and who/how it was verified (Partner Center screenshot, installed-build check, etc.).
- **`pubspec.yaml`'s top-level `version:` changes** -- update the Dev row to match. This should be nearly automatic since it is a direct mirror; if this row and `pubspec.yaml` ever disagree, `pubspec.yaml` wins and this file is wrong.

## Known client-side propagation lag (not our defect)

After a submission certifies and Partner Center confirms it live, the Store app UI (product detail page renders as skeleton placeholders, same as the 2026-07-28 incident -- reproduces on third-party listings too) and `winget upgrade`/`winget install --source msstore` (reports "No available upgrade found" even though Partner Center confirms the new version is live) can both lag behind the actual certified state. This happened again on the 0.5.9.0 release (2026-08-03), same day as certification. Partner Center's "Store presence" section is the authoritative signal -- if it shows the product "currently available" at the target version, treat it as live regardless of what the Store client or winget currently report.

**Workaround that resolved it (2026-08-03)**: `winget uninstall --id 9N5QK9G904C0` followed by `winget install --id 9N5QK9G904C0 --source msstore --accept-package-agreements --accept-source-agreements` forces a fresh acquisition rather than an upgrade-check, and this pulled the correct current version even while `winget show`/`winget upgrade` still reported stale metadata (`Version: Unknown`, "No available upgrade found"). No need to wait out the lag if you need the new version installed immediately -- the uninstall/reinstall bypasses it. (Note: the Store app's own "Get Updates"-style button, if one exists, was not verified in this incident and should not be assumed present without checking the actual UI first.)

## Related

- `docs/STORE_RELEASE_PROCESS.md` -- full release procedure; Step 7 (Post-Submission) updates this file when certification completes.
- `.claude/sprint_status.json` `store_release` block -- session-restore detail (in-flight submission notes, verification evidence, troubleshooting history). This file is the short-answer summary; that block is the working detail. Keep both in sync, but this file is what to open for a quick "what's live" check.
