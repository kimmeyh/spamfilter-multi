/// F67c (Sprint 88): the iOS background-scan worker -- the iOS counterpart of
/// `AndroidBackgroundScanWorker` and `BackgroundScanWindowsWorker`. It CALLS
/// the shared `BackgroundScanCore` (scan, export, notification); it does not
/// copy it (ADR-0042: fork at the narrowest point).
///
/// iOS-only, declared exceptions (ADR-0050 Exception 1; each a
/// `PlatformCapabilities` getter with a test of each answer):
///   - one `BGAppRefreshTask` for every account
///     (`backgroundScanUsesOneTaskForAllAccounts`);
///   - a run has about 30 seconds, so it scans ONE account inside
///     `backgroundRunTimeLimit` (25 s to start), the accounts taking turns
///     (register q35 = a, Harold 2026-12-14: "to be measured and we may decide
///     later after measure for a couple of sprints");
///   - the interval is only the earliest next start
///     (`backgroundIntervalIsEarliestStart`).
///
/// Turns: the account whose turn it is gets the scan. A completed scan passes
/// the turn to the next account. A scan the time limit stopped keeps the turn,
/// so that account is retried first on the next run (q35 = a) -- but only
/// ONCE: a second time-limit stop in a row passes the turn on, so one mailbox
/// too big for a run cannot stop every other account from being scanned (an
/// implementation bound on q35 = a, recorded in ADR-0050 and the Sprint 88
/// plan). An account skipped before scanning (busy, scanned less than 5
/// minutes ago, needs sign-in) is passed over within the same run while time
/// is left.
///
/// Every launch writes ONE `worker/ios` line (R-8): launch time, account,
/// result, elapsed ms. Awaited before the run returns, because iOS may end the
/// process as soon as the task is marked complete.
library;

import 'dart:async' show unawaited;
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:logger/logger.dart';
import 'package:workmanager/workmanager.dart';

import '../../adapters/storage/app_paths.dart';
import '../../adapters/storage/secure_credentials_store.dart';
import '../../util/redact.dart';
import '../platform/platform_capabilities.dart';
import '../providers/email_scan_provider.dart';
import '../providers/rule_set_provider.dart';
import '../security/imap_connect_diagnostics.dart';
import '../storage/database_helper.dart';
import '../storage/settings_store.dart';
import 'background_mode_service.dart';
import 'background_scan_core.dart';
import 'background_scan_scheduler.dart';
import 'diagnostic_logger.dart';
import 'scan_complete_notifier.dart';
import 'scan_sheet_export.dart';

/// App-setting key: the account whose turn is next.
const String kIosNextAccountKey = 'ios_background_next_account';

/// App-setting key: `<accountId>|<count>`, the account the time limit stopped
/// in the last run(s) and how many times in a row.
const String kIosTimeLimitStreakKey = 'ios_background_time_limit_streak';

/// A run with less than this left does not start another scan: connecting
/// alone takes seconds, and a scan stopped at once is only noise.
const Duration kIosMinimumScanTime = Duration(seconds: 5);

/// The workmanager entry point on iOS. Registered by
/// `Workmanager().initialize(iosBackgroundScanDispatcher)` in main.dart (iOS
/// only) and started by iOS through workmanager_apple's BGAppRefreshTask
/// handler, in a headless engine whose plugins `AppDelegate`'s registrant
/// callback registers (F67c R-2).
@pragma('vm:entry-point')
void iosBackgroundScanDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    final launchedAt = DateTime.now();
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    BackgroundModeService.markBackgroundIsolate();
    final ok = await IosBackgroundScanWorker.run(
      taskName: taskName,
      launchedAt: launchedAt,
    );
    // The same bounded flush as the Android dispatcher: an IMAP connect-failure
    // line still in flight would be lost when the engine is torn down.
    await ImapConnectDiagnostics.flush();
    return ok;
  });
}

