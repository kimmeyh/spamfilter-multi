/// F161 (Sprint 61): the SHARED per-account background-scan core, used by both
/// platform workers (Windows Task Scheduler worker, Android WorkManager worker).
///
/// Extracted VERBATIM from `BackgroundScanWindowsWorker._scanAccount` rather
/// than duplicated into the Android worker. The duplication would have been
/// exactly where the Sprint 60 failure class breeds: two orchestrations of the
/// same scan drift apart one edit at a time until one platform silently skips
/// a step the other performs (the accounts-FK bug lived in precisely such a
/// platform-local orchestration for months). One core, two thin platform
/// wrappers (ADR-0042: fork at the narrowest possible point).
///
/// What this core deliberately does NOT contain: scheduling (per-platform by
/// necessity -- the factory in `background_scan_scheduler.dart`), platform
/// notifications, the Windows per-account file log, and the Windows Excel
/// export. Those stay in the platform workers.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:logger/logger.dart';

import '../../adapters/email_providers/spam_filter_platform.dart'
    show AuthenticationException, GmailSignInRequiredException;
import '../../adapters/email_providers/platform_registry.dart' show PlatformRegistry;
import '../../adapters/storage/secure_credentials_store.dart';
import '../../util/redact.dart';
import '../providers/email_scan_provider.dart';
import '../providers/rule_set_provider.dart';
import '../storage/database_helper.dart';
import '../storage/scan_result_store.dart';
import '../storage/settings_store.dart';
import 'diagnostic_logger.dart';
import 'email_scanner.dart';
import 'gmail_sign_in_notifier.dart';
import 'scan_complete_notifier.dart' show ScanNotificationOutcome;
import 'scan_coordinator.dart';

/// Result of scanning a single account in the background.
///
/// Public equivalent of the Windows worker's former private `_ScanResult`,
/// promoted so both platform workers consume the same type.
class AccountScanOutcome {
  final int emailsProcessed;
  final int deletedCount;
  final int movedCount;
  final int safeCount;
  final int unmatchedCount;
  final int errorCount;

  /// The provider the scan ran through -- exposed because the Windows worker
  /// reads auth failures and the Excel exporter off it after the scan.
  final EmailScanProvider scanProvider;

  /// MV74-2 (Sprint 74): non-null when the account was deliberately NOT
  /// scanned because an interactive scan was live on it (ADR-0039 amendment).
  /// All counts are zero. Not a failure: the run did what it should.
  final String? skippedReason;

  bool get skipped => skippedReason != null;

  /// F239 (Sprint 75): the skip is because Gmail needs the user to sign in
  /// again -- NOT because the account was busy. [BackgroundScanCore.scanAccount]
  /// must not wait and retry this one: only the user can fix it.
  final bool needsSignIn;

  /// F238 (Sprint 75): the scan was STOPPED on request (so a manual scan
  /// could start). Like [needsSignIn], never retried after the busy wait --
  /// the user is scanning this account by hand right now.
  final bool stopped;

  /// F67c (Sprint 88): the scan was stopped by the background run's time limit
  /// (`PlatformCapabilities.backgroundRunTimeLimit`, iOS only). Always with
  /// [stopped]. The iOS worker retries this account first on its next run.
  final bool timeLimited;

  const AccountScanOutcome({
    required this.emailsProcessed,
    required this.deletedCount,
    required this.movedCount,
    required this.safeCount,
    required this.unmatchedCount,
    required this.errorCount,
    required this.scanProvider,
    this.skippedReason,
    this.needsSignIn = false,
    this.stopped = false,
    this.timeLimited = false,
  });

  /// A deliberate skip -- see [skippedReason].
  AccountScanOutcome.skipped(String reason, EmailScanProvider provider,
      {this.needsSignIn = false, this.stopped = false, this.timeLimited = false})
      : emailsProcessed = 0,
        deletedCount = 0,
        movedCount = 0,
        safeCount = 0,
        unmatchedCount = 0,
        errorCount = 0,
        scanProvider = provider,
        skippedReason = reason;
}

class BackgroundScanCore {
  BackgroundScanCore._();

