/// F161 (Sprint 61): the platform-agnostic background-scan scheduling contract,
/// plus the factory that resolves the right implementation per platform.
///
/// This is the canonical **platform factory** case from ADR-0042: the whole
/// CAPABILITY differs per platform (Windows Task Scheduler versus Android
/// WorkManager), while the contract -- schedule, reschedule, and cancel
/// per-account periodic work -- is identical. Callers talk to
/// [BackgroundScanScheduler] and contain no platform branch at all.
///
/// ADR-0042 requires three things of a factory, all honored here:
///   1. **Every implementation gets its own tests.** A shared interface with one
///      tested implementation is uneven coverage in a nicer wrapper -- which is
///      exactly the Sprint 60 shape, where accounts-row creation existed only on
///      the Windows path and Android silently persisted nothing for months.
///   2. **A deliberate no-op is an explicitly named class**, never an empty
///      method body. See [UnsupportedPlatformScheduler].
///   3. **The interface is the SHARED contract**, not the richer platform's
///      capabilities. Windows-only concepts (task-path repair, orphan-task
///      enumeration, the legacy global task) deliberately stay on
///      `WindowsTaskSchedulerService` rather than being forced into this
///      interface, where Android would have to no-op them.
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:logger/logger.dart';
import 'package:workmanager/workmanager.dart';

import '../../adapters/storage/secure_credentials_store.dart';
import '../platform/platform_capabilities.dart';
import '../storage/settings_store.dart';
import '../utils/account_id_sanitizer.dart';
import 'android_background_scan_worker.dart' show kAndroidScanTaskName, kAndroidScanTestTaskName;
import 'app_environment.dart';
import 'android_doze_alarm.dart';
import 'diagnostic_logger.dart';
import '../../util/redact.dart';
import 'scan_interval.dart';
import 'windows_task_scheduler_service.dart';

/// What every platform's background-scan scheduler must be able to do.
///
/// Deliberately small. Anything only one platform can do does NOT belong here.
abstract class BackgroundScanScheduler {
  /// Whether this platform can actually schedule background scans.
  ///
  /// Callers use this to decide what to OFFER, so the UI never presents a
  /// control that silently does nothing.
  bool get isSupported;

  /// Human-readable platform mechanism, for logs and diagnostics only --
  /// never for user-facing content (F167: Help describes the capability, not
  /// the mechanism).
  String get mechanismLabel;

  /// Is periodic work currently scheduled for [accountId]?
  Future<bool> isScheduled(String accountId);

  /// Schedule (or reschedule) periodic work for [accountId] every
  /// [intervalMinutes] minutes (F264, Sprint 77: minutes, not a fixed list).
  /// A value below 1 is refused (false); the range policy (5 to 5940) belongs
  /// to `ScanInterval`, which every caller consults first.
  ///
  /// Returns true on success. Implementations must be IDEMPOTENT: calling this
  /// when work already exists updates it rather than creating a duplicate --
  /// per-account uniqueness is the ADR-0039 invariant both platforms share.
  ///
  /// [caller] names the job that asked (for example
  /// `settings: background switch`) and is written to the diagnostic log line
  /// (R-9). Sprint 79 7.7.1 Q3 (Harold, "q3 1"): REQUIRED, so a new call site
  /// cannot be added without saying who it is. It replaced a stack-trace
  /// guess that read "unknown" on every obfuscated release build.
  Future<bool> schedule({
    required String accountId,
    required int intervalMinutes,
    required String caller,
  });

  /// Cancel periodic work for [accountId]. Returns true if it is gone
  /// afterwards, INCLUDING when nothing was scheduled to begin with -- cancel
  /// is idempotent by design, so a caller does not have to check first.
  /// [caller] as on [schedule].
  Future<bool> cancel(String accountId, {required String caller});
}

