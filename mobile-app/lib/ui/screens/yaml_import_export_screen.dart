/// YAML Import/Export screen for rules and safe senders
///
/// [ISSUE #179] Sprint 19: Provides UI for exporting rules/safe senders
/// to YAML files and importing them back from YAML files.
///
/// Features:
/// - Export rules to user-selected file location
/// - Export safe senders to user-selected file location
/// - Import rules from user-selected YAML file (Merge by default, or Replace)
/// - Import safe senders from user-selected YAML file (Merge by default, or Replace)
/// - Validation and error reporting for malformed YAML
/// - Confirmation dialog (Merge or Replace) before any import changes data
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:provider/provider.dart';
import '../../adapters/storage/app_paths.dart';
import '../../core/platform/platform_capabilities.dart';
import '../../adapters/storage/local_rule_store.dart';
import '../../core/models/rule_set.dart';
import '../../core/models/safe_sender_list.dart';
import '../../core/providers/rule_set_provider.dart';
import '../../core/services/app_version.dart';
import '../../core/services/export_directories.dart';
import '../../core/services/yaml_import_merge.dart';
import '../../core/services/yaml_service.dart';
import '../../core/storage/database_helper.dart';
import '../../core/storage/rule_database_store.dart';
import '../widgets/app_bar_with_exit.dart';
import 'help_screen.dart';
import '../widgets/standard_app_bar_actions.dart';
import '../widgets/screen_version_line.dart'; // F229 (Sprint 73)
import '../widgets/system_inset_wrapper.dart'; // F209 (Sprint 69)

/// The plugin's save dialog: [FilePicker.saveFile] in production, a fake in
/// tests (`FilePicker` is a final class of static methods since 11.0.0).
typedef SaveFileDialog = Future<Uri?> Function({
  required String fileName,
  required Uint8List bytes,
  String? dialogTitle,
  String? initialDirectory,
  DarwinOptions darwinOptions,
  WindowsOptions windowsOptions,
  LinuxOptions linuxOptions,
});

Future<Uri?> _pluginSaveFile({
  required String fileName,
  required Uint8List bytes,
  String? dialogTitle,
  String? initialDirectory,
  DarwinOptions darwinOptions = const DarwinOptions(),
  WindowsOptions windowsOptions = const WindowsOptions(),
  LinuxOptions linuxOptions = const LinuxOptions(),
}) =>
    FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/yaml',
      dialogTitle: dialogTitle,
      initialDirectory: initialDirectory,
      darwinOptions: darwinOptions,
      windowsOptions: windowsOptions,
      linuxOptions: linuxOptions,
    );

/// The YAML extensions the save dialog offers (Windows, macOS, Linux; the
/// Android and iOS sheets take the typed name).
const List<String> yamlSaveExtensions = ['yaml', 'yml'];

/// Sprint 74 MV (Harold Q5) / Sprint 88 F384: save an exported YAML file.
///
/// Since `file_picker` 12.0.0, `saveFile` REQUIRES the bytes on every platform
/// and writes the file itself, returning its location as a [Uri]
/// (`windows_file_picker` 2.2.0 `file_picker_windows.dart:293-296`). Before
/// the upgrade (8.3.7) the desktop dialog returned a path and the app wrote
/// the file with a timestamped `Archive/` backup of a replaced file; that
/// backup is not possible now (the plugin replaces the file before the app
/// sees the path) -- register q42. The Windows dialog still asks before
/// replacing a file. ONE path on every platform; the exported TEXT is
/// identical ([YamlService.renderRules] / [YamlService.renderSafeSenders]).
///
/// [initialDirectory] (Sprint 75, Harold Q5): where the dialog opens -- the
/// export folder, from [ExportDirectories.saveDialogStart] (a path on Windows,
/// a document URI on Android). Null keeps the dialog's own last folder.
///
/// Returns where the file was saved, for the status line (a file path for a
/// `file:` URI, else the URI text), or null when the user cancelled.
@visibleForTesting
Future<String?> saveYamlExport({
  SaveFileDialog save = _pluginSaveFile,
  required String dialogTitle,
  required String fileName,
  required String yaml,
  String? initialDirectory,
}) async {
  final saved = await save(
    fileName: fileName,
    bytes: utf8.encode(yaml),
    dialogTitle: dialogTitle,
    initialDirectory: initialDirectory,
    darwinOptions: const DarwinOptions(saveExtensions: yamlSaveExtensions),
    windowsOptions: const WindowsOptions(saveExtensions: yamlSaveExtensions),
    linuxOptions: const LinuxOptions(saveExtensions: yamlSaveExtensions),
  );
  if (saved == null) return null;
  return saved.isScheme('file') ? saved.toFilePath() : saved.toString();
}