/// The order of this run's turns: [enabledIds] rotated so it starts at
/// [nextAccount]. A [nextAccount] that is no longer enabled (turned off or
/// removed) starts at the first account. Pure, for tests.
@visibleForTesting
List<String> iosRunOrder(List<String> enabledIds, String? nextAccount) {
  final start = nextAccount == null ? -1 : enabledIds.indexOf(nextAccount);
  if (start <= 0) return List.of(enabledIds);
  return [...enabledIds.sublist(start), ...enabledIds.sublist(0, start)];
}

/// What the turn state becomes after a run.
@visibleForTesting
typedef IosTurnState = ({
  String? nextAccount,
  String? streakAccount,
  int streak
});

/// The turn state after a run that scanned [scannedId] (null: nothing was
/// scanned, for example every account was skipped) in a run whose order was
/// [order]. [timeLimited] = the time limit stopped that scan. [previous] is
/// the state before the run. Pure, for tests.
@visibleForTesting
IosTurnState nextIosTurnState({
  required List<String> order,
  required String? scannedId,
  required bool timeLimited,
  required IosTurnState previous,
}) {
  if (scannedId == null || order.isEmpty) {
    // Nothing scanned: keep the turn where it was.
    return previous;
  }
  String after(String id) {
    final i = order.indexOf(id);
    return order[(i + 1) % order.length];
  }

  if (!timeLimited) {
    return (nextAccount: after(scannedId), streakAccount: null, streak: 0);
  }
  final streak = previous.streakAccount == scannedId ? previous.streak + 1 : 1;
  if (streak >= 2) {
    // Second time-limit stop in a row: pass the turn on (see the library
    // comment). The streak is kept so the log can say so; it resets the next
    // time this account completes or another account is stopped.
    return (
      nextAccount: after(scannedId),
      streakAccount: scannedId,
      streak: streak
    );
  }
  return (nextAccount: scannedId, streakAccount: scannedId, streak: streak);
}

/// Parses [kIosTimeLimitStreakKey]. A malformed value reads as no streak.
@visibleForTesting
({String? account, int count}) parseIosStreak(String? raw) {
  if (raw == null) return (account: null, count: 0);
  final bar = raw.lastIndexOf('|');
  if (bar <= 0) return (account: null, count: 0);
  final count = int.tryParse(raw.substring(bar + 1));
  if (count == null || count < 0) return (account: null, count: 0);
  return (account: raw.substring(0, bar), count: count);
}

/// The R-8 line: `launch <iso time> account <masked> result <result> elapsed
/// <ms>ms`, plus the turns passed over before it.
@visibleForTesting
String iosLaunchLine({
  required DateTime launchedAt,
  required String? accountId,
  required String result,
  required int elapsedMs,
  List<String> passedOver = const [],
}) =>
    'launch ${launchedAt.toIso8601String()} '
    'account ${accountId == null ? '(none)' : Redact.accountId(accountId)} '
    'result $result elapsed ${elapsedMs}ms'
    '${passedOver.isEmpty ? '' : ' (passed over: ${passedOver.join('; ')})'}';

class IosBackgroundScanWorker {
  IosBackgroundScanWorker._();

  static final Logger _logger = Logger();