/// The explicit no-op used on platforms with no scheduling mechanism.
///
/// ADR-0042 requires a deliberate no-op to be a NAMED class whose documentation
/// says it does nothing and why -- never an empty method body that a reader
/// cannot distinguish from an unfinished implementation.
///
/// [isSupported] is false, so callers can avoid offering scheduling at all
/// rather than offering it and having it silently fail.
class UnsupportedPlatformScheduler implements BackgroundScanScheduler {
  const UnsupportedPlatformScheduler(this._platformName);

  final String _platformName;

  @override
  bool get isSupported => false;

  @override
  String get mechanismLabel => 'none ($_platformName)';

  /// Always false: nothing can be scheduled, so nothing is ever scheduled.
  @override
  Future<bool> isScheduled(String accountId) async => false;

  /// Always false -- and deliberately so. Returning true would let a caller
  /// believe work was scheduled when no mechanism exists to run it, which is
  /// the silent-failure class this whole design is built to prevent.
  @override
  Future<bool> schedule({
    required String accountId,
    required int intervalMinutes,
    required String caller,
  }) async =>
      false;

  /// True: there is nothing scheduled, so the post-condition "not scheduled"
  /// already holds. Cancel is idempotent.
  @override
  Future<bool> cancel(String accountId, {required String caller}) async =>
      true;
}

/// Resolves the scheduler for the current platform.
///
/// The ONE place the platform decision is made. Everything downstream is
/// platform-free (ADR-0042 requirement 1: fork at the narrowest possible point).
class BackgroundScanSchedulerFactory {
  BackgroundScanSchedulerFactory._();

  static BackgroundScanScheduler? _override;

  /// Injects a scheduler for tests, so a test never has to mock `dart:io`.
  @visibleForTesting
  static void overrideForTest(BackgroundScanScheduler? scheduler) =>
      _override = scheduler;

  /// The scheduler for the current platform.
  static BackgroundScanScheduler get instance {
    final override = _override;
    if (override != null) return override;

    switch (PlatformCapabilities.current.backgroundScanMechanism) {
      case BackgroundScanMechanism.taskScheduler:
        return const WindowsSchedulerAdapter();
      case BackgroundScanMechanism.workManager:
        return const AndroidSchedulerAdapter();
      case BackgroundScanMechanism.bgAppRefresh:
        // F67c (Sprint 88): ADR-0050 Exception 1, one BGTaskScheduler task.
        return IosSchedulerAdapter();
      case BackgroundScanMechanism.none:
        break;
    }

    // macOS and Linux have no scheduling implementation. An explicit
    // unsupported scheduler beats a crash or a silent success.
    return UnsupportedPlatformScheduler(Platform.operatingSystem);
  }
}

/// Sprint 79 Task 1 R-9: every schedule and cancel, on BOTH platforms, writes
/// one diagnostic-log line naming the account (masked), the result, and the
/// job that asked for it (the required `caller` label, 7.7.1 Q3).
///
/// **Why.** On the Fold (0.19.0, 2026-10-13) Gmail's periodic task AND its
/// Doze alarm both stopped after 14:27 with no line of any kind; the only
/// code that removes both at once is [AndroidSchedulerAdapter.cancel], which
/// logged to logcat only -- and logcat is unreachable (no adb). An account that
/// stops being scanned must say why in the file the user can read.
///
/// Logged inside each adapter rather than by wrapping the factory's result:
/// `settings_screen.dart` tests `scheduler is AndroidSchedulerAdapter` to
/// decide whether a test scan is queued, and a wrapper would silently turn that
/// false.
///
/// [note] names a part that failed while the call as a whole succeeded (F-PRECHECK,
/// Sprint 79): on Android the Doze alarm can fail to arm or cancel while the
/// WorkManager half succeeds, and that failure otherwise reached logcat only.
@visibleForTesting
String schedulerChangeLine({
  required String action,
  required String accountId,
  int? intervalMinutes,
  required bool ok,
  required String caller,
  String? note,
}) =>
    '$action ${Redact.accountId(accountId)}'
    '${intervalMinutes == null ? '' : ' every ${intervalMinutes}m'}'
    ' ${ok ? 'ok' : 'FAILED'}${note == null ? '' : ' ($note)'} (from $caller)';

