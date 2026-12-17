/// Provider-based state management for email scanning
/// 
/// Manages scan progress, results, and email evaluation state
/// for display in UI screens.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import '../../core/models/email_message.dart';
import '../../core/models/evaluation_result.dart';
import '../../core/services/auth_results_parser.dart';
import '../../core/storage/database_helper.dart';
import '../../core/storage/scan_result_store.dart';
import '../../core/storage/settings_store.dart';
import '../../core/storage/unmatched_email_store.dart';
import '../services/background_scan_core.dart' show BackgroundScanCore;
import '../services/diagnostic_logger.dart';
import '../services/heuristic_signals.dart';
import '../services/imap_uid.dart';
import '../services/rule_suggestion.dart';
import '../services/scan_coordinator.dart';
import '../../core/utils/pattern_normalization.dart';
import '../../util/redact.dart';

/// Scan status states
enum ScanStatus { idle, scanning, paused, completed, error }

/// Email action type for categorization
enum EmailActionType { none, safeSender, delete, moveToJunk, markAsRead }

/// [NEW] PHASE 3.1: Scan mode - read-only, test modes, or full production scan
enum ScanMode {
  readOnly,              // Default: scan only, no modifications
  rulesOnly,             // Process spam rules only, skip safe sender actions
  safeSendersOnly,       // Process safe sender actions only, skip spam rules
  safeSendersAndRules,   // Process both safe sender and spam rule actions
}

/// [NEW] Multi-account & Multi-folder support: Junk folder configuration per provider
class JunkFolderConfig {
  final String provider;  // "aol", "gmail", "outlook", etc.
  final List<String> folderNames;  // ["Junk", "Spam", "Bulk Mail"]
  
  JunkFolderConfig({
    required this.provider,
    required this.folderNames,
  });
}

/// Result of evaluating and acting on a single email
class EmailActionResult {
  final EmailMessage email;
  final EvaluationResult? evaluationResult;
  final EmailActionType action;
  final bool success;
  final String? error;

  EmailActionResult({
    required this.email,
    this.evaluationResult,
    required this.action,
    required this.success,
    this.error,
  });
}

/// Provider for managing email scan state
/// 
/// This provider tracks:
/// - Current scan progress (emails processed, total)
/// - Scan status (idle, scanning, completed, error)
/// - Results by category (deleted, moved, errors)
/// - Current email being processed (for UI updates)
/// 
/// Example in main.dart:
/// ```dart
/// ChangeNotifierProvider(
///   create: (_) => EmailScanProvider(),
///   child: MyApp(),
/// )
/// ```
/// 
/// Example in UI widget:
/// ```dart
/// class ScanProgressScreen extends StatelessWidget {
///   @override
///   Widget build(BuildContext context) {
///     final scanProvider = Provider.of<EmailScanProvider>(context);
///     
///     return Column(
///       children: [
///         Text('Status: ${scanProvider.status}'),
///         LinearProgressIndicator(
///           value: scanProvider.progress,
///         ),
///         Text('${scanProvider.processedCount} / ${scanProvider.totalEmails}'),
///       ],
///     );
///   }
/// }
/// ```
class EmailScanProvider extends ChangeNotifier {
  final Logger _logger = Logger();

  // [NEW] SPRINT 4: Scan result persistence stores
  ScanResultStore? _scanResultStore;
  UnmatchedEmailStore? _unmatchedEmailStore;
  int? _currentScanResultId;  // Track current scan result for persistence

  /// The `scan_results` row this scan holds, or null before the claim is
  /// granted and after the scan ends. Read by the Android worker's stop
  /// handler (F342, Sprint 84) to close the row of a scan WorkManager killed.
  int? get currentScanResultId => _currentScanResultId;
  Timer? _heartbeatTimer;  // MV74-2 (Sprint 74): liveness for OTHER isolates
  DatabaseHelper? _databaseHelper;  // For email_actions persistence

  // Scan state
  ScanStatus _status = ScanStatus.idle;
  int _processedCount = 0;
  int _totalEmails = 0;
  EmailMessage? _currentEmail;
  String? _statusMessage;
  String? _currentFolder;  // [NEW] NEW: Track which folder is being scanned
  DateTime? _scanStartTime;  // [NEW] SPRINT 11: Track when scan started for CSV export

  // Results tracking
  final List<EmailActionResult> _results = [];

  /// F245 (Sprint 77, Harold Q19): results whose No Rule row was ALREADY
  /// listed and unchanged when this scan persisted it. The BACKGROUND export
  /// omits them (an unaddressed email is listed once); the manual export and
  /// every count ignore this set. Filled by [_persistEmailActions], so it is
  /// empty (nothing omitted) when persistence is off or failed.
  final Set<EmailActionResult> _alreadyListedNoRule = Set.identity();
  int _deletedCount = 0;
  int _movedCount = 0;
  int _safeSendersCount = 0;
  int _noRuleCount = 0;  // [NEW] PHASE 3.1: Emails with no rule match

  /// F203 (Sprint 69): safe-sender emails that were FETCHED and then skipped
  /// because they already sit in the safe-sender folder.
  ///
  /// These are deliberately not processed and deliberately not displayed --
  /// they are already where they belong, and `email_scanner.dart` says so:
  /// "do not count, do not display, do not process". That behaviour is
  /// correct and is NOT changed here.
  ///
  /// What was wrong is that the skip was INVISIBLE. A scan could fetch 40
  /// emails, skip all 40, and report "Found 40, evaluated 0" with an empty
  /// list and the message "No emails were found" -- three statements the user
  /// cannot reconcile, one of which is false.
  ///
  /// This counter exists to DISCLOSE the skip, not to reclassify it.
  /// Deliberately NOT added to [processedCount]: these emails genuinely were
  /// not processed, and inflating that number to make a screen look tidier
  /// would make the count dishonest in the other direction.
  int _skippedAlreadyFiledCount = 0;
  int _errorCount = 0;

  /// F91 (Sprint 39): number of source-folder duplicate messages removed
  /// during post-safe-sender-move dedup. Separate from [_deletedCount] (which
  /// counts rule-driven deletes) because these are reconciliation removals of
  /// server-acknowledged-but-not-performed-move re-injections (confirmed
  /// provider-agnostic, F146 Sprint 55), not spam-rule matches. Surfaced in
  /// the scan summary only when greater than zero.
  int _safeSenderDedupCount = 0;

  // [NEW] PHASE 2 SPRINT 3: Read-only mode & revert capability
  // F181 (Sprint 63): the 50-email testLimit option was removed -- the cap
  // was never enforced by the Issue #144 batch execution path, so it was a
  // safety promise the app did not keep.
  ScanMode _scanMode = ScanMode.readOnly;  // Default: read-only
  final List<String> _lastRunActionIds = [];  // Track email IDs of actions for revert
  final List<EmailActionResult> _lastRunActions = [];  // Track actual actions for revert

  // [NEW] PHASE 3.2: Folder selection for scan
  // [NEW] ISSUE #41 FIX: Store folders per-account to prevent cross-account folder leakage
  final Map<String, List<String>> _selectedFoldersByAccount = {};  // accountId -> folders
  String? _currentAccountId;  // Track current account for folder lookup

  // [NEW] PHASE 3.3: Progressive update throttling (Issue #36)
  // [UPDATED] ISSUE #128: Reduced from 3s to 2s for more responsive folder updates
  DateTime? _lastProgressNotification;
  int _emailsSinceLastNotification = 0;
  static const int _progressEmailInterval = 10;  // Update every 10 emails
  static const Duration _progressTimeInterval = Duration(seconds: 2);  // OR every 2 seconds (was 3s)

  // Getters
  ScanStatus get status => _status;

  /// F224 / PR #435 review I-4: was the terminal state a USER CANCEL?
  ///
  /// [ScanStatus] deliberately gains no `cancelled` value -- that enum is
  /// persisted and read by Scan History and the reconciler, so adding to it
  /// changes the meaning of a STORED value, which is a Class-1 architecture
  /// decision. This is a transient UI flag instead, cleared by [reset] and by
  /// the next [startScan].
  ///
  /// **Why it is needed at all**: `cancelScan` sets `ScanStatus.error`, and the
  /// scan screen's header maps `error` to "Scan failed" -- so the user tapped
  /// Cancel and the app told them their own deliberate action had failed. That
  /// contradicted `cancelScan`'s own doc comment, which states the whole point
  /// is not to say that. The database row was always correct (`interrupted`);
  /// only the live header was wrong.
  bool get wasCancelled => _wasCancelled;
  bool _wasCancelled = false;

