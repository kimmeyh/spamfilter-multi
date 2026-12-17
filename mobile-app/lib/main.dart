import 'dart:async';
import 'dart:io' show Directory, File, FileMode, Platform, exit;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'core/providers/rule_set_provider.dart';
import 'core/providers/email_scan_provider.dart';
import 'core/providers/selected_account_provider.dart';
import 'core/services/app_identity_migration.dart';
import 'core/services/app_version.dart';
import 'core/services/background_mode_service.dart';
import 'core/services/background_scan_windows_worker.dart';
import 'core/services/windows_system_tray_service.dart';
import 'core/services/windows_task_scheduler_service.dart';
import 'core/services/per_account_bg_migration.dart';
import 'core/services/app_environment.dart';
import 'core/services/dev_environment_seeder.dart';
import 'core/services/dev_credential_separation.dart';
import 'core/services/background_scan_scheduler.dart';
import 'core/services/f264_upgrade_migration.dart';
import 'core/storage/settings_store.dart';
import 'core/storage/unmatched_email_store.dart';
import 'core/storage/database_helper.dart';
import 'core/storage/background_scan_log_store.dart';
import 'core/services/background_deferral_ingest.dart';
import 'core/services/diagnostic_logger.dart';
import 'adapters/storage/app_paths.dart';
import 'adapters/storage/secure_credentials_store.dart';
import 'core/security/certificate_pinner.dart';
import 'core/security/imap_connect_diagnostics.dart';
import 'core/services/scan_coordinator.dart'; // F175 (Sprint 62)
import 'core/storage/scan_result_store.dart'; // F175 (Sprint 62)
import 'util/redact.dart';
// import 'ui/screens/platform_selection_screen.dart'; // OLD: Direct to platform selection.
import 'ui/screens/main_navigation_screen.dart'; // NEW: Main navigation with bottom nav (Android)
import 'ui/widgets/rules_ready_gate.dart'; // Sprint 78 MV-3
import 'ui/theme/app_theme.dart';
import 'package:workmanager/workmanager.dart';
import 'core/services/android_background_scan_worker.dart';
import 'core/services/background_scan_ios_worker.dart';
import 'core/services/new_mail_trigger.dart';
import 'core/services/notification_tap_handler.dart';
import 'core/platform/platform_capabilities.dart';

/// Global RouteObserver for tracking navigation events
final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

/// Retained for the process lifetime so the Windows system tray icon and its
/// native callbacks are not garbage-collected while the app runs (BUG-S38-CI-1
/// latent fragility: a dropped tray service could leave a dangling native
/// callback). Windows-only; null on other platforms.
WindowsSystemTrayService? _windowsSystemTrayService;