  /// What a worker does AFTER an account scan (review I-1, Sprint 74) -- a
  /// seam so both branches are testable rather than guarded by source text:
  ///   - a deliberate SKIP (a live interactive scan on the account) exports
  ///     nothing and notifies nothing -- otherwise the user would get a
  ///     "0 processed" notification every cycle while scanning by hand;
  ///   - a real scan runs the export (F206: this call is what makes Android's
  ///     background export exist at all) and then the notification.
  static Future<void> completeAccount(
    AccountScanOutcome outcome, {
    required Future<void> Function() export,
    required Future<ScanNotificationOutcome> Function() notify,
  }) async {
    void postLog(String detail) => unawaited(DiagnosticLogger.log(
          kind: DiagnosticLogger.kindScan,
          context: 'scan/post',
          detail: detail,
        ));
    // F248: whether the export and the "scan complete" notification ran --
    // a stopped or skipped scan deliberately does neither (F238 / MV74-2).
    if (outcome.skipped) {
      postLog('no export, no notification '
          '(${outcome.stopped ? 'stopped' : 'skipped'}: '
          '${DiagnosticLogger.scrub(outcome.skippedReason ?? '')})');
      return;
    }
    await export();
    postLog('export step done');
    // Sprint 79 7.7.1 M-4: the real outcome, not an unconditional "done".
    postLog(switch (await notify()) {
      ScanNotificationOutcome.posted => 'notification posted',
      ScanNotificationOutcome.skippedByChoice =>
        'notification skipped (your notification choice: nothing to review)',
      ScanNotificationOutcome.failed =>
        'notification NOT posted (reason on the line above)',
    });
  }

  static final Logger _logger = Logger();

  /// Resolve an account's platform id from the credential store, falling back
  /// to inference from the `{platform}-{email}` accountId form.
  ///
  /// Shared because BOTH workers need it before they can construct a scanner.
  /// The inference guard (dash must precede the '@') is the PR #335 rule: a
  /// dash inside a plain email ("my-name@gmail.com") must never be read as a
  /// platform prefix. Returns null when no platform can be determined -- the
  /// caller skips the account rather than guessing.
  /// Sprint 74 MV review (finding 2): is a scan-lock refusal a SKIP? Only
  /// when another scan actually holds the account. A lock that could not be
  /// checked (a database error) is a failure, and is rethrown so the workers
  /// count it as one -- and the Windows "database is locked" retry sees it.
  @visibleForTesting
  static bool isSkipRefusal(ScanAccountBusyException e) =>
      e.blockingScan != null;

  static Future<String?> resolvePlatformId(
    SecureCredentialsStore credStore,
    String accountId,
  ) async {
    final stored = await credStore.getPlatformId(accountId);
    if (stored != null && stored.isNotEmpty) return stored;

    final atIndex = accountId.indexOf('@');
    final dashIndex = accountId.indexOf('-');
    if (dashIndex > 0 && (atIndex < 0 || dashIndex < atIndex)) {
      return accountId.substring(0, dashIndex);
    }
    return null;
  }