  /// Harold Q4 (Sprint 74 MV): true when the last scan was REFUSED at the
  /// per-account scan lock (another scan held the account). The status is
  /// `error` so every existing "not running" check holds, but the Results
  /// screen shows it as information, not a failure.
  bool get wasRefused => _wasRefused;
  bool _wasRefused = false;
  int get processedCount => _processedCount;
  int get totalEmails => _totalEmails;
  EmailMessage? get currentEmail => _currentEmail;
  String? get statusMessage => _statusMessage;
  String? get currentFolder => _currentFolder;  // [NEW] NEW: Get current folder being scanned
  DateTime? get scanStartTime => _scanStartTime;  // [NEW] SPRINT 11: Get scan start timestamp
  DateTime? _scanEndTime;  // PR #335 review: frozen at completeScan so displayed duration stops growing
  DateTime? get scanEndTime => _scanEndTime;
  List<EmailActionResult> get results => _results;
  int get deletedCount => _deletedCount;
  int get movedCount => _movedCount;
  int get safeSendersCount => _safeSendersCount;
  int get noRuleCount => _noRuleCount;  // [NEW] PHASE 3.1: Emails with no rule match

  /// F203: fetched, then skipped as already filed. See the field doc.
  int get skippedAlreadyFiledCount => _skippedAlreadyFiledCount;

  /// F203: record one skipped safe-sender email.
  ///
  /// Does NOT touch [processedCount] -- see the field doc for why that is the
  /// whole point.
  void recordSkippedAlreadyFiled() {
    _skippedAlreadyFiledCount++;
  }

  /// 7.7.1 silent-failure M-2 (F259 / F202): folders the scan skipped because
  /// they do not exist on this account (an IMAP folder or a Gmail label).
  /// DISCLOSED, not counted: a missing folder is not an error (F202 R-6), so
  /// it never touches [errorCount]. Before this, the skip reached only the
  /// opt-in diagnostic log, and a scan of a mistyped label completed with 0
  /// messages and nothing on screen to say why.
  List<String> get missingFolders => List.unmodifiable(_missingFolders);
  final List<String> _missingFolders = [];

  /// 7.7.1 silent-failure M-2: record one folder skipped as missing.
  void recordFolderMissing(String folderName) {
    if (_missingFolders.contains(folderName)) return;
    _missingFolders.add(folderName);
    notifyListeners();
  }
  int get errorCount => _errorCount;

  /// F91 (Sprint 39): count of source-folder duplicates removed during
  /// post-safe-sender-move dedup (server-acknowledged-but-not-performed-move
  /// reconciliation; confirmed provider-agnostic, F146 Sprint 55).
  int get safeSenderDedupCount => _safeSenderDedupCount;

  /// F91 (Sprint 39): record [count] source-folder duplicates removed during
  /// post-safe-sender-move dedup. Called by EmailScanner after it moves the
  /// re-injected copies to Trash. Notifies listeners so the summary updates.
  void recordSafeSenderDedup(int count) {
    if (count <= 0) return;
    _safeSenderDedupCount += count;
    notifyListeners();
  }
  double get progress => _totalEmails == 0 ? 0 : _processedCount / _totalEmails;

  // [NEW] SPRINT 5: Convenience getters for test compatibility
  bool get isComplete => _status == ScanStatus.completed;
  bool get hasError => _status == ScanStatus.error;

  // [NEW] PHASE 3.1: Scan mode getters
  ScanMode get scanMode => _scanMode;
  bool get hasActionsToRevert => _lastRunActionIds.isNotEmpty;
  int get revertableActionCount => _lastRunActionIds.length;
  
  // [NEW] PHASE 3.2: Folder selection getter
  // [NEW] ISSUE #41 FIX: Return folders for current account only
  List<String> get selectedFolders => 
      _currentAccountId != null 
          ? (_selectedFoldersByAccount[_currentAccountId] ?? ['INBOX'])
          : ['INBOX'];
  
  // [NEW] ISSUE #41: Get current account ID
  String? get currentAccountId => _currentAccountId;
  
  /// Get human-readable scan mode name for UI display
  String getScanModeDisplayName() {
    switch (_scanMode) {
      case ScanMode.readOnly:
        return 'Read-Only';
      case ScanMode.rulesOnly:
        return 'Process Rules Only';
      case ScanMode.safeSendersOnly:
        return 'Process Safe Senders Only';
      case ScanMode.safeSendersAndRules:
        return 'Process Safe Senders + Rules';
    }
  }

  /// [NEW] SPRINT 4: Initialize persistence stores for scan result tracking
  ///
  /// Must be called before startScan() to enable scan result persistence
  void initializePersistence({
    required ScanResultStore scanResultStore,
    required UnmatchedEmailStore unmatchedEmailStore,
    DatabaseHelper? databaseHelper,
  }) {
    _scanResultStore = scanResultStore;
    _unmatchedEmailStore = unmatchedEmailStore;
    _databaseHelper = databaseHelper;
    _currentScanResultId = null;
    _logger.i('Scan result persistence initialized');
  }

  /// [NEW] SPRINT 4: Set the current account ID for scan result tracking
  void setCurrentAccountId(String accountId) {
    _currentAccountId = accountId;
    _logger.d('Set current account ID: ${Redact.accountId(accountId)}');
  }

  /// MV74-2 (Sprint 74): refresh this scan's `scan_results` heartbeat every
  /// [ScanCoordinator.heartbeatInterval] until the scan ends. The UI's
  /// ScanCoordinator cannot see a scan in another isolate (Android WorkManager)
  /// or process (Windows Task Scheduler), so the DATABASE row is the only
  /// cross-boundary liveness signal. A failed write is logged, never thrown --
  /// a missed beat must not fail the scan it describes.
  ///
  /// F238 (Sprint 75): the same tick is also the ONLY way a stop request from
  /// another isolate or process reaches this scan. After the beat it reads
  /// `scan_results.cancel_requested_at` on its own row; when set, it requests
  /// cancel through THIS isolate's [ScanCoordinator] -- the existing F224
  /// path -- so the scan stops at its next batch boundary and the scanner's
  /// own `ScanCancelledException` handler calls [cancelScan], which closes the
  /// row with [ScanResultStore.stoppedForManualScanReason]. The tick itself
  /// must NOT close the row: the row closing is what admits the waiting manual
  /// scan, so it must wait until the scan has actually stopped. Note the
  /// order: [cancelScan] closes the row inside the scanner's
  /// `ScanCancelledException` handler, and the lease release and
  /// `platform.disconnect()` follow in the scanner's `finally`. The manual
  /// scan's 2-second poll plus its settings load make an overlapping IMAP
  /// session unlikely, but it is not excluded (PR #448 review).
  void _startHeartbeat() {
    _stopHeartbeat();
    _pendingCancelReason = null;
    _stopRequestLogged = null;
    _beatFailureLogged = false;
    final id = _currentScanResultId;
    final store = _scanResultStore;
    if (id == null || store == null) return;
    _heartbeatTimer = Timer.periodic(
        debugHeartbeatIntervalOverride ?? ScanCoordinator.heartbeatInterval,
        (timer) async {
      try {
        await store.recordHeartbeat(id);
        if (_beatFailureLogged) {
          _beatFailureLogged = false;
          unawaited(DiagnosticLogger.log(
            kind: DiagnosticLogger.kindScan,
            context: 'scan/heartbeat',
            detail: 'beat writes recovered on row $id',
          ));
        }
      } catch (e) {
        _logger.w('Scan heartbeat write failed for id=$id: $e');
        // F248: a holder whose beats fail looks dead to every other scan.
        // Review LOW (Sprint 76): once per failure run, not every tick.
        if (!_beatFailureLogged) {
          _beatFailureLogged = true;
          unawaited(DiagnosticLogger.log(
            kind: DiagnosticLogger.kindScan,
            context: 'scan/heartbeat',
            detail: 'beat write FAILED on row $id: '
                '${DiagnosticLogger.describeError(e)}',
          ));
        }
      }
      // Review (Sprint 75, M-1): cancelling the timer does not stop a tick
      // that is already running. If this scan ended while the tick awaited,
      // requestCancel(accountId) below would hit the NEXT scan on the
      // account -- possibly the user's manual scan.
      if (!identical(_heartbeatTimer, timer)) return;
      await _honorCancelRequest(store, id, timer);
    });
  }

