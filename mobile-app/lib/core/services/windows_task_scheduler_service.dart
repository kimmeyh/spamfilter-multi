import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:logger/logger.dart';
import 'package:path/path.dart' as path;

import '../platform/platform_capabilities.dart';
import 'app_environment.dart';
import 'scan_interval.dart';
import 'diagnostic_logger.dart';
import 'powershell_script_generator.dart';
import '../storage/settings_store.dart';
import '../utils/account_id_sanitizer.dart';
import '../../util/redact.dart';

/// Service for managing Windows Task Scheduler integration
///
/// Provides methods to create, update, delete, and monitor scheduled
/// tasks for background email scanning on Windows desktop.
///
/// Per-account model (Sprint 42, F98 / ADR-0039 Decision 2): there is ONE
/// Task Scheduler task per enabled account, named
/// `SpamFilterBackgroundScan_<sanitizedAccountId><suffix>`, whose action
/// launches the app with `--background-scan --account-id=<accountId>`. The
/// public methods accept an optional [accountId]; when null they target the
/// legacy global task name for backward compatibility during migration.
class WindowsTaskSchedulerService {
  static final Logger _logger = Logger();

  /// This host schedules background scans through Task Scheduler (Windows).
  static bool get _usesTaskScheduler =>
      PlatformCapabilities.current.backgroundScanMechanism ==
      BackgroundScanMechanism.taskScheduler;

  /// Base task name prefix (without the per-account token).
  static const String _taskNameBase = 'SpamFilterBackgroundScan';

  /// Legacy global task name (no account token). Retained so an un-migrated
  /// installation's single task can still be found and deleted.
  static String get taskName => '$_taskNameBase${AppEnvironment.taskNameSuffix}';

  /// Per-account task name: `SpamFilterBackgroundScan_<sanitizedAccountId><suffix>`.
  /// When [accountId] is null, returns the legacy global [taskName].
  static String taskNameFor(String? accountId) {
    if (accountId == null) return taskName;
    return '${_taskNameBase}_${sanitizeAccountId(accountId)}${AppEnvironment.taskNameSuffix}';
  }

  /// Log-safe task label. The real per-account task name embeds the
  /// email-derived token (PII), so logs use the base + redacted account id
  /// instead of the raw task name (Copilot review PR #263).
  static String _logTaskLabel(String? accountId) {
    if (accountId == null) return taskName;
    return '${_taskNameBase}_${Redact.accountId(accountId)}${AppEnvironment.taskNameSuffix}';
  }

  /// Tail of the in-process queue of exclusive sections ([runExclusive]);
  /// null while no section is queued or running.
  static Future<void>? _exclusiveTail;

  /// Zone key that marks code already running inside [runExclusive].
  static final Object _exclusiveZoneKey = Object();

  /// Runs [body] after every earlier [runExclusive] section in this process
  /// has finished, and holds later ones until [body] finishes.
  ///
  /// Sprint 80 (Harold Q4 = 2): the startup reconciliation runs after the
  /// window appears, so a Settings change (schedule or cancel) can arrive
  /// while it is in progress. The reconciliation reads each account's
  /// setting, then creates, repairs and deletes tasks; without this lock a
  /// task created by Settings between those steps could be deleted as an
  /// orphan. Both sides run inside this lock, so a Settings change lands
  /// wholly before or wholly after a reconciliation.
  ///
  /// Reentrant: a nested call from inside a section (the reconciliation calls
  /// the F264 conversion, which schedules through the adapter) runs at once
  /// instead of waiting for itself. An error in [body] is returned to the
  /// caller and does not block later sections. In-process only: the
  /// background-scan process never changes tasks.
  ///
  /// When the lock is idle, [body] starts at once. It does not wait on a
  /// stored, already-completed future: a callback on such a future is
  /// scheduled in the zone that created it, which is not the caller's zone
  /// (PR #490 7.7.1: under a widget test's fake clock the Settings write never
  /// ran).
  static Future<T> runExclusive<T>(Future<T> Function() body) {
    if (Zone.current[_exclusiveZoneKey] == true) return body();
    final previous = _exclusiveTail;
    final done = Completer<void>();
    _exclusiveTail = done.future;
    Future<T> run() => runZoned(body, zoneValues: {_exclusiveZoneKey: true});
    final result = previous == null ? run() : previous.then((_) => run());
    return result.whenComplete(() {
      if (identical(_exclusiveTail, done.future)) _exclusiveTail = null;
      done.complete();
    });
  }