/// F297 (Sprint 79, #488): commit an imported rules file -- replace the rules
/// in the database, write the YAML copy, then reload the in-memory set.
///
/// Before F297 the import stopped after the two writes. [RuleSetProvider]
/// still held the pre-import rules, so Review No Rule Items (which checks
/// items against it) and the next manual scan ignored the import until the
/// app restarted. The provider is a required argument so the screen cannot
/// commit without reloading.
///
/// Returns false when the reload failed (see
/// [RuleSetProvider.reloadFromDatabase]); the import is saved either way.
///
/// Sprint 79 7.7.1 M-2: the reload runs right after the database write and
/// BEFORE the YAML copy, so the rules in use always match the database. A
/// failed YAML copy (disk full, file locked) throws [YamlCopyNotWrittenException],
/// which says the import itself succeeded -- before, it read "Import failed"
/// while the database already held the new rules and memory the old ones.
@visibleForTesting
Future<bool> commitRulesImport({
  required RuleSet rules,
  required RuleDatabaseStore dbStore,
  required Future<void> Function(RuleSet rules) writeYaml,
  required RuleSetProvider provider,
}) async {
  await dbStore.saveRules(rules);
  final reloaded = await provider.reloadFromDatabase();
  await _writeYamlCopy(() => writeYaml(rules), reloaded: reloaded);
  return reloaded;
}

/// Sprint 79 7.7.1 M-2: the import reached the database, but the YAML copy
/// beside it could not be written. [reloaded] says whether the rules in use
/// picked the import up, so the message never claims more than happened.
///
/// PR #490 7.7.1: [summary] is a Merge's result line ("Merged rules: 3 added,
/// ..."), so the counts reach the user on this path too.
class YamlCopyNotWrittenException implements Exception {
  YamlCopyNotWrittenException(this.cause,
      {required this.reloaded, this.summary = ''});
  final Object cause;
  final bool reloaded;
  final String summary;
  @override
  String toString() {
    final message = reloaded
        ? 'Imported into the app, but the YAML backup copy could not be '
            'written: $cause'
        : 'Imported into the database, but it could not be loaded (restart '
            'the app to use it) and the YAML backup copy could not be '
            'written: $cause';
    return summary.isEmpty ? message : '$summary $message';
  }
}

/// [write] includes reading the set it writes (a Merge reads the FULL stored
/// set), so a failed read is reported as a YAML copy problem: the import
/// itself has already succeeded.
Future<void> _writeYamlCopy(Future<void> Function() write,
    {required bool reloaded, String summary = ''}) async {
  try {
    await write();
  } catch (e) {
    throw YamlCopyNotWrittenException(e, reloaded: reloaded, summary: summary);
  }
}

/// PR #490 7.7.1: a Merge stopped part-way still stored what it added before
/// the failure, so the rules in use are reloaded before the error goes on.
Future<ImportMergeResult> _mergeThenReloadOnFailure(
    Future<ImportMergeResult> Function() merge,
    RuleSetProvider provider) async {
  try {
    return await merge();
  } on ImportMergeInterruptedException catch (e, st) {
    final reloaded = await provider.reloadFromDatabase();
    Error.throwWithStackTrace(e.withReload(reloaded), st);
  }
}

/// F297: the safe senders twin of [commitRulesImport].
@visibleForTesting
Future<bool> commitSafeSendersImport({
  required SafeSenderList safeSenders,
  required RuleDatabaseStore dbStore,
  required Future<void> Function(SafeSenderList safeSenders) writeYaml,
  required RuleSetProvider provider,
}) async {
  await dbStore.saveSafeSenders(safeSenders);
  final reloaded = await provider.reloadFromDatabase(); // M-2: before YAML
  await _writeYamlCopy(() => writeYaml(safeSenders), reloaded: reloaded);
  return reloaded;
}