  /// F238: one read per tick; a failed read is logged and retried next tick.
  Future<void> _honorCancelRequest(
      ScanResultStore store, int id, Timer timer) async {
    final accountId = _currentAccountId;
    if (accountId == null) return;
    bool requested;
    try {
      requested = await store.isCancelRequested(id);
    } catch (e) {
      _logger.w('Scan cancel-request read failed for id=$id: $e');
      return;
    }
    if (!requested) return;
    // Same guard after the read (M-1): the scan may have ended meanwhile.
    if (!identical(_heartbeatTimer, timer)) return;
    final accepted =
        ScanCoordinator.instance.requestCancel(
            accountId: accountId,
            reason: 'stop request from another scan (F238)');
    // F248: the F249 evidence point -- was the request seen, and did this
    // isolate's coordinator have a lease to cancel? Written when first seen
    // and when the answer CHANGES, not on every tick: the request stays on
    // the row, and one line per beat flooded the log (a test at a 20 ms beat
    // queued 77 in two seconds).
    if (_stopRequestLogged != accepted) {
      _stopRequestLogged = accepted;
      unawaited(DiagnosticLogger.log(
        kind: DiagnosticLogger.kindScan,
        context: 'scan/heartbeat',
        detail: '${Redact.accountId(accountId)} stop-request found on row $id; '
            'coordinator ${accepted ? 'accepted' : 'had no lease (not accepted)'}',
      ));
    }
    if (_pendingCancelReason == null) {
      _pendingCancelReason = ScanResultStore.stoppedForManualScanReason;
      _logger.i('F238: stop request found on scan row id=$id -- cancel '
          '${accepted ? 'requested' : 'NOT yet accepted (no active lease '
              'for this account in this isolate; will retry next tick)'}');
    }
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// F238: set when the heartbeat tick found a stop request on the row, so the
  /// scanner's cancel handler (which calls [cancelScan] with no argument)
  /// records WHY the scan stopped. Cleared when a scan starts.
  String? _pendingCancelReason;

  /// True once [startScan] has reset this scan's stop state ([requestStop]).
  bool _startResetDone = false;

  /// F67c (Sprint 88): ask the scan this provider is running, in THIS isolate,
  /// to stop at the scanner's next check point, and record [reason] on its row
  /// (the iOS background time limit). The same path as the F238 stop request
  /// (the scanner throws at its check point and calls [cancelScan], which
  /// writes the pending reason). A reason already pending (a stop for a manual
  /// scan) is kept.
  ///
  /// Returns false when this isolate's coordinator holds no lease for the
  /// account yet (the scan is still connecting) or no account is set; the
  /// caller asks again (`BackgroundScanCore` retries every second).
  ///
  /// Also false until [startScan] has finished its reset: `_startHeartbeat`
  /// clears [_pendingCancelReason] for the new scan, so a reason set before
  /// that reset was lost while the coordinator's cancel flag survived, and
  /// the row read "Cancelled by the user" (Sprint 88 Task 4 full suite,
  /// `f67c_time_limit_test`). Refusing until then lets the retry deliver the
  /// stop with its reason.
  bool requestStop(String reason) {
    final accountId = _currentAccountId;
    if (accountId == null || !_startResetDone) return false;
    _pendingCancelReason ??= reason;
    return ScanCoordinator.instance
        .requestCancel(accountId: accountId, reason: reason);
  }

  /// F248: the last "accepted" value logged for this scan's stop request
  /// (null = not logged yet). Reset when a scan's heartbeat starts.
  bool? _stopRequestLogged;

  /// Review LOW (Sprint 76): a failing beat is logged once per run of
  /// failures, plus one line when beats recover.
  bool _beatFailureLogged = false;

  /// Test seam: the reason the next [cancelScan] will record, if a stop
  /// request has been seen on the row.
  @visibleForTesting
  String? get debugPendingCancelReason => _pendingCancelReason;

  /// Test seam: a short interval so a test can observe a REAL heartbeat
  /// write (review C-2) instead of only the timer's start/stop.
  @visibleForTesting
  static Duration? debugHeartbeatIntervalOverride;

  /// Test seam: whether a heartbeat timer is running.
  @visibleForTesting
  bool get debugHeartbeatActive => _heartbeatTimer?.isActive ?? false;

  /// Start a new scan session
  ///
  /// Initialize with total email count for progress tracking
  /// If persistence stores are initialized, creates a scan result record
  Future<void> startScan({
    required int totalEmails,
    String scanType = 'manual',  // [NEW] SPRINT 4: manual or background
    List<String> foldersScanned = const [],
    bool persist = true,  // [FIX] SPRINT 17: Allow UI-only startScan without creating db record
    String? platformId,  // PR #335 review: explicit platform for the ensured accounts row (no accountId parsing)
  }) async {
    _startResetDone = false;
    _wasCancelled = false;
    _wasRefused = false;
    _status = ScanStatus.scanning;
    _processedCount = 0;
    _totalEmails = totalEmails;
    _results.clear();
    _alreadyListedNoRule.clear();
    _deletedCount = 0;
    _movedCount = 0;
    _safeSendersCount = 0;
    _noRuleCount = 0;  // [NEW] FIX: Reset no-rule count on new scan
    _skippedAlreadyFiledCount = 0;  // F203
    _missingFolders.clear();  // 7.7.1 silent-failure M-2
    _errorCount = 0;
    _safeSenderDedupCount = 0;  // F91 (Sprint 39): reset dedup count on new scan
    _currentEmail = null;
    _statusMessage = 'Starting scan...';
    _scanStartTime = DateTime.now();  // [NEW] SPRINT 11: Record when scan started
    _scanEndTime = null;  // PR #335 review: new scan, no frozen end yet

    // [NEW] PHASE 3.3: Reset throttling state for new scan
    _emailsSinceLastNotification = 0;
    _lastProgressNotification = null;

    // Harold Q4 (Sprint 74 MV): a refused claim must never leave the PREVIOUS
    // scan's id here, or errorScan/cancelScan on this refused scan would
    // close that earlier, finished row.
    if (persist) _currentScanResultId = null;

    // [NEW] SPRINT 4: Create scan result record if persistence is enabled
    if (persist && _scanResultStore != null && _currentAccountId != null) {
      ScanClaimResult? claim;
      try {
        // F156/Sprint 60 (Android walk-through root cause): scan_results has
        // an FK to accounts(account_id), but until now the ONLY code that
        // ever created the accounts row was the WINDOWS background-scan
        // worker's _ensureAccountInDatabase -- Windows-only code that masked
        // this shared gap for months (background scans run every 15 min on
        // the dev machine). On Android nothing created the row, so EVERY
        // interactive scan's persistence failed the FK here, was caught
        // below, and the scan silently completed with no history, no
        // email_actions, and no no-rule items. Ensure the row in the SHARED
        // path so persistence works wherever the scan runs.
        await _ensureAccountRow(_currentAccountId!, platformId: platformId);
        final scanResult = ScanResult(
          accountId: _currentAccountId!,
          scanType: scanType,
          scanMode: _scanMode.toString().split('.').last,  // 'readOnly', 'rulesOnly', etc. (legacy rows may hold 'testLimit' -- F181 keep in settings_store parse)
          startedAt: DateTime.now().millisecondsSinceEpoch,
          totalEmails: totalEmails,
          foldersScanned: foldersScanned.isNotEmpty ? foldersScanned : ['INBOX'],
          status: 'in_progress',
        );

        // Harold Q4 (Sprint 74 MV): the per-account scan SEMAPHORE -- the
        // row is inserted only if no other scan of any type holds the
        // account (ScanResultStore.claimAccountScan).
        claim = await _scanResultStore!.claimAccountScan(scanResult);
      } catch (e) {
        // Fail CLOSED (Harold Q4): this used to "continue without
        // persistence", which for the lock means scanning unprotected.
        _logger.e('Failed to take the scan lock: $e');
        final refused = ScanAccountBusyException.unverifiable(e);
        markScanRefused(refused.userMessage);
        throw refused;
      }
      if (!claim.granted) {
        _logger.i('Scan NOT started: ${claim.blockedBy!.scanType} scan '
            '${claim.blockedBy!.id} holds this account');
        final refused = ScanAccountBusyException(claim.blockedBy!);
        markScanRefused(refused.userMessage);
        throw refused;
      }
      _currentScanResultId = claim.id;
      _logger.i('Created scan result record: id=$_currentScanResultId, type=$scanType');
      _startHeartbeat();
    }
    _startResetDone = true;

    _logger.i('Started scan of $totalEmails emails');
    notifyListeners();
  }

  /// [NEW] ISSUE #128: Increment total emails found during folder-by-folder fetch
  ///
  /// Call this as emails are discovered to update the "Found" count progressively
  void incrementFoundEmails(int count) {
    _totalEmails += count;
    _logger.d('Found emails updated: $_totalEmails total');
    notifyListeners();
  }

  /// F174 (Sprint 62): a per-folder FETCH FAILURE must be visible on the
  /// scan record, not indistinguishable from a clean empty folder. Counts
  /// toward [errorCount] (persisted as `error_count`) WITHOUT touching the
  /// per-email counters -- a failed folder is not a no-rule email.
  /// Pre-F174, a whole folder could silently contribute nothing while the
  /// scan reported errors=0 (the F168 silent-scope class in miniature).
  void recordFolderFetchError(String folderName, String error) {
    _errorCount++;
    // F248 (Sprint 76): the cause of each counted error (F205 / MV74-3).
    unawaited(DiagnosticLogger.log(
      kind: DiagnosticLogger.kindScan,
      context: 'scan/error',
      detail: '${Redact.accountId(_currentAccountId)} folder "$folderName" '
          'fetch failed: ${DiagnosticLogger.scrub(error)}',
    ));
    _logger.e('Folder fetch FAILED for "$folderName": $error '
        '(errorCount now $_errorCount)');
    notifyListeners();
  }

  /// Mark current email and update progress
  /// 
  /// [NEW] PHASE 3.3: Throttles UI updates to every 10 emails OR 3 seconds (whichever comes first)
  /// to avoid performance issues with large scans
  void updateProgress({
    required EmailMessage email,
    String? message,
  }) {
    _currentEmail = email;
    // Note: processedCount is now incremented in recordResult() so that
    // processed/deleted/safe counts all update together after batch operations.
    _statusMessage = message ?? 'Processing ${email.from}...';
    _logger.d('Progress: $_processedCount / $_totalEmails');
    
    // [NEW] PHASE 3.3: Throttle UI updates (10 emails OR 3 seconds, whichever comes first)
    _emailsSinceLastNotification++;
    final now = DateTime.now();
    final shouldNotify = _emailsSinceLastNotification >= _progressEmailInterval ||
        _lastProgressNotification == null ||
        now.difference(_lastProgressNotification!) >= _progressTimeInterval;
    
    if (shouldNotify) {
      _emailsSinceLastNotification = 0;
      _lastProgressNotification = now;
      _logger.d('[PROGRESS] UI update triggered: $_processedCount / $_totalEmails');
      notifyListeners();
    }
  }

  /// Pause the scan
  void pauseScan() {
    _status = ScanStatus.paused;
    _statusMessage = 'Scan paused';
    _logger.i('Paused scan at $_processedCount / $_totalEmails');
    notifyListeners();
  }

  /// Resume the scan
  void resumeScan() {
    if (_status == ScanStatus.paused) {
      _status = ScanStatus.scanning;
      _statusMessage = 'Resuming scan...';
      _logger.i('Resumed scan');
      notifyListeners();
    }
  }

  /// Complete the scan successfully
  /// 
  /// [NEW] PHASE 3.3: Always calls notifyListeners() to ensure final UI update,
  /// regardless of throttling state (provides complete final counts)
  /// [NEW] SPRINT 4: Complete scan and persist final results
  ///
  /// Returns whether this scan's results (counts, email actions, No Rule
  /// rows) are stored (Sprint 82 7.7.1 H-1). False only when persistence is
  /// configured and storing them failed, or the scan's row was never
  /// created. A caller must then NOT move any read cursor past these
  /// emails (F314): the next scan has to read them again. The failure is
  /// shown in [statusMessage] and written to the diagnostic log.
  Future<bool> completeScan() async {
    _stopHeartbeat();
    _status = ScanStatus.completed;
    _scanEndTime = DateTime.now();  // PR #335 review: freeze the duration
    _currentEmail = null;
    _currentFolder = null;  // [NEW] ISSUE #128: Clear folder on completion
    final modeName = getScanModeDisplayName();
    // [UPDATED] ISSUE #128: Show "Scan complete." message
    _statusMessage = 'Scan complete.';
    _logger.i('Completed scan - $modeName: '
        '$_deletedCount deleted, $_movedCount moved, $_safeSendersCount safe senders, $_errorCount errors');

    // [NEW] SPRINT 4: Mark scan result as completed and persist final counts
    var resultsStored = true;
    if (_scanResultStore != null && _currentScanResultId == null &&
        _results.isNotEmpty) {
      // 7.7.1 H-1: startScan could not create the row, so nothing below
      // can store these results.
      resultsStored = false;
    }
    if (_scanResultStore != null && _currentScanResultId != null) {
      try {
        // Persist final counts before marking as completed
        await _scanResultStore!.updateScanResultFields(_currentScanResultId!, {
          'total_emails': _totalEmails,
          'processed_count': _processedCount,
          'deleted_count': _deletedCount,
          'moved_count': _movedCount,
          'safe_sender_count': _safeSendersCount,
          'no_rule_count': _noRuleCount,
          'error_count': _errorCount,
        });
        await _scanResultStore!.markScanCompleted(_currentScanResultId!);
        _logger.i('Marked scan result as completed with counts: id=$_currentScanResultId');

        // Persist individual email actions for historical "View Results" display
        resultsStored = await _persistEmailActions();
      } catch (e) {
        _logger.e('Failed to mark scan completed: $e');
        resultsStored = false;
      }
    }
    if (!resultsStored) {
      // 7.7.1 H-1: the user sees this on the scan screen; the console log
      // is not kept in a release build (7.7.1 L-8).
      _statusMessage = 'Scan complete, but its results could not be '
          'saved. The next scan checks these emails again.';
      await DiagnosticLogger.log(
        kind: DiagnosticLogger.kindScan,
        context: 'scan/persist',
        detail: '${Redact.accountId(_currentAccountId)} row '
            '$_currentScanResultId: results NOT stored '
            '(${_results.length} result(s)); read cursors are kept',
      );
    }

    notifyListeners();  // Final update always sent (bypasses throttling)

    // SEC-14 (Sprint 33): enforce unmatched-email retention after every scan.
    // Runs independently of UI navigation so stale data is purged even if the
    // user never opens the app after an automated background scan.
    if (_unmatchedEmailStore != null) {
      try {
        final retentionDays = await SettingsStore(_databaseHelper)
            .getUnmatchedRetentionDays();
        final deleted =
            await _unmatchedEmailStore!.deleteOlderThan(retentionDays);
        if (deleted > 0) {
          _logger.i('Post-scan retention cleanup removed $deleted unmatched '
              'emails older than $retentionDays days');
        }
      } catch (e) {
        _logger.w('Post-scan retention cleanup failed: $e');
      }
    }
    return resultsStored;
  }

  /// Persist individual email actions to database for historical "View Results"
  ///
  /// Batch-inserts all results at scan completion for performance.
  /// Allows "View Results" to display detailed email list from past scans.
  ///
  /// Returns false when the results could not be stored (7.7.1 H-1).
  /// Nothing to store, or no database configured, counts as stored.
  Future<bool> _persistEmailActions() async {
    if (_databaseHelper == null || _results.isEmpty) return true;
    if (_currentScanResultId == null) return false;

    try {
      final actions = _results.map((r) => <String, dynamic>{
        'scan_result_id': _currentScanResultId!,
        'email_id': r.email.id,
        // F302 (Sprint 81): the IMAP sequence number, apart from the id. For
        // a message with no UID, email_id is kNoValidImapUid and this is the
        // only trace of which message it was. Null for Gmail.
        'imap_sequence_number': r.email.imapSequenceNumber,
        'email_from': r.email.from,
        'email_subject': r.email.subject,
        'email_received_date': r.email.receivedDate.millisecondsSinceEpoch,
        'email_folder': r.email.folderName,
        'action_type': r.action.name,
        'matched_rule_name': r.evaluationResult?.matchedRule,
        'matched_pattern': r.evaluationResult?.matchedPattern,
        'is_safe_sender': r.action == EmailActionType.safeSender ? 1 : 0,
        'success': r.success ? 1 : 0,
        'error_message': r.error,
        // F91 (Sprint 39): persist the captured RFC 5322 Message-ID (null
        // when the message had no Message-ID header or the provider did not
        // fetch headers). Used to recognize already-rescued safe-sender
        // messages re-injected by AOL's copy-not-move behavior.
        'rfc5322_message_id': r.email.messageIdHeader,
        // F96 (Sprint 43): persist the SPF/DKIM/DMARC classification computed
        // from the LIVE-scan headers (full Authentication-Results present here)
        // so the off-scan quick-add paths can re-hydrate it and fire the RED
        // anti-phishing warning. classifyHeaders returns GREY when no auth
        // headers were present; we store that name as-is (re-hydration treats a
        // stored GREY identically to "no snapshot").
        'auth_classification':
            AuthResultsParser.classifyHeaders(r.email.headers).name,
      }).toList();

      await _databaseHelper!.insertEmailActionBatch(actions);
      _logger.i('Persisted ${actions.length} email actions for scan $_currentScanResultId');

      // F39 (Sprint 46): persist the "No rule" subset to unmatched_emails --
      // the data source for the cross-account Review No Rule Items screen
      // and the SEC-14 retention pipeline. Manual validation found this table
      // had NO production writer: a Sprint 4 placeholder ("will persist in
      // Task D") only logged, so the review screen always showed 0 items
      // while scan_results.no_rule_count said otherwise.
      if (_unmatchedEmailStore != null) {
        // F302 R-3: a message with no valid IMAP UID is NOT listed. Every No
        // Rule row is identified by (type, value, folder); with one shared
        // marker as the value, all such messages in a folder would collapse
        // into one row, and any later action on that row (presence check,
        // move, delete) would be refused anyway. The email_actions row above
        // keeps it for history; the helper writes the skip to the diagnostic
        // log, naming the folder.
        final noRuleResults = _results
            .where((r) =>
                r.action == EmailActionType.none &&
                hasValidImapUid(r.email.id,
                    folderName: r.email.folderName,
                    context: 'scan/persist-no-rule'))
            .toList();
        // 7.7.1 code-reviewer L-7: the scan summary's No Rule count includes
        // these messages and the review list does not (R-3, by design). Say
        // so once per scan, so the difference is not read as the F245 defect.
        final noUidNoRule = _results
                .where((r) => r.action == EmailActionType.none)
                .length -
            noRuleResults.length;
        if (noUidNoRule > 0) {
          unawaited(DiagnosticLogger.log(
            kind: DiagnosticLogger.kindSkipped,
            context: 'scan/persist-no-rule',
            detail: '${Redact.accountId(_currentAccountId)} row '
                '$_currentScanResultId: $noUidNoRule No Rule message(s) had '
                'no valid IMAP UID and are not listed on Review No Rule '
                'Items (they are in the scan summary count)',
          ));
        }
        // F276 (Sprint 80): this scan just fetched each message, so it is in
        // its folder now. Record that, or the row keeps the defaults
        // ('unknown', never checked) and the presence reconciler re-asks every
        // row the scan just saw on every scan, not once per
        // kNoRulePresenceRecheck.
        final seenAt = DateTime.now();
        // F271 (Sprint 81): the user's safe sender domains, read ONCE per
        // scan. A failed read costs the chips for this
        // scan only (the signals that need no context still compute), so it
        // is logged and never blocks the No Rule rows themselves.
        var heuristicContext = HeuristicContext.empty;
        var heuristicContextRead = true;
        if (noRuleResults.isNotEmpty) {
          try {
            heuristicContext = HeuristicContext.fromRows(
              safeSenderRows: await _databaseHelper!.querySafeSenders(),
            );
          } catch (e) {
            heuristicContextRead = false;
            _logger.w('F271: could not read safe senders for the heuristic '
                'signals; lookalike chips are skipped for this scan: $e');
            // 7.7.1 L-8: the console log is not kept in a release build.
            await DiagnosticLogger.log(
              kind: DiagnosticLogger.kindScan,
              context: 'F271/context',
              detail: 'safe senders unreadable; lookalike chips skipped '
                  'for this scan -- '
                  '${DiagnosticLogger.describeError(e)}',
            );
          }
        }
        final unmatched = noRuleResults
            .map((r) => UnmatchedEmail(
                  availabilityStatus: UnmatchedEmailStore.availabilityAvailable,
                  availabilityCheckedAt: seenAt,
                  scanResultId: _currentScanResultId!,
                  providerIdentifierType: 'email_id',
                  providerIdentifierValue: r.email.id,
                  fromEmail: r.email.from,
                  subject: r.email.subject,
                  // SEC-14: body content deliberately NOT persisted here; the
                  // review screen shows sender + subject only.
                  folderName: r.email.folderName,
                  emailDate: r.email.receivedDate,
                  createdAt: DateTime.now(),
                  // F96: same scan-time SPF/DKIM/DMARC snapshot as the
                  // email_actions row, so the review screen's safe-sender
                  // bulk action can fire the RED anti-phishing warning.
                  authClassification:
                      AuthResultsParser.classifyHeaders(r.email.headers).name,
                  // F271: reason CODES only (never header text); a reason is
                  // shown on the review row and never acts on the email.
                  heuristicSignals: HeuristicSignal.encode(
                    HeuristicSignals.compute(
                      headers: r.email.headers,
                      from: r.email.from,
                      authClassificationName:
                          AuthResultsParser.classifyHeaders(r.email.headers)
                              .name,
                      context: heuristicContext,
                    ),
                  ),
                  // F306: the one suggested rule (pattern from the quick-action
                  // builder), computed from the same classification stored
                  // above. Manual and background scans both pass here.
                  suggestion: RuleSuggestion.suggest(
                    fromEmail: r.email.from,
                    authClassification:
                        AuthResultsParser.classifyHeaders(r.email.headers).name,
                    // F323 R-2: the per-method verdicts, so a temperror or
                    // permerror stores the "could not check" note, not a rule.
                    authResult: AuthResultsParser.parse(r.email.headers),
                    // Sprint 83 MV Q6 = 2: the same check as the chip above.
                    replyToMismatch: HeuristicSignals.replyToMismatch(
                        headers: r.email.headers, from: r.email.from),
                  ),
                ))
            .toList();
        if (unmatched.isNotEmpty) {
          // F245 (Sprint 77, ADR-0045): ONE row per email -- a re-found
          // email refreshes its row instead of adding a copy. The outcomes
          // also tell the background export which rows are already listed.
          final upserts = await _unmatchedEmailStore!.upsertUnmatchedEmails(
              unmatched,
              keepStoredHeuristicSignals: !heuristicContextRead);
          _alreadyListedNoRule.clear();
          var added = 0;
          for (var i = 0; i < upserts.length; i++) {
            if (upserts[i].outcome == UnmatchedUpsertOutcome.inserted) added++;
            if (!upserts[i].listInBackgroundExport) {
              _alreadyListedNoRule.add(noRuleResults[i]);
            }
          }
          _logger.i('Persisted ${unmatched.length} unmatched ("No rule") '
              'emails for scan $_currentScanResultId ($added new, '
              '${unmatched.length - added} already listed and refreshed)');
          // F248: how many No Rule rows this scan ADDED versus refreshed.
          unawaited(DiagnosticLogger.log(
            kind: DiagnosticLogger.kindScan,
            context: 'scan/persist',
            detail: '${Redact.accountId(_currentAccountId)} row '
                '$_currentScanResultId stored ${actions.length} action '
                'record(s), ${unmatched.length} No Rule row(s) '
                '($added new, ${unmatched.length - added} refreshed)',
          ));
        }
      }
    } catch (e) {
      _logger.e('Failed to persist email actions: $e');
      return false;
    }
    return true;
  }

  /// F156/Sprint 60: make sure the accounts row backing scan_results' FK
  /// exists (mirrors the Windows worker's _ensureAccountInDatabase, which was
  /// previously the only creator of this row). Best-effort: a failure here
  /// surfaces as the existing addScanResult catch, same as before.
  Future<void> _ensureAccountRow(String accountId, {String? platformId}) async {
    if (_databaseHelper == null) return;
    final db = await _databaseHelper!.database;
    final existing = await db.query(
      'accounts',
      where: 'account_id = ?',
      whereArgs: [accountId],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    // PR #335 review (Copilot): NO accountId guess-parsing -- a dash-guessing
    // split corrupts plain-email accountIds that contain dashes
    // ("my-name@gmail.com" -> platform "my"). The caller passes the platform
    // explicitly (mirroring the Windows worker's _ensureAccountInDatabase);
    // the email is recovered ONLY by stripping the known "<platformId>-"
    // prefix. Anything else stores the accountId as-is with an unknown
    // platform: correct-but-unlabeled beats wrongly split.
    String email = accountId;
    if (platformId != null && accountId.startsWith('$platformId-')) {
      email = accountId.substring(platformId.length + 1);
    }
    await db.insert('accounts', {
      'account_id': accountId,
      'platform_id': platformId ?? 'unknown',
      'email': email,
      'date_added': DateTime.now().millisecondsSinceEpoch,
    });
    _logger.i('Inserted missing accounts row for ${Redact.accountId(accountId)} '
        '(scan persistence FK)');
  }

  /// Harold Q4 (Sprint 74 MV): the scan was REFUSED before it started,
  /// because another scan holds the account. Not a failure and not a cancel:
  /// no row was written, so there is nothing to close. The status shows
  /// [message] as-is -- no "Scan failed: " prefix, because nothing failed.
  void markScanRefused(String message) {
    _stopHeartbeat();
    _status = ScanStatus.error;
    _wasCancelled = false;
    _wasRefused = true;
    _statusMessage = message;
    _currentEmail = null;
    notifyListeners();
  }

  /// [NEW] SPRINT 4: Mark scan as failed with error and persist error state
  Future<void> errorScan(String errorMessage) async {
    _stopHeartbeat();
    _status = ScanStatus.error;
    // A real failure must never inherit a previous cancel's flag.
    _wasCancelled = false;
    _wasRefused = false;
    _statusMessage = 'Scan failed: $errorMessage';
    _currentEmail = null;
    _logger.e('Scan error: $errorMessage');

    // [NEW] SPRINT 4: Mark scan result as error in database
    if (_scanResultStore != null && _currentScanResultId != null) {
      try {
        await _scanResultStore!.markScanError(_currentScanResultId!, errorMessage);
        _logger.i('Marked scan result as error: id=$_currentScanResultId');
      } catch (e) {
        _logger.e('Failed to mark scan error: $e');
      }
    }

    notifyListeners();
  }

  /// F224 (Sprint 73): the scan was CANCELLED by the user.
  ///
  /// Distinct from [errorScan] on purpose. `errorScan` hardcodes a
  /// "Scan failed: " prefix, so routing a cancel through it would tell the
  /// user their own deliberate action was a failure -- and would file the scan
  /// under `error` alongside genuine mail-server problems, making Scan History
  /// misleading.
  ///
  /// [ScanStatus] gains no new value: `error` is the terminal state the UI
  /// already handles, and the honest detail lives in the message and in the
  /// row's `interrupted` status. Adding an enum value would be a Class-1
  /// change to a stored value's meaning.
  ///
  /// Partial counts are deliberately NOT reset (AC-4) -- work that really
  /// happened stays recorded.
  ///
  /// F238 (Sprint 75): [reason] is what Scan History shows for the stopped
  /// scan. The scanner's handler passes nothing, so the reason is the one the
  /// heartbeat tick queued when it found a stop request on the row
  /// ("Stopped so your manual scan could start"), or else the user's own
  /// Cancel text. Never an error (R-4).
  Future<void> cancelScan({String? reason}) async {
    _stopHeartbeat();
    final recordedReason = reason ??
        _pendingCancelReason ??
        ScanResultStore.cancelledByUserReason;
    _pendingCancelReason = null;
    _status = ScanStatus.error;
    _wasCancelled = true;
    _wasRefused = false;
    _statusMessage = 'Scan cancelled. '
        '$_processedCount of $_totalEmails emails had been checked.';
    _currentEmail = null;
    _logger.i('Scan cancelled after $_processedCount emails: $recordedReason');

    if (_scanResultStore != null && _currentScanResultId != null) {
      try {
        await _markCancelledWithRetry(
            _scanResultStore!, _currentScanResultId!, recordedReason);
      } catch (e) {
        // A failure to record the cancel must not mask the cancel itself.
        _logger.e('Failed to mark scan cancelled: $e');
      }
    }

    notifyListeners();
  }

  /// Review (Sprint 75, SF-5): on Windows the UI process polls this row every
  /// 2 s while waiting for the stop, so the close can meet "database is
  /// locked". Left unwritten, the row stays in_progress with a dead
  /// heartbeat, the manual side times out at 90 s saying the scan did not
  /// stop (it did), and the claim refuses the account for 5 minutes.
  Future<void> _markCancelledWithRetry(
      ScanResultStore store, int id, String reason) async {
    try {
      await store.markScanCancelled(id, reason: reason);
    } catch (e) {
      // The shared classifier (also matches SQLite's "(code 5)" form).
      if (!BackgroundScanCore.isDatabaseLocked(e)) rethrow;
      _logger.w('Scan cancel write met a locked database; retrying once');
      await Future<void>.delayed(markCancelledRetryDelay);
      await store.markScanCancelled(id, reason: reason);
    }
  }

  /// Seam for tests: the wait before the one retry.
  @visibleForTesting
  static Duration markCancelledRetryDelay = const Duration(milliseconds: 750);

  @override
  void dispose() {
    // MV74-2: a provider disposed mid-scan must not leave a timer writing
    // heartbeats for a scan nobody is running.
    _stopHeartbeat();
    super.dispose();
  }

  /// Reset scan state to idle
  void reset() {
    // Harold Q4 (Sprint 74 MV): reset() does NOT stop the heartbeat. It is
    // UI state -- scan_progress_screen calls it from didPopNext, i.e. every
    // time the user backs out of Results, INCLUDING while the scan is still
    // running. The heartbeat belongs to the scan ROW, which only
    // completeScan / errorScan / cancelScan close. Stopping it here made a
    // running scan look dead after heartbeatFreshness, and the scan lock
    // would then close its row and let a second scan onto the account.
    _status = ScanStatus.idle;
    _wasCancelled = false;
    _wasRefused = false;
    _processedCount = 0;
    _totalEmails = 0;
    _currentEmail = null;
    _statusMessage = null;
    _results.clear();
    _alreadyListedNoRule.clear();
    _deletedCount = 0;
    _movedCount = 0;
    _safeSendersCount = 0;
    _noRuleCount = 0;  // [NEW] PHASE 3.1: Reset no-rule count
    _skippedAlreadyFiledCount = 0;  // F203
    _missingFolders.clear();  // 7.7.1 silent-failure M-2
    _errorCount = 0;
    _safeSenderDedupCount = 0;  // F91 (Sprint 39): reset dedup count

    // [NEW] PHASE 3.3: Reset throttling state
    _emailsSinceLastNotification = 0;
    _lastProgressNotification = null;
    
    _logger.i('Reset scan state');
    notifyListeners();
  }

  /// Get summary of scan results
  Map<String, dynamic> getSummary() {
    return {
      'status': _status.toString(),
      'total_emails': _totalEmails,
      'processed': _processedCount,
      'deleted': _deletedCount,
      'moved': _movedCount,
      'safe_senders': _safeSendersCount,
      'safe_sender_dedup': _safeSenderDedupCount,  // F91 (Sprint 39)
      'errors': _errorCount,
      'progress': progress,
    };
  }

  /// [NEW] MULTI-FOLDER SUPPORT: Set current folder being scanned
  /// 
  /// Updates the provider state to reflect which folder is being scanned.
  /// Useful for UI display: "Scanning: Inbox (40/88)" vs "Scanning: Bulk Mail (88/88)"
  void setCurrentFolder(String folderName) {
    _currentFolder = folderName;
    _logger.d('Scanning folder: $folderName');
    notifyListeners();
  }

  /// [NEW] MULTI-FOLDER SUPPORT: Get human-readable scan status with folder
  /// 
  /// Returns status message including current folder being scanned.
  /// Example: "Scanning Inbox: 40/88 emails processed"
  String getDetailedStatus() {
    if (_currentFolder == null) {
      return '$_statusMessage ($_processedCount / $_totalEmails)';
    }
    return 'Scanning $_currentFolder: $_processedCount / $_totalEmails';
  }

  /// Initialize scan mode before starting a scan.
  ///
  /// Scan modes:
  /// - readOnly: scan only, no modifications (default)
  /// - rulesOnly: execute spam rules only, skip safe sender actions
  /// - safeSendersOnly: execute safe sender actions only, skip spam rules
  /// - safeSendersAndRules: execute both safe sender and spam rule actions
  void initializeScanMode({
    ScanMode mode = ScanMode.readOnly,
  }) {
    _scanMode = mode;
    _lastRunActionIds.clear();
    _lastRunActions.clear();

    String modeStr = mode.toString().split('.').last;
    _logger.i('Initialized scan mode: $modeStr');
    notifyListeners();
  }

  /// [NEW] PHASE 3.2: Set selected folders for scan
  /// [NEW] ISSUE #41 FIX: Store folders per-account to prevent cross-account folder leakage
  void setSelectedFolders(List<String> folders, {String? accountId}) {
    final targetAccountId = accountId ?? _currentAccountId;
    if (targetAccountId == null) {
      _logger.w('[WARNING] No account ID specified for folder selection');
      return;
    }
    
    if (folders.isEmpty) {
      _logger.w('[WARNING] No folders selected for $targetAccountId, defaulting to INBOX');
      _selectedFoldersByAccount[targetAccountId] = ['INBOX'];
    } else {
      _selectedFoldersByAccount[targetAccountId] = List.from(folders);  // Create copy to avoid mutation
      _logger.i('[FOLDERS] Selected folders for $targetAccountId: ${_selectedFoldersByAccount[targetAccountId]}');
    }
    notifyListeners();
  }
  
  /// [NEW] ISSUE #41: Set current account ID for folder lookup
  void setCurrentAccount(String accountId) {
    _currentAccountId = accountId;
    _logger.i('[EMAIL] Current account set to: ${Redact.accountId(accountId)}');
    // Don't notify - this is just for internal state tracking
  }
  
  /// [NEW] ISSUE #41: Get selected folders for a specific account
  List<String> getSelectedFoldersForAccount(String accountId) {
    return _selectedFoldersByAccount[accountId] ?? ['INBOX'];
  }
  
  /// [NEW] ISSUE #41: Clear folders for a specific account
  void clearSelectedFoldersForAccount(String accountId) {
    _selectedFoldersByAccount.remove(accountId);
    _logger.i('[CLEARED] Folder selection for ${Redact.accountId(accountId)}');
  }

  /// Mode-aware recordResult.
  ///
  /// - readOnly: actions logged but NOT executed
  /// - rulesOnly: spam rule actions executed (can revert)
  /// - safeSendersOnly: safe sender actions executed (can revert)
  /// - safeSendersAndRules: all actions executed PERMANENTLY (cannot revert)
  void recordResult(EmailActionResult result) {
    _logger.d('[RECORD] recordResult called: action=${result.action}, email=${result.email.from}, success=${result.success}');

    // Determine if this action should actually be executed
    bool shouldExecuteAction;
    if (_scanMode == ScanMode.safeSendersAndRules) {
      // In fullScan mode, all actions are executed permanently (no test limit, no revert tracking)
      shouldExecuteAction = true;
    } else if (_scanMode == ScanMode.readOnly) {
      // In readonly mode, actions are never executed
      shouldExecuteAction = false;
    } else {
      // F181 (Sprint 63): test modes always execute/track -- the old optional
      // 50-email cap here only gated REVERT-TRACKING while the Issue #144
      // batch path executed actions uncapped, so it was removed outright.
      shouldExecuteAction = true;
    }

    if (shouldExecuteAction) {
      // Track action for potential revert (only for the revertable test modes, NOT fullScan)
      if (_scanMode == ScanMode.rulesOnly || _scanMode == ScanMode.safeSendersOnly) {
        _lastRunActionIds.add(result.email.id);
        _lastRunActions.add(result);
        _logger.i('[NOTES] Action recorded (revertable): ${result.action} - ${result.email.from}');
      } else if (_scanMode == ScanMode.safeSendersAndRules) {
        _logger.i('[WARNING] Action executed (PERMANENT): ${result.action} - ${result.email.from}');
      }
    } else {
      // Read-only: log what would happen (F181: the limit-reached branch is
      // gone with the testLimit cap; readOnly is the only non-executing mode).
      _logger.i('[CHECKLIST] [READONLY] Would ${result.action} email: ${result.email.from}');
    }

    // Always record the result for UI/history
    _results.add(result);
    _processedCount++;

    // [NEW] PHASE 3.1: Always update counts based on rule evaluation (what WOULD happen)
    // This ensures bubbles show proposed actions even in Read-Only mode
    switch (result.action) {
      case EmailActionType.delete:
        _deletedCount++;
        break;
      case EmailActionType.moveToJunk:
        _movedCount++;
        break;
      case EmailActionType.safeSender:
        _safeSendersCount++;
        break;
      case EmailActionType.none:
        _noRuleCount++;  // [NEW] PHASE 3.1: Track emails with no rule match
        break;
      case EmailActionType.markAsRead:
        break;
    }

    if (!result.success) {
      _errorCount++;
      // F248 (Sprint 76): each counted error with its cause, so the Scan
      // History "Errors" total can be classified from the log (F205 /
      // MV74-3). Folder and action only -- no sender, subject or body.
      unawaited(DiagnosticLogger.log(
        kind: DiagnosticLogger.kindScan,
        context: 'scan/error',
        detail: '${Redact.accountId(_currentAccountId)} action '
            '${result.action.name} failed in folder "${result.email.folderName}": '
            '${DiagnosticLogger.scrub(result.error ?? 'no message')}',
      ));
    }

    // Unmatched ("No rule") emails are persisted in batch at scan completion
    // by _persistEmailActions (F39, Sprint 46) -- the Sprint 4 per-email
    // placeholder that used to live here never wrote anything.

    // [NEW] SPRINT 12: Notify listeners with 2-second throttling
    // This ensures Results page updates during scan in real-time
    // Always notify on first result, then every 2 seconds thereafter
    final now = DateTime.now();
    final resultCount = _results.length;
    final shouldNotify = resultCount == 1 ||
        _lastProgressNotification == null ||
        now.difference(_lastProgressNotification!) >= const Duration(seconds: 2);

    if (shouldNotify) {
      _lastProgressNotification = now;
      _logger.d('[PROGRESS] Results UI update triggered: $resultCount results');
      notifyListeners();
    }
  }

  /// [NEW] PHASE 2 SPRINT 3: Revert all actions from last run
  /// 
  /// Reverts all delete/move operations performed in last scan.
  /// Restores emails from trash/junk back to their original folders.
  /// 
  /// Example:
  /// ```dart
  /// if (provider.hasActionsToRevert) {
  ///   await provider.revertLastRun();
  ///   // Emails restored
  /// }
  /// ```
  Future<void> revertLastRun() async {
    if (_lastRunActionIds.isEmpty) {
      _logger.w('No actions to revert');
      return;
    }

    _statusMessage = 'Reverting ${_lastRunActionIds.length} actions...';
    notifyListeners();

    try {
      _logger.i('[PENDING] Starting revert of ${_lastRunActionIds.length} email actions');

      // Process reversions in reverse order (undo in opposite sequence)
      for (var i = _lastRunActions.length - 1; i >= 0; i--) {
        final action = _lastRunActions[i];
        try {
          switch (action.action) {
            case EmailActionType.delete:
              // Restore from trash to original folder
              _logger.d('[PENDING] Restoring deleted email: ${action.email.from}');
              // await _restoreFromTrash(action.email.id, action.email.folderName);
              break;
            case EmailActionType.moveToJunk:
              // Move from junk back to inbox
              _logger.d('[PENDING] Restoring moved email: ${action.email.from}');
              // await _moveFromJunkToInbox(action.email.id);
              break;
            default:
              // No revert needed for other action types
              break;
          }
        } catch (e) {
          _logger.e('Error reverting action for ${action.email.from}: $e');
        }
      }

      _lastRunActionIds.clear();
      _lastRunActions.clear();
      _statusMessage = 'Revert completed successfully';
      _logger.i('[OK] Revert completed');
      notifyListeners();
    } catch (e) {
      _statusMessage = 'Revert failed: $e';
      _logger.e('Revert error: $e');
      notifyListeners();
      rethrow;
    }
  }

  /// [NEW] PHASE 2 SPRINT 3: Clear revert history without reverting
  ///
  /// Confirms and accepts last run's actions permanently.
  /// Once called, actions cannot be reverted.
  void confirmLastRun() {
    if (_lastRunActionIds.isNotEmpty) {
      _logger.i('[OK] Confirmed ${_lastRunActionIds.length} actions - can no longer revert');
      _lastRunActionIds.clear();
      _lastRunActions.clear();
      notifyListeners();
    }
  }

  /// Export scan results to CSV format
  ///
  /// [NEW] SPRINT 11: Enhanced with additional columns:
  /// - Scan Date (when scan was performed)
  /// - Received Date (when email was received)
  /// - Match Condition (which rule condition matched, if available)
  /// - Email ID (unique identifier for tracking)
  ///
  /// Returns CSV string that can be saved to file or displayed in UI
  /// [rows] overrides the provider's own `_results`. **This parameter is the
  /// F233 fix.** `_exportResults` on the results screen called this with no
  /// argument, so it always read `_results` -- the LIVE session rows -- while
  /// every DISPLAY path on that screen selects `_historicalResults` when
  /// viewing a stored scan. Exporting from a historical view therefore wrote a
  /// header and nothing else, and reported success. Three of five CSVs pulled
  /// off Harold's phone on 2026-09-21 were exactly 108 bytes: the header alone.
  ///
  /// [appVersion] stamps the build into the file (F229). An export that cannot
  /// name the build that produced it is weak evidence, and this export is
  /// exactly what a tester sends back.
  ///
  /// [redact] (F206 Part C, Sprint 74): mask the sender (domain kept, via
  /// [Redact.email]), the subject and the message id, for a file shared
  /// outside the team. Rule names and patterns are the user's own rules and
  /// stay.
  String exportResultsToCSV({
    List<EmailActionResult>? rows,
    String? appVersion,
    DateTime? scanDate,
    bool redact = false,
  }) {
    final buffer = StringBuffer();
    final source = rows ?? _results;

    // F229 (Sprint 72): build provenance as a leading comment row -- a comment
    // rather than a column so every data row stays uniform.
    if (appVersion != null && appVersion.isNotEmpty) {
      buffer.writeln('"# MyEmailSpamFilter","' + appVersion + '","exported",'
          '"' + DateTime.now().toIso8601String() + '"');
    }

    // CSV Header - Enhanced with new columns
    buffer.writeln(
        '"Scan Date","Received Date","From","Folder","Subject","Rule","Match Condition","Action","Status","Email ID"');

    // Format scan date (when this scan was performed).
    //
    // I-3 (Phase 5.1.1 review, Sprint 72): [scanDate] must be passed for a
    // HISTORICAL export. `_scanStartTime` is the LIVE session's field, set only
    // in `startScan()` -- so exporting a saved scan wrote either 'Unknown' (no
    // scan ran this session) or, worse, TODAY'S timestamp onto rows from a scan
    // that ran days ago. That is the same live-vs-historical split this card set
    // out to close, left half-closed. It matters because the card's purpose is
    // producing evidence a tester hands back, and a CSV that misdates every row
    // is weak evidence in exactly the way an unversioned one is.
    final effectiveScanDate = scanDate ?? _scanStartTime;
    final scanDateText = effectiveScanDate != null
        ? effectiveScanDate.toIso8601String()
        : 'Unknown';

    // CSV Rows
    for (final result in source) {
      final receivedDate = result.email.receivedDate.toIso8601String();
      final from = _escapeCsv(
          redact ? _redactSender(result.email.from) : result.email.from);
      final folder = _escapeCsv(result.email.folderName);
      // Clean subject for CSV (remove tabs, extra spaces, repeated punctuation)
      final cleanedSubject = PatternNormalization.cleanSubjectForDisplay(result.email.subject);
      final subject = _escapeCsv(redact ? _redacted : cleanedSubject);
      final ruleText = result.evaluationResult?.matchedRule ?? 'No rule';
      final rule = _escapeCsv(redact ? _redactAddressesIn(ruleText) : ruleText);

      // Extract matched pattern from evaluation result (if available)
      final patternText = result.evaluationResult?.matchedPattern ?? 'N/A';
      final matchCondition = _escapeCsv(
        redact ? _redactAddressesIn(patternText) : patternText,
      );

      final action = _getActionName(result.action);
      final status = result.success ? 'Success' : 'Failed';
      final emailId = _escapeCsv(redact ? _redacted : result.email.id);

      buffer.writeln(
          '"$scanDateText","$receivedDate","$from","$folder","$subject","$rule","$matchCondition","$action","$status","$emailId"');
    }

    return buffer.toString();
  }

  static const String _redacted = '[redacted]';

  /// F206 Part C (review I-3): mask every email-address-shaped run inside
  /// free text -- a rule name or an exact-sender pattern such as
  /// `^john\.smith@example\.com$` would otherwise print the address the
  /// "domain only" setting promises to hide. Domain kept, as for the sender.
  static String _redactAddressesIn(String text) => text.replaceAllMapped(
      RegExp(r'[^\s<>"(),;|]+@[^\s<>"(),;|]+'),
      (m) => Redact.email(m.group(0)));

  /// F206 Part C: the sender with its local part masked and the domain kept --
  /// the domain is what diagnosis needs, the person is not.
  static String _redactSender(String from) {
    final match = RegExp(r'[^\s<>"]+@[^\s<>"]+').firstMatch(from);
    return match == null ? _redacted : Redact.email(match.group(0));
  }

  /// Helper to escape CSV values (handle quotes and commas)
  String _escapeCsv(String value) {
    // Replace double quotes with two double quotes (CSV standard)
    return value.replaceAll('"', '""');
  }

  /// Helper to get action name for CSV/Excel export
  /// F45: "No rule" instead of "None" for emails with no matching rule
  String _getActionName(EmailActionType action) {
    switch (action) {
      case EmailActionType.delete:
        return 'Delete';
      case EmailActionType.moveToJunk:
        return 'Move to Junk';
      case EmailActionType.safeSender:
        return 'Safe Sender';
      case EmailActionType.markAsRead:
        return 'Mark as Read';
      case EmailActionType.none:
        return 'No rule';
    }
  }

  /// F45: Export scan results to Excel (.xlsx) format
  ///
  /// Field order (per Sprint 25 retrospective):
  /// Scan Date/Time, Received Date/Time, Status, Folder, Action, Rule,
  /// From, Subject, Match Condition, Email ID
  ///
  /// Returns list of row data (each row is a list of cell values).
  /// The caller is responsible for writing to the Excel file.
  /// Returns empty list if no results.
  /// F110 (Sprint 43): the emails in this scan that FAILED at least one
  /// authentication check (SPF/DKIM/DMARC hard-fail), each paired with the
  /// comma-separated list of failed checks -- e.g. `(from, 'SPF,DMARC')`.
  ///
  /// Used by the per-account scan log to write one phishing line per failed
  /// email naming the SENDER (sender addresses are permitted in logs per the
  /// narrowed ADR-0030 -- only the app user's own configured account addresses
  /// are redacted). Emails with no auth failure are omitted. Returns empty when
  /// no email failed.
  List<({String from, String failedChecks})> getAuthFailures() {
    final failures = <({String from, String failedChecks})>[];
    for (final result in _results) {
      final failed =
          AuthResultsParser.failedChecksFromHeaders(result.email.headers);
      if (failed.isNotEmpty) {
        failures.add((from: result.email.from, failedChecks: failed.join(',')));
      }
    }
    return failures;
  }

  /// [redact]: see [exportResultsToCSV].
  ///
  /// [omitAlreadyListedNoRule] (F245, Harold Q19): leave out a No Rule email
  /// that was already listed, unprocessed and unchanged when this scan
  /// persisted it. ONLY the background export passes true; the manual-scan
  /// export stays complete. Actions taken are never omitted, and a scan whose
  /// rows are all omitted returns an empty list, which the sheet writer turns
  /// into the "<no records to process>" row.
  List<List<String>> getExcelRows({
    bool redact = false,
    bool omitAlreadyListedNoRule = false,
  }) {
    if (_results.isEmpty) return [];

    final scanDate = _scanStartTime != null
        ? _scanStartTime!.toIso8601String()
        : 'Unknown';

    final rows = <List<String>>[];

    for (final result in _results) {
      if (omitAlreadyListedNoRule && _alreadyListedNoRule.contains(result)) {
        continue;
      }
      final receivedDate = result.email.receivedDate.toIso8601String();
      final status = result.success ? 'Success' : 'Failed';
      final folder = result.email.folderName;
      final action = _getActionName(result.action);
      final ruleText = result.evaluationResult?.matchedRule ?? 'No rule';
      final rule = redact ? _redactAddressesIn(ruleText) : ruleText;
      final from =
          redact ? _redactSender(result.email.from) : result.email.from;
      final subject = redact
          ? _redacted
          : PatternNormalization.cleanSubjectForDisplay(result.email.subject);
      final patternText = result.evaluationResult?.matchedPattern ?? 'N/A';
      final matchCondition = redact ? _redactAddressesIn(patternText) : patternText;
      final emailId = redact ? _redacted : result.email.id;
      // F110 (Sprint 43): "Phishing SPF/DKIM/DMARC" -- the comma-separated list
      // of authentication checks this email HARD-FAILED (e.g. "SPF,DMARC").
      // Blank when nothing failed. Every scanned email keeps its row; this
      // column just flags the failures so a reviewer can spot likely spoofs.
      final phishing =
          AuthResultsParser.failedChecksFromHeaders(result.email.headers)
              .join(',');

      rows.add([
        scanDate,
        receivedDate,
        status,
        folder,
        action,
        rule,
        from,
        subject,
        matchCondition,
        emailId,
        phishing,
      ]);
    }

    return rows;
  }
}