  /// Create a scheduled task for background scanning
  ///
  /// Creates a Windows Task Scheduler task that launches the app
  /// with `--background-scan` flag every [intervalMinutes] minutes (F264).
  static Future<bool> createScheduledTask({
    required int intervalMinutes,
    String? accountId,
  }) async {
    if (intervalMinutes <= 0) {
      _logger.w('Cannot create task with a non-positive interval');
      return false;
    }

    try {
      final name = taskNameFor(accountId);
      _logger.i('Creating scheduled task "${_logTaskLabel(accountId)}" every ${ScanInterval.label(intervalMinutes)}'
          '${accountId != null ? ' (account: ${Redact.accountId(accountId)})' : ''}');

      // Read the slot FIRST: a read that fails twice throws, and nothing
      // else (no script, no task) must happen after that.
      final staggerSlot = await _staggerSlotFor(accountId);

      // Get executable path (current running app)
      final executablePath = await _getExecutablePath();
      final workingDirectory = await _getWorkingDirectory();

      _logger.d('Executable path: $executablePath');
      _logger.d('Working directory: $workingDirectory');

      // Generate PowerShell script
      final scriptPath = await PowerShellScriptGenerator.generateCreateTaskScript(
        taskName: name,
        executablePath: executablePath,
        intervalMinutes: intervalMinutes,
        workingDirectory: workingDirectory,
        accountId: accountId,
        staggerSlot: staggerSlot,
      );

      // Execute script
      final result = await _executePowerShellScript(scriptPath);

      if (result.success) {
        _logger.i('Scheduled task created successfully');
        return true;
      } else {
        _logger.e('Failed to create scheduled task: ${result.error}');
        return false;
      }
    } catch (e) {
      _logger.e('Exception creating scheduled task', error: e);
      return false;
    } finally {
      // Cleanup temporary scripts
      await PowerShellScriptGenerator.cleanupScripts();
    }
  }

  /// Update the frequency of an existing scheduled task
  ///
  /// Modifies the trigger of the existing task without recreating it
  static Future<bool> updateScheduledTask({
    required int intervalMinutes,
    String? accountId,
  }) async {
    if (intervalMinutes <= 0) {
      // Disabled (zero or less) means delete the task
      return await deleteScheduledTask(accountId: accountId);
    }

    try {
      _logger.i('Updating scheduled task "${_logTaskLabel(accountId)}" interval to: ${ScanInterval.label(intervalMinutes)}');

      // Generate PowerShell script
      final scriptPath = await PowerShellScriptGenerator.generateUpdateTaskScript(
        taskName: taskNameFor(accountId),
        intervalMinutes: intervalMinutes,
        staggerSlot: await _staggerSlotFor(accountId),
      );

      // Execute script
      final result = await _executePowerShellScript(scriptPath);

      if (result.success) {
        _logger.i('Scheduled task updated successfully');
        return true;
      } else {
        _logger.e('Failed to update scheduled task: ${result.error}');
        return false;
      }
    } catch (e) {
      _logger.e('Exception updating scheduled task', error: e);
      return false;
    } finally {
      await PowerShellScriptGenerator.cleanupScripts();
    }
  }

  /// Sprint 77 MV-Q2 = 1: the account's saved schedule slot, which sets its
  /// fixed start stagger. Every create and update path (Settings, startup
  /// ensure, path repair, the F264 upgrade re-registration) comes through
  /// [createScheduledTask] or [updateScheduledTask], so all of them get it.
  /// The legacy global task (no account) is slot 0.
  ///
  /// A failed read is retried once, after [slotReadRetryDelay]: the same
  /// shape as the F98 "database is locked" retry (one more attempt after a
  /// wait). If it fails again this THROWS, so the caller reports the
  /// registration as failed (the existing Settings failure message shows) and
  /// no task is registered. A fallback to slot 0 was wrong: slot 0 is the
  /// first account's own start minute, so it would collide with that account
  /// while Settings reported the schedule as set and the database still held
  /// this account's real slot.
  static Future<int> _staggerSlotFor(String? accountId) async {
    if (accountId == null) return 0;
    Object? firstError;
    try {
      return await slotReader(accountId);
    } catch (e) {
      firstError = e;
    }
    await Future<void>.delayed(slotReadRetryDelay);
    try {
      return await slotReader(accountId);
    } catch (e) {
      _logger.e('Could not read the schedule slot for '
          '${Redact.accountId(accountId)} after one retry; the task was not '
          'registered', error: e);
      await DiagnosticLogger.failure(
        context: 'windows-task-scheduler/schedule-slot',
        kind: DiagnosticLogger.kindException,
        reason: 'slot read failed twice, task not registered (account '
            '${Redact.accountId(accountId)}; first error '
            '${firstError.runtimeType}, second ${DiagnosticLogger.describeError(e)})',
      );
      rethrow;
    }
  }

