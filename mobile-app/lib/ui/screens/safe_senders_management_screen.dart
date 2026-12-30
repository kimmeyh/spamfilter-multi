/// Safe Senders management screen for viewing, searching, and deleting patterns
///
/// [ISSUE #147] Sprint 15: Allows users to manage safe sender patterns
/// from Settings without direct database access.
/// [ISSUE #180] Sprint 19: Added filter chips for pattern categories
///
/// Features:
/// - List all safe sender patterns with type and date
/// - Search/filter patterns
/// - Filter by pattern category (Exact Email, Exact Domain, Entire Domain, Other)
/// - Delete individual patterns with confirmation
/// - View pattern details and exceptions
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:provider/provider.dart';
import '../../core/platform/platform_capabilities.dart';
import '../../core/providers/rule_set_provider.dart';
import '../../core/services/rule_quick_action_service.dart'
    show RuleQuickActionService, reloadRulesAfterWrite;
import '../../core/services/rule_conflict_resolver.dart';
import '../../core/services/safe_sender_suggestion_service.dart';
import '../../core/storage/database_helper.dart';
import '../../core/storage/settings_store.dart';
import '../../core/storage/safe_sender_database_store.dart';
import '../widgets/copy_all_shortcut.dart';
import '../widgets/list_selection_controller.dart';
import '../widgets/app_bar_with_exit.dart';
import 'help_screen.dart';
import 'manual_rule_create_screen.dart';
import '../widgets/standard_app_bar_actions.dart';
import '../widgets/screen_version_line.dart'; // F229 (Sprint 73)
import '../widgets/system_inset_wrapper.dart'; // F209 (Sprint 69)
import '../../core/services/export_directories.dart';

/// Categories for filtering safe sender patterns by structure
enum SafeSenderCategory {
  /// Exact email match: anchored pattern with specific user@domain
  /// Example: ^user@domain\.com$
  exactEmail('Exact Email', Icons.person_outline),

  /// Exact domain match: unanchored @domain pattern
  /// Example: @domain.com
  exactDomain('Exact Domain', Icons.domain),

  /// Entire domain including subdomains
  /// Example: ^[^@\s]+@(?:[a-z0-9-]+\.)*domain\.com$
  entireDomain('Entire Domain', Icons.account_tree_outlined),

  /// Patterns that do not fit other categories
  other('Other', Icons.code);

  final String label;
  final IconData icon;
  const SafeSenderCategory(this.label, this.icon);

  /// Classify a safe sender pattern into its category based on regex structure.
  /// Priority: stored patternType first, then pattern analysis as fallback.
  static SafeSenderCategory categorize(SafeSenderPattern sender) {
    final pattern = sender.pattern;
    final type = sender.patternType;

    // 1. Stored patternType is authoritative when present
    if (type == 'subdomain') return SafeSenderCategory.entireDomain;
    if (type == 'domain') return SafeSenderCategory.exactDomain;
    if (type == 'email') return SafeSenderCategory.exactEmail;

    // 2. Pattern analysis fallback (for type == 'custom' or 'unknown')
    if (pattern.contains(r'@(?:[a-z0-9-]+\.)*')) {
      return SafeSenderCategory.entireDomain;
    } else if (pattern.startsWith('^') && pattern.endsWith(r'$') && pattern.contains('@')) {
      // Anchored pattern with @ - check if exact domain or exact email
      if (pattern.contains(r'[^@\s]+@') || pattern.contains(r'[^@\\s]+@')) {
        return SafeSenderCategory.exactDomain;
      }
      return SafeSenderCategory.exactEmail;
    } else if (pattern.contains('@') && !pattern.startsWith('^')) {
      return SafeSenderCategory.exactDomain;
    }
    return SafeSenderCategory.other;
  }
}

/// Screen for managing safe sender patterns
class SafeSendersManagementScreen extends StatefulWidget {
  const SafeSendersManagementScreen({super.key});

  @override
  State<SafeSendersManagementScreen> createState() =>
      _SafeSendersManagementScreenState();
}