Future<void> _logSchedulerChange(
  String platform, {
  required String action,
  required String accountId,
  int? intervalMinutes,
  required bool ok,
  required String caller,
  String? note,
}) =>
    DiagnosticLogger.log(
      kind: DiagnosticLogger.kindScan,
      context: 'scheduler/$platform',
      detail: schedulerChangeLine(
        action: action,
        accountId: accountId,
        intervalMinutes: intervalMinutes,
        ok: ok,
        caller: caller,
        note: note,
      ),
    );

/// Windows implementation -- delegates to the existing per-account Task
/// Scheduler service (ADR-0039). Deliberately a thin adapter: the Windows
/// service keeps its richer Windows-only API (path repair, orphan enumeration),
/// and only the shared contract is exposed here.
class WindowsSchedulerAdapter implements BackgroundScanScheduler {
  const WindowsSchedulerAdapter();

  @override
  bool get isSupported => true;

  @override
  String get mechanismLabel => 'Windows Task Scheduler';

  @override
  Future<bool> isScheduled(String accountId) =>
      WindowsTaskSchedulerService.taskExists(accountId: accountId);

  // Sprint 80 (Harold Q4 = 2): schedule and cancel run inside
  // WindowsTaskSchedulerService.runExclusive, the same lock as the startup
  // reconciliation, which now runs after the window appears.
  @override
  Future<bool> schedule({
    required String accountId,
    required int intervalMinutes,
    required String caller,
  }) =>
      WindowsTaskSchedulerService.runExclusive(() => _schedule(
          accountId: accountId,
          intervalMinutes: intervalMinutes,
          caller: caller));

  Future<bool> _schedule({
    required String accountId,
    required int intervalMinutes,
    required String caller,
  }) async {
    var ok = false;
    // Sprint 79 7.7.1 H-2: a FAILED line names its reason (parity with the
    // Android adapter's notes).
    String? note;
    try {
      if (intervalMinutes <= 0) {
        note = 'invalid interval ${intervalMinutes}m';
        return false;
      }
      // Idempotent per the interface contract: update when a task already
      // exists, create otherwise. This mirrors what settings_screen did inline
      // before F161 moved the decision behind the interface.
      final exists =
          await WindowsTaskSchedulerService.taskExists(accountId: accountId);
      ok = exists
          ? await WindowsTaskSchedulerService.updateScheduledTask(
              intervalMinutes: intervalMinutes, accountId: accountId)
          : await WindowsTaskSchedulerService.createScheduledTask(
              intervalMinutes: intervalMinutes, accountId: accountId);
      return ok;
    } catch (e) {
      note = DiagnosticLogger.describeError(e);
      rethrow;
    } finally {
      await _logSchedulerChange('windows',
          action: 'schedule',
          accountId: accountId,
          intervalMinutes: intervalMinutes,
          ok: ok,
          caller: caller,
          note: note);
    }
  }

  @override
  Future<bool> cancel(String accountId, {required String caller}) =>
      WindowsTaskSchedulerService.runExclusive(
          () => _cancel(accountId, caller: caller));

  Future<bool> _cancel(String accountId, {required String caller}) async {
    var ok = false;
    String? note;
    try {
      ok = await WindowsTaskSchedulerService.deleteScheduledTask(
          accountId: accountId);
      return ok;
    } catch (e) {
      note = DiagnosticLogger.describeError(e);
      rethrow;
    } finally {
      await _logSchedulerChange('windows',
          action: 'cancel',
          accountId: accountId,
          ok: ok,
          caller: caller,
          note: note);
    }
  }
}

