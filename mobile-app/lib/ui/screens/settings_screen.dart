import 'dart:io';

import 'package:file_picker/file_picker.dart';
import '../../core/platform/platform_capabilities.dart';
import '../../core/services/app_environment.dart';
import '../../core/services/app_version.dart';
import '../../core/services/data_deletion_service.dart';
import '../../core/services/default_rule_set_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/providers/selected_account_provider.dart';
import 'package:logger/logger.dart';
import '../../core/services/scan_interval.dart';
import '../../core/services/f264_upgrade_migration.dart';
import '../../core/services/background_scan_windows_worker.dart';
import '../../core/services/background_scan_scheduler.dart';
import '../../core/services/windows_task_scheduler_service.dart'
    show WindowsTaskSchedulerService;
import '../../core/storage/database_helper.dart';
import '../../core/storage/settings_store.dart';
import '../../core/services/export_directories.dart';
import '../../core/services/diagnostic_logger.dart';
import '../../core/services/dev_credential_separation.dart';
import '../../core/storage/unmatched_email_store.dart'
    show kBodyPreviewMaxLength;
import '../../core/providers/email_scan_provider.dart';
import '../../core/providers/rule_set_provider.dart';
import '../../core/services/rule_quick_action_service.dart'
    show reloadRulesAfterWrite;
import '../../adapters/storage/secure_credentials_store.dart';
import '../../core/security/certificate_pinner.dart';
import '../../util/redact.dart';
import '../../adapters/email_providers/email_provider.dart' show Credentials;
import '../widgets/app_bar_with_exit.dart';
import '../widgets/battery_optimization_row.dart'; // F252 (Sprint 76)
import '../widgets/background_refresh_warning_row.dart'; // F67c (Sprint 88)
import '../../core/services/background_scan_ios_worker.dart' show iosRunTestScan; // F67c (Sprint 88)
import '../widgets/scan_notifications_row.dart'; // F322 (Sprint 83)
import '../../core/services/background_scan_enabler.dart'; // Sprint 83 7.7.1
import '../widgets/new_mail_trigger_row.dart'; // F253 (Sprint 76)
import '../widgets/scan_interval_control.dart'; // F264 (Sprint 77)
import '../widgets/content_history_row.dart';
import '../widgets/standard_app_bar_actions.dart';
import 'folder_selection_screen.dart';
import 'help_screen.dart';
import 'scan_history_screen.dart';
import 'rules_management_screen.dart';
import 'safe_senders_management_screen.dart';
import 'yaml_import_export_screen.dart';
import '../widgets/screen_version_line.dart'; // F229 (Sprint 73)
import '../widgets/system_inset_wrapper.dart'; // F209 (Sprint 69)

/// Settings screen for app-wide configuration
///
/// Provides:
/// - Manual Scan Defaults (scan mode, folders, confirmation dialogs)
/// - Background Scan Defaults (enabled, frequency, mode, folders)
/// - Export folder
///
/// Note: Folder settings are account-specific. Select an account first,
/// then configure folders in Account Details > Folders.
///
/// Usage:
/// ```dart
/// Navigator.push(
///   context,
///   MaterialPageRoute(builder: (_) => const SettingsScreen()),
/// );
/// ```
/// F264 Q12 (Sprint 77): the ONE Android timing note on the Background tab.
/// Harold's wording; replaces the F217 note ("up to about an hour"). Shown only
/// on Android (the F217 declared ADR-0042 exception: Windows Task Scheduler has
/// no Doze equivalent).
const String kAndroidBackgroundNote =
    'Android runs background scans when the phone allows. While the phone is '
    'idle, expect up to about 45 minutes between scans, even with a shorter '
    'interval. Opening the app runs any work that was waiting.';

class SettingsScreen extends StatefulWidget {
  /// F168 (Sprint 61): does this folder scope cover the Inbox?
  ///
  /// Matched case-insensitively against the folder's LAST path segment, so
  /// provider-prefixed names ("INBOX", "Inbox", "[Gmail]/Inbox") all count.
  static bool scopeCoversInbox(List<String> folders) {
    // An EMPTY scope means "use the provider defaults", which include the
    // Inbox -- so empty is covered, not uncovered. Warning on empty would fire
    // on the default state and train the user to ignore it.
    if (folders.isEmpty) return true;
    return folders.any((f) {
      final leaf = f.split('/').last.split(r'\').last.trim().toLowerCase();
      return leaf == 'inbox';
    });
  }

  /// The account whose settings are shown, or null when Settings was opened
  /// WITHOUT a resolved account (F135 R-10 / F133-S52 R-10, Sprint 52).
  ///
  /// Harold's rule: *"The pop-up should appear only as needed: 1) an account
  /// has not been selected AND 2) the user gets to a page that needs it (3
  /// account-specific settings pages and the Manual Live Scan page)."* The
  /// General tab is CROSS-ACCOUNT (rules, retention, privacy), so opening
  /// Settings must not demand an account up front. It is resolved lazily, the
  /// first time the user selects the Account, Manual Scan or Background tab.
  ///
  /// Existing callers that already know the account keep passing it and see no
  /// behavior change -- the field is nullable, not removed.
  final String? accountId;

  /// F352 (ADR-0052): the read-only label on Settings > Account when the shown
  /// account is the default. It is set on Select Account only, whose row mark
  /// uses this same constant (AccountSelectionScreen.defaultAccountLabel).
  static const String defaultAccountLabel = 'Default account';

  /// Subtitle of the "Pin Google OAuth certificates" switch, per platform
  /// (Sprint 77 Phase 5.1.2 F-PRECHECK). On Windows the switch controls the
  /// pinned Google sign-in and token renewal calls; on Android sign-in goes
  /// through the system and the switch does not apply.
  static String certificatePinningSubtitle(
          {required bool usesNativeSignIn}) =>
      usesNativeSignIn
          ? 'On Android, Google sign-in uses Android\'s own sign-in service '
              'and the system\'s certificate checks; this switch does not '
              'change them.'
          : 'Google sign-in connects only when the server certificate was '
              'issued by Google Trust Services. Turn off only if Google '
              'sign-in fails with a certificate message on a network you '
              'trust.';

  /// F67d (Sprint 88): the published privacy policy, opened from Settings >
  /// General > Privacy & Logging on every platform (Apple guideline 5.1.1(i):
  /// a link "within the app in an easily accessible manner"; ADR-0030).
  static const String privacyPolicyUrl =
      'https://myemailspamfilter.com/legal/PRIVACY_POLICY.html';

  /// Test seam for the browser launch (settings_privacy_link_test). Null in
  /// the app, which calls url_launcher.
  @visibleForTesting
  static Future<bool> Function(Uri uri)? debugLaunchUrl;

  const SettingsScreen({super.key, this.accountId});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  final Logger _logger = Logger();
  final SettingsStore _settingsStore = SettingsStore();
  final SecureCredentialsStore _credStore = SecureCredentialsStore();
  late TabController _tabController;
  // F145 Copilot follow-up: last index the Help-icon tab-change listener
  // acted on, so a duplicate notification with the same index (TabController
  // fires twice per tap -- see initState) is a no-op, not a second rebuild.
  late int _lastHelpTabIndex;

  // App-wide settings
  ScanMode _manualScanMode = SettingsStore.defaultManualScanMode;
  List<String> _manualScanFolders = List.from(SettingsStore.defaultManualScanFolders);
  bool _confirmDialogsEnabled = SettingsStore.defaultConfirmDialogsEnabled;
  bool _backgroundScanEnabled = SettingsStore.defaultBackgroundScanEnabled;
  int _backgroundScanFrequency = SettingsStore.defaultBackgroundScanFrequency;
  String? _accountPlatformId; // F264: names the mail apps in the new-mail row
  ScanMode _backgroundScanMode = SettingsStore.defaultBackgroundScanMode;
  List<String> _backgroundScanFolders = List.from(SettingsStore.defaultBackgroundScanFolders);
  bool _backgroundScanDebugCsv = SettingsStore.defaultBackgroundScanDebugCsv;
  // F90 (Sprint 39): live-scan debug CSV opt-in (Manual Scan tab Debug section)
  bool _liveScanDebugCsv = SettingsStore.defaultLiveScanDebugCsv;
  String? _csvExportDirectory;
  bool _exportRedacted = false; // F206 Part C (Sprint 74)
  // F43: Track current folder selections for display
  String? _safeSenderFolder;
  String? _deletedRuleFolder;
  String? _safeSenderFolderDefault; // F202 (Sprint 74)
  String? _deletedRuleFolderDefault; // F202 (Sprint 74)
  int _manualDaysBack = SettingsStore.defaultManualScanDaysBack;
  int _backgroundDaysBack = SettingsStore.defaultBackgroundScanDaysBack;
  int _scanHistoryRetentionDays = SettingsStore.defaultScanHistoryRetentionDays;
  // SEC-19 (Sprint 33): disable detailed auth logging at runtime
  bool _disableAuthLogging = SettingsStore.defaultDisableAuthLogging;
  // SEC-14 (Sprint 33): unmatched email retention (days)
  int _unmatchedRetentionDays = SettingsStore.defaultUnmatchedRetentionDays;
  // SEC-8 (Sprint 33): certificate pinning for Google OAuth
  bool _certificatePinningEnabled =
      SettingsStore.defaultCertificatePinningEnabled;

  /// F233 (Sprint 72): diagnostic log state.
  ///
  /// **Manual validation caught that this UI was missing entirely.** The
  /// logger, the settings keys, the rotation and the delete function all
  /// shipped -- with no way to turn any of it on, so the log could never write.
  /// The unit tests passed because they set the flag through the test seam
  /// rather than through the UI: a symbol existing is not the same as a feature
  /// working, which is exactly what the repo's source-gate rule warns about.

  bool _diagnosticLogEnabled = SettingsStore.defaultDiagnosticLogEnabled;
  bool _diagnosticLogKeepAll = SettingsStore.defaultDiagnosticLogKeepAll;
  int _diagnosticLogBytes = 0;
  // SEC-11 (Sprint 33): encrypted database feature flag (infrastructure only)
  bool _encryptDatabase = SettingsStore.defaultEncryptDatabase;

  bool _isLoading = true;
  bool _isTestingScan = false;
  late TextEditingController _retentionDaysController;

  // Sprint 38 Round 10 (2026-05-18): email shown in the per-account header
  // card at the top of the Account, Manual Scan, and Background tabs.
  // Loaded once during _loadSettings so the header renders synchronously
  // without per-tab FutureBuilders. Empty string while loading.
  String _accountEmail = '';

  /// F352 (ADR-0052): the stored default account, read in [_loadSettings].
  /// Null = no default (or unreadable, which is logged and shows no label).
  String? _defaultAccountId;

  /// The account actually in use. Seeded from `_requireAccountId` and filled in
  /// lazily when the user first opens an account-scoped tab (F133-S52 R-10).
  String? _resolvedAccountId;

  /// True once a picker has been shown (or resolution has been attempted) this
  /// screen visit, so switching between account-scoped tabs cannot re-prompt.
  bool _accountResolutionAttempted = false;

  /// Tabs that genuinely need an account. Index 0 (General) is deliberately
  /// absent: it is cross-account, and prompting there is the exact friction
  /// R-10 removes.
  static const _accountScopedTabIndices = {1, 2, 3};

  /// The resolved account for account-scoped reads and writes. THROWS when no
  /// account has been resolved -- use [_resolvedAccountId] on any build path.
  ///
  /// It throws rather than defaulting to `''` deliberately: an empty accountId
  /// would be accepted by `SettingsStore` and would silently persist settings
  /// under a bogus key -- a corruption that surfaces much later and looks like
  /// data loss. Failing loudly here turns that into an immediate, obvious bug.
  ///
  /// **Use it for account-scoped WRITES and for reads that already ran behind a
  /// null check -- never during `build()`.** This doc previously claimed "every
  /// call site is inside an account-scoped TAB ... so this is non-null wherever
  /// it is used". That was FALSE and it hid a crash (PR #292 review): the
  /// AppBar in `build()` is chrome shared by all four tabs, and `TabBarView`
  /// constructs every tab body eagerly regardless of the selected index. Both
  /// reached this getter before an account existed, so opening Settings without
  /// one threw `StateError` on the first frame and the lazy-resolution listener
  /// could never fire.
  ///
  /// A comment asserting an invariant is not the same as enforcing it. The
  /// build paths now read the nullable [_resolvedAccountId] and degrade, which
  /// is pinned by `test/ui/screens/settings_null_account_test.dart`.
  String get _requireAccountId {
    final id = _resolvedAccountId;
    if (id == null || id.isEmpty) {
      throw StateError(
        'Account-scoped settings were accessed before an account was resolved. '
        'The General tab is cross-account and must not reach this path; '
        'account-scoped tabs resolve one lazily before rendering.',
      );
    }
    return id;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,  // F36: General, Account, Manual Scan, Background
      vsync: this,
    );
    _retentionDaysController = TextEditingController(
      text: _scanHistoryRetentionDays.toString(),
    );

    // Seed from the constructor: callers that already know the account (the
    // common case) get the previous behavior with no picker and no change.
    _resolvedAccountId = widget.accountId;
    _accountResolutionAttempted = widget.accountId != null;

    // F133-S52 R-10: resolve lazily on the first account-scoped tab, not on
    // open.
    //
    // No `indexIsChanging` filter, and no filter is NEEDED (corrected in the
    // PR #292 re-review -- an earlier version of this comment claimed the flag
    // was "true only for TAP-driven changes" and that filtering on it would
    // skip swipes; that was WRONG against TabController semantics). What the
    // SDK actually does: a swipe settles via the plain index setter and
    // notifies with the flag false; a tap (animateTo) notifies once with the
    // flag true and AGAIN at animation completion with it false. So the old
    // filter never blocked either input -- it only delayed tap-resolution to
    // animation end -- and it implied it was load-bearing when it was not.
    // `_accountResolutionAttempted` is the real re-entrancy guard: set at the
    // top of `_resolveAccountForScopedTab` before any await, so the multiple
    // notifications per gesture cannot double-prompt.
    _tabController.addListener(() {
      if (!_accountScopedTabIndices.contains(_tabController.index)) return;
      if (_resolvedAccountId != null || _accountResolutionAttempted) return;
      _resolveAccountForScopedTab();
    });

    // F145 manual-validation finding (Sprint 55, Harold 2026-08-10): the Help
    // icon always deep-linked to the General tab's section regardless of
    // which tab was actually visible. Root cause: nothing called setState()
    // when the tab index changed, so build() (and therefore
    // _helpSectionForActiveTab(), which reads _tabController.index) only
    // re-ran on the NEXT unrelated rebuild -- for most users, never, since
    // the account-scoped listener above only setState()s once per screen
    // visit (or not at all on the General tab). This dedicated listener
    // rebuilds on every tab change so the AppBar's Help icon always reflects
    // the currently visible tab.
    //
    // Copilot review (PR #304): TabController notifies listeners TWICE per
    // tap -- immediately when index changes (indexIsChanging=true) and again
    // at animation completion (indexIsChanging=false) -- both times with the
    // SAME index value (TabController._changeIndex sets _index synchronously
    // before either notification). Guard on the index actually changing so
    // the second, redundant notification does not trigger a second rebuild.
    _lastHelpTabIndex = _tabController.index;
    _tabController.addListener(() {
      if (_tabController.index == _lastHelpTabIndex) return;
      _lastHelpTabIndex = _tabController.index;
      if (mounted) setState(() {});
    });

    _loadSettings();
  }

