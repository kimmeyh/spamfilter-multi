# Release notes -- 0.27.0 -- App Store (iPhone and iPad)

PROVISIONAL, written at Sprint 88 Phase 3.7.0b (2026-12-15) from the approved plan. New in Sprint 88: the first
per-store notes file for iOS (plan "Start of sprint"). Derive again from the CHANGELOG `[Unreleased]` block at Phase 5
and at Phase 8.3.

**Range**: 0.27.0 is the first App Store submission (Task 5, F67d). App Store Connect shows no "What's New" field for a
first version (unverified; Task 5 settles it in App Store Connect), so this text is for TestFlight "What to Test" and becomes the "What's New" text from the next version.
Not yet gated by `release_notes_test` (which checks Windows and Play only).

**Excluded from this file**:
- Windows-only and Android-only: none planned.
- Developer tools and `chore` entries: the version bump, the GitHub Actions update, the iOS build-number input, store
  screenshots, test and hook changes.

---

Background scans now run on iPhone and iPad when iOS gives the app background time. Each run scans one account, in turn. Settings > Background warns you when Background App Refresh is off for the app.

You now get a notification when a scan finds results, the same as on Windows and Android.

Settings > Privacy & Logging now has a "Privacy policy" link that opens the app's privacy policy in your browser.