/// Global NavigatorKey for keyboard shortcuts refresh action
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // F119-b (Sprint 47): headless compiled-environment probe for the Store
  // release process (STORE_RELEASE_PROCESS.md Step 4.0). Print the COMPILED
  // AppEnvironment values and exit -- this verifies what actually compiled into
  // the binary, not what the build LOG claimed. The 0.5.4 and 0.5.5 Store MSIX
  // both shipped as dev while their build logs showed APP_ENV=prod; a probe of
  // the compiled result catches that. Usage after a build:
  //   .\my_email_spam_filter.exe --print-env    (expect APP_ENV=prod for a
  //   release build; a prod build printing APP_ENV=dev MUST NOT be submitted).
  if (args.contains('--print-env')) {
    // stdout (not Logger) so the release script can parse it directly.
    // ignore: avoid_print
    print('APP_ENV=${AppEnvironment.current}');
    // ignore: avoid_print
    print('displaySuffix=${AppEnvironment.displaySuffix}');
    // ignore: avoid_print
    print('dataDirSuffix=${AppEnvironment.dataDirSuffix}');
    // ignore: avoid_print
    print('windowTitle=${AppEnvironment.windowTitle}');
    // F119-c (Sprint 49): the native runner (windows/runner/main.cpp) passes
    // its own compiled SPAMFILTER_APP_ENV via --native-app-env=<value>. The
    // Dart APP_ENV and the native define are SEPARATE compile-time mechanisms
    // that silently diverged twice (0.5.5/0.5.6 shipped a [DEV] native window
    // title on a prod Dart build), so the probe must verify BOTH. Reads
    // 'absent' when not launched through the native runner (e.g. dart test).
    final nativeEnvArg = args.firstWhere(
      (a) => a.startsWith('--native-app-env='),
      orElse: () => '--native-app-env=absent',
    );
    // ignore: avoid_print
    print('NATIVE_APP_ENV=${nativeEnvArg.substring('--native-app-env='.length)}');
    exit(0);
  }

  // F125 (Sprint 54): a one-shot release self-test collapsing the manual
  // multi-step release verification (build-log check, --print-env, manifest
  // grep, size check) into a single PASS/FAIL command, so no individual check
  // can be silently skipped under release-day time pressure -- the exact
  // failure shape of the F119 family (a skipped verification step shipped a
  // dev-flagged build three separate times). Usage:
  //   .\my_email_spam_filter.exe --release-self-test --expected-version=0.5.9
  // Checks: APP_ENV=prod, NATIVE_APP_ENV=prod, both suffixes empty, window
  // title has no [DEV] marker, and the compiled version matches
  // --expected-version (required -- the probe cannot know the release target
  // on its own). Prints one line per check plus a final PASS/FAIL summary;
  // exits 0 on PASS, 1 on any FAIL, so it composes in a script.
  if (args.contains('--release-self-test')) {
    final expectedVersionArg = args.firstWhere(
      (a) => a.startsWith('--expected-version='),
      orElse: () => '',
    );
    if (expectedVersionArg.isEmpty) {
      // ignore: avoid_print
      print('FAIL: --expected-version=<X.Y.Z> is required');
      exit(1);
    }
    final expectedVersion =
        expectedVersionArg.substring('--expected-version='.length);
    final nativeEnvArg = args.firstWhere(
      (a) => a.startsWith('--native-app-env='),
      orElse: () => '--native-app-env=absent',
    );
    final nativeEnv = nativeEnvArg.substring('--native-app-env='.length);
    final actualVersion = await AppVersion.get();

    final checks = <String, bool>{
      'APP_ENV=prod': AppEnvironment.current == 'prod',
      'NATIVE_APP_ENV=prod': nativeEnv == 'prod',
      'displaySuffix empty': AppEnvironment.displaySuffix.isEmpty,
      'dataDirSuffix empty': AppEnvironment.dataDirSuffix.isEmpty,
      'windowTitle has no [DEV] marker':
          !AppEnvironment.windowTitle.contains('[DEV]'),
      'version matches --expected-version=$expectedVersion':
          actualVersion == expectedVersion,
    };

    for (final entry in checks.entries) {
      // ignore: avoid_print
      print('${entry.value ? 'PASS' : 'FAIL'}: ${entry.key}'
          '${entry.key.startsWith('version matches') ? ' (actual: $actualVersion)' : ''}');
    }
    final allPassed = checks.values.every((v) => v);
    // ignore: avoid_print
    print(allPassed ? 'RESULT: PASS' : 'RESULT: FAIL');
    exit(allPassed ? 0 : 1);
  }

  // Initialize sqflite FFI for desktop platforms (Windows, Linux, macOS)
  if (PlatformCapabilities.current.usesFfiSqlite) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    Logger().i('Initialized sqflite FFI for desktop platform');
  }

  // Detect background mode from command-line arguments
  BackgroundModeService.initialize(args);

  // F354 (Sprint 85): a Windows DEV build has its own credential file. Runs
  // before ANY credential read, in the UI and the Task Scheduler (background)
  // paths alike. Never writes the production-named file.
  //
  // Sprint 85 5.1.2 M3: `Logger` writes NOTHING in a release build (logger
  // 2.7.0 DevelopmentFilter), and the DEV app is a release build. A problem is
  // kept here and goes to: the background scan log (background path, always
  // written), the diagnostic log (foreground, below; ONLY while Settings >
  // diagnostic log is on), and, for the user, a line in Settings > General
  // that shows DevCredentialSeparation.lastError (Sprint 85 7.7.1 M4).
  String? f354Problem;
  try {
    final result = await DevCredentialSeparation.run(
      supportDir: await getApplicationSupportDirectory(),
      sharedStore:
          PlatformCapabilities.current.sharesCredentialStoreAcrossEnvironments,
      isDev: AppEnvironment.isDev,
    );
    switch (result) {
      case DevCredentialResult.copied:
        Logger().i('F354: DEV credentials separated from production');
      case DevCredentialResult.failed:
      case DevCredentialResult.copiedMarkerNotWritten:
      case DevCredentialResult.busy:
        f354Problem = 'DEV credential separation ${result.name}: '
            '${DevCredentialSeparation.lastError ?? 'no detail'}';
      case DevCredentialResult.notApplicable:
      case DevCredentialResult.alreadyDone:
      case DevCredentialResult.nothingToCopy:
        break;
    }
  } catch (e) {
    f354Problem = 'DEV credential separation skipped: $e';
    // Shown in Settings only where the copy applies (Windows DEV).
    if (PlatformCapabilities.current.sharesCredentialStoreAcrossEnvironments &&
        AppEnvironment.isDev) {
      DevCredentialSeparation.lastError = 'skipped: $e';
    }
  }
  if (f354Problem != null) Logger().w('F354: $f354Problem');

  // If running in background mode (launched by Task Scheduler), execute scan and exit
  if (BackgroundModeService.isBackgroundMode) {
    // Use file-based logging since headless mode has no console
    // [UPDATED] Issue #218: Use path_provider for MSIX sandbox compatibility
    final appSupport = await getApplicationSupportDirectory();
    final logPrefix = AppEnvironment.logPrefix;
    final logDir =
        Directory('${AppPaths.dataDirectoryPath(appSupport.path)}\\logs');
    await logDir.create(recursive: true);
    // F-VERSION-DERIVE (Sprint 49): runtime version (pubspec-backed via
    // package_info_plus), never a hardcoded literal that drifts on a bump.
    final appVersion = await AppVersion.get();
    final logFile = File(
        '${logDir.path}\\${logPrefix}background_scan_v$appVersion.log');
    Future<void> bgLog(String message) async {
      try {
        final timestamp = DateTime.now().toIso8601String();
        await logFile.parent.create(recursive: true);
        await logFile.writeAsString(
          '[$timestamp] $message\n',
          mode: FileMode.append,
        );
      } catch (_) {
        // Cannot log - silently continue
      }
    }

    await bgLog('=== Background scan started ===');
    // F98: argv can contain --account-id=<email-derived id>; redact the id token
    // so the email is not written to the background-scan log (Copilot review #263).
    final redactedArgs = args
        .map((a) => a.startsWith('--account-id=')
            ? '--account-id=${Redact.accountId(a.substring('--account-id='.length))}'
            : a)
        .toList();
    await bgLog('Args: $redactedArgs');
    await bgLog('Executable: ${Platform.resolvedExecutable}');
    if (f354Problem != null) await bgLog('F354: $f354Problem');

    try {
      // F98 (ADR-0039): pass the per-account id parsed from --account-id so the
      // worker scans only that account. Null -> legacy all-accounts behavior.
      final bgAccountId = BackgroundModeService.backgroundAccountId;
      await bgLog('Calling executeBackgroundScan'
          '${bgAccountId != null ? ' for account ${Redact.accountId(bgAccountId)}' : ' (all accounts)'}...');
      final success = await BackgroundScanWindowsWorker.executeBackgroundScan(
        accountId: bgAccountId,
      );
      await bgLog('Background scan completed: ${success ? "SUCCESS" : "FAILURE"}');

      // Sprint 86 7.7.1 M-2: let an F347 connect-failure line in flight reach
      // the log before exit() ends the process (bounded at 3 s, never throws).
      await ImapConnectDiagnostics.flush();
      // Exit after background scan completes
      exit(success ? 0 : 1);
    } catch (e, stackTrace) {
      await bgLog('Background scan EXCEPTION: $e');
      await bgLog('Stack trace: $stackTrace');
      await ImapConnectDiagnostics.flush();
      exit(1);
    }
  }

  // DEV ENVIRONMENT SEEDING: Copy production data to dev directory on first launch
  // Must run BEFORE AppPaths initialization (ADR-0035)
  if (PlatformCapabilities.current.canBeMsixPackaged && AppEnvironment.isDev) {
    await DevEnvironmentSeeder.seedIfNeeded();
  }

  // APP IDENTITY MIGRATION: Migrate data from old com.example directory to new
  // MyEmailSpamFilter directory after Sprint 19 identity change (Issue #182)
  // Must run BEFORE credential migration and rule loading
  if (PlatformCapabilities.current.canBeMsixPackaged) {
    try {
      final migrated = await AppIdentityMigration.migrateIfNeeded();
      if (migrated) {
        Logger().i('App identity migration completed successfully');
      }
    } catch (e) {
      Logger().w('App identity migration failed: $e');
    }
  }

  // UNIFIED STORAGE FIX: Migrate legacy token storage to unified storage (one-time migration)
  // This ensures users with old SecureTokenStore accounts are migrated to SecureCredentialsStore
  try {
    final credStore = SecureCredentialsStore();
    await credStore.migrateFromLegacyTokenStore();
  } catch (e) {
    // Migration failure should not block app startup
    Logger().w('Legacy token migration failed: $e');
  }

  // SEC-14/SEC-19 (Sprint 33): Bootstrap DatabaseHelper early so the app can
  // read the persisted auth-logging preference and enforce unmatched email
  // retention before the UI is built. RuleSetProvider.initialize() also
  // calls setAppPaths on the same singleton; that call is idempotent.
  try {
    final appPaths = AppPaths();
    await appPaths.initialize();
    DatabaseHelper().setAppPaths(appPaths);

    final settingsStore = SettingsStore();

    // SEC-19: apply persisted auth-logging-disabled preference.
    try {
      final disabled = await settingsStore.getDisableAuthLogging();
      Redact.setAuthLoggingDisabled(disabled);
    } catch (e) {
      Logger().w('Failed to load auth logging preference: $e');
    }

    // SEC-14: run unmatched-email retention cleanup on startup.
    try {
      final retentionDays = await settingsStore.getUnmatchedRetentionDays();
      final deleted = await UnmatchedEmailStore(DatabaseHelper())
          .deleteOlderThan(retentionDays);
      if (deleted > 0) {
        Logger().i('Startup retention cleanup removed $deleted unmatched '
            'emails older than $retentionDays days');
      }
    } catch (e) {
      Logger().w('Unmatched email retention cleanup failed: $e');
    }

    // F175 (Sprint 62): reconcile scans left `in_progress` by a dead process
    // (LOW_MEMORY kill, force-stop, crash) -- they are marked `interrupted`
    // so Scan History stops showing them as forever-running. Age-guarded to
    // the scan timeout, so a genuinely LIVE background scan in the separate
    // Windows worker process is never clobbered (both platforms share the
    // rule; see reconcileStaleInProgressScans).
    try {
      await ScanResultStore(DatabaseHelper()).reconcileStaleInProgressScans(
        staleAfter: ScanCoordinator.scanTimeout,
      );
    } catch (e) {
      Logger().w('Stale in_progress scan reconciliation failed: $e');
    }

    // SEC-8 (Sprint 33): apply persisted certificate-pinning preference.
    try {
      final pinningEnabled =
          await settingsStore.getCertificatePinningEnabled();
      CertificatePinner.setEnabled(pinningEnabled);
    } catch (e) {
      Logger().w('Failed to load certificate pinning preference: $e');
    }
  } catch (e) {
    Logger().w('Early DatabaseHelper bootstrap failed: $e');
  }

  // Initialize Windows system tray and notifications (Windows only)
  if (PlatformCapabilities.current.backgroundScanMechanism ==
      BackgroundScanMechanism.workManager) {
    // F161 (Sprint 61): register the WorkManager dispatcher so scheduled
    // per-account background scans can fire (ADR-0039 mirrored per ADR-0042;
    // the Windows counterpart is the Task Scheduler block below). One-time
    // registration; the scheduling itself happens per-account from Settings
    // through BackgroundScanSchedulerFactory. Best-effort: a failure here
    // must not block foreground startup -- scheduled scans would simply not
    // fire, and Settings' Test button would surface that.
    try {
      await Workmanager().initialize(androidBackgroundScanDispatcher);
      Logger().i('Android WorkManager dispatcher registered');
    } catch (e) {
      Logger().e('WorkManager initialization failed: $e');
    }
    // F264 (Sprint 77): after WorkManager is initialized (it re-registers the
    // schedules), convert stored intervals and the old app-wide new-mail switch.
    await _runF264UpgradeConversions();
  }

  // F67c (Sprint 88, R-4): iOS registers its own dispatcher with the same
  // plugin (ADR-0050 Exception 1), then submits the one BGAppRefreshTask for
  // the accounts whose background scanning is on (or cancels it when none
  // is). The submit at every start also rewrites the earliest begin that
  // workmanager_apple keeps for the next launch: AppDelegate's registration
  // stores none (`WorkmanagerPlugin.swift:710-716`). Best-effort, as on
  // Android: a failure must not block foreground startup.
  if (PlatformCapabilities.current.backgroundScanMechanism ==
      BackgroundScanMechanism.bgAppRefresh) {
    try {
      await Workmanager().initialize(iosBackgroundScanDispatcher);
      await IosSchedulerAdapter().ensureScheduled(caller: 'startup: ios');
    } catch (e) {
      Logger().e('iOS background task setup failed: $e');
      await DiagnosticLogger.log(
        kind: DiagnosticLogger.kindScan,
        context: 'scheduler/ios',
        detail: 'start-up setup FAILED: ${DiagnosticLogger.describeError(e)}',
      );
    }
  }

  // Sprint 80 (Harold Q4 = 2): set below, acted on after runApp.
  var reconcileTasksAfterStart = false;
  if (PlatformCapabilities.current.backgroundScanMechanism ==
      BackgroundScanMechanism.taskScheduler) {
    // F109c (Sprint 44), legacy since F243 (Sprint 75): drain a deferral
    // handoff file written by a pre-F243 native runner into
    // background_scan_log (status='deferred'). The runner no longer writes it,
    // so this is a no-op once old files are gone. Best-effort; never blocks
    // startup.
    try {
      await BackgroundDeferralIngest(BackgroundScanLogStore(DatabaseHelper()))
          .ingest();
    } catch (e) {
      Logger().w('Background deferral ingest failed: $e');
    }

    _windowsSystemTrayService = WindowsSystemTrayService();
    // PR #490 7.7.1: say what happened (the service writes the reason to the
    // diagnostic log); this line used to claim success either way.
    if (await _windowsSystemTrayService!.initialize()) {
      Logger().i('Windows system tray initialized');
    } else {
      Logger().w('Windows system tray icon was NOT added (see the "tray" '
          'line in the diagnostic log)');
    }

    // F287 (Sprint 79): the background-scan toast is posted (and the plugin
    // initialized) by ScanCompleteNotifier in the background-scan process
    // itself. Sprint 82 MV-1: the UI process ALSO registers, after runApp
    // (NotificationTapHandler), to receive a click.

    // Only manage Task Scheduler in release mode.
    // In debug mode: Platform.resolvedExecutable points to a temporary runner path
    // that is not meaningful to schedule against.
    //
    // F148 (Sprint 56): MSIX installs are NO LONGER excluded here. The prior
    // exclusion (Issue #218) was based on the belief that "Task Scheduler
    // cannot work" for MSIX -- disproven by this app's own production
    // history (the tasks ran successfully for weeks) and by a live spike
    // (F148 R-1) proving Task Scheduler can launch the app via its App
    // Execution Alias directly. Running this reconciliation block for MSIX
    // installs is now REQUIRED, not just safe: it is what lets an install
    // still on an old VERSIONED task registration (from before this fix
    // shipped) self-heal to the new alias-based one via
    // verifyAndRepairTaskPath, on the very next app launch.
    if (kReleaseMode) {
      // Sprint 80 (Harold Q4 = 2): the reconciliation now starts AFTER
      // runApp (below). Each Task Scheduler call is one PowerShell process of
      // about 3 s, so awaiting it here kept the window hidden for 15-30 s.
      reconcileTasksAfterStart = true;
    } else {
      if (AppEnvironment.isMsixInstall) {
        Logger().i('Skipping Task Scheduler management in MSIX install');
      } else {
        Logger().i('Skipping Task Scheduler management in debug mode');
      }
      if (!kReleaseMode) {
        // Debug: convert stored values only; scheduling stays off (the
        // executable path of a debug run is a temporary runner).
        await _runF264UpgradeConversions();
      }
    }
  }

  // F248 (Sprint 76): one line per foreground start while diagnostic logging
  // is on -- the file exists as soon as logging is on, and it names the
  // build that wrote everything after it.
  unawaited(DiagnosticLogger.appEvent('app start (foreground)'));
  if (f354Problem != null) {
    unawaited(DiagnosticLogger.failure(
      context: 'F354',
      kind: DiagnosticLogger.kindException,
      reason: DiagnosticLogger.scrub(f354Problem),
    ));
  }
  // F253 review HIGH-3 (Sprint 76): the new-mail listener is native and cannot
  // write this log, so copy its last recorded outcome here. Android only
  // (ADR-0044); once per foreground start.
  if (PlatformCapabilities.current.hasNewMailNotificationTrigger) {
    unawaited(_logNewMailTriggerOutcome());
  }

  // F352 (ADR-0052): seed the session selection from the stored default
  // account BEFORE the first screen is built. Never throws (createSeeded logs
  // and starts empty).
  final defaultStore = SettingsStore();
  final seededSelection = await SelectedAccountProvider.createSeeded(
    readDefault: defaultStore.getDefaultAccountId,
    listAccounts: SecureCredentialsStore().getSavedAccounts,
    clearDefault: defaultStore.clearDefaultAccountId,
  );

  runApp(SpamFilterApp(selectedAccount: seededSelection));

  // Sprint 82 MV-1: register THIS (UI) process for notification taps, so a
  // click brings the app forward on Review No Rule Items. The background
  // worker returned above and never reaches this line.
  unawaited(NotificationTapHandler.initialize(navigatorKey: navigatorKey));

  if (reconcileTasksAfterStart) {
    unawaited(_reconcileWindowsBackgroundTasks());
  }
}