  /// Pause before the single retry of a failed slot read.
  static Duration slotReadRetryDelay = const Duration(seconds: 2);

  /// Test seam: reads (or allocates) the account's schedule slot.
  @visibleForTesting
  static Future<int> Function(String accountId) slotReader =
      (accountId) => SettingsStore().getOrAllocateScheduleSlot(accountId);

  /// Delete the scheduled task
  ///
  /// Removes the task from Windows Task Scheduler completely
  static Future<bool> deleteScheduledTask({String? accountId}) async {
    return deleteScheduledTaskByName(taskNameFor(accountId));
  }

  /// Delete a scheduled task by its RAW task name (Sprint 42, F98). Used for
  /// orphan cleanup where only the enumerated task name is known.
  static Future<bool> deleteScheduledTaskByName(String taskName) async {
    try {
      // The raw task name embeds the email-derived token (PII). Log a redacted
      // label: the global task name as-is, a per-account task as
      // "<base>_[redacted]<suffix>" (Copilot review PR #263).
      final logLabel = taskName == WindowsTaskSchedulerService.taskName
          ? taskName
          : '${_taskNameBase}_[redacted]${AppEnvironment.taskNameSuffix}';
      _logger.i('Deleting scheduled task "$logLabel"');

      // Generate PowerShell script
      final scriptPath = await PowerShellScriptGenerator.generateDeleteTaskScript(
        taskName: taskName,
      );

      // Execute script
      final result = await _executePowerShellScript(scriptPath);

      if (result.success) {
        _logger.i('Scheduled task deleted successfully');
        return true;
      } else {
        _logger.e('Failed to delete scheduled task: ${result.error}');
        return false;
      }
    } catch (e) {
      _logger.e('Exception deleting scheduled task', error: e);
      return false;
    } finally {
      await PowerShellScriptGenerator.cleanupScripts();
    }
  }

  /// Get the current status of the scheduled task
  ///
  /// Returns a map with task status information:
  /// - exists: Whether the task exists
  /// - state: Current task state (Ready, Running, Disabled)
  /// - enabled: Whether the task is enabled
  /// - lastRunTime: Last execution time (ISO 8601 string)
  /// - nextRunTime: Next scheduled execution (ISO 8601 string)
  /// - lastResult: Exit code of last run (0 = success)
  /// - triggerFrequency: Trigger interval
  static Future<Map<String, dynamic>> getScheduleStatus({String? accountId}) async {
    try {
      _logger.d('Getting scheduled task status for "${_logTaskLabel(accountId)}"');

      // Generate PowerShell script
      final scriptPath = await PowerShellScriptGenerator.generateGetStatusScript(
        taskName: taskNameFor(accountId),
      );

      // Execute script
      final result = await _executePowerShellScript(scriptPath);

      if (result.success && result.output.isNotEmpty) {
        try {
          // Parse JSON output from PowerShell
          final status = jsonDecode(result.output) as Map<String, dynamic>;
          _logger.d('Task status retrieved: $status');
          return status;
        } catch (e) {
          _logger.e('Failed to parse task status JSON', error: e);
          return {'exists': false, 'error': 'Failed to parse status'};
        }
      } else {
        _logger.w('Failed to get task status: ${result.error}');
        return {'exists': false, 'error': result.error};
      }
    } catch (e) {
      _logger.e('Exception getting task status', error: e);
      return {'exists': false, 'error': e.toString()};
    } finally {
      await PowerShellScriptGenerator.cleanupScripts();
    }
  }

  /// Get the next scheduled execution time
  ///
  /// Returns null if task does not exist or has no next run time
  static Future<DateTime?> getNextScheduledTime({String? accountId}) async {
    try {
      final status = await getScheduleStatus(accountId: accountId);

      if (status['exists'] == true && status['nextRunTime'] != null) {
        return DateTime.parse(status['nextRunTime'] as String);
      }

      return null;
    } catch (e) {
      _logger.e('Failed to get next scheduled time', error: e);
      return null;
    }
  }