  /// Scan one account with its effective BACKGROUND settings.
  ///
  /// Body extracted verbatim from `BackgroundScanWindowsWorker._scanAccount`
  /// (F161): effective scan mode / folders / days-back resolved with
  /// `isBackground: true`, a headless [EmailScanProvider] (no UI listeners),
  /// and the shared [EmailScanner] pipeline with `scanType: 'background'`.
  /// Persistence happens INSIDE the shared scanner (it initializes the
  /// provider's persistence with the database helper), so both platforms
  /// persist scan_results, email_actions, and unmatched_emails identically --
  /// the invariant Sprint 60's accounts-FK bug taught us to guard.
  ///
  /// Harold, Sprint 74 MV round 4 (2026-09-28): *"if either of the N account
  /// scans finds the DB busy it waits random number of minutes between 2 and
  /// 6 minutes then starts (won't worry about conflict if they still
  /// conflict)"*. "Busy" is either case below, on the FIRST attempt:
  ///   - another scan holds this account (the early check or the scan lock
  ///     refused it -- both return a skip), or
  ///   - SQLite reported "database is locked" anywhere in the attempt.
  /// The scan then waits [busyRetryDelay] (random, 2:00 to 6:00) and runs
  /// ONCE more, through the same lock -- "starts" never means bypassing the
  /// lock, which would reopen two sessions on one account. If that attempt is
  /// busy too, its outcome stands (a skip, or the lock error rethrown).
  /// The random delay also spreads out the Doze batch, which delivers every
  /// account's alarm at the same moment.
  ///
  /// Replaces the Windows-only F98/F101 loop (15 attempts, 1 minute apart);
  /// one shared rule for both platforms (ADR-0042).
  ///
  /// Android caveat: a WorkManager worker has about 10 minutes without a
  /// foreground service, so a 6-minute wait leaves about 4 for the scan.
  ///
  /// [skipAfterWait] (Sprint 79, Harold A = 1): asked once, AFTER the busy
  /// wait and before the retry. A non-null result is the skip reason: the
  /// account is no longer due, usually because the scan that made this one
  /// wait has just completed it. Without it a periodic run that arrived
  /// during a scan waited, then scanned the account again minutes after that
  /// scan finished (emulator, 2026-10-14 10:21: 254 s wait, rescan 3.5
  /// minutes after completion). Android passes its entry check
  /// (`recentScanShouldSkip`); Windows passes null -- it has one scheduler
  /// per account and no recent-scan rule, so its behavior is unchanged. A
  /// check that throws does not skip: making sure a scan happens wins.
  ///
  /// [timeLimit] (F67c, Sprint 88; iOS only, `PlatformCapabilities
  /// .backgroundRunTimeLimit`): the time this scan may use. With it set, the
  /// run cannot wait minutes, so (1) a spacing wait becomes a SKIP, (2) a busy
  /// first attempt is NOT retried (its skip stands), and (3) when the limit
  /// passes, the running scan is asked to stop and returns a `timeLimited`
  /// skip whose row reads [timeLimitReason]. Null (Windows, Android): the
  /// waits and the 30-minute timeout below are unchanged.
  static Future<AccountScanOutcome> scanAccount({
    required String accountId,
    required String platformId,
    required RuleSetProvider ruleSetProvider,
    required SettingsStore settingsStore,
    ScanResultStore? scanResultStore,
    Future<String?> Function()? skipAfterWait,
    Duration? timeLimit,
  }) async {
    Future<AccountScanOutcome> attempt() => _scanAccountOnce(
          accountId: accountId,
          platformId: platformId,
          ruleSetProvider: ruleSetProvider,
          settingsStore: settingsStore,
          scanResultStore: scanResultStore,
          timeLimit: timeLimit,
        );

    // Sprint 76 (Harold Q3, 2026-10-05): "when emails arrive is the best
    // possible position - if < 5 minutes can it delay until 5 minutes before
    // starting the scan". Never skip: wait out the rest of the 5 minutes
    // since this account's last completed scan (any type), then scan.
    final spacing = await _spacingWait(accountId, scanResultStore);
    if (spacing > Duration.zero && timeLimit != null) {
      // F67c: a time-limited run cannot wait minutes; the next run scans it.
      // 5.1.2 F11 (Sprint 88): the reason is shown to the user by the iOS
      // Test Background Scan snackbar, so it says when to try again; the
      // log keeps the internal "(time-limited run, no wait)" note.
      final waitMinutes = (spacing.inSeconds / 60).ceil();
      final reason = 'the last scan of this account finished less than '
          '${kMinScanSpacing.inMinutes} minutes ago. Try again in '
          '$waitMinutes minute${waitMinutes == 1 ? '' : 's'}.';
      unawaited(DiagnosticLogger.scanEvent(
          scanType: 'background',
          accountId: accountId,
          stage: 'skip',
          detail: '$reason (time-limited run, no wait)'));
      return AccountScanOutcome.skipped(reason, EmailScanProvider());
    }
    if (spacing > Duration.zero) {
      unawaited(DiagnosticLogger.scanEvent(
        scanType: 'background',
        accountId: accountId,
        stage: 'spacing',
        detail: 'waiting ${spacing.inSeconds}s (last scan of this account '
            'finished less than ${kMinScanSpacing.inMinutes} minutes ago)',
      ));
      await busyWait(spacing);
    }

    String busyBecause;
    try {
      final first = await attempt();
      // F239 / F238: a sign-in skip or a stopped scan is not "busy" --
      // waiting and scanning again cannot be what the user wants.
      if (!first.skipped || first.needsSignIn || first.stopped) return first;
      // F67c: no busy retry inside a time-limited run; the skip stands.
      if (timeLimit != null) return first;
      busyBecause = first.skippedReason!;
    } catch (e) {
      if (!isDatabaseLocked(e) || timeLimit != null) rethrow;
      busyBecause = 'database is locked';
    }
    // Sprint 76: the spacing wait and the busy wait share one budget, so a
    // WorkManager worker (about 10 minutes) still has time left to scan.
    final wait = cappedBusyWait(busyRetryDelay(), alreadyWaited: spacing);
    _logger.i('Background scan of ${Redact.accountId(accountId)} found it '
        'busy ($busyBecause); waiting ${wait.inSeconds}s, then one more '
        'attempt');
    unawaited(DiagnosticLogger.scanEvent(
      scanType: 'background',
      accountId: accountId,
      stage: 'busy-retry',
      detail: 'waiting ${wait.inSeconds}s (${DiagnosticLogger.scrub(busyBecause)})',
    ));
    await busyWait(wait);
    if (skipAfterWait != null) {
      String? reason;
      try {
        reason = await skipAfterWait();
      } catch (e) {
        _logger.w('Post-wait recent-scan check failed, scanning anyway: $e');
        // Sprint 79 7.7.1 M-3: also to the diagnostic file, like the entry
        // check's failure -- on Android logcat is unreachable.
        unawaited(DiagnosticLogger.scanEvent(
          scanType: 'background',
          accountId: accountId,
          stage: 'skip-check',
          detail: 'post-wait check failed, scanning anyway: '
              '${DiagnosticLogger.describeError(e)}',
        ));
      }
      if (reason != null) {
        _logger.i('Background scan of ${Redact.accountId(accountId)} '
            'SKIPPED after the wait: $reason');
        unawaited(DiagnosticLogger.scanEvent(
          scanType: 'background',
          accountId: accountId,
          stage: 'skip',
          detail: 'after the wait: ${DiagnosticLogger.scrub(reason)}',
        ));
        return AccountScanOutcome.skipped(reason, EmailScanProvider());
      }
    }
    return attempt();
  }