/// F98 (ADR-0039): per-account background-scan reconciliation at foreground
/// start (Windows release builds; MSIX included since F148).
///
/// Sprint 80 (Harold Q4 = 2): runs after `runApp`, not before it, so the window
/// appears at once. The whole run holds [WindowsTaskSchedulerService.runExclusive],
/// the same lock as Settings' schedule and cancel, so a change made in Settings
/// while this runs lands before or after it, never between its steps (step 3
/// would otherwise delete a task Settings created after step 2 as an orphan).
/// Background-mode launches exit before this point (they never change tasks).
/// Best-effort: a failure is logged and retried at the next launch.
Future<void> _reconcileWindowsBackgroundTasks() =>
    WindowsTaskSchedulerService.runExclusive(() async {
      final stopwatch = Stopwatch()..start();
      try {
        final settingsStore = SettingsStore();
        final credStore = SecureCredentialsStore();

        // 1) One-time migration from the global flag to per-account overrides.
        await PerAccountBgMigration(
          settingsStore: settingsStore,
          getAccountIds: credStore.getSavedAccounts,
        ).runIfNeeded();

        // 1b) F264 (Sprint 77): convert stored intervals (and re-register the
        //     schedules), AFTER the F98 migration has seeded them.
        await _runF264UpgradeConversions();

        // 2) For each saved account whose effective enable is true, ensure its
        //    per-account task exists (repair path if present) with its effective
        //    frequency. For accounts that are disabled, ensure no stale task.
        final accountIds = await credStore.getSavedAccounts();
        final desiredTaskNames = <String>{};
        for (final accountId in accountIds) {
          final enabled =
              await settingsStore.getEffectiveBackgroundEnabled(accountId);
          if (!enabled) {
            // Remove any stale per-account task for a now-disabled account.
            await WindowsTaskSchedulerService.deleteScheduledTask(
                accountId: accountId);
            continue;
          }
          desiredTaskNames
              .add(WindowsTaskSchedulerService.taskNameFor(accountId));
          // F264 (Sprint 77): the stored minutes go straight through. An
          // out-of-range or untypable value is converted to the nearest valid
          // one (and logged) -- it used to fall back to every 15 minutes,
          // which silently rescheduled a 120 or 240 minute account at 15.
          final intervalMinutes = await reconcileAccountInterval(
            settingsStore,
            accountId,
            log: (m) => Logger().w(m),
          );
          await WindowsTaskSchedulerService.verifyAndRepairTaskPath(
            accountId: accountId,
            intervalMinutes: intervalMinutes,
          );
          final recreated = await WindowsTaskSchedulerService.ensureTaskExists(
            intervalMinutes: intervalMinutes,
            accountId: accountId,
          );
          if (recreated) {
            Logger().i('Per-account bg task ensured for an enabled account');
          }
        }

        // 3) Clean up the legacy global task and any orphaned per-account tasks
        //    (accounts removed since their task was created).
        final existingTasks =
            await WindowsTaskSchedulerService.enumerateAccountTasks();
        for (final taskName in existingTasks) {
          if (taskName == WindowsTaskSchedulerService.taskName) {
            // Legacy global task -- delete once per-account tasks exist.
            await WindowsTaskSchedulerService.deleteScheduledTask();
            continue;
          }
          if (!desiredTaskNames.contains(taskName)) {
            // Orphaned per-account task -- delete by raw name.
            await WindowsTaskSchedulerService.deleteScheduledTaskByName(taskName);
          }
        }
        Logger().i('Background task reconciliation finished after the window '
            'appeared (${stopwatch.elapsedMilliseconds} ms)');
        // PR #490 7.7.1 (silent-failure review finding 10): a release build
        // keeps no console log, so the outcome goes to the diagnostic log.
        await DiagnosticLogger.log(
          kind: DiagnosticLogger.kindApp,
          context: 'task-scheduler',
          detail: 'start-up reconciliation done: ${desiredTaskNames.length} '
              'task(s) wanted (${stopwatch.elapsedMilliseconds} ms)',
        );
      } catch (e) {
        Logger().w('Per-account background scan startup reconciliation failed: $e');
        await DiagnosticLogger.log(
          kind: DiagnosticLogger.kindException,
          context: 'task-scheduler',
          detail: 'start-up reconciliation failed; retried at the next start '
              '-- ${DiagnosticLogger.describeError(e)}',
        );
      }
    });

