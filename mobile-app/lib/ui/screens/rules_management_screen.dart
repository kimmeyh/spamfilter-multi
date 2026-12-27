/// Rules management screen for viewing, toggling, filtering, and deleting block rules
///
/// [ISSUE #149] Sprint 20: Overhaul with filter chips, search, and individual
/// pattern display after monolithic rule split.
///
/// Features:
/// - Filter chips by pattern category (header_from, subject, body)
/// - Filter chips by pattern sub-type (entire_domain, exact_domain, exact_email, top_level_domain)
/// - Search across rule names and source domains
/// - Toggle rule enable/disable
/// - Delete individual rules with confirmation
/// - View rule details (conditions, pattern, action)
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:provider/provider.dart';
import '../../core/models/rule_set.dart';
import '../../core/providers/rule_set_provider.dart';
import '../../core/services/rule_quick_action_service.dart'
    show reloadRulesAfterWrite;
import '../../core/platform/platform_capabilities.dart';
import '../../core/storage/database_helper.dart';
import '../widgets/copy_all_shortcut.dart';
import '../widgets/list_selection_controller.dart';
import '../../core/storage/rule_database_store.dart';
import '../widgets/app_bar_with_exit.dart';
import 'help_screen.dart';
import 'manual_rule_create_screen.dart';
import 'rule_edit_screen.dart';
import 'rule_test_screen.dart';
import '../widgets/standard_app_bar_actions.dart';
import '../widgets/screen_version_line.dart'; // F229 (Sprint 73)
import '../widgets/system_inset_wrapper.dart'; // F209 (Sprint 69)
import '../../core/services/export_directories.dart';

/// Screen for managing spam filtering rules
class RulesManagementScreen extends StatefulWidget {
  const RulesManagementScreen({super.key});

  @override
  State<RulesManagementScreen> createState() => _RulesManagementScreenState();
}