  /// Sprint 76 (Harold Q3): minimum time between the end of an account's last
  /// scan and the start of its next background scan.
  static const Duration kMinScanSpacing = Duration(minutes: 5);

  /// Sprint 76: total waiting allowed before a background scan (spacing plus
  /// busy retry) -- the old busy-retry maximum, so the worst case is unchanged.
  static const Duration kMaxTotalWait = Duration(minutes: 6);

  /// How long to wait so the scan starts [kMinScanSpacing] after the last
  /// completed scan ended. Zero when there is none, it is older, or the clock
  /// says it ended in the future.
  @visibleForTesting
  static Duration spacingWaitFor({DateTime? lastCompletedAt, required DateTime now}) {
    if (lastCompletedAt == null) return Duration.zero;
    final elapsed = now.difference(lastCompletedAt);
    if (elapsed.isNegative || elapsed >= kMinScanSpacing) return Duration.zero;
    return kMinScanSpacing - elapsed;
  }

  /// The busy-retry wait, reduced so spacing + busy never exceeds
  /// [kMaxTotalWait].
  @visibleForTesting
  static Duration cappedBusyWait(Duration wanted, {required Duration alreadyWaited}) {
    final left = kMaxTotalWait - alreadyWaited;
    if (left <= Duration.zero) return Duration.zero;
    return wanted > left ? left : wanted;
  }

  static Future<Duration> _spacingWait(
      String accountId, ScanResultStore? scanResultStore) async {
    try {
      final store = scanResultStore ?? ScanResultStore(DatabaseHelper());
      final last = await store.getLatestCompletedScan(accountId);
      final at = last?.completedAt;
      return spacingWaitFor(
        lastCompletedAt:
            at == null ? null : DateTime.fromMillisecondsSinceEpoch(at),
        now: DateTime.now(),
      );
    } catch (e) {
      // Best effort: spacing is a courtesy; an unreadable history must not
      // stop the scan.
      _logger.w('Scan spacing check failed: $e');
      return Duration.zero;
    }
  }

  /// The wait before the one retry: random, 2:00 to 6:00 (Harold). A seam so
  /// tests need not wait minutes.
  @visibleForTesting
  static Duration Function() busyRetryDelay = randomBusyRetryDelay;

  /// How the wait is taken. A seam for tests.
  @visibleForTesting
  static Future<void> Function(Duration) busyWait =
      (d) => Future<void>.delayed(d);

  static final Random _random = Random();

  /// A uniformly random delay from 2:00 to 6:00 inclusive, to the second.
  static Duration randomBusyRetryDelay() =>
      Duration(seconds: 120 + _random.nextInt(241));

  /// True if [error] is (or wraps) a SQLite "database is locked" error.
  /// Moved here from the Windows worker (F98) so both platforms share it.
  static bool isDatabaseLocked(Object error) {
    final s = error.toString().toLowerCase();
    return s.contains('database is locked') || s.contains('(code 5)');
  }

  /// R-4 (Sprint 83): the platform ids served by `GenericIMAPAdapter`
  /// (`platform_registry.dart`), whose `AuthenticationException` is a refused
  /// login. Gmail OAuth and the demo platform are not in it. Sprint 83 7.7.1:
  /// the registry owns the list; this is an alias, not a copy.
  static const Set<String> imapPlatformIds = PlatformRegistry.imapPlatformIds;