class _SafeSendersManagementScreenState
    extends State<SafeSendersManagementScreen>
    with ListSelectionController<SafeSendersManagementScreen> {
  final Logger _logger = Logger();
  late final SafeSenderDatabaseStore _store;
  // F270 v1 (Sprint 83): "Suggested safe senders" from stored No Rule history.
  final SafeSenderSuggestionService _suggestionService =
      SafeSenderSuggestionService();
  final SettingsStore _settings = SettingsStore();
  List<SafeSenderCandidate> _suggestions = [];
  String? _suggestionsError;
  final Set<String> _suggestionsBusy = {};
  List<SafeSenderPattern> _safeSenders = [];
  List<SafeSenderPattern> _filteredSenders = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final Set<SafeSenderCategory> _selectedCategories = {};

  /// Sprint 37 round 6 (Alt-2 UX): tracks the currently-hovered or
  /// keyboard-focused row. The hover-revealed info_outline button is
  /// visible only for the row whose pattern matches this field.
  String? _hoveredPattern;

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty || _selectedCategories.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _store = SafeSenderDatabaseStore(DatabaseHelper());
    _loadSafeSenders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// The AppBar Refresh action.
  ///
  /// Mirrors the Manage Rules fix (Harold's 2026-07-31 finding on the No-Rule
  /// and Scan History screens): [_loadSafeSenders] is local-DB work that
  /// finishes in milliseconds, so an unchanged list reads as a dead button.
  Future<void> _refreshFromUserAction() async {
    final before = _safeSenders.length;
    final ok = await _loadSafeSenders();
    if (!mounted) return;

    // Load failed and already reported itself -- do not overwrite that error
    // with a count delta we never actually observed.
    if (!ok) return;

    final delta = _safeSenders.length - before;
    final String message;
    if (delta > 0) {
      message = delta == 1 ? '1 safe sender added' : '$delta safe senders added';
    } else if (delta < 0) {
      final removed = -delta;
      message = removed == 1
          ? '1 safe sender removed'
          : '$removed safe senders removed';
    } else {
      message = 'No changes -- ${_safeSenders.length} safe senders';
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ));
  }

  /// Returns true when the load SUCCEEDED, false when it failed -- see the note
  /// on `rules_management_screen._loadRules` (PR #292 review).
  Future<bool> _loadSafeSenders() async {
    setState(() => _isLoading = true);
    var ok = true;
    try {
      _safeSenders = await _store.loadSafeSenders();
      _applyFilter();
    } catch (e) {
      ok = false;
      _logger.e('Failed to load safe senders', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load safe senders: $e')),
        );
      }
    }
    if (ok && mounted) await _loadSuggestions();
    if (mounted) {
      setState(() => _isLoading = false);
    }
    return ok;
  }

  /// F270 v1: recompute the suggestions from the stored No Rule history, the
  /// saved safe senders (already loaded) and the rejected list. A failure is
  /// shown in the section, not only logged: "no suggestions" and "could not
  /// check" must read differently.
  Future<void> _loadSuggestions() async {
    // 5.1.2 F10: a sender a block rule matches is not suggested; Accept would
    // remove that rule (the same check Accept runs).
    final rules = Provider.of<RuleSetProvider>(context, listen: false).rules;
    final resolver = RuleConflictResolver();
    try {
      final rejected = await _settings.getRejectedSafeSenderSuggestions();
      final found = await _suggestionService.findCandidates(
        rejected: rejected,
        safePatterns: _safeSenders.map((s) => s.pattern).toList(),
        isBlocked: (address) =>
            resolver.hasConflictingRule(emailAddress: address, rules: rules),
      );
      _suggestions = found;
      _suggestionsError = null;
    } catch (e, st) {
      _logger.e('F270: suggested safe senders failed', error: e, stackTrace: st);
      _suggestions = [];
      _suggestionsError = '$e';
    }
  }

  Future<void> _rejectSuggestion(SafeSenderCandidate c) async {
    if (!_suggestionsBusy.add(c.address)) return;
    try {
      await _settings.rejectSafeSenderSuggestion(c.address);
      if (!mounted) return;
      setState(() => _suggestions =
          _suggestions.where((s) => s.address != c.address).toList());
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Suggestion hidden for ${c.address}'),
          duration: const Duration(seconds: 3),
        ));
    } on RejectedSuggestionsDamagedError catch (e) {
      // Sprint 83 7.7.1 (silent-failure-hunter L-5): without a way out,
      // every later Reject failed with this error. The action deletes the
      // damaged list and hides this suggestion.
      _logger.e('F270: reject suggestion failed', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          // A short action label: "Reset hidden suggestions" overflowed the
          // snackbar by 90 px on the Fold cover screen (344 px).
          content: const Text('Could not hide the suggestion: the saved list '
              'of hidden suggestions is damaged. Tap Reset to clear that list '
              'and hide this one (suggestions you hid before can come back).'),
          duration: const Duration(seconds: 10),
          action: SnackBarAction(
            label: 'Reset',
            onPressed: () => _resetHiddenAndReject(c),
          ),
        ));
      }
    } catch (e) {
      _logger.e('F270: reject suggestion failed', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not hide the suggestion: $e')),
        );
      }
    } finally {
      _suggestionsBusy.remove(c.address);
    }
  }

  Future<void> _resetHiddenAndReject(SafeSenderCandidate c) async {
    try {
      await _settings.resetRejectedSafeSenderSuggestions();
    } catch (e) {
      _logger.e('F270: reset hidden suggestions failed', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Could not reset the hidden suggestions: $e')));
      }
      return;
    }
    await _rejectSuggestion(c);
  }

  Future<void> _acceptSuggestion(SafeSenderCandidate c) async {
    if (_suggestionsBusy.contains(c.address)) return;
    final choice = await showDialog<SafeSenderChoice>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add as safe sender'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(c.address),
              const SizedBox(height: 12),
              for (final choice in c.choices) ...[
                choice.recommended
                    ? FilledButton(
                        onPressed: () => Navigator.pop(ctx, choice),
                        child: Text('${choice.label} (recommended)',
                            textAlign: TextAlign.center),
                      )
                    : OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, choice),
                        child:
                            Text(choice.label, textAlign: TextAlign.center),
                      ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    _suggestionsBusy.add(c.address);
    try {
      final provider = Provider.of<RuleSetProvider>(context, listen: false);
      final result = await RuleQuickActionService(ruleProvider: provider)
          .addSafeSender(
        value: choice.value,
        type: choice.type,
        senderEmailForConflictCheck: c.address,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.displayMessage)));
      if (result.success) await _loadSafeSenders();
    } finally {
      _suggestionsBusy.remove(c.address);
    }
  }

  /// The "Suggested safe senders" section above the list (F270 v1). Hidden
  /// when there is nothing to show; a failed check shows its error instead.
  Widget _buildSuggestionsSection() {
    if (_isLoading) return const SizedBox.shrink();
    if (_suggestionsError != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(
          'Suggested safe senders could not be checked: $_suggestionsError',
          style: TextStyle(color: Colors.red.shade700, fontSize: 13),
        ),
      );
    }
    if (_suggestions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: ExpansionTile(
          initiallyExpanded: true,
          title: Text('Suggested safe senders (${_suggestions.length})'),
          subtitle: Text(
              'Seen at least $kSuggestionMinCount times in No Rule mail, every '
              'email passed authentication, none deleted. Nothing is added '
              'until you tap.',
              style: const TextStyle(fontSize: 12)),
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final c in _suggestions)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.address,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${c.count} No Rule emails',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade600)),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () => _acceptSuggestion(c),
                                child: const Text('Accept'),
                              ),
                              TextButton(
                                onPressed: () => _rejectSuggestion(c),
                                child: const Text('Reject'),
                              ),
                            ],
                          ),
                        ],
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

  void _applyFilter() {
    // S38-CI-3: reset multi-region row selection on every filter / search
    // / reload rebuild so selection indices cannot point at stale rows.
    clearRowSelection();
    var results = List<SafeSenderPattern>.from(_safeSenders);

    // Apply category filter (if any chips selected)
    if (_selectedCategories.isNotEmpty) {
      results = results.where((sender) {
        final category = SafeSenderCategory.categorize(sender);
        return _selectedCategories.contains(category);
      }).toList();
    }

    // Apply text search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      results = results.where((sender) {
        return sender.pattern.toLowerCase().contains(query) ||
            sender.patternType.toLowerCase().contains(query) ||
            sender.createdBy.toLowerCase().contains(query);
      }).toList();
    }

    _filteredSenders = results;
  }

  Future<void> _deleteSafeSender(SafeSenderPattern sender) async {
    final provider = Provider.of<RuleSetProvider>(context, listen: false); // F298
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Safe Sender'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Are you sure you want to delete this safe sender pattern?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                // F210: was Colors.grey.shade100 under a colourless
                // TextStyle -- the pattern being deleted was unreadable in
                // dark mode.
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                sender.pattern,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'This action cannot be undone.',
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _store.removeSafeSender(sender.pattern);
        _logger.i('Deleted safe sender: ${sender.pattern}');
        // F298: the in-memory safe senders must follow the database.
        final reloadNote = await reloadRulesAfterWrite(provider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Safe sender deleted$reloadNote')),
          );
        }
        await _loadSafeSenders();
      } catch (e) {
        _logger.e('Failed to delete safe sender', error: e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      }
    }
  }

  void _showPatternDetails(SafeSenderPattern sender) {
    final dateAdded = DateTime.fromMillisecondsSinceEpoch(sender.dateAdded);
    final dateStr =
        '${dateAdded.year}-${dateAdded.month.toString().padLeft(2, '0')}-${dateAdded.day.toString().padLeft(2, '0')}';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Safe Sender Details'),
        // Sprint 33 fix: wrap in SelectionArea so users can copy pattern text.
        content: SelectionArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('Pattern', sender.pattern, monospace: true),
              const SizedBox(height: 8),
              _detailRow('Type', _formatPatternType(sender)),
              const SizedBox(height: 8),
              _detailRow('Added', dateStr),
              const SizedBox(height: 8),
              _detailRow('Source', _formatCreatedBy(sender.createdBy)),
              if (sender.exceptionPatterns != null &&
                  sender.exceptionPatterns!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Exceptions (${sender.exceptionPatterns!.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                ...sender.exceptionPatterns!.map(
                  (ex) => Padding(
                    padding: const EdgeInsets.only(left: 8, top: 4),
                    child: Text(
                      ex,
                      style:
                          const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteSafeSender(sender);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool monospace = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontFamily: monospace ? 'monospace' : null,
              fontSize: monospace ? 13 : null,
            ),
          ),
        ),
      ],
    );
  }

  String _formatPatternType(SafeSenderPattern sender) {
    return SafeSenderCategory.categorize(sender).label;
  }

  String _formatCreatedBy(String createdBy) {
    switch (createdBy) {
      case 'manual':
        return 'Manual';
      case 'quick_add':
        return 'Quick Add';
      case 'imported':
        return 'Imported from YAML';
      default:
        return createdBy;
    }
  }

  IconData _getPatternTypeIcon(SafeSenderPattern sender) {
    return SafeSenderCategory.categorize(sender).icon;
  }

  @override
  Widget build(BuildContext context) {
    return SystemInsetWrapper(
      child: Scaffold(
        appBar: AppBarWithExit(
          title: const Text('Manage Safe Senders'),
          fitTitle: true,
          // F134 (Sprint 52): canonical order via the ONE shared builder. Help
          // was FIRST, ahead of the screen-specific actions; it is now LAST, and
          // Refresh / Export keep their existing relative order as `leading`.
          actions: StandardAppBarActions.build(
            context: context,
            helpSection: HelpSection.safeSenders,
            includeNoRuleReview: false,
            includeScanHistory: false,
            includeAccounts: false,
            includeSettings: false,
            leading: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Reload safe senders from the database',
                onPressed: _refreshFromUserAction,
              ),
              // Sprint 37 round 6: filter-aware bulk export.
              IconButton(
                icon: const Icon(Icons.file_download_outlined),
                tooltip: _filteredSenders.isEmpty
                    ? 'Nothing to export'
                    : 'Export ${_filteredSenders.length} shown safe sender${_filteredSenders.length == 1 ? '' : 's'} as CSV',
                onPressed:
                    _filteredSenders.isEmpty ? null : _exportFilteredSafeSenders,
              ),
            ],
          ),
        ),
        // Sprint 38 F84 Sub-task A (Issue #253): Ctrl+A / Cmd+A copies the
        // ENTIRE filtered safe-sender list to clipboard, not just the
        // viewport subset. Bypasses Flutter's selection model -- writes
        // joined row text directly.
        //
        // Sprint 39 S38-CI-3 (Sub-tasks B/C): when a multi-region row
        // selection exists (Shift+Click extend / Ctrl+Click disjoint),
        // Ctrl+A copies only the SELECTED rows; otherwise it copies the
        // whole filtered list (original Sub-task A behavior).
        body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.max,
        children: [
          const ScreenVersionLine(),
          Expanded(child: CopyAllShortcut(
          itemLabel: 'safe senders',
          textBuilder: () {
            if (_filteredSenders.isEmpty) return '';
            final indices = hasRowSelection
                ? selectedRowIndices
                : List<int>.generate(_filteredSenders.length, (i) => i);
            return indices
                .map((i) =>
                    '${_filteredSenders[i].pattern}\t${_filteredSenders[i].patternType}')
                .join('\n');
          },
          child: SelectionArea(
            child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search patterns...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _applyFilter();
                            });
                          },
                        )
                      : null,
                  border: const OutlineInputBorder(),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                    _applyFilter();
                  });
                },
              ),
            ),

            // Filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final category in SafeSenderCategory.values)
                        _buildFilterChip(category),
                      if (_selectedCategories.isNotEmpty)
                        ActionChip(
                          label: const Text('Clear'),
                          avatar: const Icon(Icons.clear, size: 16),
                          labelStyle: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            setState(() {
                              _selectedCategories.clear();
                              _applyFilter();
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        _selectedCategories.isEmpty && _searchQuery.isEmpty
                            ? '${_safeSenders.length} safe sender${_safeSenders.length == 1 ? '' : 's'}'
                            : '${_filteredSenders.length} of ${_safeSenders.length} shown',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          Icons.add_circle,
                          // ADR-0037: use theme color (secondary for safe sender
                          // affordance to differentiate from block-rule add).
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        iconSize: 24,
                        tooltip: 'Add safe sender',
                        visualDensity: VisualDensity.compact,
                        onPressed: () async {
                          final result = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ManualRuleCreateScreen(
                                mode: ManualRuleMode.safeSender,
                              ),
                            ),
                          );
                          if (result == true) {
                            await _loadSafeSenders();
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // F270 v1: suggested safe senders
            _buildSuggestionsSection(),

            // Safe senders list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredSenders.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _hasActiveFilters
                                    ? Icons.filter_list_off
                                    : Icons.security,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _hasActiveFilters
                                    ? 'No patterns match current filters'
                                    : 'No safe senders configured',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 16,
                                ),
                              ),
                              if (!_hasActiveFilters) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Add safe senders from scan results using Quick Add',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadSafeSenders,
                          child: ListView.builder(
                            itemCount: _filteredSenders.length,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            itemBuilder: (context, index) {
                              return _buildSafeSenderTile(
                                  _filteredSenders[index], index);
                            },
                          ),
                        ),
            ),
          ],
        ),
        ),
        )),
        ],
      ),
      ),
    );
  }

  Widget _buildFilterChip(SafeSenderCategory category) {
    final isSelected = _selectedCategories.contains(category);
    // Count how many patterns belong to this category
    final count = _safeSenders
        .where((s) => SafeSenderCategory.categorize(s) == category)
        .length;

    return FilterChip(
      label: Text('${category.label} ($count)'),
      avatar: Icon(category.icon, size: 16),
      selected: isSelected,
      labelStyle: TextStyle(fontSize: 12, color: isSelected ? Colors.white : null),
      selectedColor: Colors.green.shade600,
      checkmarkColor: Colors.white,
      visualDensity: VisualDensity.compact,
      onSelected: (selected) {
        setState(() {
          if (selected) {
            _selectedCategories.add(category);
          } else {
            _selectedCategories.remove(category);
          }
          _applyFilter();
        });
      },
    );
  }

  Widget _buildSafeSenderTile(SafeSenderPattern sender, int index) {
    final hasExceptions = sender.exceptionPatterns != null &&
        sender.exceptionPatterns!.isNotEmpty;

    // Sprint 37 Phase 7 Imp-1 round 6 (Alt-2 final UX, supersedes rounds
    // 1-5b on this screen). See rules_management_screen.dart for the same
    // design rationale: leading icon decorative-only; trailing reveal-on-
    // hover info_outline; trailing delete REMOVED (delete remains
    // available inside the details dialog).
    final isRevealed = _hoveredPattern == sender.pattern;
    // S38-CI-3 (Sub-tasks B/C): multi-region row selection. See
    // rules_management_screen.dart::_buildRuleTile for the gesture +
    // drag-extend rationale (GestureDetector.onTap reads modifiers;
    // onPanStart begins a Ctrl-drag; MouseRegion.onEnter extends it).
    final isSelected = isRowSelected(index);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: isSelected
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
          : null,
      child: MouseRegion(
        onEnter: (_) {
          setState(() => _hoveredPattern = sender.pattern);
          handleRowDragTo(index, _filteredSenders.length);
        },
        onExit: (_) {
          if (_hoveredPattern == sender.pattern) {
            setState(() => _hoveredPattern = null);
          }
        },
        // F133-S52 R-3 (Sprint 52): bare GestureDetector row -> unnamed node.
        // Wrapped per docs/ACCESSIBILITY_STANDARDS.md §2. `container: true`
        // WITHOUT `excludeSemantics`, because this row owns interactive
        // children (the leading category IconButton) that must stay
        // independently reachable. `onTap` mirrors the GestureDetector so the
        // named node is genuinely activatable, and the GestureDetector keeps
        // its own handlers so mouse input and drag-selection are unchanged.
        child: Semantics(
          container: true,
          button: true,
          label: '${sender.pattern} - ${_formatPatternType(sender)}'
              '${hasExceptions ? ' (has exceptions)' : ''}',
          hint: 'View safe sender details',
          onTap: () => handleRowTap(index, _filteredSenders.length),
          child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => handleRowTap(index, _filteredSenders.length),
          onPanStart: (_) =>
              handleRowDragStart(index, _filteredSenders.length),
          onPanEnd: (_) => handleRowDragEnd(),
          onPanCancel: handleRowDragEnd,
          child: ListTile(
          // Sprint 37 round 7: leading icon is now ALSO clickable (Harold
          // feedback 2026-05-04). See rules_management_screen.dart for
          // rationale + the SizedBox constraint that prevents round-5b's
          // collapsed-hit-region failure.
          leading: SizedBox(
            width: 36,
            height: 36,
            child: IconButton(
              icon: Icon(
                _getPatternTypeIcon(sender),
                color: Colors.green.shade700.withValues(alpha: 0.85),
                size: 20,
                semanticLabel: '${_formatPatternType(sender)} category',
              ),
              tooltip: 'View safe sender details',
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              onPressed: () => _showPatternDetails(sender),
            ),
          ),
          title: Text(
            sender.pattern,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Row(
            children: [
              Text(
                _formatPatternType(sender),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              if (hasExceptions) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Text(
                    '${sender.exceptionPatterns!.length} exception${sender.exceptionPatterns!.length == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.orange.shade800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          trailing: Focus(
            onFocusChange: (hasFocus) {
              if (hasFocus) {
                setState(() => _hoveredPattern = sender.pattern);
              }
            },
            child: AnimatedOpacity(
              opacity: isRevealed ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 120),
              child: IconButton(
                icon: const Icon(Icons.info_outline, size: 18),
                tooltip: 'View safe sender details (Enter)',
                visualDensity: VisualDensity.compact,
                onPressed: () => _showPatternDetails(sender),
              ),
            ),
          ),
          ),
        ),
        ),
      ),
    );
  }

  /// Sprint 37 round 6: export the currently-filtered safe sender list as
  /// a CSV file. Respects search query + filter chips. Mirrors
  /// `_exportFilteredRules` on the rules screen.
  Future<void> _exportFilteredSafeSenders() async {
    if (_filteredSenders.isEmpty) return;
    try {
      // F206 (Sprint 74): ONE resolver for every export (configured folder,
      // else the platform default) -- this block used to be a local copy.
      final exportPath = await ExportDirectories.resolve();

      String normalizedPath = exportPath;
      while (normalizedPath.endsWith('/') || normalizedPath.endsWith('\\')) {
        normalizedPath = normalizedPath.substring(0, normalizedPath.length - 1);
      }
      final separator = PlatformCapabilities.current.pathSeparator;
      final timestamp =
          DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
      final filename = 'manage_safe_senders_filtered_$timestamp.csv';
      final filePath = '$normalizedPath$separator$filename';

      // Sprint 37 round 8: align column order with the rules CSV export
      // for the columns that make sense on both sides:
      //   Source Domain | Rule Name | Pattern | Category | Sub-Type
      // Columns that do not apply to safe senders are intentionally
      // omitted (Action -- safe senders just bypass block rules with no
      // per-row action; Enabled -- safe senders have no disable flag;
      // Execution Order -- safe senders have no order). Safe-sender-
      // specific extras (Date Added, Source, Exceptions) are kept as
      // trailing columns so users do not lose information they had in
      // earlier exports.
      final buffer = StringBuffer();
      buffer.writeln('Source Domain,Rule Name,Pattern,Category,Sub-Type,Date Added,Source,Exceptions');
      for (final s in _filteredSenders) {
        final subTypeKey = _safeSenderSubTypeKey(s);
        final extracted =
            _extractBaseFromSafeSenderPattern(s.pattern, subTypeKey);
        final sourceDomain = _csvEscape(extracted ?? '');
        // Rule Name parity with the rules screen: rules use either the
        // explicit `name` field or `sourceDomain` for the displayed
        // identifier; safe senders fall back to the pattern when no
        // structural extraction is possible.
        final ruleName = _csvEscape(extracted ?? s.pattern);
        final pattern = _csvEscape(s.pattern);
        // Safe senders only ever match the From / Header field.
        final category = _csvEscape('Header / From');
        final subType = _csvEscape(_formatPatternType(s));
        final dateAdded = DateTime.fromMillisecondsSinceEpoch(s.dateAdded);
        final dateStr =
            '${dateAdded.year}-${dateAdded.month.toString().padLeft(2, '0')}-${dateAdded.day.toString().padLeft(2, '0')}';
        final sourceField = _csvEscape(_formatCreatedBy(s.createdBy));
        final exceptions = (s.exceptionPatterns?.length ?? 0).toString();
        buffer.writeln('$sourceDomain,$ruleName,$pattern,$category,$subType,$dateStr,$sourceField,$exceptions');
      }
      final file = File(filePath);
      await file.writeAsString(buffer.toString());
      _logger.i('[OK] Exported ${_filteredSenders.length} filtered safe senders to $filePath');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exported ${_filteredSenders.length} safe sender${_filteredSenders.length == 1 ? '' : 's'} to $filename'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      _logger.e('Failed to export filtered safe senders', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  /// Sprint 37 round 8: maps a SafeSenderPattern's category to the
  /// sub-type vocabulary used by `_extractBaseFromSafeSenderPattern`.
  /// Mirrors `manual_rule_duplicate_checker.dart::_extractBaseFromPattern`
  /// keys (`exact_email` / `exact_domain` / `entire_domain`).
  String _safeSenderSubTypeKey(SafeSenderPattern sender) {
    switch (SafeSenderCategory.categorize(sender)) {
      case SafeSenderCategory.exactEmail:
        return 'exact_email';
      case SafeSenderCategory.exactDomain:
        return 'exact_domain';
      case SafeSenderCategory.entireDomain:
        return 'entire_domain';
      case SafeSenderCategory.other:
        return 'other';
    }
  }

  /// Sprint 37 round 8: extract the human-readable domain (or
  /// user@domain for exact_email) from a safe-sender regex pattern.
  /// Mirrors the regex-shape recognition in
  /// `manual_rule_duplicate_checker.dart::_extractBaseFromPattern` so the
  /// CSV `Source Domain` column shows the same identifier the user sees
  /// when adding the rule (e.g. `cwru.edu`, not the raw regex). Returns
  /// null when the pattern does not match a known shape -- the export
  /// then falls back to using the pattern itself for the Rule Name
  /// column and leaves Source Domain blank.
  String? _extractBaseFromSafeSenderPattern(String pattern, String subType) {
    final trimmed = pattern.trim();
    switch (subType) {
      case 'entire_domain':
        final match =
            RegExp(r'^\^\[\^@\\s\]\+@\(\?:\[a-z0-9-\]\+\\\.\)\*(.+)\$$')
                .firstMatch(trimmed);
        if (match == null) return null;
        return _unescapeRegexLiteral(match.group(1)!);
      case 'exact_domain':
        // Two shapes seen on this screen:
        //   `@example.com` (unanchored)
        //   `^[^@\s]+@example\.com$` (anchored)
        // Either way the visible identifier is `example.com`.
        if (trimmed.startsWith('@') && !trimmed.startsWith('@(')) {
          return _unescapeRegexLiteral(trimmed.substring(1));
        }
        if (trimmed.startsWith('^') && trimmed.endsWith(r'$')) {
          final body = trimmed.substring(1, trimmed.length - 1);
          final atIdx = body.lastIndexOf('@');
          if (atIdx == -1) return null;
          return _unescapeRegexLiteral(body.substring(atIdx + 1));
        }
        return null;
      case 'exact_email':
        if (!trimmed.startsWith('^') || !trimmed.endsWith(r'$')) return null;
        final body = trimmed.substring(1, trimmed.length - 1);
        final unescaped = _unescapeRegexLiteral(body);
        return unescaped.contains('@') ? unescaped : null;
      default:
        return null;
    }
  }

  /// Reverse `RegExp.escape` for the limited set of characters used in
  /// domain/email patterns. Mirrors the helper in
  /// `manual_rule_duplicate_checker.dart`. NOT a general regex unescape.
  String _unescapeRegexLiteral(String escaped) {
    final buf = StringBuffer();
    var i = 0;
    while (i < escaped.length) {
      final c = escaped[i];
      if (c == r'\' && i + 1 < escaped.length) {
        buf.write(escaped[i + 1]);
        i += 2;
      } else {
        buf.write(c);
        i++;
      }
    }
    return buf.toString().toLowerCase();
  }

  /// Sprint 37 round 7: CSV-injection-safe escape (OWASP guidance). See
  /// rules_management_screen.dart::_csvEscape for full rationale -- regex
  /// patterns starting with `@(?:...)` would otherwise be read by Excel
  /// as a formula and produce `#NAME?` errors.
  String _csvEscape(String s) {
    if (s.isEmpty) return s;
    final first = s.codeUnitAt(0);
    final isFormulaTrigger = first == 0x3D /* = */ ||
        first == 0x2B /* + */ ||
        first == 0x2D /* - */ ||
        first == 0x40 /* @ */ ||
        first == 0x09 /* TAB */ ||
        first == 0x0D /* CR */;
    final escaped = isFormulaTrigger ? "'$s" : s;
    if (escaped.contains(',') || escaped.contains('"') || escaped.contains('\n')) {
      return '"${escaped.replaceAll('"', '""')}"';
    }
    return escaped;
  }
}