# Microsoft Store Release Process

**Purpose**: End-to-end runnable checklist for shipping a new version of MyEmailSpamFilter to the Microsoft Store.

**Audience**: Any team member. The procedure should be followable without asking Harold.

**Scope**: Windows desktop MSIX builds submitted to Microsoft Partner Center. Android/iOS store releases are out of scope.

**Status**: Sprint 36 (2026-04-21) -- first version of this doc. Captures the procedure used for the 0.5.2.0 submission (Sprint 35, 2026-04-20) plus the three silent-failure gaps surfaced during that rebuild.

**Related docs**:
- `docs/adr/0035-production-development-side-by-side.md` -- why production and development builds coexist with different data directories.
- `CLAUDE.md` -- Common Commands / Windows Development section for day-to-day dev builds (separate from store release).
- `docs/STORE_VERSION_STATUS.md` -- quick-check cache of the current live/certified Store version and the current dev version. Checked at the start of a release (Pre-Release Checklist) and updated at the end (Step 7).

---

## Table of Contents

- [Pre-Release Checklist](#pre-release-checklist)
- [Step 1: Version Bump](#step-1-version-bump)
- [Step 2: Recreate secrets.prod.json](#step-2-recreate-secretsprodjson-if-missing-from-prod-worktree)
- [Step 3: Build the MSIX](#step-3-build-the-msix)
- [Step 4: Verify the MSIX](#step-4-verify-the-msix)
- [Step 5: Merge develop -> main](#step-5-merge-develop---main-harold-only)
- [Step 6: Upload to Microsoft Partner Center](#step-6-upload-to-microsoft-partner-center)
- [Step 7: Post-Submission](#step-7-post-submission)
- [Troubleshooting](#troubleshooting)

---

## Where this sits in the sprint cycle

**[F170, Sprint 61]** This process is **Phase 8.3** of the Release Cycle -- it runs after the sprint
PR merges to `develop` and after Backlog Refinement pass 1 (the completeness sweep), and BEFORE
Backlog Refinement pass 2 (scope selection). The next sprint's scope is deliberately NOT chosen
until this submission is in process. Authoritative definition:
`SPRINT_EXECUTION_WORKFLOW.md` "Phase 8: The Release Cycle".

**Platform scope**: this covers the **Windows** app. The Android / Google Play track (F94, GP-*) is
a separate future release path.

## Pre-Release Checklist

Before starting a store release, confirm all of these:

- [ ] `develop` branch is green: `flutter test` passes, `flutter analyze` has 0 issues.
- [ ] Most recent sprint retrospective is complete (Phase 7 done, `docs/sprints/SPRINT_N_RETROSPECTIVE.md` committed).
- [ ] **Check `docs/STORE_VERSION_STATUS.md`, then re-verify its Live/certified row against Partner Center directly** (it is a cache, not authoritative -- see the file's own header). Confirms the actual live version before deciding the target.
- [ ] Target version is chosen. By convention we release from production worktree at `X.Y.Z.0` and dev is always `X.Y.(Z+1).0` (per ADR-0035 patch+1). Cross-check against `mobile-app/pubspec.yaml`'s current `version:` -- if dev has not been bumped since the last release, the target is dev's CURRENT version, not current+1.
- [ ] `docs/ALL_SPRINTS_MASTER_PLAN.md` "Last Completed Sprint" is up to date.
- [ ] **One UNLOCKED WinWright sweep since the last Store release** (F291 guard, Sprint 79 Q4 = 1): a sprint sweep run on a locked PC skips the mouse steps (`locked: N mouse steps skipped`), so at least one sweep in this release's sprints must read `Mouse steps skipped: 0`. If none did, run `mobile-app\scripts\run-winwright-tests.ps1` on an unlocked PC before building.
- [ ] CHANGELOG.md entries for the version are assembled under `## [Unreleased]` ready to move under a versioned heading.
- [ ] **Trader status still matches (F365, Sprint 87).** If this release, or the store setup since the last one, adds a country or region in the EEA or the UK, a price, an in-app product, a subscription or ads, trader status is re-decided FIRST: `docs/GOOGLE_PLAY_RELEASE_PROCESS.md` "Changing countries, price, purchases or ads". Play is declared NON-TRADER (register q11 = 1); App Store Connect is declared in Sprint 87 (Task 10); the record is `docs/STORE_VERSION_STATUS.md` "Trader status and distribution". Microsoft Partner Center has no trader self-declaration; its EU Digital Services Act status is at Account Settings > Legal Info > Developer tab (Microsoft Learn "Company account verification requirements", updated 2026-03-09, written for company accounts only).
- [ ] **The PROD WORKTREE has been pulled to current `main`** (Step 3.0). It is a separate checkout that nothing in the sprint updates, so it is stale by default at every release. Behind by 33 / 52 / 47 commits in Sprints 60 / 66 / 68 -- a stale worktree builds successfully and silently packages the PREVIOUS sprint's code under the new version number.

If any of the above are not true, complete them before proceeding. A store release is not the place to cut corners.

---

## Step 1: Version VERIFICATION (the bump already happened)

> **CHANGED 2026-09-07 (F190).** The version is no longer bumped here. It is bumped at
> **Sprint Plan approval (Phase 3.7.0b)** and re-verified at **Phase 7.7**, so that a tester
> running a dev build can always tell it apart from production. Bumping at release time meant
> the dev build reported the SAME version as production for the entire sprint -- exactly when
> the distinction matters most.
>
> **What Step 1 does now**: VERIFY, do not bump.
> 1. Confirm `mobile-app/pubspec.yaml` `version:` and `msix_config.msix_version` are already
>    ahead of the live Store version (`docs/STORE_VERSION_STATUS.md`).
> 2. Confirm the KIND is right: a `feat` in `[Unreleased]` means MINOR, otherwise PATCH.
> 3. Run `flutter test test/policy/version_consistency_test.dart` and
>    `test/policy/dev_version_ahead_test.dart`.
>
> If the version is NOT ahead, that means Phase 3.7.0b was skipped. Bump it here -- this is the
> last cheap moment -- and record the miss in the sprint's retrospective, because a skipped gate
> is a process defect worth seeing rather than a one-off to paper over.
>
> The prod-worktree convention is unchanged: its `msix_version` is set locally and uncommitted
> at release time to match the dev version being shipped.

## Historical: Version Bump (retained for the file-list and MINOR/PATCH rule)

The version string is referenced in **5 files** in the dev worktree. Miss any one and the MSIX version, the in-app "About" screen, and the background-scan log filename can drift.

**Operate in the dev worktree** (`D:\Data\Harold\github\spamfilter-multi\`) on the `feature/YYYYMMDD_Sprint_N` branch for the current sprint. The version bump is a Sprint 36-style kickoff commit that lands first on develop, then gets merged to main during the release itself.

**Which digit to bump (Harold, 2026-08-07 -- `CHANGELOG_POLICY.md` enforcement marker)**: before choosing the target version, check what `[Unreleased]` actually contains. If ANY entry is `feat` (or the release is a deliberate breaking-change/milestone release), bump MINOR, not PATCH -- e.g. `0.5.10` -> `0.6.0`, resetting PATCH to 0. Only bump PATCH when the release contains exclusively `fix`/`chore`/`docs`/`test` entries. This was NOT followed for `0.5.1` through `0.5.10` (every release bumped PATCH regardless of content, including several with substantial `feat` work) -- past versions are not renumbered, but this now applies starting with the next release.

Target version fields (example below uses the OLD flat-PATCH pattern purely to illustrate which files change -- apply the MINOR/PATCH decision above to pick the actual target digit):

| # | File | String to update |
|---|------|------------------|
| 1 | `mobile-app/pubspec.yaml` | Top-level `version: 0.5.2+1` -> `0.5.3+1` |
| 2 | `mobile-app/pubspec.yaml` | `msix_config.msix_version: 0.5.2.0` -> `0.5.3.0` |
| 3 | `mobile-app/lib/main.dart` | `background_scan_v0.5.2.log` -> `background_scan_v0.5.3.log` in the log path |
| 4 | `mobile-app/lib/ui/screens/settings_screen.dart` | `'Version 0.5.2${AppEnvironment.displaySuffix}'` -> `'Version 0.5.3${AppEnvironment.displaySuffix}'` |
| 5 | `mobile-app/lib/core/services/background_scan_windows_worker.dart` | `background_scan_v0.5.2.log` -> `background_scan_v0.5.3.log` |
| 6 | `mobile-app/windows/runner/main.cpp` | `background_scan_v0.5.2.log` (both dev + prod log-filename literals in `LogBackgroundScanSkip`) -> `background_scan_v0.5.3.log`. **(Added Sprint 44 -- this native file was MISSED by the F105 bump; the v0.5.3 hardcode shipped one version stale.)** |
| 7 | `mobile-app/lib/core/services/live_scan_logger.dart` | `live_scan_v0.5.2.log` -> `live_scan_v0.5.3.log` (runtime log filename + the doc-comment refs in `settings_store.dart`) |

Plus `CLAUDE.md` (Windows App Data Directory section + Version line) if the comment examples mention the old version.

**ENFORCED (Sprint 44 retro IMP-1)**: the items above are now backstopped by an automated **version-consistency gate** -- you no longer rely on remembering every file. After a bump, run it; it FAILS on any stale literal:

```powershell
cd mobile-app
flutter test test/policy/version_consistency_test.dart   # the authoritative gate (runs in the full suite)
python scripts\check-version-consistency.py              # equivalent CLI (--self-test for offline self-check)
```

The gate greps `lib/` + `windows/runner/` + `scripts/` for app-version literals (`_v<X.Y.Z>.log` log tokens and `Version <X.Y.Z>` display strings) and asserts every one matches `pubspec.yaml`. It ignores dependency-version references in comments. This is what caught (and now prevents) the F105/main.cpp miss. The manual `grep -rn "v0\.5\." ...` audit remains a quick sanity check, but the gate is the real backstop.

**Note**: The dev worktree version is always ONE step ahead of the last prod release, where "one step" now means the semver-correct next digit (PATCH+1 for a fix-only release, MINOR+1/PATCH-reset-to-0 for a release containing `feat`) rather than an unconditional `patch+1`. At release time the prod worktree's `pubspec.yaml` gets bumped to that dev version, and immediately after, dev bumps one further step ahead again -- for example, when dev is at `0.5.3` and ships a fix-only release, the release itself ships from prod at `0.5.3.0` and dev bumps to `0.5.4`; when dev is at `0.6.0` and the accumulated work included a `feat`, the pattern was already applied at the bump INTO `0.6.0`, so continuing fix-only work after that stays on PATCH (`0.6.1`, `0.6.2`, ...) until the next `feat` triggers another MINOR bump.

Commit the version bump as `chore: version bump X.Y.Z.0 -> X.Y.(Z+1).0` on the sprint feature branch.

---

## Step 1b: Derive the per-store release notes (F196, Sprint 67)

**Do this BEFORE building.** Deriving the notes forces you to read what actually
changed for THIS store's users, which is exactly the judgement that gets skipped
when the field is filled in under time pressure at upload.

Produce two files under `docs/store-assets/`:

- `RELEASE_NOTES_<version>_windows.md`
- `RELEASE_NOTES_<version>_play.md`

**FULL PATHS, ready to open and copy from** (both live in the DEV worktree, even the Windows
one -- the notes are authored in `spamfilter-multi\`, only the MSIX is built in
`spamfilter-multi-prod\`):

```
D:\Data\Harold\github\spamfilter-multi\docs\store-assets\RELEASE_NOTES_<version>_windows.md
D:\Data\Harold\github\spamfilter-multi\docs\store-assets\RELEASE_NOTES_<version>_play.md
```

Paste the text BELOW the `---` separator; everything above it is the derivation header and the
"Excluded from this file" audit trail, which never goes into a console.

**How to derive them.** Read `CHANGELOG.md` from the last version THAT STORE
received -- not the last version, because per ADR-0043 a version may advance
without being submitted everywhere. Check `STORE_VERSION_STATUS.md` for each
store's current live version.

For each entry in that range:

| Entry tag | Windows notes | Play notes |
|---|---|---|
| `[windows]` | include | omit |
| `[android]` | omit | include |
| `[internal]` | omit | omit |
| *no tag* | include | include |

Then rewrite what survives for that store's USERS. A changelog entry is written
for an engineer; a release note is written for someone deciding whether to care
about an update. Drop issue numbers, drop internal identifiers (F190, GP-4),
and say what changed for them.

**One line per paragraph -- NEVER hard-wrap the shipped text (Harold, 2026-10-04).** Below the
`---` separator, write each paragraph as a single line, with one blank line between paragraphs.
Do not wrap at 100 columns the way the rest of this repo's Markdown is wrapped: a line break inside
a paragraph is a real character, and it is pasted into Partner Center's "What's new" field and
Play's release-notes field as a broken line. A deliberate list (every line starting `- `) is the
only multi-line block allowed. The derivation header ABOVE the separator is never pasted and may
wrap. Example -- correct:

```
Scan results are easier to work through. Each email shows the date it arrived, and a new Sort button switches between the usual order (folder, then sender domain, then sender address) and newest first.
```

Wrong (three lines, so three broken lines on the listing):

```
Scan results are easier to work through. Each email shows the date it arrived, and a new Sort
button switches between the usual order (folder, then sender domain, then sender address) and
newest first.
```

Gated: `test/policy/release_notes_test.dart` ("shipped paragraphs are ONE line each") fails on any
hard-wrapped paragraph in either store's file.

**Hard limits, both learned the hard way in Sprint 66:**

- **Google Play: 500 characters per language**, and the field requires
  `<en-US>` language tags around the text. MEASURE the count, do not estimate it
  -- Sprint 66 estimated three times in a row and was wrong every time (claimed
  486, then 523, actual 485).
- **Microsoft Store**: the "What's new in this version" field lives under Store
  listings and **only appears once a package is attached**, so upload the MSIX
  and let validation finish before looking for it.
- **Microsoft Store: 1,500 characters.** Microsoft's page states it: *"This field
  has a 1500 character limit."* Learned 2026-10-04 when the 0.17.0 notes (1,521
  characters) were refused as 15 over -- this document had wrongly said 10,000.
  Partner Center's count does not match a plain character count exactly, so
  `release_notes_test.dart` measures the STRICTEST count (line breaks as two
  characters) against 1,500. Aim well under it -- a few hundred characters of
  headroom costs nothing and avoids a second paste.

**If a store's derived notes come out empty or trivial**, that is a signal worth
heeding rather than a formatting problem: the release may not be worth
submitting to that store yet. Windows Submission 23 was exactly this case --
nine of ten entries were Google Play work, leaving one user-facing change.
Submitting anyway is a legitimate choice (Harold's, that time); doing it
*without noticing* is not.

`test/policy/release_notes_test.dart` measures the Play file against the
500-character limit so the count is a fact rather than a claim.

---

## Step 2: Recreate secrets.prod.json (if missing from prod worktree)

The project uses a **single shared Gmail OAuth Desktop client** for both dev and prod builds. If `mobile-app/secrets.prod.json` is missing from the prod worktree (it is `.gitignore`d and can be deleted/lost when rebuilding the worktree), recreate it by copying from the dev worktree.

**From the dev worktree**:

```powershell
# Verify dev secrets exist
Get-Content D:\Data\Harold\github\spamfilter-multi\mobile-app\secrets.dev.json | Select-Object -First 1

# Copy to prod worktree
Copy-Item D:\Data\Harold\github\spamfilter-multi\mobile-app\secrets.dev.json `
          D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\secrets.prod.json
```

**Required keys** (see `mobile-app/secrets.prod.json.template`):

| Key | Source |
|-----|--------|
| `WINDOWS_GMAIL_DESKTOP_CLIENT_ID` | Google Cloud Console -> APIs & Services -> Credentials -> OAuth 2.0 Client IDs -> Desktop client. Ends with `.apps.googleusercontent.com`. |
| `WINDOWS_GMAIL_DESKTOP_CLIENT_SECRET` | Same Google Cloud Console entry. Download client secret JSON and copy `client_secret` field. |
| `GMAIL_REDIRECT_URI` | `http://localhost:8080/oauth/callback` (constant) |
| `AOL_EMAIL` / `AOL_APP_PASSWORD` | Optional. Only needed if building with AOL credentials for testing. |

**Do NOT use the incorrect key names** (`GMAIL_DESKTOP_CLIENT_ID`, `GMAIL_OAUTH_CLIENT_SECRET`) -- those were in the template pre-Sprint 36 and cause the build to silently ship with empty credentials. The runtime code in `mobile-app/lib/adapters/email_providers/gmail_windows_oauth_handler.dart` reads `WINDOWS_GMAIL_DESKTOP_CLIENT_ID` (with a fallback to the old name for dev compatibility).

**[F119-b, Sprint 47] CRITICAL -- `secrets.prod.json` must contain ONLY well-formed credential keys.** NO comment/note keys (`_comment`, `_note`, `_debug_sha1`), and ESPECIALLY no key containing a SPACE (e.g. `"comment OR try this"`). `--dart-define-from-file` turns EVERY JSON key into a `key=value` dart-define; a key with a space corrupts flutter's dart-define stream and silently drops `APP_ENV=prod`, shipping a DEV build (this is what broke the 0.5.5 Store MSIX). The `test/policy/msix_config_test.dart` gate now fails the build if any secrets file has a space/empty key -- run `flutter test` before building. Keep the file to exactly the credential keys in the table above.

---

## Step 3: Build the MSIX

**Operate in the prod worktree** (`D:\Data\Harold\github\spamfilter-multi-prod\`) on the `main` branch.

> **[CLARIFIED F170, Sprint 61 -- Harold, 2026-08-17]** The previous wording ("We usually merge
> first, then build -- but if you prefer...") left the ordering ambiguous. It is not ambiguous:
>
> **`main` must contain this sprint's merge BEFORE the MSIX is built.** That is a hard PRECONDITION
> of this step, because the package is built from this worktree on `main` -- building earlier
> silently packages stale code.
>
> It is NOT a reason to idle: Harold performs the `develop` -> `main` merge in parallel while
> Backlog Refinement pass 1 runs (Phase 8.2). Do not wait for it; DO confirm it here.
>
> **Version-bump independence**: the dev version bump may happen before OR after the `main` merge --
> it lands in the NEXT sprint's branch, which never touches `main`. The two are independent; only
> the precondition above constrains ordering.

### Step 3.0: PULL THE PROD WORKTREE. Every release. No exceptions.

**This is an ACTION, not a check.** The prod worktree does not update itself: it is a separate
checkout that only moves when someone runs `git pull` in it. Nothing in the sprint touches it --
not the sprint branch, not the PR merge, not the `develop` -> `main` merge. It sits at whatever
commit it was left at after the LAST release, which by definition is a release ago.

```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod
git checkout main
git pull origin main
git status -sb          # must NOT report "behind"
git log --oneline -1    # must match origin/main exactly
```

**Confirm the last line matches `origin/main` before running a single build command.**

**THIS HAS BEEN CAUGHT THREE SPRINTS RUNNING, and the numbers are getting worse:**

| Sprint | Prod worktree was behind by |
|---|---|
| 60 | 33 commits |
| 66 | 52 commits |
| 68 | 47 commits |

Not one of those was noticed by looking at the worktree; each was caught only because this
step was walked deliberately. **A stale worktree fails SILENTLY and convincingly**: `flutter
clean`, `pub get` and `msix:create` all succeed, the MSIX builds, and the package carries the
NEW version number wrapped around the OLD code. Every verification in Step 4 still passes,
because those checks confirm the build is a genuine prod build -- they cannot tell you it was
built from the wrong commit. The failure only surfaces after customers install it and the
sprint's fixes are missing.

**Why the previous wording was not enough** (corrected 2026-09-10 after the third occurrence):
this section used to say `git status -sb  # must NOT report "behind"` and stop there. It told
the reader how to DETECT the problem and never told them what to do about it, so a reader who
found the worktree behind had to invent the remedy. Detection without a remedy is half a step.
It is now an explicit `git pull` with its own heading, ordered BEFORE the build commands rather
than buried in a note above them.

**Supported command** (the only path that injects dart-defines correctly):

```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod\mobile-app
flutter clean
flutter pub get
flutter pub run msix:create
```

**Why this specific invocation**: `msix:create` runs `flutter build windows` internally and does **not** inherit any `--dart-define` flags from its own command line. The `APP_ENV=prod` flag AND the OAuth credentials are injected via the **`windows_build_args`** field inside `msix_config` in `pubspec.yaml`:

```yaml
msix_config:
  ...
  msix_version: 0.5.3.0
  ...
  windows_build_args: --dart-define=APP_ENV=prod --dart-define-from-file=secrets.prod.json
  store: true
  install_certificate: false
```

**[F119, Sprint 47] CRITICAL -- the key name is `windows_build_args`, NOT `build_windows_args`.** The msix package (3.16.x) reads `windows_build_args` (verified against its README + `configuration.dart:132`). The 0.5.4 submission used the wrong key `build_windows_args`, which the package **silently ignored** -- so the inner `flutter build windows` ran with NO dart-defines. Two consequences shipped to the Store:
1. `APP_ENV` fell back to its `'dev'` default -> the MSIX ran as dev (`[DEV]` title + About, `_Dev` data directory).
2. OAuth credentials were empty -> silent Gmail sign-in failure.

Without the `windows_build_args` line (or with a wrong key), the MSIX builds successfully, the manifest looks correct, and the app silently misbehaves at runtime. There is no visible error during the build. **This is the single most dangerous failure mode in the release process** -- verify BOTH the field name AND its effect (Step 4.0 + 4.2 below) every time.

**Do NOT use `mobile-app/scripts/build-msix.ps1`**. That script uses a separate makeappx.exe code path that does not inject dart-defines, and any MSIX built with it will ship with empty OAuth credentials. It was deprecated in Sprint 36; the file header now notes this.

**Output -- FULL PATH, ready to paste into the Partner Center upload dialog:**

```
D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix
```

Approx 17-18 MB. **Note the `-prod` worktree** -- the MSIX is built there, never in the dev
worktree, so a path starting `spamfilter-multi\` instead of `spamfilter-multi-prod\` is the
wrong file.

---

## Step 4: Verify the MSIX

Run these checks before uploading. Skipping any one has historically caused a failed submission or a user-visible runtime bug.

### 4.0 Verify the MSIX runs as PROD, not dev [F119 / F119-b, Sprint 47 -- MANDATORY]

Two independent defects have shipped a DEV build to the Store despite a correct-looking command. BOTH checks below are mandatory.

**Three known root causes:**
1. **F119 (0.5.4)**: the `msix_config` key was misspelled `build_windows_args` (correct: `windows_build_args`) -- silently ignored, so no dart-defines reached the inner build. Dart side compiled dev with empty credentials.
2. **F119-b (0.5.5, hardening)**: `secrets.prod.json` contained a JSON key with SPACES (`"comment OR try this"`) plus comment keys -- malformed dart-define-from-file input. Cleaned + gated (`msix_config_test.dart` fails on space/empty secrets keys). NOTE (F119-c correction): the space-key was originally blamed for the 0.5.5 `[DEV]` title, but the 0.5.5 Dart side was actually prod (clean About text, prod data dir); the `[DEV]` title had a third cause:
3. **F119-c (0.5.5 AND 0.5.6 -- the `[DEV]` title)**: the NATIVE window title is compiled from the `SPAMFILTER_APP_ENV` CMake definition, which the Sprint 37 F52 design sourced ONLY from an OS environment variable -- one that `build-windows.ps1` sets but the `msix:create` Store path NEVER set. CMake fell back to `"dev"` and compiled the `[DEV]` title into the native runner while the Dart side was prod. **Fixed Sprint 49**: `runner/CMakeLists.txt` now derives the value from the `APP_ENV` dart-define recorded in `ephemeral/generated_config.cmake` (env var kept as fallback), so the single `windows_build_args` dart-define drives BOTH the Dart AND native sides. The runner also passes its compiled value to Dart (`--native-app-env=`), so Check B below verifies both. All three defect classes are caught pre-build by `test/policy/msix_config_test.dart`; run the full suite before building.

**Check A -- the build log (necessary, not sufficient):**
```powershell
# During msix:create, the log echoes the inner flutter command. Confirm it includes APP_ENV=prod:
#   running "flutter build windows --dart-define=APP_ENV=prod --dart-define-from-file=secrets.prod.json ..."
# A bare "flutter build windows" with no dart-defines => the windows_build_args key is wrong/missing.
```

**Check B -- the COMPILED result (definitive, no GUI needed) [F119-b]:**
The build log shows the *command*, not what *compiled*. Probe the actual compiled binary with the headless `--print-env` flag (added F119-b) BEFORE packaging/submitting:
```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release
.\MyEmailSpamFilter.exe --print-env
# EXPECT for a prod release build (ALL five lines):
#   APP_ENV=prod
#   displaySuffix=            (empty)
#   dataDirSuffix=           (empty)
#   windowTitle=MyEmailSpamFilter
#   NATIVE_APP_ENV=prod      (F119-c: the NATIVE runner's compiled value --
#                             this is the line that would have caught the
#                             [DEV] window title shipped in 0.5.5 and 0.5.6)
# If APP_ENV prints dev -> the dart-define was dropped (F119/F119-b class):
# fix pubspec windows_build_args / secrets.prod.json, rebuild. DO NOT submit.
# If NATIVE_APP_ENV prints dev while APP_ENV is prod -> the CMake derivation
# failed (F119-c class): verify runner/CMakeLists.txt has the dart-define
# derivation and that flutter clean ran (forces CMake reconfigure). DO NOT submit.
```

**Check C -- after install (Step 4.2), final confirmation:** the title bar and About screen must read `MyEmailSpamFilter` / `Version X.Y.Z` with **NO `[DEV]` suffix**, and the app must use the `MyEmailSpamFilter` (not `MyEmailSpamFilter_Dev`) data directory. A `[DEV]` suffix anywhere = the build ran as dev = do not submit.

**Check B, one-shot version (F125, Sprint 54):** `--print-env` above requires five separate lines to be individually read and interpreted correctly under release-day time pressure -- exactly the class of gap that let the F119 family through three times. `--release-self-test` collapses the same checks (plus a version match) into a single PASS/FAIL command:
```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release
.\MyEmailSpamFilter.exe --release-self-test --expected-version=X.Y.Z
# Checks APP_ENV=prod, NATIVE_APP_ENV=prod, both suffixes empty, no [DEV] in
# windowTitle, and the compiled version matches --expected-version. Prints
# one PASS/FAIL line per check, then RESULT: PASS or RESULT: FAIL. Exit code
# 0 on PASS, 1 on any FAIL -- safe to gate a script on.
# DO NOT submit unless RESULT: PASS.
```
This does not replace Check C (the visual/interactive About-screen and Gmail sign-in confirmation) -- it replaces the manual multi-line reading of Check B's `--print-env` output with one command that cannot be partially skipped.

### 4.1 Verify manifest version

```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release

# Extract the AppxManifest.xml from the MSIX. Copy it to a .zip name first:
# Windows PowerShell 5.1 Expand-Archive refuses any extension but .zip
# (".msix is not a supported archive file format" -- hit at the 0.21.0 release).
Copy-Item my_email_spam_filter.msix $env:TEMP\msix_check.zip -Force
Expand-Archive -Path $env:TEMP\msix_check.zip -DestinationPath .\msix_unpack -Force

# Grep the version
Select-String -Path .\msix_unpack\AppxManifest.xml -Pattern 'Version="'
```

The `Identity` element's `Version` attribute should match the target (`0.5.3.0`). Clean up `msix_unpack/` after verification.

### 4.2 Verify OAuth credentials are embedded

The dart-define values end up as UTF-16 strings inside the packaged `flutter_assets/kernel_blob.bin` or embedded in the compiled executable. The simplest sanity check is to:

1. Install the MSIX locally: `Add-AppxPackage .\my_email_spam_filter.msix` (requires a code-signing certificate or dev mode enabled).
2. Launch the app.
3. Attempt Gmail sign-in.
4. Confirm the OAuth browser page opens with the real client ID in the URL (`client_id=577022808534-...` or your project's desktop client ID).

If the browser URL shows `client_id=` with an empty or placeholder value, the `windows_build_args` line in `pubspec.yaml` was missing/misnamed (see F119 note in Step 3 -- the key is `windows_build_args`, not `build_windows_args`) or `secrets.prod.json` was missing. Rebuild from Step 3.

### 4.3 Verify size and structure

```powershell
Get-Item my_email_spam_filter.msix | Format-List Name, Length, LastWriteTime
```

Expected size: ~16-17 MB. A size below 5 MB or above 50 MB is suspicious -- investigate before uploading.

---

## Step 5: Merge develop -> main (Harold only)

Per `CLAUDE.md` branch policy, **only Harold** creates PRs from develop to main. This step documents what Harold does; other team members skip to Step 6 with an already-merged main.

> **[F170, Sprint 61]** In cycle terms this is **Phase 8.1**, and it normally happens EARLIER than
> this step number implies -- in parallel with Phase 8.2 (Backlog Refinement pass 1), before Step 3
> builds the MSIX. The step is numbered 5 here for historical reasons; its real position in the
> cycle is defined in `SPRINT_EXECUTION_WORKFLOW.md` "Phase 8: The Release Cycle". Step 3's
> precondition is what actually enforces the dependency.

```powershell
cd D:\Data\Harold\github\spamfilter-multi
git checkout main
git pull origin main
git merge develop --no-ff -m "chore: release X.Y.Z.0"
git push origin main
git checkout develop
```

The `develop` -> `main` merge can also be a PR merged by Harold on GitHub (the owner merges; Claude never does). Either way, **tag the merge commit on `main` as soon as it exists** (Sprint 79, F288, 2026-10-14). The tag is `vX.Y.Z`, annotated, and names the release version (for example `v0.19.0`; the existing tag `v0.5.0` follows the same form). Use the merge commit SHA from `git log origin/main -1`:

```powershell
git fetch origin
git tag -a vX.Y.Z <merge-commit> -m "Release X.Y.Z"
git push origin vX.Y.Z
```

**Before pulling into the prod worktree, discard its stale local-only leftovers.** Every release build leaves exactly 2 kinds of local-only, uncommitted change in the prod worktree by design (per Step 1's convention: the prod worktree's own `msix_version` bump is never committed there, and `flutter clean`/`flutter pub get` regenerate the 3 Windows plugin-registrant files with machine-local paths):
- `mobile-app/pubspec.yaml` (stale `msix_version` from the LAST release build)
- `mobile-app/windows/flutter/generated_plugin_registrant.cc` / `.h` / `generated_plugins.cmake`

**Pre-approved standing guidance (Harold, 2026-08-14)**: discarding these specific files via `git checkout -- .` in the prod worktree, immediately before a `git pull origin main`, does NOT require asking first -- confirm first that `git status --short` in the prod worktree shows ONLY these known files (nothing else, no unexpected paths) and that `git log HEAD..origin/main` is non-empty (i.e. this is a real fast-forward, not a case where the worktree has diverged local commits that would be lost). If `git status --short` shows anything else, STOP and ask -- that is not the known-safe pattern and may be real uncommitted work.

```powershell
cd D:\Data\Harold\github\spamfilter-multi-prod
git status --short   # confirm ONLY the known files above -- if anything else appears, STOP and ask
git fetch
git log HEAD..origin/main --oneline   # confirm non-empty (a real fast-forward is expected)
git checkout -- .
git checkout main
git pull origin main
```

Now the prod worktree is ready for Step 3 (build MSIX).

---

## Step 6: Upload to Microsoft Partner Center

1. Navigate to https://partner.microsoft.com/dashboard/ and sign in.
2. Apps and games -> select **MyEmailSpamFilter** (product name; ID is stable across submissions).
3. On the app overview, click **Start update** (or "Create a new submission" the first time).
4. The submission form has 4 sections. For a routine version update, only the **Packages** section needs changes; the other three (Pricing and availability, Properties, Store listings) carry over from the previous submission.
5. **Packages** section:
   - Click **Add packages** (or drag-drop the `.msix`).
   - Wait for cert + validation. Takes 1-3 minutes. If validation fails, fix the MSIX per the error message (most common: version number already used -- go back to Step 1 and bump again).
   - Confirm the version number shown matches the target.
6. **Release notes** (Sprint 51 addition -- this was not documented and cost a round-trip during the 0.5.8 release): release notes are NOT in the Packages section. They live in **Store listings -> \<language\> -> "What's new in this version"** (below Description, above Screenshots; **1,500-character limit**, per-language -- currently English (United States) only). **CORRECTED 2026-10-04**: this said 10,000, which is the DESCRIPTION field's limit; Microsoft documents "What's new in this version" at 1,500, and the 0.17.0 notes were refused as 15 over. Gated by `release_notes_test.dart`.
   - **Order matters**: the field only appears once a package is attached to the submission. Upload the MSIX and let validation finish FIRST, then open Store listings.
   - Write for Store users, not for the repo: describe user-visible behavior changes only. Omit internal work (local-DB repairs, CI fixes, provider refactors) -- it is noise on a public listing.
   - Confirm the screenshots carried over from the previous submission while you are on this page. Masters live in `docs/store-assets/windows/` if they need re-uploading.
7. Leave the other sections untouched unless you have specific metadata updates.
8. Click **Submit for certification** (bottom of the overview page). Note the exact button name -- it is "Submit for certification", not "Submit to the Store".
9. Microsoft runs automated + manual review. Turnaround is usually 24-72 hours.

**Submission artifact path** (for future reference / sprint documentation):

```
D:\Data\Harold\github\spamfilter-multi-prod\mobile-app\build\windows\x64\runner\Release\my_email_spam_filter.msix
```

Include the size and version in the sprint retrospective store-submission section.

---

## Step 7: Post-Submission

Within 24 hours of submission:

- [ ] Partner Center shows submission status = "In certification" or further along. If stuck at "Preliminary review" past 24h, investigate.
- [ ] Note the submission timestamp in the sprint retrospective (close-out addendum if the sprint is already closed).

**Timing reference**: `docs/STORE_SUBMISSION_TIMING.md` tracks submit-to-live turnaround
across submissions (observed: ~51 minutes best case, same-day typical, vs Microsoft's stated
"a few hours to 3 business days"). Add a row there at each submission and fill in the
certification time from a DIRECT Partner Center observation.

When certification completes:

- [ ] **If passed**: App is live on the Store within a few hours. Download the Store version on a test machine, sign in, confirm the OAuth flow works end-to-end, confirm the About screen shows the new version.
- [ ] **If failed**: Partner Center emails the contact account with a rejection reason. Common reasons:
  - Missing privacy policy URL -> update in Store listings.
  - Accessibility issue -> fix and resubmit (does not require a version bump if the fix is UI-only and the MSIX is rebuilt from the same source version).
  - Functional failure during review -> fix, bump version (Store does not accept the same version twice), resubmit.
- [ ] **Update `docs/STORE_VERSION_STATUS.md`** -- the Live/certified row: new version, today's date, submission number, and how it was verified (installed-build check is the strongest evidence). This file is a CACHE of what Partner Center actually says; only update it after direct verification there, never from memory or from a prior sprint's notes.
- [ ] Update `docs/ALL_SPRINTS_MASTER_PLAN.md` "Last Completed Sprint" with store release outcome.
- [ ] Bump dev worktree to the next patch version (per Step 1, run Step 1 again with dev now one version ahead of prod). **Also update the Dev row in `docs/STORE_VERSION_STATUS.md`** to match the new `pubspec.yaml` version.
- [ ] Move the CHANGELOG `[Unreleased]` entries under a new `## [X.Y.Z] - YYYY-MM-DD` section and update comparison links.

---

## Troubleshooting

### "No SOURCES given to target: MyEmailSpamFilter" during `flutter pub run msix:create`

**Cause**: `mobile-app/windows/runner/runner.exe.manifest` is missing. The Windows CMakeLists references it directly in `add_executable`.

**Fix**: Sprint 36 corrected the root `.gitignore` to scope `*.manifest` to `Archive/` only and committed `runner.exe.manifest`. If you are on an old branch or checkout where this has not been pulled in, copy the file from a working checkout or pull the Sprint 36 fix.

### Gmail sign-in fails on installed MSIX; OAuth URL shows empty client_id

**Cause**: `windows_build_args` missing/misnamed in `msix_config` in `pubspec.yaml`, OR `secrets.prod.json` missing/malformed.

**Fix**:
1. Verify `pubspec.yaml` line: `windows_build_args: --dart-define=APP_ENV=prod --dart-define-from-file=secrets.prod.json` (F119, Sprint 47: the key is `windows_build_args`, NOT `build_windows_args` -- the wrong key is silently ignored and ships empty credentials + a dev build).
2. Verify `secrets.prod.json` has `WINDOWS_GMAIL_DESKTOP_CLIENT_ID` (not the old `GMAIL_DESKTOP_CLIENT_ID` key).
3. Rebuild from Step 3.

### Partner Center rejects MSIX: "Version already submitted"

**Cause**: The version in `msix_config.msix_version` matches an already-submitted MSIX (including rejected ones).

**Fix**: Bump the version (Step 1) and rebuild. Microsoft does not allow version reuse even after rejection.

### `flutter pub run msix:create` succeeds but no .msix file appears

**Cause**: Typically build failure silently swallowed. Run `flutter build windows --release` directly first to see the actual error.

---

## Appendix: Product Identity (Reference)

From `mobile-app/pubspec.yaml` `msix_config`:

| Field | Value |
|-------|-------|
| display_name | MyEmailSpamFilter |
| publisher_display_name | Kimmey Consulting - Ohio (**must match Partner Center exactly**) |
| identity_name | KimmeyConsulting-Ohio.MyEmailSpamFilter |
| publisher | CN=84EA8722-0CA5-4EC0-9B10-07EE79B66062 |
| logo_path | assets/icon/icon.png |
| capabilities | internetClient, internetClientServer, privateNetworkClientServer |
| store | true |
| install_certificate | false |

These fields rarely change between releases. Do not edit them unless the publisher identity is being reissued.

`identity_name` and `publisher` are assigned by the Store and are how Windows matches an
installed app to its updates. Changing either orphans every installed copy. The publishing
entity of record is `Kimmey Consulting LLC`, but **`publisher_display_name` must carry the
CONSOLE's value (`Kimmey Consulting - Ohio`), not the entity's** -- Partner Center rejects a
package whose manifest disagrees with the account (Submission 26, 2026-09-10). See
`LEGAL_ENTITY.md` for the entity facts and
for why the filed Articles are deliberately NOT in this repository.