  /// Check if the scheduled task exists
  static Future<bool> taskExists({String? accountId}) async {
    final status = await getScheduleStatus(accountId: accountId);
    return status['exists'] == true;
  }

  /// Ensure the scheduled task exists when background scanning is enabled
  ///
  /// [FIX] ISSUE #161: If background scanning is enabled in settings but
  /// the task is missing from Task Scheduler (e.g., after reboot, system
  /// cleanup, or failed recreation), this method recreates it.
  ///
  /// Returns true if the task was recreated, false if it already exists
  /// or recreation is not needed.
  static Future<bool> ensureTaskExists({
    required int intervalMinutes,
    String? accountId,
  }) async {
    try {
      if (!_usesTaskScheduler) return false;
      if (intervalMinutes <= 0) return false;

      final status = await getScheduleStatus(accountId: accountId);
      if (status['exists'] == true) {
        _logger.d('Scheduled task "${_logTaskLabel(accountId)}" already exists, no recreation needed');
        return false;
      }

      _logger.i('Scheduled task "${_logTaskLabel(accountId)}" is missing - recreating every ${ScanInterval.label(intervalMinutes)}');
      final success = await createScheduledTask(intervalMinutes: intervalMinutes, accountId: accountId);

      if (success) {
        _logger.i('Scheduled task recreated successfully');
      } else {
        _logger.e('Failed to recreate scheduled task');
      }

      return success;
    } catch (e) {
      _logger.e('Exception during task existence check', error: e);
      return false;
    }
  }

  /// Verify and repair the scheduled task executable path
  ///
  /// Checks if the registered task's executable path matches what a FRESH
  /// registration would use right now. If mismatched, deletes and recreates
  /// the task with the correct path and the interval the CALLER passes.
  ///
  /// F264 (Sprint 77): the interval used to be guessed from the registered
  /// trigger's text (`contains('15')`, `'PT1H'`, ...), which is wrong for
  /// arbitrary minutes (115 contains "15"; 90 matched nothing and became one
  /// hour). The caller already holds the account's effective minutes, so it
  /// passes them in and nothing here parses a trigger string any more.
  ///
  /// F148 (Sprint 56): compares against `_getExecutablePath()` (the SAME
  /// alias-aware resolver `createScheduledTask` uses), NOT the raw
  /// `Platform.resolvedExecutable`. For MSIX installs this is now the
  /// App Execution Alias path, which never changes across Store updates --
  /// so once a task is registered with the alias, this comparison correctly
  /// reports "no repair needed" going forward instead of falsely detecting
  /// a mismatch on every launch (the alias path never equals
  /// Platform.resolvedExecutable's versioned path by design). This method's
  /// real remaining purpose for MSIX installs is the ONE-TIME migration of
  /// an install still on an old VERSIONED registration (e.g. from before
  /// this fix shipped) to the new alias-based one.
  ///
  /// Returns true if repair was needed and performed, false otherwise.
  static Future<bool> verifyAndRepairTaskPath({
    String? accountId,
    required int intervalMinutes,
  }) async {
    try {
      if (!_usesTaskScheduler) return false;

      final status = await getScheduleStatus(accountId: accountId);
      if (status['exists'] != true) {
        _logger.d('No scheduled task "${_logTaskLabel(accountId)}" exists, nothing to repair');
        return false;
      }

      final registeredPath = status['executablePath'] as String?;
      final currentPath = await _getExecutablePath();

      if (registeredPath == null || registeredPath.isEmpty) {
        _logger.w('Could not determine registered executable path');
        return false;
      }

      // Normalize paths for comparison (case-insensitive on Windows)
      if (registeredPath.toLowerCase() == currentPath.toLowerCase()) {
        _logger.d('Task executable path is correct, no repair needed');
        return false;
      }

      _logger.i('Task executable path mismatch detected');
      _logger.i('  Registered: $registeredPath');
      _logger.i('  Current:    $currentPath');

      // Delete old task and recreate with current path
      _logger.i('Repairing task "${_logTaskLabel(accountId)}" every ${ScanInterval.label(intervalMinutes)}');
      await deleteScheduledTask(accountId: accountId);
      final success = await createScheduledTask(intervalMinutes: intervalMinutes, accountId: accountId);

      if (success) {
        _logger.i('Task path repaired successfully');
      } else {
        _logger.e('Failed to repair task path');
      }

      return success;
    } catch (e) {
      _logger.e('Exception during task path verification', error: e);
      return false;
    }
  }