class _RulesManagementScreenState extends State<RulesManagementScreen>
    with ListSelectionController<RulesManagementScreen> {
  final Logger _logger = Logger();
  late final RuleDatabaseStore _store;
  List<Rule> _rules = [];
  List<Rule> _filteredRules = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Filter state
  final Set<String> _selectedCategories = {};
  final Set<String> _selectedSubTypes = {};

  // Sprint 37 round 6 (Alt-2 UX): tracks the currently-hovered or
  // keyboard-focused row. The hover-revealed info_outline button is
  // visible only for the row whose name matches this field.
  String? _hoveredRuleName;

  // Category display labels
  static const Map<String, String> _categoryLabels = {
    'header_from': 'Header / From',
    'subject': 'Subject',
    'body': 'Body',
  };

  // The Header / From sub-type FILTER CHIPS. Header/from only -- the chip row
  // is labeled "Header / From sub-types".
  static const Map<String, String> _subTypeLabels = {
    'entire_domain': 'Entire Domain',
    'exact_domain': 'Exact Domain',
    'exact_email': 'Exact Email',
    'top_level_domain': 'Top-Level Domain',
  };

  // Sprint 74 MV (Harold): labels for DISPLAY (tile, details, CSV) include
  // 'keyword' -- subject and body phrase rules -- which is not a Header /
  // From sub-type and so is not a chip.
  static const Map<String, String> _displaySubTypeLabels = {
    ..._subTypeLabels,
    'keyword': 'Keyword',
  };

  // F124 (Sprint 50): legacy pre-classification rules (e.g.
  // SpamAutoDeleteFrom) have a NULL patternCategory/patternSubType and used
  // to render a blank "-" sub-label. One shared key/label pair keeps the
  // tile, the details dialog, and the category filter bucket consistent.
  static const String _uncategorizedKey = 'uncategorized';
  static const String _uncategorizedLabel = 'Uncategorized (legacy)';

  @override
  void initState() {
    super.initState();
    _store = RuleDatabaseStore(DatabaseHelper());
    _loadRules();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// The AppBar Refresh action.
  ///
  /// Same silent-success shape Harold found on the No-Rule and Scan History
  /// screens 2026-07-31: [_loadRules] is local-DB work that finishes in
  /// milliseconds, so an unchanged list is indistinguishable from a dead
  /// button. Weaker case than those two (no purge, no coverage sweep, and the
  /// rule count is on screen), but fixed the same way so the toolbar behaves
  /// consistently rather than "some refresh buttons confirm and some do not".
  Future<void> _refreshFromUserAction() async {
    final before = _rules.length;
    final ok = await _loadRules();
    if (!mounted) return;

    // The load FAILED and already showed its own error. Say nothing: reporting
    // a count delta here would claim a state we never observed, and the
    // `hideCurrentSnackBar()` below would erase the error the user needs to
    // read (PR #292 review).
    if (!ok) return;

    final delta = _rules.length - before;
    final String message;
    if (delta > 0) {
      message = delta == 1 ? '1 rule added' : '$delta rules added';
    } else if (delta < 0) {
      final removed = -delta;
      message = removed == 1 ? '1 rule removed' : '$removed rules removed';
    } else {
      message = 'No changes -- ${_rules.length} rules';
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ));
  }

  /// Returns true when the load SUCCEEDED, false when it failed.
  ///
  /// The return value exists so [_refreshFromUserAction] can tell the two apart
  /// (PR #292 review). This method surfaces its own failure SnackBar and then
  /// returns normally, so without a signal the caller saw an unchanged list and
  /// cheerfully reported "No changes" -- over the top of the error message.
  Future<bool> _loadRules() async {
    setState(() => _isLoading = true);
    var ok = true;
    try {
      final ruleSet = await _store.loadRules();
      _rules = List.from(ruleSet.rules);
      _rules.sort((a, b) {
        // Sort by execution order, then by sourceDomain/name
        final orderCompare = a.executionOrder.compareTo(b.executionOrder);
        if (orderCompare != 0) return orderCompare;
        final aDisplay = a.sourceDomain ?? a.name;
        final bDisplay = b.sourceDomain ?? b.name;
        return aDisplay.compareTo(bDisplay);
      });
      _applyFilter();
    } catch (e) {
      ok = false;
      _logger.e('Failed to load rules', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load rules: $e')),
        );
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
    return ok;
  }

  void _applyFilter() {
    // S38-CI-3: the filtered list is about to be rebuilt, so any row
    // selection indices would point at stale rows. Reset selection on
    // every filter / search / reload. (This method is the single
    // funnel for all filtered-list rebuilds on this screen.)
    clearRowSelection();
    _filteredRules = _rules.where((rule) {
      // Category filter (null categories bucket under _uncategorizedKey,
      // matching _getCategoryCounts and the uncategorized filter chip).
      if (_selectedCategories.isNotEmpty) {
        final cat = rule.patternCategory ?? _uncategorizedKey;
        if (!_selectedCategories.contains(cat)) return false;
      }

      // SubType filter -- Header / From sub-types only (Sprint 74 MV: a
      // subject or body rule sharing a sub-type value must not appear under
      // a Header / From chip).
      if (_selectedSubTypes.isNotEmpty) {
        final sub = rule.patternSubType ?? '';
        if (rule.patternCategory != 'header_from' ||
            !_selectedSubTypes.contains(sub)) {
          return false;
        }
      }

      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final displayName = (rule.sourceDomain ?? rule.name).toLowerCase();
        final ruleName = rule.name.toLowerCase();
        if (!displayName.contains(query) && !ruleName.contains(query)) return false;
      }

      return true;
    }).toList();
  }

  /// Count rules per category
  Map<String, int> _getCategoryCounts() {
    final counts = <String, int>{};
    for (final rule in _rules) {
      final cat = rule.patternCategory ?? _uncategorizedKey;
      counts[cat] = (counts[cat] ?? 0) + 1;
    }
    return counts;
  }

  /// Count Header / From rules per sub-type (the chips are Header / From
  /// only; Sprint 74 MV -- counting every category made "Exact Domain" read
  /// 46 when 14 rules were header exact-domain rules).
  Map<String, int> _getSubTypeCounts() {
    final counts = <String, int>{};
    for (final rule in _rules) {
      if (rule.patternCategory != 'header_from') continue;
      final sub = rule.patternSubType ?? 'unknown';
      counts[sub] = (counts[sub] ?? 0) + 1;
    }
    return counts;
  }

  Future<void> _toggleRule(Rule rule) async {
    // F298: taken before any await so the reload does not depend on context.
    final provider = Provider.of<RuleSetProvider>(context, listen: false);
    try {
      final updatedRule = Rule(
        name: rule.name,
        enabled: !rule.enabled,
        isLocal: rule.isLocal,
        executionOrder: rule.executionOrder,
        conditions: rule.conditions,
        actions: rule.actions,
        exceptions: rule.exceptions,
        metadata: rule.metadata,
        patternCategory: rule.patternCategory,
        patternSubType: rule.patternSubType,
        sourceDomain: rule.sourceDomain,
      );
      await _store.updateRule(updatedRule);
      _logger.i('${rule.enabled ? "Disabled" : "Enabled"} rule: ${rule.name}');
      // F298: the in-memory rules must follow the database.
      final reloadNote = await reloadRulesAfterWrite(provider);
      if (reloadNote.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rule updated$reloadNote')),
        );
      }
      await _loadRules();
    } catch (e) {
      _logger.e('Failed to toggle rule', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update rule: $e')),
        );
      }
    }
  }

  Future<void> _deleteRule(Rule rule) async {
    final provider = Provider.of<RuleSetProvider>(context, listen: false); // F298
    final displayName = rule.sourceDomain ?? rule.name;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Rule'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Are you sure you want to delete this rule?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                // F210: was Colors.grey.shade100 under a colourless
                // TextStyle -- the rule name being deleted was unreadable in
                // dark mode, in the dialog that asks you to confirm it.
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                displayName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace'),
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
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _store.deleteRule(rule.name);
        _logger.i('Deleted rule: ${rule.name}');
        // F298: the in-memory rules must follow the database.
        final reloadNote = await reloadRulesAfterWrite(provider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Deleted: $displayName$reloadNote')),
          );
        }
        await _loadRules();
      } catch (e) {
        _logger.e('Failed to delete rule', error: e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      }
    }
  }

  void _showRuleDetails(Rule rule) {
    final displayName = rule.sourceDomain ?? rule.name;
    final categoryLabel = _categoryLabels[rule.patternCategory] ?? rule.patternCategory ?? _uncategorizedLabel;
    // Copilot review (PR #278): the legacy fallback belongs to the CATEGORY.
    // A null sub-type on a categorized rule (e.g. category 'body', no
    // sub-type) is simply "not applicable" -- labeling it
    // "Uncategorized (legacy)" both contradicts the tile (which renders the
    // category alone when the sub-type is empty) and mislabels a
    // partially-classified rule as legacy. Only a rule with NO category is
    // legacy-uncategorized.
    final subTypeLabel = _displaySubTypeLabels[rule.patternSubType] ??
        rule.patternSubType ??
        (rule.patternCategory == null ? _uncategorizedLabel : 'Not applicable');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              rule.enabled ? Icons.check_circle : Icons.cancel,
              color: rule.enabled ? Colors.green : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SelectableText(
                displayName,
                style: const TextStyle(fontSize: 16, fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
        // Sprint 33 fix: dialogs in Flutter sit in a separate overlay and
        // are not covered by the screen-level SelectionArea. Wrap the dialog
        // body in its own SelectionArea so users can copy rule/pattern text.
        content: SelectionArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailSection('Status', rule.enabled ? 'Enabled' : 'Disabled'),
                _detailSection('Category', categoryLabel),
                _detailSection('Sub-Type', subTypeLabel),
                _detailSection('Action', _getActionLabel(rule)),
                _detailSection('Exec Order', '${rule.executionOrder}'),
                if (rule.name != displayName) _detailSection('Rule Name', rule.name),

                const SizedBox(height: 12),
                const Text(
                  'Pattern',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                if (rule.conditions.header.isNotEmpty)
                  _patternList('Header', rule.conditions.header),
                if (rule.conditions.from.isNotEmpty)
                  _patternList('From', rule.conditions.from),
                if (rule.conditions.subject.isNotEmpty)
                  _patternList('Subject', rule.conditions.subject),
                if (rule.conditions.body.isNotEmpty)
                  _patternList('Body', rule.conditions.body),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          // F35 (Sprint 40): navigate to RuleEditScreen pre-populated with
          // this rule's current values.
          OutlinedButton.icon(
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Edit'),
            onPressed: () {
              Navigator.pop(ctx);
              _openRuleInEditScreen(rule);
            },
          ),
          // Sub-feature 3 (F25): navigate to RuleTestScreen pre-filled with
          // this rule's first condition pattern and condition type.
          OutlinedButton.icon(
            icon: const Icon(Icons.science, size: 16),
            label: const Text('Test'),
            onPressed: () {
              Navigator.pop(ctx);
              _openRuleInTestTool(rule);
            },
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _toggleRule(rule);
            },
            child: Text(rule.enabled ? 'Disable' : 'Enable'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteRule(rule);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Navigate to RuleTestScreen pre-filled with [rule]'s first condition.
  ///
  /// Maps the rule's [patternCategory] to a RuleTestScreen condition type:
  /// - `header_from` -> `'from'`  (header patterns match the From address)
  /// - `subject`     -> `'subject'`
  /// - `body`        -> `'body'`
  ///
  /// The first pattern from the matching condition list is used as
  /// [initialPattern]. If no patterns are available the screen opens without
  /// a pre-filled pattern.
  void _openRuleInTestTool(Rule rule) {
    // Pick the condition type and extract the first pattern.
    final category = rule.patternCategory ?? '';
    String conditionType;
    String? firstPattern;

    if (category == 'subject' && rule.conditions.subject.isNotEmpty) {
      conditionType = 'subject';
      firstPattern = rule.conditions.subject.first;
    } else if (category == 'body' && rule.conditions.body.isNotEmpty) {
      conditionType = 'body';
      firstPattern = rule.conditions.body.first;
    } else if (rule.conditions.header.isNotEmpty) {
      conditionType = 'from';
      firstPattern = rule.conditions.header.first;
    } else if (rule.conditions.from.isNotEmpty) {
      conditionType = 'from';
      firstPattern = rule.conditions.from.first;
    } else {
      conditionType = 'from';
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RuleTestScreen(
          initialPattern: firstPattern,
          initialConditionType: conditionType,
        ),
      ),
    );
  }

  /// F35 (Sprint 40): navigate to RuleEditScreen pre-populated with [rule].
  ///
  /// On return, refreshes the rule list when the edit was saved (result == true).
  Future<void> _openRuleInEditScreen(Rule rule) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RuleEditScreen(
          rule: rule,
          store: _store,
        ),
      ),
    );
    if (result == true) {
      await _loadRules();
    }
  }

  Widget _detailSection(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _patternList(String category, List<String> patterns) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$category:',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          ...patterns.map(
            (p) => Padding(
              padding: const EdgeInsets.only(left: 8, top: 2),
              child: SelectableText(
                p,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getActionLabel(Rule rule) {
    if (rule.actions.delete) return 'Delete';
    if (rule.actions.moveToFolder != null) {
      return 'Move to ${rule.actions.moveToFolder}';
    }
    if (rule.actions.assignToCategory != null) {
      return 'Categorize as ${rule.actions.assignToCategory}';
    }
    return 'No action';
  }

  IconData _getCategoryIcon(String? category) {
    switch (category) {
      case 'header_from':
        return Icons.alternate_email;
      case 'subject':
        return Icons.subject;
      case 'body':
        return Icons.article_outlined;
      default:
        return Icons.rule;
    }
  }

  Color _getSubTypeColor(String? subType) {
    switch (subType) {
      case 'entire_domain':
        return Colors.blue.shade700;
      case 'exact_domain':
        return Colors.teal.shade700;
      case 'exact_email':
        return Colors.purple.shade700;
      case 'top_level_domain':
        return Colors.orange.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryCounts = _getCategoryCounts();
    final subTypeCounts = _getSubTypeCounts();
    final hasFilters = _selectedCategories.isNotEmpty || _selectedSubTypes.isNotEmpty;

    return SystemInsetWrapper(
      child: Scaffold(
        appBar: AppBarWithExit(
          title: const Text('Manage Rules'),
          fitTitle: true,
          // F134 (Sprint 52): canonical order via the ONE shared builder. Help
          // was FIRST here, ahead of three screen-specific actions -- the exact
          // inverse of the rule (screen-specific first, Help last). The three
          // screen-specific actions keep their existing relative order as
          // `leading`.
          actions: StandardAppBarActions.build(
            context: context,
            helpSection: HelpSection.manageRules,
            includeNoRuleReview: false,
            includeScanHistory: false,
            includeAccounts: false,
            includeSettings: false,
            leading: [
              IconButton(
                icon: const Icon(Icons.science),
                tooltip: 'Test a pattern against sample emails',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RuleTestScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Reload rules from the database',
                onPressed: _refreshFromUserAction,
              ),
              // Sprint 37 round 6: filter-aware bulk export. Exports the
              // currently-shown subset (search + filter chips applied) as CSV.
              // Respects the "filter is the selection" UX -- power users
              // narrow the list to what they want, then export.
              IconButton(
                icon: const Icon(Icons.file_download_outlined),
                tooltip: _filteredRules.isEmpty
                    ? 'Nothing to export'
                    : 'Export ${_filteredRules.length} shown rule${_filteredRules.length == 1 ? '' : 's'} as CSV',
                onPressed: _filteredRules.isEmpty ? null : _exportFilteredRules,
              ),
            ],
          ),
        ),
        // Sprint 38 F84 Sub-task A (Issue #253): Ctrl+A / Cmd+A copies the
        // ENTIRE filtered rule list to clipboard, not just the viewport
        // subset. Bypasses Flutter's selection model -- writes joined row
        // text directly.
        //
        // Sprint 39 S38-CI-3 (Sub-tasks B/C): when the user has made a
        // multi-region row selection (Shift+Click extend / Ctrl+Click
        // disjoint), Ctrl+A copies just the SELECTED rows. With no row
        // selection it falls back to copying the whole filtered list (the
        // original Sub-task A behavior).
        body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.max,
        children: [
          const ScreenVersionLine(),
          Expanded(child: CopyAllShortcut(
          itemLabel: 'rules',
          textBuilder: () {
            if (_filteredRules.isEmpty) return '';
            final indices = hasRowSelection
                ? selectedRowIndices
                : List<int>.generate(_filteredRules.length, (i) => i);
            return indices.map((i) {
              final rule = _filteredRules[i];
              final name = rule.sourceDomain ?? rule.name;
              final pattern = (rule.conditions.header.isNotEmpty
                      ? rule.conditions.header.join('; ')
                      : (rule.conditions.from.isNotEmpty
                          ? rule.conditions.from.join('; ')
                          : (rule.conditions.subject.isNotEmpty
                              ? rule.conditions.subject.join('; ')
                              : rule.conditions.body.join('; '))));
              return '$name\t$pattern';
            }).join('\n');
          },
          child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search by domain, email, or keyword...',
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
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                    _applyFilter();
                  });
                },
              ),
            ),

            // Category filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.start,
                runAlignment: WrapAlignment.start,
                children: [
                  ..._categoryLabels.entries.map((entry) {
                    final count = categoryCounts[entry.key] ?? 0;
                    final isSelected = _selectedCategories.contains(entry.key);
                    return FilterChip(
                      label: Text('${entry.value} ($count)'),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedCategories.add(entry.key);
                          } else {
                            _selectedCategories.remove(entry.key);
                          }
                          _applyFilter();
                        });
                      },
                      selectedColor: Colors.blue.shade100,
                      checkmarkColor: Colors.blue.shade800,
                    );
                  }),
                  // F124: legacy uncategorized rules get their own filter chip
                  // (shown only when such rules exist).
                  if ((categoryCounts[_uncategorizedKey] ?? 0) > 0)
                    FilterChip(
                      label: Text(
                          '$_uncategorizedLabel (${categoryCounts[_uncategorizedKey]})'),
                      selected: _selectedCategories.contains(_uncategorizedKey),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedCategories.add(_uncategorizedKey);
                          } else {
                            _selectedCategories.remove(_uncategorizedKey);
                          }
                          _applyFilter();
                        });
                      },
                      selectedColor: Colors.blue.shade100,
                      checkmarkColor: Colors.blue.shade800,
                    ),
                  if (hasFilters)
                    ActionChip(
                      label: const Text('Clear'),
                      avatar: const Icon(Icons.clear, size: 16),
                      onPressed: () {
                        setState(() {
                          _selectedCategories.clear();
                          _selectedSubTypes.clear();
                          _applyFilter();
                        });
                      },
                    ),
                ],
              ),
              ),
            ),

            // Sub-type filter chips (header_from scope only -- subject/body
            // rules do not have these sub-types)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Header / From sub-types:',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.start,
                runAlignment: WrapAlignment.start,
                children: _subTypeLabels.entries.map((entry) {
                  final count = subTypeCounts[entry.key] ?? 0;
                  if (count == 0) return const SizedBox.shrink();
                  final isSelected = _selectedSubTypes.contains(entry.key);
                  return FilterChip(
                    label: Text('${entry.value} ($count)'),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedSubTypes.add(entry.key);
                        } else {
                          _selectedSubTypes.remove(entry.key);
                        }
                        _applyFilter();
                      });
                    },
                    selectedColor: Colors.teal.shade100,
                    checkmarkColor: Colors.teal.shade800,
                  );
                }).toList(),
              ),
              ),
            ),

            const SizedBox(height: 4),

            // Summary bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    hasFilters || _searchQuery.isNotEmpty
                        ? '${_filteredRules.length} of ${_rules.length} shown'
                        : '${_rules.length} rules',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      Icons.add_circle,
                      // ADR-0037: use theme color so dark mode + high-contrast
                      // mode get appropriate adjustments automatically.
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    iconSize: 24,
                    tooltip: 'Add block rule',
                    visualDensity: VisualDensity.compact,
                    onPressed: () async {
                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ManualRuleCreateScreen(
                            mode: ManualRuleMode.blockRule,
                          ),
                        ),
                      );
                      if (result == true) {
                        await _loadRules();
                      }
                    },
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_rules.where((r) => r.enabled).length} active',
                      style: TextStyle(fontSize: 12, color: Colors.green.shade700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Rules list
            // Sprint 37 Phase 7 Imp-1 (round 2): wrap the list in a single
            // SelectionArea so a drag selection can span MULTIPLE rows and
            // both fields per row. Per-row SelectableText creates isolated
            // selection scopes (Round 1 issue: only one field selectable
            // at a time). SelectionArea + plain Text widgets share one
            // selection so users can sweep-select N rules at once.
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredRules.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _searchQuery.isEmpty && !hasFilters
                                    ? Icons.rule
                                    : Icons.search_off,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchQuery.isEmpty && !hasFilters
                                    ? 'No rules configured'
                                    : 'No rules match current filters',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                      : SelectionArea(
                          child: RefreshIndicator(
                            onRefresh: _loadRules,
                            child: ListView.builder(
                              itemCount: _filteredRules.length,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              itemBuilder: (context, index) {
                                return _buildRuleTile(
                                    _filteredRules[index], index);
                              },
                            ),
                          ),
                        ),
            ),
          ],
        ),
        )),
        ],
      ),
      ),
    );
  }

  Widget _buildRuleTile(Rule rule, int index) {
    final displayName = rule.sourceDomain ?? rule.name;
    final categoryLabel = _categoryLabels[rule.patternCategory] ?? rule.patternCategory ?? _uncategorizedLabel;
    final subTypeLabel = _displaySubTypeLabels[rule.patternSubType] ?? rule.patternSubType ?? '';

    // F188: check if rule has all empty condition lists (invalid -- matches nothing)
    final hasAllEmptyConditions = rule.conditions.from.isEmpty &&
        rule.conditions.header.isEmpty &&
        rule.conditions.subject.isEmpty &&
        rule.conditions.body.isEmpty;

    // Sprint 37 Phase 7 Imp-1 round 6 (Alt-2 final UX, supersedes rounds
    // 1-5b). Design rationale:
    //   - Leading icon is purely decorative (category badge). NOT clickable.
    //     Lower opacity (0.85) so it reads as a label, not a button.
    //   - Trailing affordance is a hover/focus-revealed `info_outline`
    //     IconButton. Hidden by default via AnimatedOpacity so the row body
    //     stays visually clean and the screen-level SelectionArea (round 2)
    //     gets unobstructed access to title/subtitle text for cross-row
    //     drag-select.
    //   - Trailing delete IconButton REMOVED from the row. Delete remains
    //     reachable inside the details dialog (existing button at line ~309
    //     of this file). Net: one fewer accidental-click footgun.
    //   - The IconButton is always present in the widget tree (so layout is
    //     stable + screen readers find it + Tab can focus it) but visually
    //     hidden until the row is hovered or the IconButton itself receives
    //     keyboard focus (Focus.onFocusChange below).
    final isRevealed = _hoveredRuleName == rule.name;
    // S38-CI-3 (Sub-tasks B/C): multi-region row selection.
    //   - GestureDetector.onTap reads the live Shift/Ctrl modifiers and
    //     dispatches to handleRowTap (Shift = extend from anchor,
    //     Ctrl/Cmd = toggle disjoint, plain = single select).
    //   - onPanStart begins a Ctrl-drag (additive range); the per-row
    //     MouseRegion.onEnter extends that drag as the pointer sweeps over
    //     other rows (onEnter still fires while a button is held).
    //   - Selected rows get a theme-tinted highlight so the selection is
    //     visible.
    final isSelected = isRowSelected(index);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      color: isSelected
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
          : null,
      child: MouseRegion(
        onEnter: (_) {
          setState(() => _hoveredRuleName = rule.name);
          handleRowDragTo(index, _filteredRules.length);
        },
        onExit: (_) {
          if (_hoveredRuleName == rule.name) {
            setState(() => _hoveredRuleName = null);
          }
        },
        // F133-S52 R-3 (Sprint 52): the row is a bare GestureDetector, so it
        // announced as an unnamed node -- a screen reader said nothing about
        // WHICH rule it was, and name-based automation could not address it.
        // Wrapped per docs/ACCESSIBILITY_STANDARDS.md §2.
        //
        // Deliberately NOT using `excludeSemantics: true` here (unlike the
        // account rows): this row contains its OWN interactive control -- the
        // trailing "View rule details" IconButton -- and excluding descendants
        // would swallow it. `container: true` names the row while leaving that
        // button independently reachable.
        //
        // `onTap` on the Semantics node mirrors the GestureDetector's, so the
        // named node is genuinely ACTIVATABLE (the Sprint 51 defect: named but
        // unclickable). The GestureDetector keeps its own handlers, so mouse
        // input and drag-selection are unchanged.
        child: Semantics(
          container: true,
          button: true,
          label: '$displayName - '
              '${hasAllEmptyConditions ? 'invalid -- matches nothing' : (subTypeLabel.isEmpty ? categoryLabel : '$categoryLabel - $subTypeLabel')}'
              '${rule.enabled ? '' : ' (disabled)'}',
          hint: 'View rule details',
          onTap: () => handleRowTap(index, _filteredRules.length),
          child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => handleRowTap(index, _filteredRules.length),
          onPanStart: (_) => handleRowDragStart(index, _filteredRules.length),
          onPanEnd: (_) => handleRowDragEnd(),
          onPanCancel: handleRowDragEnd,
          child: ListTile(
          dense: true,
          // Sprint 37 round 7: leading category icon is now ALSO clickable
          // (Harold feedback 2026-05-04). Symmetry with trailing info icon
          // -- both icons open the details dialog with the same hover ring,
          // tooltip, and tap behavior. Wrapped in IconButton with explicit
          // 36x36 SizedBox constraints so the round-5b "tight ListTile.
          // leading constraints collapse the IconButton hit region" failure
          // does not recur.
          leading: SizedBox(
            width: 36,
            height: 36,
            child: IconButton(
              icon: Icon(
                _getCategoryIcon(rule.patternCategory),
                color: rule.enabled
                    ? _getSubTypeColor(rule.patternSubType).withValues(alpha: 0.85)
                    : Colors.grey.shade400,
                size: 20,
                semanticLabel: subTypeLabel.isEmpty
                    ? '$categoryLabel category'
                    : '$categoryLabel category, $subTypeLabel sub-type',
              ),
              tooltip: 'View rule details',
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              onPressed: () => _showRuleDetails(rule),
            ),
          ),
          title: Text(
            displayName,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: rule.enabled ? null : Colors.grey.shade500,
              decoration: rule.enabled ? null : TextDecoration.lineThrough,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            hasAllEmptyConditions
                ? 'invalid -- matches nothing'
                : (subTypeLabel.isEmpty ? categoryLabel : '$categoryLabel - $subTypeLabel'),
            style: TextStyle(
              fontSize: 11,
              color: hasAllEmptyConditions
                  ? Colors.red.shade600
                  : (rule.enabled ? _getSubTypeColor(rule.patternSubType) : Colors.grey.shade400),
            ),
          ),
          trailing: Focus(
            onFocusChange: (hasFocus) {
              if (hasFocus) {
                setState(() => _hoveredRuleName = rule.name);
              }
            },
            child: AnimatedOpacity(
              opacity: isRevealed ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 120),
              child: IconButton(
                icon: const Icon(Icons.info_outline, size: 18),
                tooltip: 'View rule details (Enter)',
                visualDensity: VisualDensity.compact,
                onPressed: () => _showRuleDetails(rule),
              ),
            ),
          ),
          ),
        ),
        ),
      ),
    );
  }

  /// Sprint 37 round 6: export the currently-filtered rule list as a CSV
  /// file. Respects the search query and any active filter chips -- the
  /// "filter is the selection" pattern (Harold's framing). Uses the same
  /// settings-driven export directory + path normalization as
  /// `results_display_screen.dart::_exportResults`.
  Future<void> _exportFilteredRules() async {
    if (_filteredRules.isEmpty) return;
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
      final filename = 'manage_rules_filtered_$timestamp.csv';
      final filePath = '$normalizedPath$separator$filename';

      final buffer = StringBuffer();
      // Sprint 37 round 7: added Pattern column. Pattern joins all the
      // rule's condition lists (header / from / subject / body) with `; `
      // since CSV uses comma as field delimiter and a rule can target
      // multiple condition buckets.
      buffer.writeln('Source Domain,Rule Name,Pattern,Category,Sub-Type,Action,Enabled,Execution Order');
      for (final r in _filteredRules) {
        final domain = _csvEscape(r.sourceDomain ?? '');
        final name = _csvEscape(r.name);
        final pattern = _csvEscape(_collectPatternsForCsv(r));
        final cat = _csvEscape(_categoryLabels[r.patternCategory] ?? r.patternCategory ?? '');
        final sub = _csvEscape(_displaySubTypeLabels[r.patternSubType] ?? r.patternSubType ?? '');
        final action = _csvEscape(_getActionLabel(r));
        final enabled = r.enabled ? 'true' : 'false';
        buffer.writeln('$domain,$name,$pattern,$cat,$sub,$action,$enabled,${r.executionOrder}');
      }
      final file = File(filePath);
      await file.writeAsString(buffer.toString());
      _logger.i('[OK] Exported ${_filteredRules.length} filtered rules to $filePath');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exported ${_filteredRules.length} rule${_filteredRules.length == 1 ? '' : 's'} to $filename'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      _logger.e('Failed to export filtered rules', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  /// Joins all of a rule's condition patterns (header / from / subject /
  /// body) into a single string for the CSV "Pattern" column. Multiple
  /// patterns are separated with `; ` because CSV already uses `,` as the
  /// field delimiter. The cell will be quoted by `_csvEscape` when needed.
  String _collectPatternsForCsv(Rule r) {
    final parts = <String>[
      ...r.conditions.header,
      ...r.conditions.from,
      ...r.conditions.subject,
      ...r.conditions.body,
    ];
    return parts.join('; ');
  }

  /// Sprint 37 round 7: CSV-injection-safe escape (OWASP guidance, Bug
  /// observed by Harold 2026-05-04: rules whose source domain starts with
  /// `-` showed `#NAME?` in Excel because Excel/LibreOffice/Sheets all
  /// interpret cells starting with `=`, `+`, `-`, `@`, tab (`\t`), or CR
  /// (`\r`) as formulas. The fix is to prefix such cells with a single
  /// quote `'` -- spreadsheet apps treat that as a "literal text" hint and
  /// strip it on display, leaving the actual content intact).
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