  /// R-4 (Sprint 83): the skip reason for an IMAP login the provider refused.
  static const String imapSignInRequiredReason =
      'The email server rejected the sign-in; enter the password again';

  /// R-4: the name the notification uses for the provider. Only the title
  /// needs a name; an unknown platform id reads as "Email".
  static String _imapProviderName(String platformId) =>
      switch (platformId.toLowerCase()) {
        'aol' => 'AOL',
        'yahoo' => 'Yahoo',
        'icloud' => 'iCloud',
        'outlook' => 'Outlook',
        'gmail-imap' => 'Gmail',
        _ => 'Email',
      };

  /// F342 (Sprint 84): the providers of the scans running in THIS isolate,
  /// by account id, so the Android worker's stop handler can close the row
  /// of a scan WorkManager is killing. Written only by [_scanAccountOnce];
  /// read only by [closeInFlightScansAsInterrupted]. Windows (a separate
  /// process per run, no WorkManager) never reads it.
  static final Map<String, EmailScanProvider> _inFlightScans = {};

  /// F342 (Sprint 84): the reason written on a scan row when Android stopped
  /// the background worker (WorkManager stop reason, e.g. Doze or battery
  /// saver) while the scan ran. Shown on the scan's row in Scan History.
  static const String stoppedByPhoneReason =
      'The phone stopped this background scan before it finished. The next '
      'scan will try again.';

  /// F342 (Sprint 84, 7.7.1 M1): the reason written when the APP cancelled the
  /// work (the user turned background scanning off, which calls
  /// `cancelDetailed` in `background_scan_scheduler.dart`). It makes no
  /// promise of a next scan, because there may not be one.
  static const String stoppedByAppReason =
      'Background scanning was turned off while this scan ran.';

  /// F67c (Sprint 88): the reason written on the row of a scan stopped by the
  /// background run's time limit (iOS). Shown in Scan History.
  static const String timeLimitReason =
      'The background time limit ended this scan before it finished. A later '
      'background scan tries again.';

  /// F67c: how often a time-limited scan is asked again to stop until it ends
  /// (the scanner has no lease to cancel while it is still connecting). A
  /// seam for tests.
  @visibleForTesting
  static Duration timeLimitStopRetry = const Duration(seconds: 1);

  /// F342 (Sprint 84): mark the `in_progress` row of every scan running in
  /// this isolate `interrupted`, so the row is closed within seconds and a
  /// busy retry no longer waits out the heartbeat window. A Doze-alarm run is
  /// still governed by the recent-scan check, not by this close. Returns the
  /// rows closed. Throws the first database error after trying every scan;
  /// when some rows did close first, their count is logged before the throw
  /// (7.7.1 L1). [reason] is the text stored on the row (default: the phone
  /// stopped the scan).
  static Future<int> closeInFlightScansAsInterrupted(
      DatabaseHelper databaseHelper,
      {String reason = stoppedByPhoneReason}) async {
    var closed = 0;
    Object? firstError;
    for (final provider in _inFlightScans.values.toList()) {
      final id = provider.currentScanResultId;
      if (id == null) continue;
      try {
        // Conditional on `in_progress`: a scan that finished a moment before
        // the stop keeps its own status (unlike
        // `ScanResultStore.markScanCancelled`, which writes unconditionally).
        final db = await databaseHelper.database;
        final n = await db.update(
          'scan_results',
          {'status': 'interrupted', 'error_message': reason},
          where: 'id = ? AND status = ?',
          whereArgs: [id, 'in_progress'],
        );
        if (n > 0) closed++;
      } catch (e) {
        firstError ??= e;
      }
    }
    if (firstError != null) {
      // The caller sees only the error, so the rows that DID close are
      // reported here, before the rethrow.
      _logger.w('[worker/android] closed $closed in-progress scan row(s) '
          'before a database error: $firstError');
      throw firstError;
    }
    return closed;
  }

  /// Test seam: how many scans this isolate has registered.
  @visibleForTesting
  static int get debugInFlightCount => _inFlightScans.length;

  /// Test seam: register [provider] as running for [accountId].
  @visibleForTesting
  static void debugRegisterInFlight(
          String accountId, EmailScanProvider provider) =>
      _inFlightScans[accountId] = provider;

  /// Test seam: forget every registered scan.
  @visibleForTesting
  static void debugClearInFlight() => _inFlightScans.clear();