/// F264 (Sprint 77): the one-time upgrade conversions, on BOTH platforms.
///
/// - Interval: every account's stored minutes are converted to the nearest
///   value the control can show, and every background-enabled account's
///   schedule is re-registered (accounts saved at 120 or 240 minutes had
///   nothing scheduled before). Windows re-registers only in a release build
///   (a debug run's executable path is a temporary runner); Android always.
/// - New-mail switch (Android only, ADR-0044): an app-wide switch that was ON
///   becomes ON for every background-enabled account (Q9 = 1), then the native
///   "any account on" flag is synced from the per-account switches.
///
/// Best-effort: a failure is logged and retried at the next launch (each part
/// has its own sentinel); it never blocks startup.
Future<void> _runF264UpgradeConversions() async {
  try {
    final settingsStore = SettingsStore();
    final credStore = SecureCredentialsStore();
    final mechanism = PlatformCapabilities.current.backgroundScanMechanism;
    final canSchedule = mechanism == BackgroundScanMechanism.workManager ||
        (mechanism == BackgroundScanMechanism.taskScheduler && kReleaseMode);
    await BackgroundIntervalMigration(
      settingsStore: settingsStore,
      getAccountIds: credStore.getSavedAccounts,
      reschedule: canSchedule
          ? (accountId, minutes) => BackgroundScanSchedulerFactory.instance
              .schedule(
                  accountId: accountId,
                  intervalMinutes: minutes,
                  caller: 'startup: F264 interval migration')
          : null,
    ).runIfNeeded();

    if (PlatformCapabilities.current.hasNewMailNotificationTrigger) {
      await NewMailSwitchMigration(
        settingsStore: settingsStore,
        getAccountIds: credStore.getSavedAccounts,
      ).runIfNeeded(nativeFlagWasOn: await NewMailTrigger.isEnabled());
      // Only once the migration has run: before it, the native flag still
      // carries the OLD meaning and syncing from empty per-account switches
      // would turn it off.
      if (await settingsStore
              .getRawAppSetting(NewMailSwitchMigration.sentinelKey) ==
          'true') {
        await NewMailTrigger.syncAnyAccountOn(
            settingsStore, await credStore.getSavedAccounts());
      }
    }
  } catch (e) {
    Logger().w('F264 upgrade conversions failed (retried next launch): $e');
  }
}