  /// Enumerate all per-account background-scan task names currently registered
  /// in Task Scheduler for this environment (Sprint 42, F98). Used to clean up
  /// orphaned per-account tasks (accounts removed since the task was created)
  /// and to find the legacy global task for deletion after migration.
  ///
  /// Returns the list of task names matching `SpamFilterBackgroundScan*<suffix>`.
  static Future<List<String>> enumerateAccountTasks() async {
    try {
      if (!_usesTaskScheduler) return const [];
      final suffix = AppEnvironment.taskNameSuffix;
      // Match the base prefix; the suffix (if any) is environment-specific so a
      // dev build never enumerates prod tasks and vice-versa.
      final pattern = suffix.isEmpty
          ? '$_taskNameBase*'
          : '$_taskNameBase*$suffix';
      final script = '''
\$ErrorActionPreference = 'SilentlyContinue'
\$tasks = Get-ScheduledTask | Where-Object { \$_.TaskName -like '$pattern' }
\$names = \$tasks | ForEach-Object { \$_.TaskName }
\$names | ConvertTo-Json -Compress
''';
      final scriptPath = await PowerShellScriptGenerator.writeAdHocScript(script);
      final result = await _executePowerShellScript(scriptPath);
      if (!result.success || result.output.isEmpty) return const [];
      final decoded = jsonDecode(result.output);
      if (decoded is String) return [decoded];
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
      return const [];
    } catch (e) {
      _logger.w('Failed to enumerate account tasks: $e');
      return const [];
    } finally {
      await PowerShellScriptGenerator.cleanupScripts();
    }
  }

  /// Execute a PowerShell script and return the result
  ///
  /// Runs PowerShell with ExecutionPolicy Bypass to allow script execution
  /// Returns a [PowerShellResult] with success status, output, and error
  static Future<PowerShellResult> _executePowerShellScript(
    String scriptPath,
  ) => powerShellRunner(scriptPath);

  /// Test seam (Sprint 87, F349): runs a generated PowerShell script and
  /// returns its result. The default starts a real `powershell.exe` process.
  /// A logic test installs a fake so it never queries, creates or deletes a
  /// real Task Scheduler task. Every caller reaches it through
  /// [_executePowerShellScript], so one replacement covers all five.
  @visibleForTesting
  static Future<PowerShellResult> Function(String scriptPath) powerShellRunner =
      _runPowerShellProcess;

  /// The production runner behind [powerShellRunner]: PowerShell with
  /// ExecutionPolicy Bypass, mapped to a [PowerShellResult]. It never throws.
  static Future<PowerShellResult> _runPowerShellProcess(
    String scriptPath,
  ) async {
    try {
      _logger.d('Executing PowerShell script: $scriptPath');

      // Run PowerShell with ExecutionPolicy Bypass
      final result = await Process.run(
        'powershell.exe',
        [
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-File',
          scriptPath,
        ],
        runInShell: true,
      );

      final output = result.stdout.toString().trim();
      final error = result.stderr.toString().trim();
      final exitCode = result.exitCode;

      _logger.d('PowerShell exit code: $exitCode');
      if (output.isNotEmpty) {
        _logger.d('PowerShell output: $output');
      }
      if (error.isNotEmpty) {
        _logger.w('PowerShell stderr: $error');
      }

      // Exit code 0 means success
      final success = exitCode == 0;

      return PowerShellResult(
        success: success,
        exitCode: exitCode,
        output: output,
        error: error,
      );
    } catch (e) {
      _logger.e('Exception executing PowerShell script', error: e);
      return PowerShellResult(
        success: false,
        exitCode: -1,
        output: '',
        error: e.toString(),
      );
    }
  }

  /// F148 (Sprint 56): the MSIX App Execution Alias filename declared via
  /// `msix_config.execution_alias` in `pubspec.yaml`. MUST match that value
  /// exactly -- there is no runtime way to read it back out of the MSIX
  /// package, so this is a manually-kept-in-sync literal (the same pattern
  /// already used elsewhere in this file for other config-derived constants).
  static const String _executionAliasFileName = 'myemailspamfilter.exe';

