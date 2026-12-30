# Microsoft Store listing screenshots -- asset specification

**Owner card**: F386 (Sprint 88, Task 6). Gate: `mobile-app/test/policy/windows_listing_assets_test.dart`.
Same slot story as the Play set (`docs/store-assets/android/ASSET_SPEC.md`) and the App Store set
(`docs/store-assets/ios/ASSET_SPEC.md`), so the three listings show the same app (ADR-0042); sizes differ by store
rule only.

## Microsoft's rules (read 2026-12-13)

Source: Microsoft Learn, "Screenshots and images" for MSIX Store listings
(learn.microsoft.com, page updated 2026-08-24):

- "Desktop 1366 x 768 pixels or larger. Supports 4K images (3840 x 2160)."
- Format: ".png".
- Up to 10 screenshots per language.

Re-read the page before each capture; a changed rule changes the gate.

## Slots (7 files, this order)

| File | Screen | What it shows |
|---|---|---|
| `01_choose_provider.png` | Choose provider (Add Account) | AOL, Gmail, Yahoo, iCloud, Custom IMAP |
| `02_demo_ready_to_scan.png` | Demo account scan screen | "Ready to Scan", DEMO MODE badge, Read-Only mode |
| `03_scan_results.png` | Scan results after the demo scan | matched rules, counts per category |
| `04_email_quick_actions.png` | One result opened | the quick actions to add a rule or a safe sender |
| `05_manage_rules.png` | Settings > Manage Rules | the rule list with search |
| `06_settings_general.png` | Settings > General | Rules Management, export folder, Scan History retention (the "Privacy policy" row is below the fold at this size) |
| `07_help.png` | Help, opened from the account list | the Help screen's first page (Help opens at the section of the screen it came from) |

## Capture rules

- Size: the app's client area of a maximized window on a 1920 x 1080 display, 1920 x 991 (the window capture is
  1938 x 1038 with a 9 px off-screen border; crop (9, 38) to (1929, 1029) removes the border and the title bar).
  It meets "1366 x 768 or larger". All 7 files use ONE size. The F386 set (2026-12-16) is 1920 x 991.
- No alpha channel: save as 24-bit RGB (PNG color type 2). The 0.5.7 set was 32-bit RGBA (color type 6) with
  `07_help.png` at 1533 x 800; the F386 recapture replaced both.
- Build: a prod-environment build (`build-windows.ps1 -Environment prod`). The crop removes the title bar, so a
  `[DEV]` suffix cannot appear; the prod build is still used so the screens are the ones that ship.
- Empty prod data: after the backup, the prod folder is moved aside and an empty one holding only
  `.migration_complete` is created. Without that marker the first launch copies the legacy
  `%APPDATA%\com.example\spam_filter_mobile` data into the capture (`app_identity_migration.dart`).
- Input: at 125% display scaling, coordinate clicks miss; drive the app by accessible names (WinWright
  `ww_invoke`), and keep the pointer off the taskbar and the title-bar buttons.
- Data: Demo Mode only (59 sample messages). No real account, address or subject is visible.
- Data safety: the prod data folder `%APPDATA%\MyEmailSpamFilter\MyEmailSpamFilter\` is copied to a dated backup
  BEFORE the build is launched, and restored AFTER the capture; file count and total size are compared and recorded.
- Theme: Windows set to Light for the capture (the app follows the system theme, `main.dart:708`), and set back
  to the previous mode after. The before and after values are recorded.

## Review before commit (F386 R-6)

Each image is opened at full size and checked for: a real email address, a real subject line, `[DEV]`, a personal
name, a file path with a user name. The result is recorded per file in the Sprint 88 plan, Task 6.