/// Android implementation -- WorkManager per-account unique periodic work,
/// mirroring the Windows per-account Task Scheduler model (ADR-0039; F144
/// established the 1:1 mapping).
///
/// Android-specific constraints, DECLARED per ADR-0042:
///   - **15-minute WorkManager floor (F264, Sprint 77: now REACHABLE)**:
///     WorkManager cannot run periodic work more often than every 15 minutes
///     ("The minimum repeat interval that can be defined is 15 minutes",
///     developer.android.com). The user may now choose 5 to 14 minutes, so the
///     clamp applies to the WorkManager SAFETY NET only
///     (`ScanInterval.workManagerMinutes`). The Doze alarm is armed with the
///     user's own minutes: it is the mechanism that actually fires while the
///     phone is idle, and Android's own limit on while-idle alarms (about once
///     per nine minutes per app, fewer in lower standby buckets) is stated to
///     the user in the Background section's note. BEFORE this change the
///     clamp ran above the alarm call, so a 5-14 minute interval would have
///     armed the alarm at 15.
///   - **Start-time jitter (Q13)**: for intervals over 15 minutes the native
///     alarm adds up to 5 minutes either way each time it arms
///     (`DozeAlarmScheduler.kt`); none at 15 or below.
///   - **Inexact timing -- REWRITTEN F217 (Sprint 70) to match MEASURED
///     behaviour.** This declaration previously read: *"a 15 minutes task
///     fires approximately, not on the minute ... Accepted difference -- the
///     scan is periodic hygiene, not a deadline."* That was written expecting
///     drift of MINUTES. The field shows **2h42m** on a Samsung S24+ with the
///     phone locked and idle.
///
///     The old wording is not a smaller version of the truth, it is a
///     different claim. "Fires approximately" describes jitter around a
///     schedule; what actually happens is that Doze and App Standby DEFER the
///     work indefinitely while the device is idle, then release it in a batch
///     at a maintenance window. On a phone that is locked overnight the scan
///     may not run at all for hours. A user would not recognise that as
///     "every 15 minutes", so the parity claim ("accepted difference") no
///     longer holds on its own terms.
///
///     **This is DECLARED, not fixed.** The remedy is a Class-1 decision
///     (Harold's): a battery-optimisation exemption prompt or a foreground
///     service with a permanent notification both change the app's
///     relationship with the OS and with the Play listing. F217 is scoped to
///     diagnose and recommend. See the F217 section in
///     `docs/ALL_SPRINTS_MASTER_PLAN.md` for the options and the evidence.
///
///     Windows Task Scheduler is exact and is unaffected.
///   - **Network constraint**: registered with `NetworkType.connected`, since
///     an IMAP scan without a network can only fail and burn the work budget.
class AndroidSchedulerAdapter implements BackgroundScanScheduler {
  const AndroidSchedulerAdapter();

  @override
  bool get isSupported => true;

  @override
  String get mechanismLabel => 'Android alarm (Doze-tolerant) + WorkManager';

  /// Unique WorkManager name for [accountId] -- mirrors the Windows
  /// `SpamFilterBackgroundScan_<sanitizedAccountId><envSuffix>` convention
  /// (same sanitizer, same env suffix) so the per-account + per-environment
  /// uniqueness invariant is identical on both platforms.
  static String uniqueNameFor(String accountId) =>
      '${kAndroidScanTaskName}_${sanitizeAccountId(accountId)}'
      '${AppEnvironment.taskNameSuffix}';

  @override
  Future<bool> isScheduled(String accountId) async {
    try {
      return await Workmanager()
          .isScheduledByUniqueName(uniqueNameFor(accountId));
    } catch (e) {
      // Query failure must not masquerade as "not scheduled" silently -- but
      // the interface returns bool, so log loudly and report false (callers
      // treat unknown as re-schedulable; schedule() is idempotent).
      Logger().w('WorkManager isScheduled query failed: $e');
      return false;
    }
  }

  @override
  Future<bool> schedule({
    required String accountId,
    required int intervalMinutes,
    required String caller,
  }) async {
    final (:ok, :note) = await scheduleDetailed(accountId, intervalMinutes);
    await _logSchedulerChange('android',
        action: 'schedule',
        accountId: accountId,
        intervalMinutes: intervalMinutes,
        ok: ok,
        caller: caller,
        note: note);
    return ok;
  }