/// F253 review HIGH-3 (Sprint 76): copy the native listener's last recorded
/// trigger outcome into the diagnostic log. Nothing when the feature never
/// fired or the record cannot be read.
Future<void> _logNewMailTriggerOutcome() async {
  // Sprint 80 Task 17 (#505): one snapshot line at every foreground start,
  // so the log can say why the trigger did not fire and how the screen was
  // started -- not only the outcome of a trigger that did fire.
  await DiagnosticLogger.log(
    kind: DiagnosticLogger.kindApp,
    context: 'new-mail-diagnostics',
    detail: NewMailTrigger.formatDiagnostics(await NewMailTrigger.diagnostics(),
        error: NewMailTrigger.lastDiagnosticsError),
  );
  final parsed = NewMailTrigger.parseLastResult(await NewMailTrigger.lastResult());
  if (parsed == null) return;
  await DiagnosticLogger.log(
    kind: DiagnosticLogger.kindApp,
    context: 'new-mail-trigger',
    detail: 'last trigger at ${parsed.at.toIso8601String()}: ${parsed.outcome}',
  );
}

class SpamFilterApp extends StatelessWidget {
  /// F352 (ADR-0052): the session selection, already seeded from the stored
  /// default account. Null (tests) means a provider that starts empty.
  final SelectedAccountProvider? selectedAccount;