  /// Get the path Task Scheduler should use to LAUNCH the app.
  ///
  /// For MSIX installs, this is the App Execution Alias path
  /// (`%LOCALAPPDATA%\Microsoft\WindowsApps\<alias>.exe`), which Windows
  /// resolves to whatever version is CURRENTLY installed -- stable across
  /// every future Store update, unlike `Platform.resolvedExecutable` (which
  /// resolves to the VERSIONED install folder and breaks on every update;
  /// see F148, found in production 2026-08-12 when a Store update from
  /// 0.6.0.0 to 0.6.1.0 broke both accounts' background-scan tasks).
  /// Proven via a live Task Scheduler spike (F148 R-1, 2026-08-12) that
  /// Task Scheduler CAN launch an app via its alias directly -- no wrapper
  /// needed, contrary to some third-party reports of this failing for other
  /// app types.
  ///
  /// For non-MSIX (dev/debug) builds, unchanged: `Platform.resolvedExecutable`.
  static Future<String> _getExecutablePath() async {
    try {
      if (AppEnvironment.isMsixInstall) {
        final localAppData = Platform.environment['LOCALAPPDATA'];
        if (localAppData == null || localAppData.isEmpty) {
          _logger.w('LOCALAPPDATA not set; falling back to '
              'Platform.resolvedExecutable (will break on next Store update)');
          return Platform.resolvedExecutable;
        }
        final aliasPath = path.join(
            localAppData, 'Microsoft', 'WindowsApps', _executionAliasFileName);
        _logger.d('Resolved MSIX execution-alias path: $aliasPath');
        return aliasPath;
      }
      // In a Flutter Windows app, Platform.resolvedExecutable gives the .exe path
      final executablePath = Platform.resolvedExecutable;
      _logger.d('Resolved executable path: $executablePath');
      return executablePath;
    } catch (e) {
      _logger.e('Failed to get executable path', error: e);
      rethrow;
    }
  }

  /// Get the working directory Task Scheduler should use ("Start in") for
  /// the scheduled task.
  ///
  /// F148 Copilot review fix: for MSIX installs this MUST be the alias's own
  /// directory (`%LOCALAPPDATA%\Microsoft\WindowsApps`), the same stable
  /// directory used by `_getExecutablePath()` -- NOT the real versioned
  /// install directory. The versioned directory is deleted/replaced on every
  /// Store update just like the old `-Execute` path was, so if the task's
  /// `-WorkingDirectory` still pointed there, the task could fail again after
  /// an update (`CreateProcess` can fail when the working directory does not
  /// exist) even though `-Execute` is now alias-based -- and
  /// `verifyAndRepairTaskPath()` would not catch it, since that comparison
  /// only checks `executablePath`. The launched process still resolves its
  /// OWN working directory from its real (versioned) executable location at
  /// runtime regardless of what Task Scheduler's "Start in" was set to, so
  /// this does not affect relative asset-path resolution inside the app.
  ///
  /// For non-MSIX (dev/debug) builds, unchanged: derived from
  /// `Platform.resolvedExecutable`.
  static Future<String> _getWorkingDirectory() async {
    try {
      if (AppEnvironment.isMsixInstall) {
        final localAppData = Platform.environment['LOCALAPPDATA'];
        if (localAppData == null || localAppData.isEmpty) {
          _logger.w('LOCALAPPDATA not set; falling back to '
              'Platform.resolvedExecutable\'s directory (will break on next Store update)');
          return path.dirname(Platform.resolvedExecutable);
        }
        final aliasDir = path.join(localAppData, 'Microsoft', 'WindowsApps');
        _logger.d('Resolved MSIX execution-alias working directory: $aliasDir');
        return aliasDir;
      }
      final realExecutablePath = Platform.resolvedExecutable;
      final workingDir = path.dirname(realExecutablePath);
      _logger.d('Working directory: $workingDir');
      return workingDir;
    } catch (e) {
      _logger.e('Failed to get working directory', error: e);
      rethrow;
    }
  }
}

/// Result of PowerShell script execution
class PowerShellResult {
  final bool success;
  final int exitCode;
  final String output;
  final String error;

  PowerShellResult({
    required this.success,
    required this.exitCode,
    required this.output,
    required this.error,
  });

  @override
  String toString() {
    return 'PowerShellResult(success: $success, exitCode: $exitCode, '
        'output: $output, error: $error)';
  }
}