  /// [note] is set when the Doze alarm was not armed although WorkManager was
  /// registered, so the diagnostic line can say so (logcat is unreachable).
  /// Sprint 79 7.7.1 H-2: a failure always carries a note too -- the reason,
  /// and whether the Doze alarm was already armed when WorkManager failed --
  /// so a FAILED line in the diagnostic log is never a bare FAILED.
  @visibleForTesting
  Future<({bool ok, String? note})> scheduleDetailed(
      String accountId, int intervalMinutes) async {
    if (intervalMinutes <= 0) {
      return (ok: false, note: 'invalid interval ${intervalMinutes}m');
    }
    bool? alarmArmed;
    try {

      // F235 (Sprint 73): arm a Doze-tolerant alarm FIRST.
      //
      // WorkManager runs on JobScheduler, which Doze suspends -- so the
      // periodic task below frequently does not fire at all while the phone is
      // idle. That was the entire complaint. `setAndAllowWhileIdle` escapes
      // Doze with no permission and no Play policy exposure (see
      // `AndroidDozeAlarm` for the full determination).
      //
      // **BOTH are registered, deliberately.** The alarm is the mechanism that
      // actually fires in Doze; WorkManager stays as the safety net, because
      // its work is PERSISTED and an alarm is not. If the native side is
      // missing or the alarm is lost, behaviour degrades to exactly today
      // rather than to nothing. Scheduling twice is safe: the worker is
      // idempotent per account and the ScanCoordinator lease serialises any
      // overlap.
      alarmArmed = await AndroidDozeAlarm.schedule(
        accountId: accountId,
        intervalMinutes: intervalMinutes,
      );
      if (!alarmArmed) {
        Logger().w('F235: Doze alarm not armed for this account; falling back '
            'to WorkManager alone (scans may not fire while idle)');
      }

      await Workmanager().registerPeriodicTask(
        uniqueNameFor(accountId),
        kAndroidScanTaskName,
        // WorkManager's documented minimum applies HERE, to the safety net
        // only -- never to the alarm above (F264 latent bug 4).
        frequency:
            Duration(minutes: ScanInterval.workManagerMinutes(intervalMinutes)),
        inputData: {'accountId': accountId},
        constraints: Constraints(networkType: NetworkType.connected),
        // Idempotent per the interface contract: re-registering the same
        // unique name UPDATES the existing work (frequency changes take
        // effect) instead of duplicating it or keeping the stale schedule.
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        // F175 R-6 (Sprint 62): a killed task re-fires with EXPONENTIAL
        // backoff instead of immediately at every app launch. During the
        // Sprint 61 validation, a crashing scan re-detonated on each
        // relaunch (WorkManager retries persisted work until it ever
        // succeeds), stacking concurrent scans. Backoff bounds the blast
        // radius; the F177 memory fix removes the crash cause itself.
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 10),
      );
      return (ok: true, note: alarmArmed ? null : 'Doze alarm NOT armed');
    } catch (e) {
      Logger().e('WorkManager schedule failed for account: $e');
      final reason = DiagnosticLogger.describeError(e);
      return (
        ok: false,
        note: switch (alarmArmed) {
          true => 'Doze alarm armed; WorkManager failed: $reason',
          false => 'Doze alarm NOT armed; WorkManager failed: $reason',
          null => 'Doze alarm failed: $reason',
        },
      );
    }
  }

  @override
  Future<bool> cancel(String accountId, {required String caller}) async {
    final (:ok, :note) = await cancelDetailed(accountId);
    await _logSchedulerChange('android',
        action: 'cancel',
        accountId: accountId,
        ok: ok,
        caller: caller,
        note: note);
    return ok;
  }

  /// [note] is set when WorkManager was cancelled but the Doze alarm was not.
  /// Sprint 79 7.7.1 H-2: a failure names the step that threw and its reason;
  /// a throw before the alarm step also says the alarm was NOT cancelled.
  @visibleForTesting
  Future<({bool ok, String? note})> cancelDetailed(String accountId) async {
    var step = 'WorkManager cancel';
    try {
      await Workmanager().cancelByUniqueName(uniqueNameFor(accountId));
      step = 'test-task cancel';
      // F175 R-6 (Sprint 62): also cancel any pending TEST one-off.
      // Disabling background scanning used to cancel only the periodic
      // work, leaving a failed test task to retry at every app launch
      // FOREVER (the Sprint 61 stuck-retry that had to be cleared by
      // deleting WorkManager's database by hand). Cancel-with-nothing-
      // pending is a no-op, per the interface's idempotent-cancel rule.
      await Workmanager()
          .cancelByUniqueName('${uniqueNameFor(accountId)}_test');
      // F235: and the Doze alarm. Leaving it armed would keep waking the
      // device for an account the user has switched OFF -- the exact
      // battery complaint this feature must not create.
      // PR #435 review I-5: CHECK the result, as schedule() above does.
      //
      // `AndroidDozeAlarm.cancel` returns false on any platform error, and
      // this discarded it and returned true regardless. The consequence is
      // not cosmetic: a failed cancel leaves the account in the native
      // KEY_ACCOUNTS set, and `BootReceiver` -> `rescheduleAll` then re-arms
      // it at EVERY reboot -- waking the device for an account the user
      // switched off, which is the exact battery complaint the comment three
      // lines above says this must not create.
      //
      // Logging is the honest floor here rather than returning false: the
      // WorkManager cancel above has already succeeded, so the account IS
      // stopped from Dart's side, and reporting total failure would be its own
      // lie. A reconcile-on-start that compares native prefs against Dart
      // settings is the real fix -- nothing does that today -- and is filed as
      // backlog rather than improvised here.
      step = 'Doze alarm cancel';
      final alarmCancelled = await AndroidDozeAlarm.cancel(accountId);
      if (!alarmCancelled) {
        Logger().w('F235: Doze alarm NOT cancelled for this account; it may '
            're-arm at the next reboot via rescheduleAll. WorkManager was '
            'cancelled, so no scan runs while the app is alive.');
      }
      return (ok: true, note: alarmCancelled ? null : 'Doze alarm NOT cancelled');
    } catch (e) {
      Logger().e('WorkManager cancel failed: $e');
      return (
        ok: false,
        note: '$step failed'
            '${step == 'Doze alarm cancel' ? '' : '; Doze alarm NOT cancelled'}'
            ': ${DiagnosticLogger.describeError(e)}',
      );
    }
  }

  /// Run the background pipeline ONCE, immediately -- the Android counterpart
  /// of the Windows "Test Background Scan" button, which verifies scheduler,
  /// credentials, and rules line up before trusting the scheduled run.
  Future<bool> runTestScan(String accountId) async {
    try {
      await Workmanager().registerOneOffTask(
        '${uniqueNameFor(accountId)}_test',
        kAndroidScanTestTaskName,
        inputData: {'accountId': accountId},
        constraints: Constraints(networkType: NetworkType.connected),
        // F175 R-6: same bounded backoff as the periodic task -- a crashed
        // test scan must not re-detonate immediately at every app launch.
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 10),
      );
      return true;
    } catch (e) {
      Logger().e('WorkManager test scan failed: $e');
      return false;
    }
  }
}