  const SpamFilterApp({super.key, this.selectedAccount});

  @override
  Widget build(BuildContext context) {
    // Initialize providers with multi-provider setup
    return MultiProvider(
      providers: [
        // Rule set provider for managing rules and safe senders
        ChangeNotifierProvider(
          create: (_) => RuleSetProvider(),
        ),
        // Email scan provider for managing scan progress and results
        ChangeNotifierProvider(
          create: (_) => EmailScanProvider(),
        ),
        // F135 (Sprint 51 retro IMP-3): session-scoped selected account, so
        // account-scoped destinations stop re-prompting once the user has
        // chosen. The session selection is not persisted; only the default
        // account is (ADR-0052) -- see the class doc.
        ChangeNotifierProvider(
          create: (_) => selectedAccount ?? SelectedAccountProvider(),
        ),
      ],
      child: Shortcuts(
        shortcuts: <LogicalKeySet, Intent>{
          // Desktop keyboard shortcuts (Windows/Linux/macOS)
          if (PlatformCapabilities.current.hasDesktopWindow) ...{
            // Ctrl+Q: Quit application
            LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyQ):
                const _QuitIntent(),
            // Ctrl+N: New scan (navigate to account selection)
            LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyN):
                const _NewScanIntent(),
            // Ctrl+R: Refresh current screen
            LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyR):
                const _RefreshIntent(),
            // F5: Refresh (alternative)
            LogicalKeySet(LogicalKeyboardKey.f5):
                const _RefreshIntent(),
          },
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _QuitIntent: _QuitAction(),
            _NewScanIntent: _NewScanAction(),
            _RefreshIntent: _RefreshAction(),
          },
          child: MaterialApp(
            navigatorKey: navigatorKey,
            title: AppEnvironment.windowTitle,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.system, // Follow system theme preference
            // Track navigation events for account list refresh
            // Notification taps check the open routes (7.7.1 M-5)
            navigatorObservers: [
              routeObserver,
              NotificationTapHandler.routeStack,
            ],
            // Initialize rules after providers are created
            home: const _AppInitializer(),
          ),
        ),
      ),
    );
  }
}

