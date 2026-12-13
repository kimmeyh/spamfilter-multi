# Release notes -- 0.26.1 -- Google Play

Derived 2026-12-12 at Sprint 87 Phase 8.2 from the finished CHANGELOG `[Unreleased]` block (STORE_RELEASE_PROCESS.md
Step 1b, GOOGLE_PLAY_RELEASE_PROCESS.md Step 2). Replaces the provisional text written at Phase 3.7.0b.

**Range**: everything after 0.26.0 (versionCode 24). This build is versionCode 26 (25 was used only for the
rejected TestFlight upload, never for Play).

**Excluded from this file**:
- Windows-only and iPhone-only: none of the user-facing fixes are platform-only; the iPhone purpose strings are
  TestFlight only.
- Developer tools and `chore` / `test` / `docs` entries: the version bump, the Android build toolchain update, the
  bundle permission check, the CI runner fix, test, hook and task clock changes, and the two retired Android helper
  scripts.
- Cut for the 500-character limit: the "could not save the sign-in type" message.

Paste the en-US block below into the Play Console release-notes field, tags included.

---

<en-US>
If an email server connects but never answers, the scan stops after 20 seconds and says so instead of blaming your internet connection.

A new Gmail account added with an App Password now scans its Spam folder on the first scan.

Results screen confirmations no longer pile up when you add many rules in a row.

Dark mode: the Gmail App Password help and the Setup dialog steps are easy to read.
</en-US>
