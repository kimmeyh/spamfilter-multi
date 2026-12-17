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

- Source: the `ios-simulator-screens` job in `.github/workflows/ios.yml` (`workflow_dispatch`), on the
  `iPhone 17` Simulator (1206 x 2622, the required medium size) and a 13-inch iPad Simulator (2064 x 2752). The
  integration test renders each screen in Demo Mode with the light theme and writes a PNG at the device's pixel
  ratio; the job uploads them as an artifact. No App Store Connect upload.
- No alpha channel: the PNGs are flattened to RGB before they are committed (the gate checks the color type).
- Data: Demo Mode only. No real account, address or subject.

## Review before commit (F386 R-6)

Each image is opened at full size and checked for: a real email address, a real subject line, `[DEV]`, a personal
name. The result is recorded per file in the Sprint 88 plan, Task 6.