/// F67c (Sprint 88): the one BGTaskScheduler identifier. It must equal the
/// entry in `ios/Runner/Info.plist` BGTaskSchedulerPermittedIdentifiers and
/// the constant in `ios/Runner/AppDelegate.swift` (checked by
/// `test/policy/ios_background_task_id_test.dart`). workmanager_apple uses the
/// unique name AS the BGTask identifier, and passes it to Dart as the task
/// name.
const String kIosScanTaskIdentifier = 'com.myemailspamfilter.backgroundscan';

/// One background-enabled account and its "Scan every" minutes.
typedef IosEnabledAccount = ({String accountId, int minutes});

/// iOS implementation -- ONE `BGAppRefreshTask` for every account (F67c,
/// Sprint 88; ADR-0050 Exception 1).
///
/// Declared exceptions (ADR-0042), each a `PlatformCapabilities` getter:
///   - **One task for all accounts** (`backgroundScanUsesOneTaskForAllAccounts`,
///     R-6a): Info.plist permits one identifier. [schedule] and [cancel] keep
///     the per-account contract by recomputing the one task from the accounts
///     whose background scanning is on: its earliest begin is the SMALLEST
///     "Scan every" among them, and it is cancelled only when none is left.
///     Both callers save the account's setting BEFORE they call here
///     (`settings_screen.dart` switch and interval; `BackgroundScanEnabler
///     .turnOn`), so the saved settings are the truth.
///   - **The interval is the earliest start** (`backgroundIntervalIsEarliestStart`,
///     R-6c): iOS decides when the run happens.
///   - **Time box and turns** (`backgroundRunTimeLimit`, R-6b): see
///     `IosBackgroundScanWorker`.
///
/// The worker calls [ensureScheduled] as its FIRST action in every run, so
/// each run asks for the next one with the user's interval even when the run
/// is later stopped (R-3). workmanager_apple resubmits on its own before the
/// run with the value captured when `AppDelegate` registered the handler; this
/// submit replaces it (BGTaskScheduler keeps one request per identifier).
class IosSchedulerAdapter implements BackgroundScanScheduler {
  /// [enabledAccounts], [submit], [cancelTask] and [taskPending] are test
  /// seams; production reads the saved settings and calls workmanager.
  IosSchedulerAdapter({
    Future<List<IosEnabledAccount>> Function()? enabledAccounts,
    Future<void> Function(Duration earliestBegin)? submit,
    Future<void> Function()? cancelTask,
    Future<bool> Function()? taskPending,
    DateTime Function()? now,
  })  : _enabledAccounts = enabledAccounts ?? _readEnabledAccounts,
        _submit = submit ?? _workmanagerSubmit,
        _cancelTask = cancelTask ?? _workmanagerCancel,
        _taskPending = taskPending ?? _workmanagerPending,
        _now = now ?? DateTime.now;