  /// Resolve an account for the account-scoped tabs, prompting only when there
  /// is a genuine choice to make (F133-S52 R-10).
  ///
  /// Mirrors `_resolveAccountForScopedDestination()` on the account-selection
  /// screen: session selection -> stored default account (ADR-0052, Sprint 86
  /// Task 14) -> single configured account -> prompt. The picker is the LAST
  /// resort, not the first step.
  Future<void> _resolveAccountForScopedTab() async {
    _accountResolutionAttempted = true;
    try {
      final accounts = await _credStore.getSavedAccounts();
      if (!mounted) return;
      if (accounts.isEmpty) {
        // Distinct from the keystore-failure catch below (PR #292 round 3):
        // this is a genuinely EMPTY account list, not an error. Without a
        // message the "Choose Account" button became a silent retry-loop to
        // nowhere -- pressing it re-runs this method, hits this same
        // early-return, and nothing visible ever happens. In practice the
        // caller (account_selection_screen) already blocks pushing Settings
        // with zero accounts, so this covers the narrower race of the last
        // account being deleted elsewhere while Settings is already open.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No accounts configured. Add one from the Accounts '
                'screen.'),
          ),
        );
        return;
      }

      // 1. Session selection, if that account still exists.
      String? resolved;
      try {
        final selected = context.read<SelectedAccountProvider>().accountId;
        if (selected != null && accounts.contains(selected)) resolved = selected;
      } on ProviderNotFoundException {
        // Provider absent (widget-test harness) -- fall through. Narrowed from
        // a bare catch (Copilot, PR #292) so a real error from a present
        // provider surfaces instead of being silently eaten.
      }

      // 1b. Sprint 86 Task 14 (register q14 = 1, amends ADR-0052 decision 3):
      // the stored default, when it still exists. An unreadable default is
      // treated as none (the picker then asks) and is logged.
      if (resolved == null) {
        String? defaultId;
        try {
          defaultId = await _settingsStore.getDefaultAccountId();
        } catch (e) {
          _logger.w('Task 14: could not read the default account: $e');
          await DiagnosticLogger.failure(
            context: 'F352/settings-resolve',
            kind: DiagnosticLogger.kindException,
            reason: 'default account could not be read (picker shown): '
                '${DiagnosticLogger.describeError(e)}',
          );
        }
        if (!mounted) return;
        if (defaultId != null && accounts.contains(defaultId)) {
          resolved = defaultId;
          try {
            context.read<SelectedAccountProvider>().select(defaultId);
          } on ProviderNotFoundException {
            // Provider absent (widget-test harness) -- local resolution only.
          }
        }
      }

      // 2. Exactly one account: nothing to choose.
      resolved ??= accounts.length == 1 ? accounts.first : null;

      // 3. Otherwise ask, once.
      if (resolved == null && mounted) {
        resolved = await _showAccountPicker(accounts);
        if (resolved != null && mounted) {
          try {
            context.read<SelectedAccountProvider>().select(resolved);
          } on ProviderNotFoundException {
            // Provider absent -- the local resolution below still applies.
          }
        }
      }

      if (resolved != null && mounted) {
        setState(() => _resolvedAccountId = resolved);
        await _loadSettings();
      }
    } catch (e) {
      // ERROR, not warning, with a user-visible message (PR #292 re-review): a
      // keystore read failure here used to log-warn and stop, leaving the
      // scoped tabs on a placeholder that says "select an account" while
      // nothing on the screen could trigger selection again -- a silent dead
      // end. The placeholder's Choose Account button (which clears the
      // attempted latch) is the recovery path; this message tells the user
      // something actually failed.
      _logger.e('Could not resolve an account for the settings tab', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not load accounts. Use Choose Account to '
                'retry, or check the log for details.'),
          ),
        );
      }
    }
  }

  /// Minimal account picker for the lazy path. Entries carry an accessible
  /// name and remain activatable (docs/ACCESSIBILITY_STANDARDS.md section 2) --
  /// the account-selection dialog shipped named-but-unclickable in Sprint 51,
  /// so this one is built to that pattern from the start.
  Future<String?> _showAccountPicker(List<String> accounts) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: accounts.map((accountId) {
            final dashIndex = accountId.indexOf('-');
            final email = (dashIndex > 0 && dashIndex < accountId.length - 1)
                ? accountId.substring(dashIndex + 1)
                : accountId;
            return Semantics(
              container: true,
              button: true,
              excludeSemantics: true,
              label: 'Select account $email',
              onTap: () => Navigator.pop(ctx, accountId),
              child: Tooltip(
                message: 'Select account $email',
                child: ListTile(
                  leading: const Icon(Icons.email),
                  title: Text(email),
                  onTap: () => Navigator.pop(ctx, accountId),
                ),
              ),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _retentionDaysController.dispose();
    super.dispose();
  }

  /// Returns the help section matching the currently visible tab.
  /// F54 (Sprint 33, round 2): Help icon deep-links to the right sub-section
  /// of the Help screen based on which Settings tab the user is on.
  HelpSection _helpSectionForActiveTab() {
    switch (_tabController.index) {
      case 0:
        return HelpSection.settings; // General
      case 1:
        return HelpSection.folderSettings; // Account -> Folder Settings
      case 2:
        return HelpSection.manualScanSettings; // Manual Scan tab
      case 3:
        return HelpSection.backgroundScanning; // Background tab
      default:
        return HelpSection.settings;
    }
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    try {
      // F133-S52 R-10 (Sprint 52): load the CROSS-ACCOUNT settings first --
      // these back the General tab (retention, privacy, CSV export) and need no
      // account at all.
      _confirmDialogsEnabled = await _settingsStore.getConfirmDialogsEnabled();
      _csvExportDirectory = await _settingsStore.getCsvExportDirectory();
      _exportRedacted = await _settingsStore.getExportRedacted();
      _scanHistoryRetentionDays =
          await _settingsStore.getScanHistoryRetentionDays();
      _retentionDaysController.text = _scanHistoryRetentionDays.toString();
      _disableAuthLogging = await _settingsStore.getDisableAuthLogging();
      _unmatchedRetentionDays = await _settingsStore.getUnmatchedRetentionDays();
      _certificatePinningEnabled =
          await _settingsStore.getCertificatePinningEnabled();
      _diagnosticLogEnabled = await _settingsStore.getDiagnosticLogEnabled();
      _diagnosticLogKeepAll = await _settingsStore.getDiagnosticLogKeepAll();
      _diagnosticLogBytes = await DiagnosticLogger.totalBytes();
      _encryptDatabase = await _settingsStore.getEncryptDatabase();

      // Everything below is ACCOUNT-SCOPED. With no account resolved yet, stop
      // here: the General tab renders correctly and the account-scoped tabs
      // resolve one lazily when the user opens them. Previously this method
      // demanded an account up front, which is what forced the picker on every
      // Settings open -- the friction R-10 removes.
      final accountId = _resolvedAccountId;
      if (accountId == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // Sprint 38 Round 10: load the account email once so the per-account
      // header card renders on Account/Manual Scan/Background tabs without
      // per-tab FutureBuilders. Failures fall back to empty string and
      // the header degrades to "Account Settings -" (no trailing email).
      try {
        final creds = await _credStore.getCredentials(accountId);
        _accountEmail = creds?.email ?? '';
      } catch (_) {
        _accountEmail = '';
      }

      // F352: is the shown account the default? Read-only here.
      try {
        _defaultAccountId = await _settingsStore.getDefaultAccountId();
      } catch (e) {
        _defaultAccountId = null;
        _logger.w('F352: could not read the default account: $e');
        // Sprint 85 7.7.1 M-1: Logger is a no-op in release builds.
        await DiagnosticLogger.failure(
          context: 'F352/settings',
          kind: DiagnosticLogger.kindException,
          reason: 'default account could not be read (shown as none): '
              '${DiagnosticLogger.describeError(e)}',
        );
      }

      // [UPDATED] ISSUE #123: Load per-account settings (with app-wide fallback)
      final accountManualMode = await _settingsStore.getAccountManualScanMode(accountId);
      _manualScanMode = accountManualMode ?? await _settingsStore.getManualScanMode();

      // F113 (Sprint 47): when the account has no folder selection, default to
      // the provider-specific folder set (AOL: Inbox/Bulk/Bulk Mail; Gmail:
      // INBOX/[Gmail]/Spam/Unwanted) instead of the generic global default.
      // F202 (Sprint 74, review I-4): show EXACTLY what the scan will use --
      // the same resolver, so the stored platform id (gmail vs gmail-imap)
      // and the overall tier apply here too. The sync accountId heuristic
      // could show one Gmail folder list while the scan used the other.
      final accountManualFolders = await _settingsStore.getAccountManualScanFolders(accountId);
      _manualScanFolders = accountManualFolders ??
          await _settingsStore.getEffectiveFolders(accountId);

      _confirmDialogsEnabled = await _settingsStore.getConfirmDialogsEnabled();
      // F98 (ADR-0039): the Background tab is account-scoped -- load the
      // per-account effective enable/frequency, not the global flag.
      _backgroundScanEnabled =
          await _settingsStore.getEffectiveBackgroundEnabled(accountId);
      // F264 (Sprint 77): converted to a value the control can show, and
      // written back when it was converted (one shared rule, never a
      // hard-coded 15).
      _backgroundScanFrequency = await reconcileAccountInterval(
        _settingsStore,
        accountId,
        log: (m) => _logger.w(m),
      );
      try {
        _accountPlatformId = await _credStore.getPlatformId(accountId);
      } catch (_) {
        _accountPlatformId = null; // only used to name mail apps in a status line
      }

      final accountBgMode = await _settingsStore.getAccountBackgroundScanMode(accountId);
      _backgroundScanMode = accountBgMode ?? await _settingsStore.getBackgroundScanMode();

      // F113 (Sprint 47): provider-specific folder default for background too.
      final accountBgFolders = await _settingsStore.getAccountBackgroundScanFolders(accountId);
      _backgroundScanFolders = accountBgFolders ??
          await _settingsStore.getEffectiveFolders(accountId, isBackground: true);

      _backgroundScanDebugCsv = await _settingsStore.getBackgroundScanDebugCsv();
      _liveScanDebugCsv = await _settingsStore.getLiveScanDebugCsv();
      _csvExportDirectory = await _settingsStore.getCsvExportDirectory();

      // F43: Load current folder selections for display
      _safeSenderFolder = await _settingsStore.getAccountSafeSenderFolder(accountId);
      _deletedRuleFolder = await _settingsStore.getAccountDeletedRuleFolder(accountId);
      // F202 (Sprint 74): the RESOLVED defaults (provider, then overall), shown
      // when the account has no override -- the rows used to say "INBOX
      // (default)" / "Trash (default)" for every provider, which is wrong for
      // iCloud (its deleted folder is "Deleted Messages").
      _safeSenderFolderDefault =
          await _settingsStore.getEffectiveSafeSenderFolder(accountId);
      _deletedRuleFolderDefault =
          await _settingsStore.getEffectiveDeletedRuleFolder(accountId);

      // [NEW] ISSUE #153: Load days-back settings (per-account with app-wide fallback)
      final accountManualDays = await _settingsStore.getAccountManualDaysBack(accountId);
      _manualDaysBack = accountManualDays ?? await _settingsStore.getManualScanDaysBack();

      final accountBgDays = await _settingsStore.getAccountBackgroundDaysBack(accountId);
      _backgroundDaysBack = accountBgDays ?? await _settingsStore.getBackgroundScanDaysBack();

      _scanHistoryRetentionDays = await _settingsStore.getScanHistoryRetentionDays();
      _retentionDaysController.text = _scanHistoryRetentionDays.toString();

      // SEC-19 (Sprint 33): load persisted auth-logging-disabled preference
      _disableAuthLogging = await _settingsStore.getDisableAuthLogging();

      // SEC-14 (Sprint 33): load unmatched email retention days
      _unmatchedRetentionDays = await _settingsStore.getUnmatchedRetentionDays();

      // SEC-8 (Sprint 33): load certificate pinning preference
      _certificatePinningEnabled =
          await _settingsStore.getCertificatePinningEnabled();

      // SEC-11 (Sprint 33): load database encryption feature flag
      _encryptDatabase = await _settingsStore.getEncryptDatabase();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load settings: $e')),
        );
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SystemInsetWrapper(
      child: Scaffold(
        appBar: AppBarWithExit(
          title: const Text('Settings'),
          fitTitle: true,
          // F55 (Sprint 33, v3): icon order --
          // History, Accounts, Help, [X auto]. Help deep-links to the section
          // matching the currently visible tab.
          // F134 (Sprint 52): canonical order from the ONE shared builder --
          // Review No Rule Items, View Scan History, Accounts, Settings, Help,
          // then the auto-appended Exit. Previously this screen ran
          // No-Rule / History / Accounts / HELP, with Help third-from-last
          // instead of last. Change the order in StandardAppBarActions, not here.
          //
          // includeSettings: false -- this IS the Settings screen; a
          // self-referential entry point would be noise (the same reason the
          // No-Rule screen suppresses its own Review-No-Rule icon).
          //
          // Help deep-links to the section matching the VISIBLE TAB, so the
          // helpSection is computed per-build rather than fixed (F54, Sprint 33).
          actions: StandardAppBarActions.build(
            context: context,
            helpSection: _helpSectionForActiveTab(),
            // NULLABLE field, not the throwing `_requireAccountId` getter (PR #292
            // review). The AppBar is chrome shared by ALL FOUR tabs, including
            // the cross-account General tab, so it builds before any account is
            // resolved -- which is the entire point of R-10. Reading the getter
            // here threw `StateError` on the FIRST frame of the no-account path,
            // making the screen an unrecoverable red box: the tab listener that
            // resolves an account lazily could never fire, because the user could
            // never see a tab to tap.
            //
            // The builder already treats a null accountId as "omit the
            // account-scoped icons" -- that is its documented contract -- so
            // passing the nullable field degrades correctly instead of crashing.
            accountId: _resolvedAccountId,
            includeSettings: false,
            // Unconditional: _navigateToScanHistory is itself null-safe now
            // (pre-filters to the resolved account when one exists, opens
            // cross-account otherwise), so the same handler serves both states.
            // The in-body View Scan History buttons on the tabs use it too.
            onScanHistory: _navigateToScanHistory,
          ),
          bottom: TabBar(
            controller: _tabController,
            // Sprint 88 q45: fixed-width tabs wrapped "Background" as
            // "Backgrou / nd" on a phone. Below 600 logical pixels the tabs
            // take their label width and scroll; wider windows keep the
            // equal-width tabs. The same rule on every platform.
            isScrollable: MediaQuery.sizeOf(context).width < 600,
            tabAlignment: MediaQuery.sizeOf(context).width < 600
                ? TabAlignment.start
                : TabAlignment.fill,
            // F284 R-1 (Sprint 78): each tab label also carries a BUTTON node
            // with a tap action (the Sort chip pattern), so UI Automation can
            // invoke it without the mouse -- Flutter tabs otherwise project
            // to Windows UIA as plain Text with no invoke pattern. The tab's
            // own semantics (selected, "tab N of 4") are kept; the action
            // selects the same tab a tap would. No visual change.
            tabs: [
              for (final (i, label) in const [
                'General',
                'Account',
                'Manual Scan',
                'Background',
              ].indexed)
                Tab(
                  child: Semantics(
                    container: true,
                    button: true,
                    excludeSemantics: true,
                    label: label,
                    onTap: () => _tabController.animateTo(i),
                    child: Text(label),
                  ),
                ),
            ],
          ),
        ),
        body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.max,
        children: [
          const ScreenVersionLine(),
          Expanded(child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildGeneralTab(),
                  _buildAccountTab(),
                  _buildManualScanTab(),
                  _buildBackgroundScanTab(),
                ],
              )),
        ],
      ),
      ),
    );
  }

  /// F36: General tab for app-wide settings
  Widget _buildGeneralTab() {
    return SelectionArea(child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // F140 (Sprint 54): duplicated near the top so the version is visible
        // without scrolling -- the full About card stays at the bottom of this
        // tab. Neither a human tester nor WinWright/UIA automation could reach
        // the bottom-of-tab About card without scrolling, and no working
        // scroll mechanism was found (see docs/WINWRIGHT_SELECTORS.md).
        FutureBuilder<String>(
          future: AppVersion.get(),
          builder: (context, snapshot) => Text(
            'Version ${snapshot.data ?? '...'}${AppEnvironment.displaySuffix}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ),
        const SizedBox(height: 16),

        // Rules Management section (moved from Account tab)
        Text(
          'Rules Management',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'View and manage safe sender patterns and block rules',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(height: 16),

        OutlinedButton.icon(
          icon: const Icon(Icons.security_outlined),
          label: const Text('Manage Safe Senders'),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SafeSendersManagementScreen(),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.centerLeft,
          ),
        ),
        const SizedBox(height: 8),

        OutlinedButton.icon(
          icon: const Icon(Icons.rule_outlined),
          label: const Text('Manage Rules'),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RulesManagementScreen(),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.centerLeft,
          ),
        ),
        const SizedBox(height: 8),

        // Sprint 37 round 7: Export Settings moved here from Manual Scan
        // tab (Harold's UX feedback 2026-05-04). The CSV export directory
        // is used by Manage Rules + Manage Safe Senders + Manual Scan
        // results -- general-purpose enough to live on the General tab.
        // Positioned just above Import / Export YAML to group all
        // import/export-related controls together.
        _buildCsvExportDirectorySelector(),
        // F206 Part C (Sprint 74): redacted exports, for a file shared outside
        // the team. Applies to every export (results CSV, per-scan exports).
        SwitchListTile(
          key: const Key('export_redacted_toggle'),
          title: const Text('Hide sender details in exports'),
          subtitle: const Text(
              'Exported files show the sender\'s domain only, and leave out '
              'the subject and message ID.'),
          value: _exportRedacted,
          onChanged: (value) async {
            setState(() => _exportRedacted = value);
            await _settingsStore.setExportRedacted(value);
          },
        ),
        const SizedBox(height: 8),
        // R76-4 (Sprint 78, ADR-0047): the dev-only content history switch,
        // count and delete. Builds NOTHING in a prod build.
        const ContentHistoryRow(),

        OutlinedButton.icon(
          icon: const Icon(Icons.swap_vert_outlined),
          label: const Text('Import / Export YAML'),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const YamlImportExportScreen(),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.centerLeft,
          ),
        ),
        // Sprint 37 round 7: Reset Rules to Defaults + Delete All App
        // Data... moved to BOTTOM of the General tab (just above About,
        // see end of this method) per Harold's UX feedback 2026-05-04.
        // Destructive actions belong below regular controls so users do
        // not accidentally tap them while scrolling.

        const SizedBox(height: 24),

        // Scan History section (moved from Account tab)
        Text(
          'Scan History',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Manage scan history retention and view past scan results',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(height: 16),
        _buildRetentionDaysSelector(),
        const SizedBox(height: 8),
        TextButton.icon(
          icon: const Icon(Icons.history, size: 16),
          label: const Text('Go to View Scan History'),
          onPressed: () => _navigateToScanHistory(),
        ),

        const SizedBox(height: 24),

        // Privacy & Logging section (SEC-19, Sprint 33)
        Text(
          'Privacy & Logging',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Control sensitive information in log output',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(height: 8),
        // F67d (Sprint 88): the privacy policy link, the same on all platforms.
        ListTile(
          key: const Key('privacy_policy_link'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.policy_outlined),
          title: const Text('Privacy policy'),
          subtitle: const Text('Opens myemailspamfilter.com in your browser'),
          trailing: const Icon(Icons.open_in_new, size: 18),
          onTap: _openPrivacyPolicy,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Disable detailed auth logging'),
          subtitle: const Text(
            'When on, the app suppresses debug-only authentication log lines '
            '(redacted tokens, account IDs). Errors and warnings are still '
            'logged. Turn off to help diagnose sign-in problems.',
          ),
          value: _disableAuthLogging,
          onChanged: (value) async {
            await _settingsStore.setDisableAuthLogging(value);
            Redact.setAuthLoggingDisabled(value);
            if (mounted) {
              setState(() => _disableAuthLogging = value);
            }
          },
        ),
        const SizedBox(height: 12),
        _buildUnmatchedRetentionSelector(),
        const SizedBox(height: 12),
        // Sprint 85 7.7.1 M4: a failed F354 DEV credential copy leaves Select
        // Account empty; the diagnostic log is opt-in, so say it here. Set only
        // on a Windows DEV build (DevCredentialSeparation.run returns
        // notApplicable everywhere else and leaves lastError null).
        if (DevCredentialSeparation.lastError != null)
          Padding(
            key: const Key('f354_problem'),
            padding: const EdgeInsets.only(bottom: 12),
            child: SelectableText(
              'DEV credential copy at start-up did not finish: '
              '${DevCredentialSeparation.lastError}. Accounts may be missing '
              'until it succeeds; it is tried again at the next start.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
        // F233 (Sprint 72): the diagnostic log controls.
        SwitchListTile(
          key: const Key('diagnostic_log_toggle'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Write a diagnostic log'),
          // F248 (Sprint 76): the text now says what the log records. It used
          // to promise only "why an action on your mailbox failed"; it also
          // records each scan's progress and Gmail sign-in steps now.
          subtitle: const Text(
            'Records each scan\'s progress, Gmail sign-in steps, and why an '
            'action on your mailbox failed, so a problem can be investigated '
            'after the fact. Off by default. No message content or passwords '
            'are recorded, and email addresses are shortened.',
          ),
          value: _diagnosticLogEnabled,
          onChanged: (value) async {
            await _settingsStore.setDiagnosticLogEnabled(value);
            // The logger caches this; without the reset it would keep using
            // the old value for the rest of the session. Uses the real
            // `invalidateCache` rather than the `debug*` test seam -- Phase 7
            // review: `debug*` is this repo's convention for test-only, so
            // production calling it invites a future reader to guard it away.
            DiagnosticLogger.invalidateCache();
            // F248 R-4: the file appears the moment logging is on.
            if (value) {
              await DiagnosticLogger.appEvent('diagnostic logging turned on');
            }
            final bytes = await DiagnosticLogger.totalBytes();
            if (mounted) {
              setState(() {
                _diagnosticLogEnabled = value;
                _diagnosticLogBytes = bytes;
              });
            }
          },
        ),
        if (_diagnosticLogEnabled) ...[
          // F248 R-6 (Sprint 76): say WHERE the log goes. On 2026-10-04 the
          // Fold wrote it one folder deeper than expected and nobody could
          // tell without a test. A FutureBuilder, like the size row below,
          // so it follows an export-folder change without a restart.
          FutureBuilder<String>(
            key: const Key('diagnostic_log_location'),
            future: DiagnosticLogger.resolveLogDir(),
            builder: (context, snapshot) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: SelectableText(
                // Review MEDIUM-3 (Sprint 76): a failing write is said, not
                // hidden behind a confident folder name.
                DiagnosticLogger.lastWriteError != null
                    ? 'Could not write to ${snapshot.data ?? 'the log folder'}: '
                        '${DiagnosticLogger.lastWriteError}'
                    : snapshot.hasError
                        ? 'Writing to: (the folder could not be found)'
                        : snapshot.hasData
                            ? 'Writing to: ${snapshot.data}'
                                '${DiagnosticLogger.lastLockProblem != null ? ' (last line written without the lock: ${DiagnosticLogger.lastLockProblem})' : ''}'
                            : 'Writing to: (finding the folder...)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
          SwitchListTile(
            key: const Key('diagnostic_log_keep_all'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Keep every log file'),
            subtitle: const Text(
              'Keeps one file per day instead of a single rolling file. Uses '
              'more space; delete them below when you no longer need them.',
            ),
            value: _diagnosticLogKeepAll,
            onChanged: (value) async {
              await _settingsStore.setDiagnosticLogKeepAll(value);
              if (mounted) {
                setState(() => _diagnosticLogKeepAll = value);
              }
            },
          ),
          // Harold made deletability a CONDITION of offering retention:
          // "if the user can easily get to them to delete the files". Showing
          // the size next to the action is the honest half -- the user can see
          // what they are carrying before deciding.
          //
          // **FutureBuilder rather than a cached field** (Phase 7 review,
          // Sprint 72). The first version loaded the size once in
          // `_loadSettings` and refreshed it only on the toggle and after a
          // delete. So: open Settings, enable logging, let a background scan
          // fail, come back to the still-mounted tab -- the size reads its
          // pre-failure value, and if that was 0 the **Delete button stays
          // DISABLED**. The user cannot delete logs that demonstrably exist.
          // That is a non-functional control, not cosmetic staleness, which is
          // what lifts it above a nitpick. A FutureBuilder re-reads on every
          // rebuild and cannot drift however the user reaches this row.
          FutureBuilder<int>(
            key: const Key('diagnostic_log_size'),
            future: DiagnosticLogger.totalBytes(),
            initialData: _diagnosticLogBytes,
            builder: (context, snapshot) {
              final bytes = snapshot.data ?? 0;
              return Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        bytes == 0
                            ? 'No diagnostic logs stored.'
                            : 'Diagnostic logs: '
                                '${(bytes / 1024).toStringAsFixed(1)} KB',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('diagnostic_log_delete'),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete logs'),
                      onPressed: bytes == 0
                          ? null
                          : () async {
                              final removed =
                                  await DiagnosticLogger.deleteAll();
                              final now = await DiagnosticLogger.totalBytes();
                              if (!mounted) return;
                              setState(() => _diagnosticLogBytes = now);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(removed == 1
                                      ? 'Deleted 1 diagnostic log file.'
                                      : 'Deleted $removed diagnostic log '
                                          'files.'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pin Google OAuth certificates'),
          // SEC-8b (Sprint 77): describes what `PinnedHttpClient` does on every
          // connection (chain must lead to a Google Trust Services root). It
          // does not cover Custom IMAP certificate trust. Text per platform
          // (F-PRECHECK; ADR-0042 declared difference): only the desktop
          // sign-in, renewal and user-info calls in
          // `gmail_windows_oauth_handler.dart` use `PinnedHttpClient`; Android
          // signs in through google_sign_in / flutter_appauth, which use the
          // system's own certificate checks, so the switch changes nothing
          // there and the text must not claim it does.
          subtitle: Text(SettingsScreen.certificatePinningSubtitle(
              usesNativeSignIn:
                  PlatformCapabilities.current.hasNativeGoogleSignIn)),
          value: _certificatePinningEnabled,
          onChanged: (value) async {
            await _settingsStore.setCertificatePinningEnabled(value);
            CertificatePinner.setEnabled(value);
            if (mounted) {
              setState(() => _certificatePinningEnabled = value);
            }
          },
        ),
        // SEC-11 (Sprint 33): opt-in database encryption (infrastructure only).
        // HIDDEN (Sprint 43, Harold 2026-06-25): the full feature (SEC-11b) is
        // deferred to Post-MVP, and the copy referenced SQLCipher, which the
        // deferred plan has since replaced with SQLite3MultipleCiphers. Hiding
        // the toggle avoids exposing a non-functional experimental control with
        // stale copy. The wiring (_encryptDatabase, the store getter/setter, and
        // DatabaseEncryptionKeyService) is intentionally retained -- flip
        // `visible` back to true (and refresh the copy) when SEC-11b ships.
        Visibility(
          visible: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Encrypt database (experimental)'),
                subtitle: const Text(
                  'When on, a 256-bit encryption key is generated and stored '
                  'in your system keychain for future use. The database driver '
                  'is not yet swapped to an encrypting cipher, so existing data '
                  'stays unencrypted until a future release completes the '
                  'migration. Turn on early to provision the key.',
                ),
                value: _encryptDatabase,
                onChanged: (value) async {
                  await _settingsStore.setEncryptDatabase(value);
                  if (mounted) {
                    setState(() => _encryptDatabase = value);
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Sprint 37 round 7: destructive actions (Reset Rules to Defaults,
        // Delete All App Data) moved to bottom of General tab per Harold's
        // UX feedback 2026-05-04. Originally lived under Rules Management
        // at the top; moving them down avoids accidental taps during
        // scrolling and keeps the irreversible-action pair grouped.
        Text(
          'Danger Zone',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.red.shade700,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Irreversible operations. Each requires explicit confirmation.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          icon: const Icon(Icons.restore),
          label: const Text('Reset Rules to Defaults'),
          onPressed: _resetRulesToDefaults,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.centerLeft,
            foregroundColor: Colors.orange.shade700,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.delete_forever),
          label: const Text('Delete All App Data...'),
          onPressed: _confirmDeleteAllData,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.centerLeft,
            foregroundColor: Colors.red.shade700,
          ),
        ),

        const SizedBox(height: 24),

        // About section (moved from Account tab)
        Text(
          'About',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MyEmailSpamFilter',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // F-VERSION-DERIVE (Sprint 49): runtime version
                          // (pubspec-backed), mirroring the F117 Help-footer
                          // pattern -- never a hardcoded literal.
                          FutureBuilder<String>(
                            future: AppVersion.get(),
                            builder: (context, snapshot) => Text(
                              'Version ${snapshot.data ?? '...'}'
                              '${AppEnvironment.displaySuffix}',
                              style: TextStyle(color: Colors.grey.shade700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ));
  }

  /// Sprint 38 Round 10 (2026-05-18): single-line per-account header card
  /// "Account Settings - <email>" used at the top of the Account, Manual
  /// Scan, and Background tabs. NOT used on the General tab (those
  /// settings are cross-account). Email comes from `_accountEmail` which
  /// is populated once in `_loadSettings` from SecureCredentialsStore.
  Widget _buildAccountHeaderCard() {
    final headerText = _accountEmail.isNotEmpty
        ? 'Account Settings - $_accountEmail'
        : 'Account Settings';
    // F195 (Sprint 67): both colours come from the THEME, not from a
    // hardcoded swatch.
    //
    // This card was `Colors.blue.shade50` -- a fixed near-white -- while its
    // text took its colour from `titleMedium`, which the theme darkens or
    // lightens to suit the mode. In LIGHT mode that pairs dark text on pale
    // blue and measures 18.39:1, comfortably past WCAG AA. In DARK mode the
    // theme supplies light text, which lands on the SAME pale blue and
    // measures **1.14:1** -- against a 4.5:1 requirement. Effectively
    // invisible, which is what Harold reported from his device: "box at the
    // top with email address in it is almost unreadable due to colors".
    //
    // Using the colour scheme's own container/onContainer pair makes the
    // relationship hold in both modes by construction: Material guarantees
    // the pairing, so this cannot drift back when the theme changes.
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.email, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                headerText,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.onSecondaryContainer,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Placeholder shown by ALL THREE account-scoped tabs while no account is
  /// resolved (PR #292 re-review).
  ///
  /// Two lessons baked in:
  /// - It guards every scoped tab, not just Account. The first fix guarded
  ///   only `_buildAccountTab`; the Manual Scan and Background tabs then
  ///   rendered LIVE controls in the unresolved state whose `onChanged`
  ///   callbacks flipped the UI, hit the throwing getter, persisted nothing
  ///   and showed nothing -- "Enable Background Scanning" appearing ON while
  ///   no task was ever scheduled. Guarding only one member of a shared
  ///   abstraction is the Sprint 52 IMP-5 mistake shape.
  /// - It carries its own recovery button. `_accountResolutionAttempted`
  ///   latches after one attempt (cancelled picker, empty account list, or a
  ///   keystore failure), and the tab listener never fires again -- so a
  ///   text-only placeholder saying "select an account" was an instruction
  ///   with no way to follow it. The button clears the latch and re-runs the
  ///   resolver.
  Widget _buildUnresolvedAccountPlaceholder() {
    // Sprint 84: overflow-proof in a short viewport (the EmptyState pattern).
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select an account to view its settings.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.people),
                label: const Text('Choose Account'),
                onPressed: () {
                  _accountResolutionAttempted = false;
                  _resolveAccountForScopedTab();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountTab() {
    // R-10 (PR #292 review): `TabBarView` builds ALL FOUR children eagerly,
    // regardless of which tab is selected -- so this runs while the user is
    // still on the cross-account General tab, before any account is resolved.
    // Touching the throwing `_requireAccountId` getter here crashed the whole screen
    // even when the account tab was never opened.
    if (_resolvedAccountId == null) {
      return _buildUnresolvedAccountPlaceholder();
    }
    return SelectionArea(child: FutureBuilder<Credentials?>(
      future: _credStore.getCredentials(_requireAccountId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return Center(
            child: Text(
              'Failed to load account information',
              style: TextStyle(color: Colors.red.shade700),
            ),
          );
        }

        final credentials = snapshot.data!;
        final email = credentials.email;
        final platform = _requireAccountId.split('-')[0]; // Extract platform from accountId

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Sprint 38 Round 10 (2026-05-18): single-line per-account
            // header card. Mirrors the same card shown on Manual Scan and
            // Background tabs.
            _buildAccountHeaderCard(),
            // F352 (ADR-0052): read-only; the default is set on Select Account.
            if (_defaultAccountId != null &&
                _defaultAccountId == _resolvedAccountId)
              Semantics(
                container: true,
                label: SettingsScreen.defaultAccountLabel,
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Row(
                      children: [
                        Icon(Icons.star,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          SettingsScreen.defaultAccountLabel,
                          key: const Key('settings_default_account_label'),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),

            // Folder configuration section
            Text(
              'Folder Settings',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Configure where emails are moved based on rules and safe senders',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 16),

            // F43: Safe Sender Folder - show current selection
            ListTile(
              leading: const Icon(Icons.folder_special_outlined),
              title: const Text('Safe Sender Folder'),
              subtitle: Text(
                _safeSenderFolder ??
                    '${_safeSenderFolderDefault ?? SettingsStore.defaultSafeSenderFolder} (default)',
                style: TextStyle(color: Colors.green.shade700),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _configureSafeSenderFolder(platform, email),
              contentPadding: EdgeInsets.zero,
            ),

            // F43: Deleted Rule Folder - show current selection
            ListTile(
              leading: const Icon(Icons.folder_delete_outlined),
              title: const Text('Deleted Rule Folder'),
              subtitle: Text(
                _deletedRuleFolder ?? '${_deletedRuleFolderDefault ?? 'Trash'} (default)',
                style: TextStyle(color: Colors.red.shade700),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _configureDeletedRuleFolder(platform, email),
              contentPadding: EdgeInsets.zero,
            ),

          ],
        );
      },
    ));
  }

  Widget _buildManualScanTab() {
    // Account-scoped: every control below persists via the throwing getter, so
    // rendering this tab unresolved produced controls that flipped visually,
    // saved nothing, and reported nothing (PR #292 re-review).
    if (_resolvedAccountId == null) {
      return _buildUnresolvedAccountPlaceholder();
    }
    return SelectionArea(child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Sprint 38 Round 10 (2026-05-18): per-account header so Manual Scan
        // tab clearly shows which account these settings apply to.
        _buildAccountHeaderCard(),
        const SizedBox(height: 16),
        _buildSectionHeader('Scan Mode'),
        _buildScanModeSelector(
          value: _manualScanMode,
          onChanged: (mode) async {
            setState(() => _manualScanMode = mode);
            // [UPDATED] ISSUE #123: Save per-account manual scan mode
            await _settingsStore.setAccountManualScanMode(_requireAccountId, mode);
          },
        ),
        const SizedBox(height: 24),
        // [NEW] ISSUE #153: Scan range (days back / all emails)
        _buildSectionHeader('Scan Range'),
        _buildScanRangeSelector(
          daysBack: _manualDaysBack,
          onChanged: (daysBack) async {
            setState(() => _manualDaysBack = daysBack);
            await _settingsStore.setAccountManualDaysBack(_requireAccountId, daysBack);
          },
        ),
        const SizedBox(height: 24),
        _buildSectionHeader('Default Folders'),
        _buildDefaultFoldersInfoCard(),
        const SizedBox(height: 8),
        _buildFolderSelector(
          folders: _manualScanFolders,
          onChanged: (folders) async {
            setState(() => _manualScanFolders = folders);
            // [UPDATED] ISSUE #123: Save per-account manual scan folders
            await _settingsStore.setAccountManualScanFolders(_requireAccountId, folders);
          },
        ),
        // F44: Go to View Scan History link (matching Background settings style)
        const SizedBox(height: 8),
        TextButton.icon(
          icon: const Icon(Icons.history, size: 16),
          label: const Text('Go to View Scan History'),
          onPressed: () => _navigateToScanHistory(),
        ),
        const SizedBox(height: 24),
        _buildSectionHeader('Confirmation'),
        SwitchListTile(
          title: const Text('Show confirmation dialogs'),
          subtitle: const Text('Prompt before destructive actions'),
          value: _confirmDialogsEnabled,
          onChanged: (value) async {
            setState(() => _confirmDialogsEnabled = value);
            await _settingsStore.setConfirmDialogsEnabled(value);
          },
        ),
        // Sprint 37 round 7: Export Settings moved to General tab (above
        // Import / Export YAML), per Harold's UX feedback 2026-05-04.
        // CSV export dir is now used by Manage Rules + Manage Safe Senders
        // export buttons too, not just Manual Scan results.
        const SizedBox(height: 24),
        _buildSectionHeader('Debug'),
        SwitchListTile(
          title: const Text('Export CSV After Each Scan'),
          subtitle: const Text('Write scan results CSV for debugging'),
          value: _liveScanDebugCsv,
          onChanged: (value) async {
            setState(() => _liveScanDebugCsv = value);
            await _settingsStore.setLiveScanDebugCsv(value);
          },
        ),
      ],
    ));
  }

  Widget _buildCsvExportDirectorySelector() {
    // F206 (Sprint 74) / F282 (Sprint 78): the real default, now the same on
    // every platform (Documents/MyEmailSpamFilter[_Dev]).
    final displayPath =
        _csvExportDirectory ?? ExportDirectories.defaultLabel;

    // F248 R-7 (Sprint 76): "Export folder", not "CSV Export Directory" -- it
    // also decides where YAML exports and the diagnostic log go. And the reset
    // is visible TEXT: as a bare X with only a tooltip it could not be found
    // on a phone (Fold, 2026-10-04: "not seeing a reset option").
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: const Text('Export folder'),
            subtitle: Text(
              displayPath,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              icon: const Icon(Icons.folder_open),
              tooltip: 'Browse for folder',
              onPressed: _selectCsvExportDirectory,
            ),
          ),
          if (_csvExportDirectory != null)
            Padding(
              padding: const EdgeInsets.only(left: 56, bottom: 8),
              child: TextButton.icon(
                key: const Key('export_folder_reset'),
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('Reset to default'),
                onPressed: () async {
                  // Review L-5 (Sprint 76): write FIRST, then rebuild, so the
                  // "Writing to:" line resolves the new folder, not the old.
                  await _settingsStore.setCsvExportDirectory(null);
                  DiagnosticLogger.invalidateCache();
                  if (!mounted) return;
                  setState(() => _csvExportDirectory = null);
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _selectCsvExportDirectory() async {
    try {
      // F384: getDirectoryPath, not pickDirectory, on purpose. With the
      // default AndroidOptions it sends no SAF options, so Android returns a
      // filesystem path (android_file_picker 2.4.1 `FileUtils.kt:110-122`),
      // which the Directory check below and every export writer need;
      // pickDirectory always returns a content:// URI on Android.
      // ignore: deprecated_member_use
      final selectedDirectory = await FilePicker.getDirectoryPath(
        dialogTitle: 'Select export folder',
        initialDirectory: _csvExportDirectory,
      );

      if (selectedDirectory != null) {
        // Validate the directory exists and is writable
        final dir = Directory(selectedDirectory);
        if (!await dir.exists()) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Selected directory does not exist')),
            );
          }
          return;
        }

        setState(() => _csvExportDirectory = selectedDirectory);
        await _settingsStore.setCsvExportDirectory(selectedDirectory);
      }
    } catch (e) {
      _logger.e('Failed to open directory picker', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open directory browser: $e')),
        );
      }
    }
  }

  /// Create, update, or delete the Windows Task Scheduler task for THIS account
  /// (F98 / ADR-0039 -- one task per enabled account).
  /// F161 (Sprint 61): renamed from `_updateWindowsScheduledTask` and rerouted
  /// through the ADR-0042 platform factory -- this call site is now
  /// platform-free. The exists->update/create decision it used to make inline
  /// lives in the Windows adapter; Android registers per-account unique
  /// WorkManager work; unsupported platforms get the explicit no-op scheduler
  /// (isSupported=false), so nothing here silently pretends to schedule.
  Future<void> _updateScheduledScan({required bool enabled}) async {
    try {
      final accountId = _requireAccountId;
      final scheduler = BackgroundScanSchedulerFactory.instance;

      bool success;
      if (enabled) {
        // Sprint 83 7.7.1 (code-reviewer M-1): the shared enabler validates
        // the interval (F264), requests POST_NOTIFICATIONS (F161 R-2) and
        // schedules; the account list's "Turn on" uses the same path. Every
        // result now shows a message: an unsupported platform or an invalid
        // interval used to return here with only a log line.
        final minutes = _backgroundScanFrequency;
        final result = await BackgroundScanEnabler.schedule(
            accountId: accountId,
            minutes: minutes,
            caller: 'settings: background on',
            scheduler: scheduler);
        if (result == BackgroundEnableResult.scheduled) {
          _logger.i('Scheduled background scan updated: '
              '${ScanInterval.label(minutes)} '
              'via ${scheduler.mechanismLabel}');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(result == BackgroundEnableResult.scheduled
                  ? 'Background scan scheduled every '
                      '${ScanInterval.label(minutes)}'
                  : BackgroundScanEnabler.messageFor(result)!)));
        }
        return;
      }
      if (!scheduler.isSupported) {
        _logger.w('Background scheduling unsupported on this platform '
            '(${scheduler.mechanismLabel})');
        return;
      }
      {
        success = await scheduler.cancel(accountId,
            caller: 'settings: background off');
        if (success) {
          _logger.i('Scheduled background scan cancelled for this account');
        }
      }
    } catch (e) {
      _logger.e('Failed to update scheduled background scan', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Failed to update scheduled background scan: $e')),
        );
      }
    }
  }

  /// F217 (Sprint 72): tell Android users the truth about background timing.
  ///
  /// **Why this exists, and why it ships regardless of which remedy is chosen.**
  /// Harold: *"from experience, it is very frustrating to a user that Android
  /// background jobs only run when the app is open and in view. This completely
  /// renders 'background' jobs as useless."* That frustration is made worse by
  /// an app that implies the schedule is reliable when the OS does not
  /// guarantee it.
  ///
  /// **The mechanism is documented, not guessed.** Android's own guidance
  /// (developer.android.com/training/monitoring-device-state/doze-standby)
  /// states that Doze *"doesn't let JobScheduler run"* and that WorkManager
  /// uses JobScheduler internally, so periodic work is deferred to maintenance
  /// windows. This app schedules via `Workmanager().registerPeriodicTask` with
  /// only a `networkType: connected` constraint -- nothing in our own
  /// configuration defers the work, which is what makes the OS the cause.
  ///
  /// **Deliberately does NOT promise a fix.** Whether the app should request a
  /// battery-optimization exemption is an open decision with a Play-policy
  /// dimension; this line is honest under every outcome of that decision, which
  /// is why it lands first.
  ///
  /// ADR-0042: Android-only by nature -- Windows has no Doze equivalent. (Its
  /// former Windows sibling, which said background scans stop while the app
  /// is open, was removed by F243 in Sprint 75: Windows background scans now run with
  /// the app open, and the per-account scan claim decides.)
  Widget _buildAndroidDozeStatusLine() {
    return Padding(
      key: const Key('android_doze_status_line'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: Colors.blueGrey.shade400),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              // F264 Q12 (Sprint 77): ONE note, replacing the F217 "up to
              // about an hour" sentence. 45 minutes is the Product Owner's
              // figure for an idle phone, and it holds even for a shorter
              // interval, so it must not sit beside a second number.
              kAndroidBackgroundNote,
              key: const Key('android_doze_status_text'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundScanTab() {
    // Same guard as the Manual Scan tab: the worst unresolved-state failure
    // lived here -- "Enable Background Scanning" showed ON while persisting
    // nothing and scheduling no task (PR #292 re-review).
    if (_resolvedAccountId == null) {
      return _buildUnresolvedAccountPlaceholder();
    }
    return SelectionArea(child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Sprint 38 Round 10 (2026-05-18): per-account header so Background
        // tab clearly shows which account these settings apply to.
        _buildAccountHeaderCard(),
        const SizedBox(height: 16),
        SwitchListTile(
          title: const Text('Enable Background Scanning'),
          subtitle: const Text('Automatically scan for spam periodically'),
          value: _backgroundScanEnabled,
          onChanged: (value) async {
            setState(() => _backgroundScanEnabled = value);
            await _changeBackgroundSettingExclusive(() async {
              // F98 (ADR-0039): write the PER-ACCOUNT override, not the global
              // flag.
              await _settingsStore
                  .setAccountBackgroundEnabled(_requireAccountId, value);
              // F161 (Sprint 61, found live on-device): this call was still
              // gated behind a Windows-only check AFTER the factory reroute,
              // so on Android the setting persisted but no work was ever
              // scheduled -- the setting LIED, exactly the ADR-0042 failure
              // shape (a platform-local gate starving shared behavior). The
              // factory + isSupported now own the platform decision; the call
              // site is unconditional.
              await _updateScheduledScan(enabled: value);
            });
          },
        ),
        // F264 R-11 (Sprint 77) / F281 (Sprint 78, Harold): "Scan every" sits
        // right under the enable switch, on BOTH platforms (one control, same
        // UI), and is shown ONLY while this account's background scanning is
        // on -- this reverses F264's "shown even when off". It is the complete
        // rule on Android too: the new-mail switch scans nothing for an
        // account whose background scanning is off (the worker's
        // `backgroundEnabled` check in `executeScan`,
        // `android_background_scan_worker.dart`), so it needs no rule
        // of its own. Hiding never changes the saved value (plan F2 = 1); it
        // shows again when background scanning is turned back on. A change
        // saves the PER-ACCOUNT override (F98, ADR-0039) and reschedules
        // through the platform factory.
        if (_backgroundScanEnabled)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ScanIntervalControl(
              initialMinutes: _backgroundScanFrequency,
              onCommit: (minutes) async {
                setState(() => _backgroundScanFrequency = minutes);
                await _changeBackgroundSettingExclusive(() async {
                  await _settingsStore.setAccountBackgroundFrequency(
                      _requireAccountId, minutes);
                  if (_backgroundScanEnabled) {
                    await _updateScheduledScan(enabled: true);
                  }
                });
              },
            ),
          ),
        // F322 (Sprint 83): which completed scans notify. App-wide, so it is
        // shown regardless of this account's background switch (the new-mail
        // trigger scans too). Same text on every platform; Android 8.0+ opens
        // Android's own notification settings instead (ADR-0049 exception).
        const ScanNotificationsRow(),
        // F253 + F264: event-driven scans from mail-app notifications, per
        // ACCOUNT. NOT gated on this account's background switch (review M-1,
        // Sprint 76). Android only; HIDDEN on Windows (Q10 = 1, ADR-0044's
        // declared exception: Windows has no mail-app notification to listen
        // to).
        if (PlatformCapabilities.current.hasNewMailNotificationTrigger)
          NewMailTriggerRow(
            key: ValueKey('new_mail_trigger_${_requireAccountId}'),
            accountId: _requireAccountId,
            platformId: _accountPlatformId,
          ),
        // F252 (Sprint 76): Battery > Unrestricted. Shown whenever background
        // scanning is on.
        if (PlatformCapabilities.current.hasBatteryOptimizationSetting &&
            _backgroundScanEnabled)
          const BatteryOptimizationRow(),
        // F217 (Sprint 72) / F264 Q12: the ONE Android timing note.
        if (PlatformCapabilities.current.hasBatteryOptimizationSetting &&
            _backgroundScanEnabled)
          _buildAndroidDozeStatusLine(),
        // F67c R-7 (Sprint 88): iOS only (declared exception). Shown whether
        // or not the switch is on: with Background App Refresh off, turning
        // the switch on would schedule scans iOS never starts. The row draws
        // nothing unless the status is off or not allowed.
        if (PlatformCapabilities.current.hasBackgroundRefreshSetting)
          const BackgroundRefreshWarningRow(),
        const Divider(),
        // [UPDATED] FB-4: Test section
        _buildSectionHeader('Test'),
        _buildTestBackgroundScanButton(),
        const SizedBox(height: 24),
        // [UPDATED] ISSUE #221: Scan Mode moved above Scan Range and Default Folders
        // to match Manual Scan tab section order
        _buildSectionHeader('Scan Mode'),
        _buildScanModeSelector(
          value: _backgroundScanMode,
          onChanged: (mode) async {
            setState(() => _backgroundScanMode = mode);
            // [UPDATED] ISSUE #123: Save per-account background scan mode
            await _settingsStore.setAccountBackgroundScanMode(_requireAccountId, mode);
          },
        ),
        const SizedBox(height: 24),
        // [NEW] ISSUE #153: Scan range (days back / all emails)
        _buildSectionHeader('Scan Range'),
        _buildScanRangeSelector(
          daysBack: _backgroundDaysBack,
          onChanged: (daysBack) async {
            setState(() => _backgroundDaysBack = daysBack);
            await _settingsStore.setAccountBackgroundDaysBack(_requireAccountId, daysBack);
          },
        ),
        const SizedBox(height: 24),
        _buildSectionHeader('Default Folders'),
        _buildDefaultFoldersInfoCard(),
        const SizedBox(height: 8),
        _buildFolderSelector(
          folders: _backgroundScanFolders,
          // F168: background scans are unattended -- a wrong scope here can go
          // unnoticed indefinitely, which is why the warning is enabled on
          // this selector and not on the manual one (a manual scan shows its
          // folder list in the results header immediately).
          warnIfInboxMissing: true,
          onChanged: (folders) async {
            setState(() => _backgroundScanFolders = folders);
            // [UPDATED] ISSUE #123: Save per-account background scan folders
            await _settingsStore.setAccountBackgroundScanFolders(_requireAccountId, folders);
          },
        ),
        const SizedBox(height: 24),
        _buildSectionHeader('Debug'),
        SwitchListTile(
          title: const Text('Export CSV After Each Scan'),
          subtitle: const Text('Write scan results CSV for debugging'),
          value: _backgroundScanDebugCsv,
          onChanged: (value) async {
            setState(() => _backgroundScanDebugCsv = value);
            await _settingsStore.setBackgroundScanDebugCsv(value);
          },
        ),
      ],
    ));
  }

  /// [NEW] ISSUE #159: Test Background Scan button
  /// Triggers a one-time background scan and directs user to View Scan History
  Widget _buildTestBackgroundScanButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          icon: _isTestingScan
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.play_circle_outline),
          label: Text(_isTestingScan ? 'Running...' : 'Test Background Scan'),
          onPressed: _isTestingScan ? null : _runTestBackgroundScan,
        ),
        const SizedBox(height: 8),
        Text(
          'When the background scan is complete, the log can be found in '
          'Manual Scan > View Scan History.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          icon: const Icon(Icons.history, size: 16),
          label: const Text('Go to View Scan History'),
          onPressed: () => _navigateToScanHistory(),
        ),
      ],
    );
  }

  /// Execute a one-time background scan for testing
  /// F161 R-2: request POST_NOTIFICATIONS on Android 13+ when the user
  /// engages background scanning -- the feature whose completion notification
  /// needs it. Contextual by design (best practice AND the F144-corrected
  /// premise: never prompt for a permission with no call site behind it).
  /// Best-effort: a denied permission degrades to no notification; the scan
  /// and its persistence are unaffected.
  Future<void> _requestNotificationPermissionIfNeeded() =>
      BackgroundScanEnabler.requestNotificationPermissionIfNeeded();

  Future<void> _runTestBackgroundScan() async {
    setState(() => _isTestingScan = true);

    try {
      final mechanism = PlatformCapabilities.current.backgroundScanMechanism;
      if (mechanism == BackgroundScanMechanism.taskScheduler) {
        // F98 (ADR-0039): scope the Test scan to THIS account (the Background
        // tab is account-specific). Without accountId it fell through to the
        // legacy all-accounts path and scanned every account + wrote the shared
        // log. isTest still bypasses the enable check so a disabled-but-current
        // account can be tested.
        final success = await BackgroundScanWindowsWorker.executeBackgroundScan(
          isTest: true,
          accountId: _requireAccountId,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success
                  ? 'Background scan completed. Check View Scan History for results.'
                  : 'Background scan failed. Check View Scan History for details.'),
              backgroundColor: success ? Colors.green : Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else if (mechanism == BackgroundScanMechanism.workManager) {
        // F161: Android test path -- runs the WorkManager pipeline once,
        // immediately, through the same dispatcher a scheduled run uses, so
        // it genuinely tests the scheduled path rather than a lookalike.
        await _requestNotificationPermissionIfNeeded();
        final scheduler = BackgroundScanSchedulerFactory.instance;
        final queued = scheduler is AndroidSchedulerAdapter
            ? await scheduler.runTestScan(_requireAccountId)
            : false;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(queued
                  ? 'Test scan queued. A notification will appear when it '
                      'completes; results land in View Scan History.'
                  : 'Failed to queue the test scan.'),
              backgroundColor: queued ? Colors.green : Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else if (mechanism == BackgroundScanMechanism.bgAppRefresh) {
        // F67c (Sprint 88): iOS cannot start its background task on demand,
        // so, as on Windows, the test runs the worker's scan path inside the
        // app, with the same time limit a background run has.
        await _requestNotificationPermissionIfNeeded();
        final outcome = await iosRunTestScan(_requireAccountId);
        final String text;
        final bool good;
        if (outcome.timeLimited) {
          text = 'Test scan stopped at the background time limit after '
              '${outcome.scanProvider.processedCount} emails. Results are in '
              'View Scan History.';
          good = true;
        } else if (outcome.skipped) {
          text = 'Test scan did not run: ${outcome.skippedReason}';
          good = false;
        } else {
          text = 'Test scan complete: ${outcome.emailsProcessed} emails. '
              'Results are in View Scan History.';
          good = true;
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(text),
              backgroundColor: good ? Colors.green : Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Test background scan is not supported on this platform.'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Background scan error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTestingScan = false);
      }
    }
  }

  /// [NEW] FB-2: Retention days selector with text field and quick-select chips
  /// SEC-14 (Sprint 33): selector for unmatched-email retention.
  ///
  /// Keeps the list of quick options narrow (0 = Forever, 7, 30, 90, 365 days)
  /// since this setting is rarely tuned. Body-preview truncation is applied
  /// at insert time regardless of this setting.
  Widget _buildUnmatchedRetentionSelector() {
    const options = <int>[0, 7, 30, 90, 365];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Unmatched Emails Retention',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'How long to keep emails that did not match any rule. Older entries '
          'are deleted automatically on app startup and after each scan. '
          'Body previews are always stored truncated to $kBodyPreviewMaxLength characters.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: options.map((days) {
            final label = days == 0
                ? 'Forever'
                : (days >= 365 ? '1 year' : '$days days');
            return ChoiceChip(
              label: Text(label, style: const TextStyle(fontSize: 12)),
              selected: _unmatchedRetentionDays == days,
              onSelected: (selected) async {
                if (!selected) return;
                await _settingsStore.setUnmatchedRetentionDays(days);
                if (mounted) {
                  setState(() => _unmatchedRetentionDays = days);
                }
              },
              visualDensity: VisualDensity.compact,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRetentionDaysSelector() {
    const quickOptions = [7, 14, 30, 90, 365];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const Icon(Icons.timelapse),
          title: const Text('Keep Scan History for'),
          subtitle: Row(
            children: [
              SizedBox(
                width: 80,
                child: TextField(
                  controller: _retentionDaysController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => _updateRetentionDays(value, showError: false),
                  onSubmitted: (value) => _updateRetentionDays(value),
                ),
              ),
              const SizedBox(width: 4),
              const Text('days'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
          child: Wrap(
            spacing: 8,
            children: quickOptions.map((days) {
              final label = days >= 365 ? '1 year' : '$days days';
              return ChoiceChip(
                label: Text(label, style: const TextStyle(fontSize: 12)),
                selected: _scanHistoryRetentionDays == days,
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _scanHistoryRetentionDays = days;
                      _retentionDaysController.text = days.toString();
                    });
                    _settingsStore.setScanHistoryRetentionDays(days);
                  }
                },
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  /// Parse and save custom retention days from text input.
  /// [showError] controls whether invalid input shows a snackbar (false during typing).
  void _updateRetentionDays(String value, {bool showError = true}) {
    final days = int.tryParse(value);
    if (days != null && days >= 1 && days <= 999) {
      setState(() => _scanHistoryRetentionDays = days);
      _settingsStore.setScanHistoryRetentionDays(days);
    } else if (showError) {
      // Reset to current value if invalid (only on explicit submit)
      _retentionDaysController.text = _scanHistoryRetentionDays.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a number between 1 and 999'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// S38-CI-2: Info card shown directly below the "Default Folders" section
  /// header on both the Manual Scan and Background tabs. Shared so the two
  /// call sites do not diverge.
  Widget _buildDefaultFoldersInfoCard() {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.blue.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Default folders are account-specific. Select an account first, '
                'then configure in Account Details > Folders.',
                style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanModeSelector({
    required ScanMode value,
    required Future<void> Function(ScanMode) onChanged,
  }) {
    // [UPDATED] ISSUE #123+#124: New scan mode UI with checkboxes
    // Scan mode mapping:
    // - readonly: neither safe senders nor rules
    // - testAll: safe senders only
    // - rulesOnly (legacy DB string 'testLimit' -- F181 keep in settings_store)
    // - fullScan: both safe senders and rules
    final bool isReadOnly = value == ScanMode.readOnly;
    final bool processSafeSenders = value == ScanMode.safeSendersOnly || value == ScanMode.safeSendersAndRules;
    final bool processRules = value == ScanMode.rulesOnly || value == ScanMode.safeSendersAndRules;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Scan Mode',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            
            // Read-Only Mode Toggle
            SwitchListTile(
              title: const Text('Read-Only Mode'),
              subtitle: const Text(
                'NO changes to emails, but rules can be added/changed',
              ),
              value: isReadOnly,
              onChanged: (enabled) async {
                if (enabled) {
                  // Switch to read-only mode
                  await onChanged(ScanMode.readOnly);
                } else {
                  // Switch to testAll (safe senders only) as default when disabling read-only
                  await onChanged(ScanMode.safeSendersOnly);
                }
              },
            ),
            
            const Divider(),
            
            // Process Safe Senders Checkbox (disabled if Read-Only)
            CheckboxListTile(
              title: const Text('Process Safe Senders'),
              subtitle: const Text(
                'Move safe sender emails to configured folder',
              ),
              value: processSafeSenders && !isReadOnly,
              onChanged: isReadOnly ? null : (enabled) async {
                if (enabled == true) {
                  // [UPDATED] ISSUE #123+#124: Enable safe senders
                  if (processRules) {
                    await onChanged(ScanMode.safeSendersAndRules); // Both enabled
                  } else {
                    await onChanged(ScanMode.safeSendersOnly); // Safe senders only
                  }
                } else {
                  // [FIXED] ISSUE #123+#124: Disable safe senders - rules-only mode
                  if (processRules) {
                    await onChanged(ScanMode.rulesOnly); // Rules only, no safe senders
                  } else {
                    await onChanged(ScanMode.readOnly); // Neither
                  }
                }
              },
            ),
            
            // Process Rules Checkbox (disabled if Read-Only)
            CheckboxListTile(
              title: const Text('Process all other Rules'),
              subtitle: const Text(
                'Delete/move emails, mark as read, add tags for matched rules',
              ),
              value: processRules && !isReadOnly,
              onChanged: isReadOnly ? null : (enabled) async {
                if (enabled == true) {
                  // [UPDATED] ISSUE #123+#124: Enable rules
                  if (processSafeSenders) {
                    await onChanged(ScanMode.safeSendersAndRules); // Both enabled
                  } else {
                    await onChanged(ScanMode.rulesOnly); // Rules only
                  }
                } else {
                  // [UPDATED] ISSUE #123+#124: Disable rules
                  if (processSafeSenders) {
                    await onChanged(ScanMode.safeSendersOnly); // Safe senders only
                  } else {
                    await onChanged(ScanMode.readOnly); // Neither
                  }
                }
              },
            ),
            
            const SizedBox(height: 8),
            
            // Current mode indicator
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    isReadOnly ? Icons.visibility : Icons.play_arrow,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isReadOnly
                        ? 'Read-Only: No changes will be made'
                        : processSafeSenders && processRules
                          ? 'Active: Processing safe senders and rules'
                          : processSafeSenders
                            ? 'Active: Processing safe senders only'
                            : processRules
                              ? 'Active: Processing rules only'
                              : 'Inactive: No processing enabled',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildFolderSelector({
    required List<String> folders,
    required Future<void> Function(List<String>) onChanged,
    bool warnIfInboxMissing = false,
  }) {
    // [UPDATED] ISSUE #123+#124: Show "Select Folders" button to open folder selection dialog
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: const Text('Selected Folders'),
            subtitle: Text(
              folders.isEmpty
                ? 'No folders selected (defaults will be used)'
                : folders.join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: FilledButton.icon(
              onPressed: () => _openFolderSelection(folders, onChanged),
              icon: const Icon(Icons.create_new_folder),
              label: const Text('Select Folders'),
            ),
          ),
          // F168 (Sprint 61, Harold's production finding): a background scope
          // that omits the Inbox is indistinguishable from "no spam found" --
          // the scan reports Found 0 and looks healthy while spam accumulates
          // in the Inbox it never looked at. Warn, do not prohibit: a
          // deliberate Bulk-only scope stays valid.
          if (warnIfInboxMissing && !SettingsScreen.scopeCoversInbox(folders))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 20, color: Colors.orange.shade800),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'The Inbox is not in this scope, so background scans will '
                      'not check it. Spam arriving in the Inbox will be left '
                      'alone and the scan will still report success.',
                      style: TextStyle(
                          fontSize: 12, color: Colors.orange.shade900),
                    ),
                  ),
                ],
              ),
            ),
          if (folders.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: folders.map((folder) => Chip(
                  label: Text(folder, style: const TextStyle(fontSize: 12)),
                  deleteIcon: const Icon(Icons.close, size: 16),
                  onDeleted: () {
                    final newFolders = List<String>.from(folders)..remove(folder);
                    onChanged(newFolders);
                  },
                )).toList(),
              ),
            ),
        ],
      ),
    );
  }

  /// PR #490 7.7.1 (code-reviewer finding 6): a Background-tab change (its
  /// stored value AND the reschedule) runs under the same lock as the Windows
  /// start-up reconciliation, which since Sprint 80 (Harold Q4 = 2) runs after
  /// the window appears. Before, only the reschedule took the lock, so the
  /// reconciliation's interval conversion could write its value back over a
  /// change made in its first seconds. The lock is in-process Dart (no
  /// platform call) and re-entrant, so the nested schedule inside is safe; on
  /// Android nothing else holds it and it adds no wait.
  Future<void> _changeBackgroundSettingExclusive(
          Future<void> Function() change) =>
      WindowsTaskSchedulerService.runExclusive(change);

  /// Reset rules and safe senders to bundled defaults
  Future<void> _resetRulesToDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset to Defaults'),
        content: const Text(
          'This will replace all current rules and safe senders '
          'with the bundled defaults. This cannot be undone.\n\n'
          'Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.orange.shade700),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    // F298 (PR #490 7.7.1): read before the next await.
    final provider = Provider.of<RuleSetProvider>(context, listen: false);

    try {
      final dbHelper = DatabaseHelper();
      final service = DefaultRuleSetService(dbHelper);
      final result = await service.resetToDefaults();
      // F298: the reset replaces both tables outside RuleSetProvider; without
      // a reload the old rules stay in use until a restart.
      final reloadNote = await reloadRulesAfterWrite(provider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Reset complete: ${result.rules} rules, ${result.safeSenders} '
              'safe senders restored$reloadNote',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reset failed: $e')),
        );
      }
    }
  }

  /// F66 (Sprint 33): two-step confirmation for full-app data wipe.
  Future<void> _confirmDeleteAllData() async {
    // First confirmation: explain what will be deleted.
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All App Data'),
        content: const Text(
          'This will permanently delete:\n\n'
          '- All accounts and credentials\n'
          '- All scan history and unmatched emails\n'
          '- All rules and safe senders (including your customizations)\n'
          '- All app and per-account settings\n\n'
          'The app will return to a fresh-install state. This cannot be '
          'undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;

    // Second confirmation: require an explicit Yes to the final action.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you absolutely sure?'),
        content: const Text(
          'This is your last chance to cancel. All app data will be erased.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final service = DataDeletionService();
      await service.wipeAllData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'All app data deleted. Please restart the app to complete '
              'the reset.',
            ),
            duration: Duration(seconds: 8),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  /// F67d (Sprint 88): open the privacy policy in the system browser. A
  /// launch that fails or throws is SHOWN, with the address, so the user can
  /// still reach the policy (the same degradation as Help's links).
  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(SettingsScreen.privacyPolicyUrl);
    var launched = false;
    try {
      final launch = SettingsScreen.debugLaunchUrl;
      launched = launch != null
          ? await launch(uri)
          : await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      _logger.w('Privacy policy link did not open: $e');
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: SelectableText('Could not open the browser. The privacy '
            'policy is at ${SettingsScreen.privacyPolicyUrl}'),
      ));
    }
  }

  /// Navigate to Scan History, pre-filtered to this account when one is
  /// resolved and cross-account otherwise.
  ///
  /// NULL-SAFE deliberately (PR #292 re-review): this is wired to in-body
  /// buttons on the General tab -- the tab a user account-lessly opening
  /// Settings LANDS on -- and it used to dereference the throwing getter
  /// there. Tapping it threw `StateError` inside an unawaited future: no
  /// SnackBar, no navigation, a silent dead button (the MV-1 class). Scan
  /// History is genuinely cross-account (it shows every account's scans), so
  /// the right degradation is to open it unfiltered, exactly what the AppBar
  /// builder's default does.
  Future<void> _navigateToScanHistory() async {
    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScanHistoryScreen(
          preSelectedAccountId: _resolvedAccountId,
        ),
      ),
    );
  }

  /// [NEW] ISSUE #123+#124: Open folder selection screen
  Future<void> _openFolderSelection(
    List<String> currentFolders,
    Future<void> Function(List<String>) onChanged,
  ) async {
    // [FIX] ISSUE #123+#124: Get platformId from credentials store
    // accountId in Settings is just the email address, not platform-email format
    final credStore = SecureCredentialsStore();
    final platformId = await credStore.getPlatformId(_requireAccountId);
    
    if (platformId == null || platformId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not determine email platform')),
        );
      }
      return;
    }

    // [UPDATED] ISSUE #123+#124: Pass current folders as initial selection
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FolderSelectionScreen(
          platformId: platformId,
          accountId: _requireAccountId,
          accountEmail: _requireAccountId, // accountId IS the email
          initialSelectedFolders: currentFolders, // Pre-populate with saved folders
          onFoldersSelected: (selectedFolders) async {
            await onChanged(selectedFolders);
            setState(() {
              // Update will happen via onChanged callback
            });
          },
        ),
      ),
    );
  }

  /// [NEW] ISSUE #153: Build scan range selector (days back / all emails)
  Widget _buildScanRangeSelector({
    required int daysBack,
    required Future<void> Function(int) onChanged,
  }) {
    final bool scanAll = daysBack == 0;
    // Use a local slider value that is independent of the "scan all" toggle
    // When scanAll is true, show 7 as the visual slider default
    final int sliderValue = scanAll ? 7 : daysBack;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Scan Range',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              title: const Text('Scan all emails'),
              subtitle: const Text('No date filter - scans entire mailbox'),
              value: scanAll,
              onChanged: (value) async {
                if (value == true) {
                  await onChanged(0); // 0 = all emails
                } else {
                  await onChanged(7); // Default to 7 days when unchecking
                }
              },
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            Slider(
              value: sliderValue.toDouble().clamp(1, 90),
              min: 1,
              max: 90,
              divisions: 89,
              label: '$sliderValue day${sliderValue == 1 ? "" : "s"}',
              onChanged: (value) async {
                // Moving the slider unchecks "Scan all emails"
                await onChanged(value.round());
              },
            ),
            Center(
              child: Text(
                scanAll
                  ? 'Slider value overridden by "Scan all emails"'
                  : 'Scan last $sliderValue day${sliderValue == 1 ? "" : "s"}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scanAll
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    scanAll ? Icons.all_inbox : Icons.date_range,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      scanAll
                        ? 'Will scan all emails in selected folders'
                        : 'Will scan emails from the last $sliderValue day${sliderValue == 1 ? "" : "s"}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Configure safe sender folder for account using email folder picker
  /// [UPDATED] Sprint 14: Use FolderSelectionScreen instead of Windows file picker
  Future<void> _configureSafeSenderFolder(String platform, String email) async {
    // Get current setting
    final currentFolder = await _settingsStore.getAccountSafeSenderFolder(_requireAccountId);

    // [FIX] Sprint 14: Get platformId from credentials store
    final credStore = SecureCredentialsStore();
    final platformId = await credStore.getPlatformId(_requireAccountId);

    if (platformId == null || platformId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not determine email platform')),
        );
      }
      return;
    }

    // [UPDATED] Sprint 14: Use FolderSelectionScreen with singleSelect mode
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FolderSelectionScreen(
          platformId: platformId,
          accountId: _requireAccountId,
          accountEmail: _requireAccountId,
          initialSelectedFolders: currentFolder != null ? [currentFolder] : null,
          singleSelect: true,
          title: 'Select Safe Sender Folder',
          buttonLabel: 'Select Folder',
          onFoldersSelected: (selectedFolders) async {
            if (selectedFolders.isNotEmpty) {
              final folderName = selectedFolders.first;
              try {
                await _settingsStore.setAccountSafeSenderFolder(
                  _requireAccountId,
                  folderName,
                );

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Safe sender emails will be moved to: $folderName'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }

                _logger.i('Set safe sender folder for ${Redact.email(email)} to: $folderName');
                setState(() {
                  _safeSenderFolder = folderName;
                });
              } catch (e) {
                _logger.e('Failed to set safe sender folder: $e');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to save setting: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            }
          },
        ),
      ),
    );
  }

  /// Configure deleted rule folder for account using email folder picker
  /// [UPDATED] Sprint 14: Use FolderSelectionScreen instead of Windows file picker
  Future<void> _configureDeletedRuleFolder(String platform, String email) async {
    // Get current setting
    final currentFolder = await _settingsStore.getAccountDeletedRuleFolder(_requireAccountId);

    // [FIX] Sprint 14: Get platformId from credentials store
    final credStore = SecureCredentialsStore();
    final platformId = await credStore.getPlatformId(_requireAccountId);

    if (platformId == null || platformId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not determine email platform')),
        );
      }
      return;
    }

    // [UPDATED] Sprint 14: Use FolderSelectionScreen with singleSelect mode
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FolderSelectionScreen(
          platformId: platformId,
          accountId: _requireAccountId,
          accountEmail: _requireAccountId,
          initialSelectedFolders: currentFolder != null ? [currentFolder] : null,
          singleSelect: true,
          title: 'Select Deleted Rule Folder',
          buttonLabel: 'Select Folder',
          onFoldersSelected: (selectedFolders) async {
            if (selectedFolders.isNotEmpty) {
              final folderName = selectedFolders.first;
              try {
                await _settingsStore.setAccountDeletedRuleFolder(
                  _requireAccountId,
                  folderName,
                );

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Deleted emails will be moved to: $folderName'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }

                _logger.i('Set deleted rule folder for ${Redact.email(email)} to: $folderName');
                setState(() {
                  _deletedRuleFolder = folderName;
                });
              } catch (e) {
                _logger.e('Failed to set deleted rule folder: $e');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to save setting: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            }
          },
        ),
      ),
    );
  }
}