  /// One iOS background run. Returns the value workmanager_apple passes to
  /// `setTaskCompleted(success:)`: true unless the run itself failed.
  ///
  /// Every parameter after [launchedAt] is a test seam; production builds
  /// them from the app's stores.
  static Future<bool> run({
    String? taskName,
    required DateTime launchedAt,
    Duration? timeLimit,
    DateTime Function()? now,
    Future<void> Function()? setUp,
    Future<bool> Function()? scheduleNext,
    Future<List<String>> Function()? enabledAccountIds,
    Future<String?> Function(String key)? readSetting,
    Future<void> Function(String key, String value)? writeSetting,
    Future<AccountScanOutcome> Function(String accountId, Duration timeLimit)?
        scanOne,
    Future<void> Function(String accountId, AccountScanOutcome outcome)?
        complete,
    Future<void> Function(String detail)? log,
  }) async {
    final clock = now ?? DateTime.now;
    final limit = timeLimit ??
        PlatformCapabilities.current.backgroundRunTimeLimit ??
        PlatformCapabilities.iosBackgroundRunTimeLimit;
    // The deadline counts from LAUNCH: engine start, database open and rule
    // load all come out of the same iOS allowance.
    final deadline = launchedAt.add(limit);
    final write = log ??
        (d) => DiagnosticLogger.log(
            kind: DiagnosticLogger.kindScan, context: 'worker/ios', detail: d);

    String? scannedId;
    var result = 'skipped: no account has background scanning on';
    final passedOver = <String>[];
    var ok = true;
    try {
      final env = setUp == null ? await _Env.create() : null;
      if (setUp != null) await setUp();
      unawaited(DiagnosticLogger.appEvent('background worker start (ios)'));

      // R-3: FIRST, ask for the next run with the user's interval, so it is
      // asked for even if this run is stopped part way.
      final scheduled = await (scheduleNext ??
          () => IosSchedulerAdapter()
              .ensureScheduled(caller: 'worker/ios: next run'))();
      if (!scheduled) {
        unawaited(write('next run NOT scheduled (see the scheduler/ios line)'));
      }

      final ids = await (enabledAccountIds ?? env!.enabledAccountIds)();
      final read = readSetting ?? env!.readSetting;
      final store = writeSetting ?? env!.writeSetting;
      final streakRaw = parseIosStreak(await read(kIosTimeLimitStreakKey));
      final previous = (
        nextAccount: await read(kIosNextAccountKey),
        streakAccount: streakRaw.account,
        streak: streakRaw.count,
      );
      final order = iosRunOrder(ids, previous.nextAccount);
      var timeLimited = false;

      for (final id in order) {
        final left = deadline.difference(clock());
        if (left < kIosMinimumScanTime) {
          passedOver.add('${Redact.accountId(id)}: no time left');
          break;
        }
        final AccountScanOutcome outcome;
        try {
          outcome = await (scanOne ?? env!.scanOne)(id, left);
        } catch (e) {
          // 5.1.2 F1 (Sprint 88): one account's failure must not stop the
          // turns. Without this catch a throw left the run, the turn state
          // was never stored, and every later run started at the same
          // account, so the others were never scanned. Same as the Android
          // worker's per-account catch (android_background_scan_worker.dart
          // "Background scan failed for"): log it, mark the run failed, and
          // try the next account. The failing account is named in the line.
          _logger.e('iOS background scan failed for ${Redact.accountId(id)}',
              error: e);
          passedOver.add('${Redact.accountId(id)}: failed: '
              '${DiagnosticLogger.describeError(e)}');
          ok = false;
          continue;
        }
        if (outcome.timeLimited) {
          scannedId = id;
          timeLimited = true;
          result = 'stopped at time limit after '
              '${outcome.scanProvider.processedCount} emails';
          break;
        }
        if (outcome.skipped) {
          passedOver.add('${Redact.accountId(id)}: '
              '${DiagnosticLogger.scrub(outcome.skippedReason ?? 'skipped')}');
          continue;
        }
        scannedId = id;
        result = 'completed, ${outcome.emailsProcessed} emails';
        await (complete ?? env!.complete)(id, outcome);
        break;
      }
      if (scannedId == null && order.isNotEmpty) {
        result = ok
            ? 'skipped: no account scanned'
            : 'failed: no account scanned';
      }

      final next = nextIosTurnState(
        order: order,
        scannedId: scannedId,
        timeLimited: timeLimited,
        previous: previous,
      );
      if (next.nextAccount != null) {
        await store(kIosNextAccountKey, next.nextAccount!);
      }
      await store(
          kIosTimeLimitStreakKey,
          next.streakAccount == null
              ? ''
              : '${next.streakAccount}|${next.streak}');
      if (timeLimited && next.streak >= 2) {
        result = '$result; second time-limit stop in a row, turn passed on';
      }
    } catch (e) {
      _logger.e('iOS background scan worker failed', error: e);
      result = 'failed: ${DiagnosticLogger.describeError(e)}';
      ok = false;
    }
    // R-8: awaited, and written on every path, including a failure.
    try {
      await write(iosLaunchLine(
        launchedAt: launchedAt,
        accountId: scannedId,
        result: result,
        elapsedMs: clock().difference(launchedAt).inMilliseconds,
        passedOver: passedOver,
      ));
    } catch (_) {
      // DiagnosticLogger.log catches its own errors; nothing else to report to.
    }
    return ok;
  }
}