  final Future<List<IosEnabledAccount>> Function() _enabledAccounts;
  final Future<void> Function(Duration earliestBegin) _submit;
  final Future<void> Function() _cancelTask;
  final Future<bool> Function() _taskPending;
  final DateTime Function() _now;

  @override
  bool get isSupported => true;

  @override
  String get mechanismLabel => 'iOS BGTaskScheduler (one app refresh task)';

  static Future<List<IosEnabledAccount>> _readEnabledAccounts() async {
    final settings = SettingsStore();
    final result = <IosEnabledAccount>[];
    // OrThrow: a failed keychain read must reach _apply's catch (ok: false,
    // task kept), not read as "no account" and cancel the task (5.1.2 F3).
    for (final id in await SecureCredentialsStore().getSavedAccountsOrThrow()) {
      if (!await settings.getEffectiveBackgroundEnabled(id)) continue;
      result.add((
        accountId: id,
        minutes: await settings.getEffectiveBackgroundFrequency(id),
      ));
    }
    return result;
  }

  static Future<void> _workmanagerSubmit(Duration earliestBegin) =>
      Workmanager().registerPeriodicTask(
        kIosScanTaskIdentifier,
        kIosScanTaskIdentifier,
        // iOS ignores the frequency; initialDelay becomes
        // BGAppRefreshTaskRequest.earliestBeginDate
        // (workmanager_apple 0.9.11, WorkmanagerPlugin.swift:147-158).
        frequency: earliestBegin,
        initialDelay: earliestBegin,
      );