/// F269 (Sprint 80): how an import treats what already exists.
enum YamlImportMode { merge, replace }

/// F269: commit a MERGE of an imported rules file. Adds only the rules that are
/// new (see [YamlImportMerge]), reloads the in-memory set (F297), then writes
/// the YAML copy of the FULL stored set (not just the added rules).
///
/// Returns what was added and skipped, and whether the reload worked.
@visibleForTesting
Future<({ImportMergeResult result, bool reloaded})> commitRulesMerge({
  required RuleSet imported,
  required int alreadyInvalid,
  required RuleDatabaseStore dbStore,
  required Future<void> Function(RuleSet rules) writeYaml,
  required RuleSetProvider provider,
}) async {
  final result = await _mergeThenReloadOnFailure(
      () => YamlImportMerge.mergeRules(
          dbStore: dbStore, imported: imported, alreadyInvalid: alreadyInvalid),
      provider);
  final reloaded = await provider.reloadFromDatabase();
  await _writeYamlCopy(() async => writeYaml(await dbStore.loadRules()),
      reloaded: reloaded, summary: result.describe('rules'));
  return (result: result, reloaded: reloaded);
}

/// F269: the safe senders twin of [commitRulesMerge].
@visibleForTesting
Future<({ImportMergeResult result, bool reloaded})> commitSafeSendersMerge({
  required SafeSenderList imported,
  required int alreadyInvalid,
  required RuleDatabaseStore dbStore,
  required Future<void> Function(SafeSenderList safeSenders) writeYaml,
  required RuleSetProvider provider,
}) async {
  final result = await _mergeThenReloadOnFailure(
      () => YamlImportMerge.mergeSafeSenders(
          dbStore: dbStore, imported: imported, alreadyInvalid: alreadyInvalid),
      provider);
  final reloaded = await provider.reloadFromDatabase();
  await _writeYamlCopy(() async => writeYaml(await dbStore.loadSafeSenders()),
      reloaded: reloaded, summary: result.describe('safe senders'));
  return (result: result, reloaded: reloaded);
}

/// PR #490 7.7.1: the Merge result line counts whole RULES. A bad pattern the
/// F266 sanitizer stripped from a rule that was KEPT is not a skipped rule
/// (the rule is still added), so it is named on its own.
@visibleForTesting
String mergeStrippedPatternsNote(int droppedPatterns) => droppedPatterns == 0
    ? ''
    : ' ${YamlService.describeDropped(droppedRules: 0, droppedPatterns: droppedPatterns)} '
        'that can never match removed from the imported rules.';

/// F269: the import confirmation dialog. Merge is pre-selected; Replace is the
/// pre-Sprint-80 behavior. Pops a [YamlImportMode], or null on Cancel. The same
/// dialog is shown on every platform (ADR-0042).
@visibleForTesting
class YamlImportConfirmDialog extends StatefulWidget {
  const YamlImportConfirmDialog({
    super.key,
    required this.title,
    required this.itemCount,
    required this.itemType,
    required this.displayPath,
    this.skipped = const [],
    this.droppedText = '',
  });

  final String title;
  final int itemCount;
  final String itemType;
  final String displayPath;
  final List<String> skipped;
  final String droppedText;

  @override
  State<YamlImportConfirmDialog> createState() =>
      _YamlImportConfirmDialogState();
}

class _YamlImportConfirmDialogState extends State<YamlImportConfirmDialog> {
  YamlImportMode _mode = YamlImportMode.merge; // F269: Merge is the default