/// Widget to initialize rule provider before showing UI
/// F220 / code review C-2 (Sprint 70): the backgrounded-scan handler, as a
/// TOP-LEVEL function so tests exercise THIS code rather than a copy.
///
/// **Why it was extracted.** The first version of this logic lived entirely
/// inside `_AppInitializerState`, which is library-private, so
/// `f220_lifecycle_handler_test.dart` re-implemented it in a local harness and
/// asserted against that. The review proved the consequence by mutation:
/// deleting the `releaseActiveByOwner` call from production -- the exact C-1
/// defect this sprint fixed -- left all six tests GREEN, because they were
/// asserting against the test's own copy. The harness had also already drifted
/// (no `mounted` check, no `unawaited`, a different message), and no test could
/// see it.
///
/// A test that cannot detect the regression it exists to prevent is worse than
/// no test, because it reports coverage it does not provide. Moving the body
/// here makes the harness signature the production signature.
///
/// The decision is `PlatformCapabilities.current.socketsCloseWhenBackgrounded`
/// (ADR-0049) so BOTH ADR-0042 branches are reachable from a test through
/// `PlatformCapabilities.debugOverride`. Android tears down an app's sockets
/// when it is backgrounded, so the scan is genuinely dead; Windows minimize
/// does not, and failing a healthy scan there would be a regression.
void failScanInterruptedByBackgrounding({
  required EmailScanProvider scanProvider,
}) {
  if (!PlatformCapabilities.current.socketsCloseWhenBackgrounded) return;
  if (scanProvider.status != ScanStatus.scanning) return;

  final accountId = scanProvider.currentAccountId;
  if (accountId != null) {
    // Release the lease OURSELVES. errorScan does not do it: the provider never
    // touches ScanCoordinator and the scanner never reads the provider's
    // status, so without this the coordinator stays wedged (code review C-1).
    ScanCoordinator.instance.releaseActiveByOwner(
      scanType: 'manual',
      accountId: accountId,
      reason: 'app moved to the background (F220)',
    );
  }

  unawaited(scanProvider.errorScan(
    'Scan stopped because the app was moved to the background. '
    'The connection to your mail server is closed when the app is not in '
    'use. Start the scan again.',
  ));
}

class _AppInitializer extends StatefulWidget {
  const _AppInitializer();