  static Future<void> _workmanagerCancel() =>
      Workmanager().cancelByUniqueName(kIosScanTaskIdentifier);

  static Future<bool> _workmanagerPending() =>
      Workmanager().isScheduledByUniqueName(kIosScanTaskIdentifier);

  /// True when the one task is pending AND [accountId]'s background scanning
  /// is on (the task scans only enabled accounts). A failed query reads false,
  /// as on Android; [schedule] is idempotent.
  @override
  Future<bool> isScheduled(String accountId) async {
    try {
      final enabled = await _enabledAccounts();
      if (!enabled.any((a) => a.accountId == accountId)) return false;
      return await _taskPending();
    } catch (e) {
      Logger().w('iOS isScheduled query failed: $e');
      return false;
    }
  }

  @override
  Future<bool> schedule({
    required String accountId,
    required int intervalMinutes,
    required String caller,
  }) async {
    if (intervalMinutes <= 0) {
      await _logSchedulerChange('ios',
          action: 'schedule',
          accountId: accountId,
          intervalMinutes: intervalMinutes,
          ok: false,
          caller: caller,
          note: 'invalid interval ${intervalMinutes}m');
      return false;
    }
    final (:ok, :note) = await _apply(
        include: (accountId: accountId, minutes: intervalMinutes));
    await _logSchedulerChange('ios',
        action: 'schedule',
        accountId: accountId,
        intervalMinutes: intervalMinutes,
        ok: ok,
        caller: caller,
        note: note);
    return ok;
  }

  /// Cancels the task only when no OTHER account still has background
  /// scanning on; otherwise resubmits it for the accounts that remain (this
  /// account may have set the smallest interval). Idempotent.
  @override
  Future<bool> cancel(String accountId, {required String caller}) async {
    final (:ok, :note) = await _apply(excludeAccountId: accountId);
    await _logSchedulerChange('ios',
        action: 'cancel',
        accountId: accountId,
        ok: ok,
        caller: caller,
        note: note);
    return ok;
  }

  /// Submit the one task for the accounts whose background scanning is on,
  /// or cancel it when none is. Called by the worker first in every run
  /// (R-3) and by the startup reconcile in `main.dart`. Writes one
  /// `scheduler/ios` line naming the earliest begin as a clock time (AC-2).
  Future<bool> ensureScheduled({required String caller}) async {
    final (:ok, :note) = await _apply();
    await DiagnosticLogger.log(
      kind: DiagnosticLogger.kindScan,
      context: 'scheduler/ios',
      detail: 'ensure ${ok ? 'ok' : 'FAILED'} (${note ?? 'no change'}) '
          '(from $caller)',
    );
    return ok;
  }

  /// The one computation behind [schedule], [cancel] and [ensureScheduled].
  /// [include] is the account the caller is scheduling, with the interval it
  /// passed; it replaces that account's saved entry (or adds it when the saved
  /// settings do not show it yet). [excludeAccountId] leaves out the account
  /// being cancelled.
  Future<({bool ok, String? note})> _apply({
    IosEnabledAccount? include,
    String? excludeAccountId,
  }) async {
    try {
      final minutes = [
        for (final a in await _enabledAccounts())
          if (a.accountId != excludeAccountId &&
              a.accountId != include?.accountId &&
              a.minutes > 0)
            a.minutes,
        if (include != null) include.minutes,
      ];
      if (minutes.isEmpty) {
        await _cancelTask();
        return (ok: true, note: 'no account has background scanning on; task cancelled');
      }
      final smallest = minutes.reduce((a, b) => a < b ? a : b);
      await _submit(Duration(minutes: smallest));
      final at = _now().add(Duration(minutes: smallest));
      return (
        ok: true,
        note: 'one task for ${minutes.length} account(s); earliest begin '
            '${smallest}m, at ${at.toIso8601String()}',
      );
    } catch (e) {
      Logger().e('iOS background task submit failed: $e');
      return (ok: false, note: DiagnosticLogger.describeError(e));
    }
  }
}