  @override
  Widget build(BuildContext context) {
    final itemType = widget.itemType;
    final itemCount = widget.itemCount;
    final skipped = widget.skipped;
    final merge = _mode == YamlImportMode.merge;
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<YamlImportMode>(
              segments: const [
                ButtonSegment(value: YamlImportMode.merge, label: Text('Merge')),
                ButtonSegment(
                    value: YamlImportMode.replace, label: Text('Replace')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 12),
            Text(
              merge
                  ? 'This will add the $itemType from the selected file that '
                      'you do not already have ($itemCount $itemType in the '
                      'file). Duplicates and invalid patterns are skipped and '
                      'counted. Nothing you have now is changed or removed.'
                  : 'This will replace ALL existing $itemType with '
                      '$itemCount $itemType from the selected file.',
            ),
            if (skipped.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Skipped ${widget.droppedText} because of patterns that can '
                'never match an email address:',
                style: TextStyle(color: Colors.orange.shade800, fontSize: 13),
              ),
              const SizedBox(height: 4),
              for (final line in skipped.take(5))
                Text(line, style: const TextStyle(fontSize: 12)),
              if (skipped.length > 5)
                Text('...and ${skipped.length - 5} more',
                    style: const TextStyle(fontSize: 12)),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                // F210: was Colors.grey.shade100 under a colourless
                // TextStyle -- the file path being imported was unreadable in
                // dark mode, in the dialog that asks you to confirm it.
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                widget.displayPath,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            if (!merge) ...[
              const SizedBox(height: 12),
              Text(
                'A backup of the current data will be created automatically.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                'This action cannot be undone (except by re-importing).',
                style: TextStyle(color: Colors.red.shade700, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _mode),
          style: FilledButton.styleFrom(
            backgroundColor: merge ? null : Colors.orange,
          ),
          child: Text(merge
              ? 'Merge $itemCount $itemType'
              : 'Replace with $itemCount $itemType'),
        ),
      ],
    );
  }
}

/// Screen for importing and exporting YAML rule files
class YamlImportExportScreen extends StatefulWidget {
  const YamlImportExportScreen({super.key});

  /// F208 (Sprint 69): the extensions a YAML rule/safe-sender file may carry.
  ///
  /// Lower-case, no dot. Compared against a lower-cased path, so a file saved
  /// as `Rules.YAML` is accepted -- Android's Downloads and Documents pickers
  /// hand back whatever casing the file was created with.
  static const _yamlExtensions = ['.yaml', '.yml'];

  /// Does [path] name a YAML file?
  ///
  /// Public so the invariant is testable without a file picker: this is the
  /// only thing standing between a wrongly-chosen file and an import that
  /// REPLACES every rule of its type.
  @visibleForTesting
  static bool isYamlPath(String path) {
    final lower = path.toLowerCase();
    return _yamlExtensions.any(lower.endsWith);
  }

  /// The file name at the end of [path], for a user-facing message.
  ///
  /// Splits on BOTH separators rather than [Platform.pathSeparator] alone
  /// (F-PRECHECK class 4, fragile parsing): a Windows path may contain forward
  /// slashes, and Android returns content URIs that always use them. Either
  /// would print a whole path where a file name belongs.
  @visibleForTesting
  static String fileNameOf(String path) => path.split(RegExp(r'[/\\]')).last;

  @override
  State<YamlImportExportScreen> createState() => _YamlImportExportScreenState();
}

class _YamlImportExportScreenState extends State<YamlImportExportScreen> {
  final Logger _logger = Logger();
  final YamlService _yamlService = YamlService();
  late final RuleDatabaseStore _ruleDbStore;
  late final LocalRuleStore _localRuleStore;
  bool _isProcessing = false;
  bool _isInitialized = false;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    final dbHelper = DatabaseHelper();
    _ruleDbStore = RuleDatabaseStore(dbHelper);
    final appPaths = AppPaths();
    _localRuleStore = LocalRuleStore(appPaths);
    _initializeAppPaths(appPaths);
  }

  Future<void> _initializeAppPaths(AppPaths appPaths) async {
    await appPaths.initialize();
    if (mounted) {
      setState(() => _isInitialized = true);
    }
  }