  static Future<AccountScanOutcome> _scanAccountOnce({
    required String accountId,
    required String platformId,
    required RuleSetProvider ruleSetProvider,
    required SettingsStore settingsStore,
    ScanResultStore? scanResultStore,
    Duration? timeLimit,
  }) async {
    _logger.i(
        'Scanning account: ${Redact.accountId(accountId)} (platform: $platformId)');

    // MV74-2 (Sprint 74, Harold Q3 -- ADR-0039 amendment): YIELD to a live
    // interactive scan on this account. The UI's ScanCoordinator cannot see
    // this scan -- it runs in a separate isolate (Android WorkManager) or
    // process (Windows Task Scheduler) -- so without this check a manual scan
    // and a background scan could hold two IMAP sessions on one account, the
    // Sprint 61 session-cap failure. The shared database row's heartbeat is
    // the only signal both sides can read. Checked BEFORE any connection.
    //
    // Harold Q4 (Sprint 74 MV): widened to a live scan of ANY type, including
    // another BACKGROUND scan -- the periodic task, the F235 Doze one-off and
    // Test Background Scan are separate WorkManager chains, and four ran on
    // one account inside a minute on the Fold8. This is only the cheap early
    // skip; the atomic claim in EmailScanProvider.startScan decides.
    final store = scanResultStore ?? ScanResultStore(DatabaseHelper());
    final live = await store.getActiveScanForAccount(accountId);
    if (live != null) {
      final reason = 'a ${live.scanType} scan is in progress on this account '
          '(scan id ${live.id})';
      _logger.i('Background scan SKIPPED for ${Redact.accountId(accountId)}: '
          '$reason');
      unawaited(DiagnosticLogger.scanEvent(
          scanType: 'background',
          accountId: accountId,
          stage: 'skip',
          detail: reason));
      return AccountScanOutcome.skipped(reason, EmailScanProvider());
    }

    // Sprint 83 7.7.1 (Harold Q2 = 1): an IMAP account flagged "Sign In
    // Again" gets NO background login until the user signs in again (a
    // re-save clears the flag; so does any successful login, such as a
    // manual scan). Before, every background run sent the refused password
    // again, and each refusal counted toward the provider's lockout. The user
    // is still reminded once a day, as for the first refusal. A flag that
    // cannot be READ lets the scan go ahead (the login decides, as before);
    // it is logged. Gmail is unchanged: its renewal sends no password.
    if (imapPlatformIds.contains(platformId)) {
      bool flagged;
      try {
        flagged = await settingsStore.getGmailSignInRequired(accountId);
      } catch (e) {
        _logger.w('Sign-in state not readable for '
            '${Redact.accountId(accountId)} ($e); scanning');
        flagged = false;
      }
      if (flagged) {
        _logger.i('Background scan SKIPPED for ${Redact.accountId(accountId)} '
            'before login: $imapSignInRequiredReason');
        unawaited(DiagnosticLogger.scanEvent(
            scanType: 'background',
            accountId: accountId,
            stage: 'skip',
            detail: 'flagged, no login: $imapSignInRequiredReason'));
        await GmailSignInNotifier.notifyIfDue(
            accountId: accountId,
            settingsStore: settingsStore,
            providerName: _imapProviderName(platformId));
        return AccountScanOutcome.skipped(
            imapSignInRequiredReason, EmailScanProvider(),
            needsSignIn: true);
      }
    }

    // Get effective background scan settings for this account
    final scanMode = await settingsStore.getEffectiveScanMode(
      accountId,
      isBackground: true,
    );
    final folders = await settingsStore.getEffectiveFolders(
      accountId,
      isBackground: true,
    );

    // [NEW] ISSUE #153: Load days-back setting for background scans
    final daysBack = await settingsStore.getEffectiveDaysBack(
      accountId,
      isBackground: true,
    );

    _logger.d(
        'Scan mode: ${scanMode.name}, folders: $folders, daysBack: $daysBack');

    // Create a headless scan provider (no UI listeners in background mode)
    final scanProvider = EmailScanProvider();
    scanProvider.initializeScanMode(mode: scanMode);

    // F175 (Sprint 62): hard timeout on the whole background scan. A hung
    // scan (dead socket, provider stall) used to sit `in_progress` forever
    // with no error; now it is failed loudly. Dart's timeout does not
    // cancel the underlying work -- if the zombie scan later completes it
    // will honestly overwrite the row to completed -- but the WORKER is
    // unblocked and the row records the timeout.
    //
    // F221 (Sprint 70) -- SUPERSEDED: this comment used to read *"Manual
    // scans deliberately have no timeout wrap: a user is watching and can
    // cancel."* That premise was wrong once the user navigates away, and
    // Harold reversed the decision on 2026-09-17 (Class-2). Manual scans now
    // take the SAME 30-minute timeout, applied in `startRealScan`
    // (`scan_progress_screen.dart`) -- a top-level function, so the timeout
    // survives the screen being left. Both paths read
    // ScanCoordinator.scanTimeout, so they tighten together.
    //
    // F67c (Sprint 88): with [timeLimit] set (iOS), a timer asks the scan to
    // stop when the limit passes, and asks again every [timeLimitStopRetry]
    // until the scan ends: before the scan claims its lease there is nothing
    // to cancel, and the claim resets the pending reason. The scanner stops at
    // its next check point (worst case one fetch batch later) through the F238
    // path, which records [timeLimitReason] on the row.
    var timeLimitFired = false;
    Timer? stopTimer;
    if (timeLimit != null) {
      stopTimer = Timer(timeLimit, () {
        timeLimitFired = true;
        unawaited(DiagnosticLogger.scanEvent(
            scanType: 'background',
            accountId: accountId,
            stage: 'time-limit',
            detail: 'stop requested after ${timeLimit.inSeconds}s'));
        scanProvider.requestStop(timeLimitReason);
        stopTimer = Timer.periodic(timeLimitStopRetry,
            (_) => scanProvider.requestStop(timeLimitReason));
      });
    }
    try {
      // F342 (7.7.1 L3): registered INSIDE the try, so the `finally` below
      // unregisters it even when the EmailScanner constructor throws.
      _inFlightScans[accountId] = scanProvider;

      // Create and run the email scanner
      final scanner = EmailScanner(
        platformId: platformId,
        accountId: accountId,
        ruleSetProvider: ruleSetProvider,
        scanProvider: scanProvider,
      );
      await scanner
          .scanInbox(
            daysBack: daysBack,
            folderNames: folders,
            scanType: 'background',
          )
          .timeout(ScanCoordinator.scanTimeout);
    } on ScanAccountBusyException catch (e) {
      // Harold Q4 (Sprint 74 MV): the claim was refused -- another scan took
      // the account between the early check above and the claim. A skip,
      // exactly like the early check: not an error, no row written.
      //
      // ONLY when another scan actually holds the account (review finding
      // 2). A lock that could not be CHECKED is a database failure and must
      // read as one: mapped to a skip, the workers counted it as success,
      // so a persistent database error would have stopped background
      // scanning while every run reported success -- and the Windows
      // worker's "database is locked" retry never saw the error.
      if (!isSkipRefusal(e)) rethrow;
      _logger.i('Background scan SKIPPED for ${Redact.accountId(accountId)} '
          'at the scan lock: $e');
      return AccountScanOutcome.skipped(e.userMessage, scanProvider);
    } on GmailSignInRequiredException {
      // F239 R-3 (Sprint 75): Gmail could not renew this account's sign-in
      // without the user. A SKIP -- not a failure, so Android does not
      // retry it on a timer and Windows does not report the run failed --
      // with the reason the account list repeats ("Sign In Again"). The
      // adapter has already flagged the account and kept its tokens.
      //
      // Known limit: the scan row was created by the claim before the
      // sign-in failed, and the scanner closed it as `error` with this same
      // reason. There is no `skipped` row status; adding one would change
      // what a stored value means (Class 1), so it was not done here.
      _logger.i('Background scan SKIPPED for ${Redact.accountId(accountId)}: '
          '${GmailSignInRequiredException.reason}');
      unawaited(DiagnosticLogger.scanEvent(
          scanType: 'background',
          accountId: accountId,
          stage: 'skip',
          detail: 'needs sign-in: ${GmailSignInRequiredException.reason}'));
      // F301 / F244 (Sprint 81): tell the user. Awaited, because the Windows
      // worker process exits right after the run. Never throws (best effort,
      // at most one per account per day) and does not read the account's
      // sign-in flag, so a failed flag write cannot hide it. Every caller of
      // this method runs the background scan path, so a manual scan never
      // reaches it. One caller runs inside the open app: Windows Settings >
      // Test Background Scan (`executeBackgroundScan(isTest: true)`), which
      // can post this notice while the user is in the app and uses that
      // account's once-a-day slot.
      await GmailSignInNotifier.notifyIfDue(
          accountId: accountId, settingsStore: settingsStore);
      return AccountScanOutcome.skipped(
          GmailSignInRequiredException.reason, scanProvider,
          needsSignIn: true);
    } on AuthenticationException {
      // R-4 (Sprint 83, F324): an IMAP provider (iCloud, AOL, Yahoo, custom)
      // REFUSED the login (`generic_imap_adapter.dart` `classifyLoginRefusal`
      // -> credentials). The same handling as the Gmail sign-in skip above: a
      // skip (not a failure, so nothing retries it on a timer), the account is
      // then skipped BEFORE login on later runs (the flag check above); it is
      // already flagged "Sign In Again" by the adapter, and the user is told
      // once a day. Gmail's own plain AuthenticationException (an outage, not
      // a refused sign-in; see gmail_api_adapter.dart "Gmail OAuth not
      // established") stays a failure: only IMAP platform ids are skipped. A
      // network error is a
      // ConnectionException, a different type, and never arrives here.
      if (!imapPlatformIds.contains(platformId)) rethrow;
      _logger.i('Background scan SKIPPED for ${Redact.accountId(accountId)}: '
          '$imapSignInRequiredReason');
      unawaited(DiagnosticLogger.scanEvent(
          scanType: 'background',
          accountId: accountId,
          stage: 'skip',
          detail: 'needs sign-in: $imapSignInRequiredReason'));
      await GmailSignInNotifier.notifyIfDue(
          accountId: accountId,
          settingsStore: settingsStore,
          providerName: _imapProviderName(platformId));
      return AccountScanOutcome.skipped(
          imapSignInRequiredReason, scanProvider,
          needsSignIn: true);
    } on TimeoutException {
      final minutes = ScanCoordinator.scanTimeout.inMinutes;
      _logger.e('Background scan TIMED OUT after $minutes minutes for '
          '${Redact.accountId(accountId)} -- marking failed (F175)');
      unawaited(DiagnosticLogger.scanEvent(
          scanType: 'background',
          accountId: accountId,
          stage: 'outcome',
          detail: 'timed out after $minutes minutes'));
      // Sprint 62 code review (C-2): the hung scanInbox still holds the
      // coordinator lease -- its `finally` cannot run until the hang
      // resolves, which may be never. Without this, every queued scan
      // waits its full limit and then fails, defeating exactly the
      // hung-scan case F175 exists for. Owner-matched, so a timeout that
      // fired while this scan was still QUEUED cannot evict a different
      // live scan.
      ScanCoordinator.instance.releaseActiveByOwner(
        scanType: 'background',
        accountId: accountId,
        reason: 'timed out after $minutes minutes (F175)',
      );
      await scanProvider
          .errorScan('Scan timed out after $minutes minutes (F175)');
      rethrow;
    } finally {
      stopTimer?.cancel();
      // F342: identical-check, so a later scan of the same account that has
      // already registered itself is not unregistered by this one.
      if (identical(_inFlightScans[accountId], scanProvider)) {
        _inFlightScans.remove(accountId);
      }
    }

    // F67c: a scan the time limit stopped. Checked BEFORE the F238 branch
    // below, whose reason (stopped for a manual scan) would be wrong here.
    if (timeLimitFired && scanProvider.wasCancelled) {
      _logger.i('Background scan STOPPED at the time limit for '
          '${Redact.accountId(accountId)} after '
          '${scanProvider.processedCount} emails');
      return AccountScanOutcome.skipped(timeLimitReason, scanProvider,
          stopped: true, timeLimited: true);
    }

    // F238 (Sprint 75): the scanner swallows a cancel (a normal outcome for
    // a MANUAL scan), so a background scan stopped for a manual scan arrives
    // here looking finished. Without this, the worker exported partial
    // results and notified "scan complete" for a scan the user had just
    // stopped. The row already records it as interrupted with the reason.
    if (scanProvider.wasCancelled) {
      _logger.i('Background scan STOPPED for ${Redact.accountId(accountId)} '
          'after ${scanProvider.processedCount} emails: '
          '${ScanResultStore.stoppedForManualScanReason}');
      return AccountScanOutcome.skipped(
          ScanResultStore.stoppedForManualScanReason, scanProvider,
          stopped: true);
    }

    // Extract results from the scan provider
    final outcome = AccountScanOutcome(
      emailsProcessed: scanProvider.processedCount,
      deletedCount: scanProvider.deletedCount,
      movedCount: scanProvider.movedCount,
      safeCount: scanProvider.safeSendersCount,
      unmatchedCount: scanProvider.noRuleCount,
      errorCount: scanProvider.errorCount,
      scanProvider: scanProvider,
    );

    _logger.i(
      'Account scan completed: ${Redact.accountId(accountId)} - '
      'Processed: ${outcome.emailsProcessed}, Deleted: ${outcome.deletedCount}, '
      'Moved: ${outcome.movedCount}, Safe: ${outcome.safeCount}, '
      'No Rule: ${outcome.unmatchedCount}, Errors: ${outcome.errorCount}',
    );

    return outcome;
  }
}
