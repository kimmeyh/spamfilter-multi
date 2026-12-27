# App Store screenshots -- asset specification

**Owner card**: F386 (Sprint 88, Task 6). Gate: `mobile-app/test/policy/ios_listing_assets_test.dart`. Same five
subjects as the Play set (`docs/store-assets/android/ASSET_SPEC.md`) and the Microsoft set
(`docs/store-assets/windows/ASSET_SPEC.md`), so the three listings show the same app (ADR-0042); sizes differ by
store rule only.

## Apple's rules (read 2026-12-16)

Source: https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications/ -- 1 to 10
screenshots per size, `.png` or `.jpeg`, no alpha channel. Re-read the page before each capture.

- iPhone, required: "At least one screenshot for iPhone with Dynamic Island (medium display)": 1179 x 2556 or
  1206 x 2622 portrait. The large Dynamic Island size (1260 x 2736, 1290 x 2796 or 1320 x 2868) is also accepted,
  and supplying it removes the 6.5-inch requirement.
- iPad, "Required if app runs on iPad": 13-inch, 2064 x 2752 or 2048 x 2732 portrait. The app runs on iPad
  (q38 = b, iPad only, recorded 2026-12-15).

## Slots (5 per device, this order)

- `iphone_01_choose_provider.png` / `ipad_01_choose_provider.png` -- Choose provider (AOL, Gmail, Yahoo, iCloud,
  Custom IMAP).
- `iphone_02_scan_results.png` / `ipad_02_scan_results.png` -- results of the Demo Mode scan (59 sample messages).
- `iphone_03_review_no_rule.png` / `ipad_03_review_no_rule.png` -- the results filtered to "No rule".
- `iphone_04_manage_rules.png` / `ipad_04_manage_rules.png` -- Settings > Manage Rules.
- `iphone_05_background_scan.png` / `ipad_05_background_scan.png` -- Settings > Background.

## Capture

- Source: the "Capture the App Store screens" step of the `ios-simulator-screens` job in
  `.github/workflows/ios.yml` (`workflow_dispatch`, `testflight` left false), on the `iPhone 17` Simulator
  (1206 x 2622, the required medium size) and a 13-inch iPad Simulator ("iPad Pro 13-inch (M5)", else "iPad Air
  13-inch (M4)"; the step fails when neither exists, it never falls back to another size). The test,
  `mobile-app/integration_test/ios_store_screens_test.dart`, boots the whole app on a temp database, walks Demo Mode
  with the light theme forced and no DEBUG ribbon, and writes each screen at the device's pixel ratio. It fails on a
  size Apple does not accept. `APP_ENV=prod` as in the shipped iOS build, so no `[DEV]` marker. The files land in
  the `ios-simulator-screens-and-logs` artifact, folder `store/`, already under the slot names above. No App Store
  Connect upload.
- No alpha channel: the test writes 24-bit RGB PNGs itself (color type 2; the gate checks it).
- Slot 05 shows the "Scan every" control: the test seeds the Demo account's background setting on, instead of
  tapping the switch (a tap asks for notification permission and submits a background task on the Simulator).
- Rehearsal: the same test runs on Windows desktop (`-d windows`, label `windows`, without `APP_ENV=prod`) to prove
  the navigation before a macOS run is spent.
- Data: Demo Mode only. No real account, address or subject.
- Last capture: run 52059534094 (2026-12-27, commit d880a83f, after the register q45 layout fix), iPhone 17
  (1206 x 2622) and "iPad Pro 13-inch (M5)" (2064 x 2752), iOS 26.5, app version 0.27.0. The 10 files in this
  folder come from that run. (First capture: run 50017474932, 2026-12-17.)

## Review before commit (F386 R-6)

Each image is opened at full size and checked for: a real email address, a real subject line, `[DEV]`, a personal
name. The result is recorded per file in the Sprint 88 plan, Task 6.