  void _showStatus(String message, {bool isError = false}) {
    setState(() {
      _statusMessage = message;
      _statusIsError = isError;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SystemInsetWrapper(
      child: Scaffold(
        appBar: AppBarWithExit(
          title: const Text('Import / Export YAML'),
          // F134 (Sprint 52): declared via the ONE shared builder.
          actions: StandardAppBarActions.build(
            context: context,
            helpSection: HelpSection.yamlImportExport,
            includeNoRuleReview: false,
            includeScanHistory: false,
            includeAccounts: false,
            includeSettings: false,
          ),
        ),
        body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.max,
        children: [
          const ScreenVersionLine(),
          Expanded(child: SelectionArea(
          child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Info card
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Export your rules and safe senders as YAML files for backup '
                        'or version control. Import YAML files to add to your '
                        'current data (Merge) or replace it (Replace).',
                        style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Export section
            Text(
              'Export',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Save current rules or safe senders to a YAML file',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 16),

            _buildActionCard(
              icon: Icons.upload_file,
              iconColor: Colors.green.shade700,
              title: 'Export Rules',
              subtitle: 'Save all block rules to a YAML file',
              onPressed: _isProcessing || !_isInitialized ? null : _exportRules,
            ),
            const SizedBox(height: 8),
            _buildActionCard(
              icon: Icons.upload_file,
              iconColor: Colors.green.shade700,
              title: 'Export Safe Senders',
              subtitle: 'Save all safe sender patterns to a YAML file',
              onPressed: _isProcessing || !_isInitialized ? null : _exportSafeSenders,
            ),

            const SizedBox(height: 32),

            // Import section
            Text(
              'Import',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Load rules or safe senders from a YAML file. '
              'You choose to Merge (add only what is new) or Replace (all '
              'existing data of that type) before anything changes.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 16),

            _buildActionCard(
              icon: Icons.download,
              iconColor: Colors.orange.shade700,
              title: 'Import Rules',
              subtitle: 'Add or replace block rules from a YAML file',
              onPressed: _isProcessing || !_isInitialized ? null : _importRules,
            ),
            const SizedBox(height: 8),
            _buildActionCard(
              icon: Icons.download,
              iconColor: Colors.orange.shade700,
              title: 'Import Safe Senders',
              subtitle: 'Add or replace safe sender patterns from a YAML file',
              onPressed: _isProcessing || !_isInitialized ? null : _importSafeSenders,
            ),

            // Status message
            if (_statusMessage != null) ...[
              const SizedBox(height: 24),
              Card(
                color: _statusIsError ? Colors.red.shade50 : Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        _statusIsError ? Icons.error_outline : Icons.check_circle_outline,
                        color: _statusIsError ? Colors.red.shade700 : Colors.green.shade700,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: TextStyle(
                            color: _statusIsError ? Colors.red.shade900 : Colors.green.shade900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Processing indicator
            if (_isProcessing) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
        )),
        ],
      ),
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback? onPressed,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: iconColor),
        title: Text(title),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onPressed,
      ),
    );
  }

  // --- Export Operations ---

  Future<void> _exportRules() async {
    setState(() => _isProcessing = true);
    try {
      _logger.i('Starting rules export');

      // Load rules from database
      final ruleSet = await _ruleDbStore.loadRules();
      if (ruleSet.rules.isEmpty) {
        _showStatus('No rules to export', isError: true);
        return;
      }

      // Get app version for the export header
      final appVersion = await AppVersion.get();

      // Let user pick save location; the plugin writes the bytes on every
      // platform (see [saveYamlExport]).
      final outputPath = await saveYamlExport(
        dialogTitle: 'Export Rules YAML',
        fileName: 'rules.yaml',
        initialDirectory: await ExportDirectories.saveDialogStart(),
        yaml: _yamlService.renderRules(ruleSet, appVersion: appVersion),
      );

      if (outputPath == null) {
        _showStatus('Export cancelled');
        return;
      }

      _logger.i('Exported ${ruleSet.rules.length} rules to $outputPath');
      _showStatus('Exported ${ruleSet.rules.length} rules to ${_shortenPath(outputPath)}');
    } catch (e) {
      _logger.e('Failed to export rules', error: e);
      _showStatus('Export failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _exportSafeSenders() async {
    setState(() => _isProcessing = true);
    try {
      _logger.i('Starting safe senders export');

      // Load safe senders from the YAML file (kept in sync by dual-write)
      SafeSenderList safeSenders;
      try {
        safeSenders = await _localRuleStore.loadSafeSenders();
      } catch (e) {
        _logger.w('Could not load safe senders from YAML file', error: e);
        safeSenders = SafeSenderList(safeSenders: []);
      }

      if (safeSenders.safeSenders.isEmpty) {
        _showStatus('No safe senders to export', isError: true);
        return;
      }

      // Get app version for the export header
      final appVersion = await AppVersion.get();

      // Let user pick save location (see [saveYamlExport]).
      final outputPath = await saveYamlExport(
        dialogTitle: 'Export Safe Senders YAML',
        fileName: 'rules_safe_senders.yaml',
        initialDirectory: await ExportDirectories.saveDialogStart(),
        yaml: _yamlService.renderSafeSenders(safeSenders, appVersion: appVersion),
      );

      if (outputPath == null) {
        _showStatus('Export cancelled');
        return;
      }

      _logger.i('Exported ${safeSenders.safeSenders.length} safe senders to $outputPath');
      _showStatus(
        'Exported ${safeSenders.safeSenders.length} safe senders to ${_shortenPath(outputPath)}',
      );
    } catch (e) {
      _logger.e('Failed to export safe senders', error: e);
      _showStatus('Export failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // --- Import Operations ---

  /// Pick a YAML file to import.
  ///
  /// **DECLARED PLATFORM EXCEPTION (ADR-0042) -- resolved by REMOVING the
  /// difference rather than forking on it.**
  ///
  /// `FileType.custom` + `allowedExtensions` is resolved by EXTENSION on
  /// Windows and by MIME TYPE on Android. `.yaml` and `.yml` have no registered
  /// MIME mapping on Android, so the picker rejected the filter outright,
  /// before any file was chosen:
  ///
  /// ```
  /// PlatformException(FilePicker, Unsupported filter. Make sure that you are
  /// only using the extension without the dot, (ie., jpg instead of .jpg) ...
  /// ```
  ///
  /// **That message is a red herring** and cost real time when this was first
  /// read. The call already passed dotless `['yaml', 'yml']`, exactly as the
  /// text demands. The extensions were never the problem; the MIME lookup was.
  ///
  /// So the fix is `FileType.any` plus validation HERE, on both platforms:
  ///
  /// - A MIME filter cannot be trusted to keep a wrong file out, so the
  ///   validation is needed regardless of platform. Adding it means the
  ///   platforms no longer need to differ at all.
  /// - One code path is verifiable on both platforms. A fork would leave the
  ///   Android branch exercised only on a device.
  ///
  /// The cost is that the picker no longer greys out non-YAML files, so a user
  /// can select one. That is what the check below is for -- and it fails with a
  /// sentence a person can act on, instead of a PlatformException.
  ///
  /// Returns the chosen path, or null when the user cancelled or picked a file
  /// that is not YAML (the status message is shown here in that case).
  Future<String?> _pickYamlFile(String dialogTitle) async {
    // F384 (13.x): pickFile is the single-file call. With the default
    // AndroidOptions no SAF options are sent, so Android copies the file to
    // the cache and returns a file path, as 8.3.7 did
    // (android_file_picker 2.4.1 `file_picker_android.dart:119-122`).
    final picked = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: FileType.any,
    );

    if (picked == null) {
      // Say so. Before F208 the caller showed this; folding the picker into a
      // helper dropped it, leaving a tap on Import with no acknowledgement at
      // all. F203 in this same sprint is about exactly that -- an app that
      // does nothing and says nothing is indistinguishable from one that is
      // broken.
      _showStatus('Import cancelled');
      return null;
    }

    final path = picked.path;
    if (path == null) {
      _showStatus('Could not read the selected file.', isError: true);
      return null;
    }

    if (!YamlImportExportScreen.isYamlPath(path)) {
      // F-PRECHECK class 4 (fragile parsing): split on BOTH separators
      // rather than Platform.pathSeparator alone. A Windows path may contain
      // forward slashes, and Android hands back content URIs that always use
      // them -- either would print the whole path where a file name belongs.
      final name = YamlImportExportScreen.fileNameOf(path);
      _showStatus(
        'Not a YAML file: $name. Select a file ending in .yaml or .yml -- '
        'the file this app exports.',
        isError: true,
      );
      return null;
    }

    return path;
  }

  Future<void> _importRules() async {
    // F297: read before any await (no BuildContext across async gaps).
    final ruleProvider = context.read<RuleSetProvider>();
    setState(() => _isProcessing = true);
    try {
      _logger.i('Starting rules import');

      // Let user pick a YAML file. F208: _pickYamlFile validates the
      // extension itself -- see its doc for why FileType.custom cannot be
      // used on Android.
      final filePath = await _pickYamlFile('Select Rules YAML File');

      if (filePath == null) {
        // Cancelled, wrong file type, or unreadable -- _pickYamlFile has
        // shown the message for whichever it was.
        setState(() => _isProcessing = false);
        return;
      }

      // Validate the YAML file first
      RuleSet importedRules;
      try {
        importedRules = await _yamlService.loadRules(filePath);
      } catch (e) {
        _showStatus('Invalid YAML file: $e', isError: true);
        setState(() => _isProcessing = false);
        return;
      }

      // F266: drop patterns that can never match, and say which ones.
      final sanitized = YamlService.sanitizeRules(importedRules);
      importedRules = sanitized.ruleSet;
      final skipped = sanitized.skipped;
      for (final line in skipped) {
        _logger.w('Import skipped (unmatchable): $line');
      }
      // Worded from the separate counts; skipped.length counts detail LINES.
      final droppedText = YamlService.describeDropped(
          droppedRules: sanitized.droppedRules,
          droppedPatterns: sanitized.droppedPatterns);

      // Show confirmation dialog
      if (!mounted) return;
      final mode = await _showImportConfirmation(
        title: 'Import Rules',
        itemCount: importedRules.rules.length,
        itemType: 'rules',
        filePath: filePath,
        skipped: skipped,
        droppedText: droppedText,
      );

      if (mode == null) {
        _showStatus('Import cancelled');
        setState(() => _isProcessing = false);
        return;
      }

      if (mode == YamlImportMode.merge) {
        // F269: add only what is new; nothing existing is touched.
        final merged = await commitRulesMerge(
          imported: importedRules,
          // Only WHOLE rules dropped are "skipped as invalid"; patterns
          // stripped from rules that were kept are reported separately.
          alreadyInvalid: sanitized.droppedRules,
          dbStore: _ruleDbStore,
          writeYaml: _localRuleStore.saveRules,
          provider: ruleProvider,
        );
        final stripped = mergeStrippedPatternsNote(sanitized.droppedPatterns);
        _logger.i('Merged rules from $filePath: '
            '${merged.result.describe('rules')}$stripped');
        if (!merged.reloaded) {
          _logger.w('Rules merged but the reload failed: ${ruleProvider.error}');
          _showStatus(
              '${merged.result.describe('rules')}$stripped They could not be '
              'loaded. Restart the app to use them.',
              isError: true);
          return;
        }
        _showStatus('${merged.result.describe('rules')}$stripped');
        return;
      }

      // Save to database (atomic replace), write the YAML copy, and reload
      // the in-memory rules (F297).
      final reloaded = await commitRulesImport(
        rules: importedRules,
        dbStore: _ruleDbStore,
        writeYaml: _localRuleStore.saveRules,
        provider: ruleProvider,
      );

      _logger.i('Imported ${importedRules.rules.length} rules from $filePath');
      if (!reloaded) {
        _logger.w('Rules imported but the reload failed: ${ruleProvider.error}');
        _showStatus(
            'Imported ${importedRules.rules.length} rules, but they could not '
            'be loaded. Restart the app to use them.',
            isError: true);
        return;
      }
      _showStatus('Imported ${importedRules.rules.length} rules successfully'
          '${_skippedSuffix(droppedText)}');
    } on YamlCopyNotWrittenException catch (e) {
      _logger.e('Rules imported; YAML copy not written', error: e.cause);
      _showStatus('$e', isError: true);
    } on ImportMergeInterruptedException catch (e) {
      _logger.e('Rules merge stopped part-way', error: e.cause);
      _showStatus('$e', isError: true);
    } catch (e) {
      _logger.e('Failed to import rules', error: e);
      _showStatus('Import failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _importSafeSenders() async {
    // F297: read before any await (no BuildContext across async gaps).
    final ruleProvider = context.read<RuleSetProvider>();
    setState(() => _isProcessing = true);
    try {
      _logger.i('Starting safe senders import');

      // Let user pick a YAML file. F208: see _pickYamlFile.
      final filePath = await _pickYamlFile('Select Safe Senders YAML File');

      if (filePath == null) {
        setState(() => _isProcessing = false);
        return;
      }

      // Validate the YAML file first
      SafeSenderList importedSafeSenders;
      try {
        importedSafeSenders = await _yamlService.loadSafeSenders(filePath);
      } catch (e) {
        _showStatus('Invalid YAML file: $e', isError: true);
        setState(() => _isProcessing = false);
        return;
      }

      // F266: drop patterns that can never match, and say which ones.
      final sanitized = YamlService.sanitizeSafeSenders(importedSafeSenders);
      importedSafeSenders = sanitized.list;
      final skipped = sanitized.skipped;
      for (final line in skipped) {
        _logger.w('Import skipped (unmatchable): $line');
      }
      final droppedText = YamlService.describeDropped(
          droppedRules: 0, droppedPatterns: sanitized.droppedPatterns);

      // Show confirmation dialog
      if (!mounted) return;
      final mode = await _showImportConfirmation(
        title: 'Import Safe Senders',
        itemCount: importedSafeSenders.safeSenders.length,
        itemType: 'safe senders',
        filePath: filePath,
        skipped: skipped,
        droppedText: droppedText,
      );

      if (mode == null) {
        _showStatus('Import cancelled');
        setState(() => _isProcessing = false);
        return;
      }

      if (mode == YamlImportMode.merge) {
        // F269: add only what is new; nothing existing is touched.
        final merged = await commitSafeSendersMerge(
          imported: importedSafeSenders,
          alreadyInvalid: sanitized.droppedPatterns,
          dbStore: _ruleDbStore,
          writeYaml: _localRuleStore.saveSafeSenders,
          provider: ruleProvider,
        );
        _logger.i('Merged safe senders from $filePath: '
            '${merged.result.describe('safe senders')}');
        if (!merged.reloaded) {
          _logger.w(
              'Safe senders merged but the reload failed: ${ruleProvider.error}');
          _showStatus(
              '${merged.result.describe('safe senders')} They could not be '
              'loaded. Restart the app to use them.',
              isError: true);
          return;
        }
        _showStatus(merged.result.describe('safe senders'));
        return;
      }

      // Save to database (atomic replace), write the YAML copy, and reload
      // the in-memory safe senders (F297).
      final reloaded = await commitSafeSendersImport(
        safeSenders: importedSafeSenders,
        dbStore: _ruleDbStore,
        writeYaml: _localRuleStore.saveSafeSenders,
        provider: ruleProvider,
      );

      _logger.i('Imported ${importedSafeSenders.safeSenders.length} safe senders from $filePath');
      if (!reloaded) {
        _logger.w(
            'Safe senders imported but the reload failed: ${ruleProvider.error}');
        _showStatus(
            'Imported ${importedSafeSenders.safeSenders.length} safe senders, '
            'but they could not be loaded. Restart the app to use them.',
            isError: true);
        return;
      }
      _showStatus(
        'Imported ${importedSafeSenders.safeSenders.length} safe senders '
        'successfully${_skippedSuffix(droppedText)}',
      );
    } on YamlCopyNotWrittenException catch (e) {
      _logger.e('Safe senders imported; YAML copy not written', error: e.cause);
      _showStatus('$e', isError: true);
    } on ImportMergeInterruptedException catch (e) {
      _logger.e('Safe senders merge stopped part-way', error: e.cause);
      _showStatus('$e', isError: true);
    } catch (e) {
      _logger.e('Failed to import safe senders', error: e);
      _showStatus('Import failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // --- Dialogs ---

  /// F269: returns the mode the user chose, or null when they cancelled.
  Future<YamlImportMode?> _showImportConfirmation({
    required String title,
    required int itemCount,
    required String itemType,
    required String filePath,
    List<String> skipped = const [],
    String droppedText = '',
  }) {
    return showDialog<YamlImportMode>(
      context: context,
      builder: (ctx) => YamlImportConfirmDialog(
        title: title,
        itemCount: itemCount,
        itemType: itemType,
        displayPath: _shortenPath(filePath),
        skipped: skipped,
        droppedText: droppedText,
      ),
    );
  }

  // --- Helpers ---

  /// F266: status-line suffix naming what the import skipped, from
  /// [YamlService.describeDropped] (separate rule and pattern counts).
  String _skippedSuffix(String droppedText) =>
      droppedText.isEmpty ? '' : ' ($droppedText skipped)';

  String _shortenPath(String path) {
    // Show just the file name if the path is very long
    final separator = PlatformCapabilities.current.pathSeparator;
    final parts = path.split(separator);
    if (parts.length > 3) {
      return '...${separator}${parts.sublist(parts.length - 2).join(separator)}';
    }
    return path;
  }
}