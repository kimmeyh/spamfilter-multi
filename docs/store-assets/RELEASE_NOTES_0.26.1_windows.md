# Release notes -- 0.26.1 -- Microsoft Store

PROVISIONAL, written at Sprint 87 Phase 3.7.0b (2026-11-30) from the approved plan. Derive again from the CHANGELOG
`[Unreleased]` block at Phase 5 and at Phase 8.3 (STORE_RELEASE_PROCESS.md Step 1b).

**Range**: everything after 0.26.0. If 0.26.0 was never published to the Store, widen the range at Phase 8.3 to
everything after the live Store version (`STORE_VERSION_STATUS.md`).

**Excluded from this file**:
- Android-only: the Android build toolchain update and the bundle permission check.
- Developer tools and `chore` entries: the version bump, test and hook changes, and the two retired Android helper
  scripts.

---

The steps for creating a Gmail App Password (Add account, Gmail (IMAP)) are now easy to read when Windows uses dark mode.

If an email server accepts the connection but never answers, the scan now stops waiting after 20 seconds, reports a connection failure for that account, and continues with the others.