/// F67c: Settings > Background > Test Background Scan on iOS. iOS cannot start
/// a BGAppRefreshTask on demand, so, as on Windows, the test runs the worker's
/// scan path INSIDE the app: the shared core with the same time limit, then
/// export and notification, for [accountId] only. It does not move the turns.
/// Returns the outcome; writes one `worker/ios` line marked "test".
Future<AccountScanOutcome> iosRunTestScan(String accountId) async {
  final started = DateTime.now();
  final limit = PlatformCapabilities.current.backgroundRunTimeLimit ??
      PlatformCapabilities.iosBackgroundRunTimeLimit;
  final env = await _Env.create();
  final outcome = await env.scanOne(accountId, limit);
  final String result;
  if (outcome.timeLimited) {
    result = 'stopped at time limit after '
        '${outcome.scanProvider.processedCount} emails';
  } else if (outcome.skipped) {
    result = 'skipped: ${DiagnosticLogger.scrub(outcome.skippedReason ?? '')}';
  } else {
    result = 'completed, ${outcome.emailsProcessed} emails';
    await env.complete(accountId, outcome);
  }
  await DiagnosticLogger.log(
    kind: DiagnosticLogger.kindScan,
    context: 'worker/ios',
    detail:
        'test ${iosLaunchLine(launchedAt: started, accountId: accountId, result: result, elapsedMs: DateTime.now().difference(started).inMilliseconds)}',
  );
  return outcome;
}

/// The production environment: the same preamble as the Android worker
/// (paths, database, stores, rules), built once per run.
class _Env {
  _Env._(this.settings, this.credentials, this.rules);

  final SettingsStore settings;
  final SecureCredentialsStore credentials;
  final RuleSetProvider rules;

  static Future<_Env> create() async {
    final appPaths = AppPaths();
    await appPaths.initialize();
    final dbHelper = DatabaseHelper();
    dbHelper.setAppPaths(appPaths);
    final rules = RuleSetProvider();
    await rules.initialize();
    return _Env._(SettingsStore(dbHelper), SecureCredentialsStore(), rules);
  }

  Future<List<String>> enabledAccountIds() async => [
        // OrThrow: an unreadable keychain fails the run with its reason in
        // the R-8 line, not "no account has background scanning on" (F3).
        for (final id in await credentials.getSavedAccountsOrThrow())
          if (await settings.getEffectiveBackgroundEnabled(id)) id,
      ];

  Future<String?> readSetting(String key) async {
    final v = await settings.getRawAppSetting(key);
    return (v == null || v.isEmpty) ? null : v;
  }

  Future<void> writeSetting(String key, String value) =>
      settings.setRawAppSetting(key, value, 'string');

  Future<AccountScanOutcome> scanOne(String accountId, Duration left) async {
    final platformId =
        await BackgroundScanCore.resolvePlatformId(credentials, accountId);
    if (platformId == null) {
      return AccountScanOutcome.skipped(
          'platform unknown for this account', EmailScanProvider());
    }
    return BackgroundScanCore.scanAccount(
      accountId: accountId,
      platformId: platformId,
      ruleSetProvider: rules,
      settingsStore: settings,
      timeLimit: left,
    );
  }

  /// Export, then the completion notification: the same step every platform
  /// runs after a scan (`BackgroundScanCore.completeAccount`).
  Future<void> complete(String accountId, AccountScanOutcome outcome) =>
      BackgroundScanCore.completeAccount(
        outcome,
        export: () => BackgroundScanExport.exportIfEnabled(
          scanProvider: outcome.scanProvider,
          accountId: accountId,
          settingsStore: settings,
          log: (m) async => IosBackgroundScanWorker._logger.i(m),
        ),
        notify: () => ScanCompleteNotifier.post(
          accountId: accountId,
          mode: outcome.scanProvider.scanMode,
          noRule: outcome.unmatchedCount,
          deleted: outcome.deletedCount,
          safe: outcome.safeCount,
          errors: outcome.errorCount,
        ),
      );
}