  @override
  State<_AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<_AppInitializer>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // F220 R-4 (Sprint 70): reconcile stale in-progress scans on RESUME, not
    // only at startup. See didChangeAppLifecycleState below.
    WidgetsBinding.instance.addObserver(this);
    // Initialize the rule set provider
    Future.microtask(() async {
      if (mounted) {
        final ruleProvider = context.read<RuleSetProvider>();
        await ruleProvider.initialize();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// F220 R-4 / F221 R-3 (Sprint 70): a stuck `in_progress` row should not
  /// need an app RESTART to clear.
  ///
  /// **The gap this closes.** `reconcileStaleInProgressScans` has existed since
  /// Sprint 62 and is sound, but it had exactly ONE caller -- the startup path
  /// above. Nothing ran it on resume, on scan start, or on screen entry. That
  /// is why a restart was the only thing that cleared a row left behind by a
  /// killed or interrupted scan, and why two testers independently described
  /// "restart the app" as the workaround.
  ///
  /// This is a BACKSTOP, deliberately independent of F220's real fix (failing
  /// an interrupted scan so its lease is released). Both can be true: the scan
  /// screen handles the case it can see, and this catches anything that died
  /// without anyone watching -- a process kill, a crash, a force-stop.
  ///
  /// **Uses the SAME age guard as the startup call.** A genuinely live scan is
  /// never clobbered: on Windows background scans run in a separate worker
  /// process this app cannot observe, so only rows older than the scan timeout
  /// are touched.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _failScanInterruptedByBackgrounding();
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    unawaited(_reconcileStaleScans());
  }

  /// F220 / code review H-4 (Sprint 70): fail a live scan when the app is
  /// backgrounded -- from HERE, the app root, not from the scan screen.
  ///
  /// **Why it moved.** The handler originally lived only on
  /// `ScanProgressScreen`. But "Scan Again" on the results screen calls
  /// `startRealScan(..., useReplacement: true)`, which does a
  /// `pushReplacement` and DISPOSES the caller's route -- so on that path
  /// `ScanProgressScreen` is not in the stack at all, and
  /// `ResultsDisplayScreen` has no lifecycle observer. A scan started the way
  /// testers actually restart scans was backgrounded with nobody listening,
  /// and stayed wedged.
  ///
  /// `_AppInitializerState` is above every route, so this covers every path
  /// that can start a scan, present and future. Releasing by OWNER needs no
  /// widget context, which is what makes the move possible.
  ///
  /// **ADR-0042 platform exception, same as the scan screen's**: Android tears
  /// down sockets for a backgrounded app, so the scan is genuinely dead.
  /// Windows minimise does not, and killing a healthy scan there would be a
  /// regression. The test seam is `PlatformCapabilities.debugOverride`
  /// (ADR-0049).

  void _failScanInterruptedByBackgrounding() {
    if (!mounted) return;
    // EmailScanProvider is created at the MultiProvider root, above this
    // widget, so read() cannot fail for a missing ancestor here. The widget
    // does ONLY this lookup; every decision lives in the top-level function
    // below so it can be tested against the real code.
    failScanInterruptedByBackgrounding(
      scanProvider: context.read<EmailScanProvider>(),
    );
  }

  Future<void> _reconcileStaleScans() async {
    try {
      final n = await ScanResultStore(DatabaseHelper())
          .reconcileStaleInProgressScans(
        staleAfter: ScanCoordinator.scanTimeout,
      );
      if (n > 0) {
        Logger().i('F220: reconciled $n stale in_progress scan(s) on resume');
      }
    } catch (e) {
      // A backstop that throws is worse than one that quietly does nothing --
      // this must never block the app coming back to the foreground.
      Logger().w('Stale scan reconciliation on resume failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Loading and error screens for the FIRST rules load only; after that the
    // home screen stays mounted through rule reloads (Sprint 78 MV-3).
    return const RulesReadyGate(child: MainNavigationScreen());
  }
}

/// Intent for quitting the application (desktop platforms only)
class _QuitIntent extends Intent {
  const _QuitIntent();
}

/// Action for quitting the application
class _QuitAction extends Action<_QuitIntent> {
  @override
  Object? invoke(_QuitIntent intent) {
    // Exit the application gracefully
    if (PlatformCapabilities.current.hasDesktopWindow) {
      SystemNavigator.pop();
    }
    return null;
  }
}

/// Intent for starting a new scan (Ctrl+N)
class _NewScanIntent extends Intent {
  const _NewScanIntent();
}

/// Action for starting a new scan - navigates to account selection
class _NewScanAction extends Action<_NewScanIntent> {
  @override
  Object? invoke(_NewScanIntent intent) {
    // Navigate to account selection screen
    // This is handled via global navigator key (not implemented yet)
    // For now, this is a no-op - keyboard nav requires global key setup
    Logger().i('Ctrl+N pressed: Navigate to account selection (not yet implemented)');
    return null;
  }
}

/// Intent for refreshing current screen (Ctrl+R or F5)
class _RefreshIntent extends Intent {
  const _RefreshIntent();
}

/// Action for refreshing current screen
class _RefreshAction extends Action<_RefreshIntent> {
  @override
  Object? invoke(_RefreshIntent intent) {
    final context = navigatorKey.currentContext;
    if (context == null) {
      Logger().w('Ctrl+R/F5: Navigator context not available');
      return null;
    }

    // Trigger a rebuild of the current route by popping and re-pushing
    // This is a simple refresh mechanism - each screen should implement
    // its own refresh logic if needed
    final currentRoute = ModalRoute.of(context);
    if (currentRoute != null) {
      // Simple approach: Pop and immediately push back
      // Screens with refresh logic can listen to didPopNext
      navigatorKey.currentState?.popAndPushNamed(currentRoute.settings.name ?? '/');
      Logger().i('Ctrl+R/F5: Refreshed current screen');

      // Show visual feedback to user
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.refresh, color: Colors.white),
              SizedBox(width: 8),
              Text('Screen refreshed'),
            ],
          ),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    return null;
  }
}
