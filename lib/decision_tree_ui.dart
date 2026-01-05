// File: decision_tree_ui.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import 'package:file_picker/file_picker.dart';
import 'decision_tree_engine.dart';
import 'openai_agent.dart';
import 'app_layouts.dart';

enum DisplayMode {
  basic,
  guided,
  analyst,
  immersive,
}

class EnhancedDecisionTreeUI extends StatefulWidget {
  final ThemeData theme;
  final LayoutStyle layoutStyle;
  final VoidCallback onThemeChange;
  final VoidCallback onLayoutChange;
  final ConfettiController confettiController;

  const EnhancedDecisionTreeUI({
    super.key,
    required this.theme,
    required this.layoutStyle,
    required this.onThemeChange,
    required this.onLayoutChange,
    required this.confettiController,
  });

  @override
  State<EnhancedDecisionTreeUI> createState() => _EnhancedDecisionTreeUIState();
}

class _EnhancedDecisionTreeUIState extends State<EnhancedDecisionTreeUI>
    with SingleTickerProviderStateMixin {
  static const String _debugAssetPath =
      EnhancedDecisionTreeEngine.treeclickAsset;

  bool _showDebug = false;
  bool _debugLoading = false;

  bool _showSafetyPrompts = true;
  bool _showRisk = true;
  bool _showRole = true;
  bool _showTime = true;
  bool _showActions = true;
  bool _showGuards = true;
  bool _showReferences = true;
  bool _showEvidence = true;
  bool _showTags = true;
  bool _showScores = true;
  bool _showLocalization = false;
  bool _showDeepReasoning = true;
  DisplayMode _mode = DisplayMode.guided;

  final OpenAIAgent _aiAgent = OpenAIAgent();
  bool _aiLoading = false;
  String _aiInsight = '';
  final Map<String, String> _aiCache = {};
  bool _aiEnabled = true;

  bool _showLeftSidebar = true;
  bool _showRightSidebar = true;
  bool _showRecentActivity = false;

  Map<String, String> _glossary = {};
  bool _glossaryLoaded = false;

  Map<String, dynamic> _treeclickData = {};
  List<_TreeIssue> _treeIssues = [];
  bool _fixerLoading = false;
  final TextEditingController _importController = TextEditingController();

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _searchRisk = 'any';
  String _searchRole = 'any';
  String _searchTag = 'any';
  bool _searchInMetadata = true;
  bool _searchInNotes = true;

  late AnimationController _animationController;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );
    _fadeIn = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _animationController.forward();
    _loadGlossary();
  }

  @override
  void didUpdateWidget(EnhancedDecisionTreeUI oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layoutStyle != widget.layoutStyle) {
      _animationController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = Provider.of<EnhancedDecisionTreeEngine>(context);
    final errors = engine.assetErrors[_debugAssetPath] ?? [];
    final hasErrors = errors.isNotEmpty;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: widget.theme.scaffoldBackgroundColor,
          body: engine.isLoading
              ? _buildLoadingScreen()
              : engine.intentsMap.isEmpty
                  ? _buildEmptyState(engine)
                  : _buildThemedBackground(
                      engine,
                      FadeTransition(
                        opacity: _fadeIn,
                        child: Row(
                          children: [
                          if (_showLeftSidebar)
                            SizedBox(
                              width: 260,
                              child: _buildLeftSidebar(engine),
                            ),
                          Expanded(
                            child: LayoutSystem.buildLayout(
                              style: widget.layoutStyle,
                              header: _buildHeader(engine, hasErrors),
                              question: _buildQuestionCard(engine),
                                actions: _buildActionPanel(engine),
                                details: _buildDetailsPanel(engine),
                                footer: _buildFooterPanel(engine),
                              ),
                            ),
                          if (_showRightSidebar)
                            SizedBox(
                              width: 300,
                              child: _buildRightSidebar(engine),
                            ),
                        ],
                      ),
                    ),
        ),
        ),
        if (engine.showCelebration)
          Positioned.fill(
            child: ConfettiWidget(
              confettiController: widget.confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.orange,
                Colors.pink,
              ],
            ),
          ),
        if (_showDebug) _buildDebugModal(engine),
      ],
    );
  }

  Widget _buildHeader(EnhancedDecisionTreeEngine engine, bool hasErrors) {
    final layoutName = LayoutSystem.name(widget.layoutStyle);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                widget.theme.colorScheme.primary,
                widget.theme.colorScheme.secondary,
              ],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white.withOpacity(0.15),
                  child: const Icon(Icons.account_tree, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Treeclick Decision Tree',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Layout: $layoutName  |  Nodes: ${engine.intentsMap.length}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildHeaderAction(
                  label: 'Theme',
                  icon: Icons.palette_outlined,
                  onPressed: widget.onThemeChange,
                ),
                const SizedBox(width: 8),
                _buildHeaderAction(
                  label: 'Layout',
                  icon: Icons.view_quilt_outlined,
                  onPressed: widget.onLayoutChange,
                ),
                const SizedBox(width: 8),
                _buildHeaderAction(
                  label: 'Fix & Improve',
                  icon: Icons.build_outlined,
                  onPressed: () => _openFixer(),
                ),
                const SizedBox(width: 8),
                _buildHeaderAction(
                  label: _showLeftSidebar ? 'Hide left' : 'Show left',
                  icon: _showLeftSidebar
                      ? Icons.chevron_left
                      : Icons.chevron_right,
                  onPressed: () => setState(() {
                    _showLeftSidebar = !_showLeftSidebar;
                  }),
                ),
                const SizedBox(width: 8),
                _buildHeaderAction(
                  label: _showRightSidebar ? 'Hide right' : 'Show right',
                  icon: _showRightSidebar
                      ? Icons.chevron_right
                      : Icons.chevron_left,
                  onPressed: () => setState(() {
                    _showRightSidebar = !_showRightSidebar;
                  }),
                ),
                const SizedBox(width: 8),
                _buildModeSelector(),
                const SizedBox(width: 8),
                _buildHeaderAction(
                  label: 'Debug',
                  icon: Icons.bug_report_outlined,
                  onPressed: () => _openDebug(engine),
                ),
              ],
            ),
          ),
        ),
        if (hasErrors) _buildErrorBanner(engine),
      ],
    );
  }

  Widget _buildHeaderAction({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: label,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.white.withOpacity(0.6)),
          padding: const EdgeInsets.all(10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: onPressed,
        child: Icon(icon, size: 18),
      ),
    );
  }

  Widget _buildModeSelector() {
    return DropdownButtonHideUnderline(
      child: DropdownButton<DisplayMode>(
        value: _mode,
        dropdownColor: widget.theme.colorScheme.surface,
        onChanged: (value) {
          if (value == null) return;
          setState(() {
            _mode = value;
          });
        },
        items: const [
          DropdownMenuItem(
            value: DisplayMode.basic,
            child: Text('Basic'),
          ),
          DropdownMenuItem(
            value: DisplayMode.guided,
            child: Text('Guided'),
          ),
          DropdownMenuItem(
            value: DisplayMode.analyst,
            child: Text('Analyst'),
          ),
          DropdownMenuItem(
            value: DisplayMode.immersive,
            child: Text('Immersive'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(EnhancedDecisionTreeEngine engine) {
    final errors = engine.assetErrors[_debugAssetPath] ?? [];
    final errorCount = errors.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: Colors.red.shade700,
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Treeclick has $errorCount issue(s). The app is using valid nodes and skipping invalid ones.',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: () => _openDebug(engine),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('View details'),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftSidebar(EnhancedDecisionTreeEngine engine) {
    final total = engine.intentsMap.length;
    final visited = engine.decisionPath.toSet().length;
    final percent = total == 0 ? 0 : (visited / total * 100).round();
    final history = engine.decisionHistory.reversed.toList();

    return Container(
      color: widget.theme.colorScheme.surfaceVariant.withOpacity(0.2),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Progress',
                style: widget.theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: total == 0 ? 0 : visited / total,
                minHeight: 8,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(height: 8),
              Text('Visited: $visited / $total ($percent%)'),
              const SizedBox(height: 12),
              _buildDecisionHelper(engine),
              if (_mode == DisplayMode.basic) ...[
                const Spacer(),
              ] else ...[
                const SizedBox(height: 16),
                Text(
                  'Path',
                  style: widget.theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: engine.decisionPath
                          .map((node) => Chip(
                                label: Text(node),
                                backgroundColor: widget
                                    .theme.colorScheme.primary.withOpacity(0.12),
                              ))
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _showRecentActivity,
                  title: const Text('Recent activity'),
                  onChanged: (value) => setState(() {
                    _showRecentActivity = value;
                  }),
                ),
                if (_showRecentActivity) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 180,
                    child: history.isEmpty
                        ? const Center(child: Text('No activity yet.'))
                        : ListView.separated(
                            itemCount: history.length.clamp(0, 8),
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = history[index];
                              final intentId =
                                  item['intentId']?.toString() ?? '';
                              return ListTile(
                                dense: true,
                                title: Text(
                                  item['question']?.toString() ?? 'Unknown',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${item['action'] ?? ''}'
                                  '${item['decision'] != null ? ' (${item['decision']})' : ''}',
                                ),
                                onTap: intentId.isEmpty
                                    ? null
                                    : () {
                                        engine.navigateToIntent(intentId);
                                        if (_aiCache.containsKey(intentId)) {
                                          setState(() {
                                            _aiInsight =
                                                _aiCache[intentId] ?? '';
                                          });
                                        }
                                      },
                              );
                            },
                          ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDecisionHelper(EnhancedDecisionTreeEngine engine) {
    final intent = engine.currentIntent as Map<String, dynamic>?;
    if (intent == null) return const SizedBox.shrink();
    final yesId = intent['on_yes']?.toString();
    final noId = intent['on_no']?.toString();
    if (yesId == null && noId == null) return const SizedBox.shrink();

    final yesText = _decisionPreviewText(engine, yesId);
    final noText = _decisionPreviewText(engine, noId);
    final yesColor = widget.theme.colorScheme.primary;
    final yesTextColor = widget.theme.colorScheme.onPrimary;
    final noColor = widget.theme.colorScheme.secondary;
    final noTextColor = widget.theme.colorScheme.onSecondary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.theme.colorScheme.surface.withOpacity(0.75),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.theme.colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Decision helper',
            style: widget.theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildDecisionLine(
            label: 'If Yes',
            text: yesText,
            backgroundColor: yesColor,
            textColor: yesTextColor,
          ),
          const SizedBox(height: 8),
          _buildDecisionLine(
            label: 'If No',
            text: noText,
            backgroundColor: noColor,
            textColor: noTextColor,
          ),
        ],
      ),
    );
  }

  Widget _buildDecisionLine({
    required String label,
    required String text,
    required Color backgroundColor,
    required Color textColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: widget.theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: backgroundColor,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            text,
            style: widget.theme.textTheme.bodySmall?.copyWith(
                  color: textColor,
                ) ??
                TextStyle(color: textColor, fontSize: 12),
          ),
        ),
      ],
    );
  }

  String _decisionPreviewText(
    EnhancedDecisionTreeEngine engine,
    String? targetId,
  ) {
    if (targetId == null || targetId.isEmpty) {
      return 'No next step defined.';
    }
    final intent = engine.intentsMap[targetId];
    if (intent == null) {
      return 'Missing node "$targetId".';
    }
    final question = intent['question']?.toString().trim();
    if (question != null && question.isNotEmpty) {
      return question;
    }
    final name = intent['name']?.toString().trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    return 'Next node: $targetId';
  }

  Widget _buildRightSidebar(EnhancedDecisionTreeEngine engine) {
    final intent = engine.currentIntent as Map<String, dynamic>?;
    final metadata = _readMap(intent?['metadata']);
    final context = _readMap(intent?['context']);
    final risk = _readMap(intent?['risk']);
    final availableTags = _getAllTags(engine);
    final availableRoles = _getAllRoles(engine);
    final results = _filterIntents(engine);

    return Container(
      color: widget.theme.colorScheme.surfaceVariant.withOpacity(0.15),
      child: SafeArea(
        left: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Search',
                style: widget.theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search nodes, tags, roles...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
                onChanged: (value) => setState(() {
                  _searchQuery = value.trim();
                }),
              ),
              if (_mode == DisplayMode.basic) ...[
                const SizedBox(height: 8),
                Expanded(child: _buildSearchResults(engine, results)),
              ] else ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _searchRisk,
                        decoration: const InputDecoration(labelText: 'Risk'),
                        items: const [
                          DropdownMenuItem(value: 'any', child: Text('Any')),
                          DropdownMenuItem(value: 'low', child: Text('Low')),
                          DropdownMenuItem(
                              value: 'medium', child: Text('Medium')),
                          DropdownMenuItem(value: 'high', child: Text('High')),
                        ],
                        onChanged: (value) => setState(() {
                          _searchRisk = value ?? 'any';
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _searchRole,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: [
                          const DropdownMenuItem(
                              value: 'any', child: Text('Any')),
                          ...availableRoles.map(
                            (role) => DropdownMenuItem(
                              value: role,
                              child: Text(role),
                            ),
                          ),
                        ],
                        onChanged: (value) => setState(() {
                          _searchRole = value ?? 'any';
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _searchTag,
                  decoration: const InputDecoration(labelText: 'Tag'),
                  items: [
                    const DropdownMenuItem(value: 'any', child: Text('Any')),
                    ...availableTags.map(
                      (tag) => DropdownMenuItem(
                        value: tag,
                        child: Text(tag),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _searchTag = value ?? 'any';
                  }),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _searchInMetadata,
                        title: const Text('Metadata'),
                        onChanged: (value) => setState(() {
                          _searchInMetadata = value;
                        }),
                      ),
                    ),
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _searchInNotes,
                        title: const Text('Notes'),
                        onChanged: (value) => setState(() {
                          _searchInNotes = value;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  flex: 2,
                  child: _buildSearchResults(engine, results),
                ),
                const Divider(height: 24),
                Text(
                  'Feature Toggles',
                  style: widget.theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    children: [
                      SwitchListTile(
                        value: _showSafetyPrompts,
                        title: const Text('Safety prompts'),
                        onChanged: (value) => setState(() {
                          _showSafetyPrompts = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showRisk,
                        title: const Text('Risk level'),
                        onChanged: (value) => setState(() {
                          _showRisk = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showRole,
                        title: const Text('Roles'),
                        onChanged: (value) => setState(() {
                          _showRole = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showTime,
                        title: const Text('Time estimates'),
                        onChanged: (value) => setState(() {
                          _showTime = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showActions,
                        title: const Text('Actions'),
                        onChanged: (value) => setState(() {
                          _showActions = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showGuards,
                        title: const Text('Guards'),
                        onChanged: (value) => setState(() {
                          _showGuards = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showReferences,
                        title: const Text('References'),
                        onChanged: (value) => setState(() {
                          _showReferences = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showEvidence,
                        title: const Text('Evidence'),
                        onChanged: (value) => setState(() {
                          _showEvidence = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showTags,
                        title: const Text('Tags'),
                        onChanged: (value) => setState(() {
                          _showTags = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showScores,
                        title: const Text('Scores'),
                        onChanged: (value) => setState(() {
                          _showScores = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showLocalization,
                        title: const Text('Localization'),
                        onChanged: (value) => setState(() {
                          _showLocalization = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _showDeepReasoning,
                        title: const Text('Deep reasoning'),
                        onChanged: (value) => setState(() {
                          _showDeepReasoning = value;
                        }),
                      ),
                      SwitchListTile(
                        value: _aiEnabled,
                        title: const Text('AI insights'),
                        onChanged: (value) => setState(() {
                          _aiEnabled = value;
                        }),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 24),
                Text(
                  'Active Node',
                  style: widget.theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildKeyValue('ID', engine.currentIntentId ?? 'Unknown'),
                _buildKeyValue('Domain', context['domain']?.toString() ?? '-'),
                _buildKeyValue('Type', context['type']?.toString() ?? '-'),
                if (_showRisk)
                  _buildKeyValue(
                      'Risk', risk['level']?.toString() ?? 'unknown'),
                _buildKeyValue(
                    'Version', metadata['version']?.toString() ?? '-'),
                const Divider(height: 24),
                _buildAIInsights(engine),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(
      EnhancedDecisionTreeEngine engine, List<Map<String, dynamic>> results) {
    if (_searchQuery.isEmpty && _searchRisk == 'any' && _searchRole == 'any' &&
        _searchTag == 'any') {
      return const Center(child: Text('Enter search criteria.'));
    }

    if (results.isEmpty) {
      return const Center(child: Text('No matching nodes.'));
    }

    return ListView.separated(
      itemCount: results.length.clamp(0, 25),
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = results[index];
        final id = item['id']?.toString() ?? 'unknown';
        final question = item['question']?.toString() ?? '';
        return ListTile(
          dense: true,
          title: Text(id, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(question, maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () {
            engine.navigateToIntent(id);
            if (_aiCache.containsKey(id)) {
              setState(() {
                _aiInsight = _aiCache[id] ?? '';
              });
            }
          },
        );
      },
    );
  }

  Widget _buildAIInsights(EnhancedDecisionTreeEngine engine) {
    if (!_aiEnabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI Insights',
            style: widget.theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'AI insights are disabled.',
            style: widget.theme.textTheme.bodySmall,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'AI Insights',
              style: widget.theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            if (_aiInsight.isNotEmpty)
              IconButton(
                tooltip: 'Copy insight',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _aiInsight));
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('AI insight copied')),
                  );
                },
                icon: const Icon(Icons.copy),
              ),
            TextButton(
              onPressed: _aiLoading ? null : () => _requestAIInsight(engine),
              child: _aiLoading
                  ? const Text('Loading...')
                  : const Text('Generate'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 160,
          child: SingleChildScrollView(
            child: _aiInsight.isEmpty
                ? Text(
                    'Generate a concise summary, risks, and next-step guidance.',
                    style: widget.theme.textTheme.bodySmall,
                  )
                : Text(
                    _aiInsight,
                    style: widget.theme.textTheme.bodyMedium,
                  ),
          ),
        ),
        const SizedBox(height: 12),
        _buildAIInsightViz(engine),
      ],
    );
  }

  Future<void> _requestAIInsight(EnhancedDecisionTreeEngine engine) async {
    final intent = engine.currentIntent as Map<String, dynamic>?;
    final question = intent?['question']?.toString().trim() ?? '';
    final nodeId = engine.currentIntentId ?? 'unknown';
    final risk = _readMap(intent?['risk'])['level']?.toString() ?? 'unknown';
    final roles = _readList(intent?['roles']);
    final context = _readMap(intent?['context']);
    final domain = context['domain']?.toString() ?? 'general';

    if (question.isEmpty) {
      setState(() {
        _aiInsight = 'No question available to summarize.';
      });
      return;
    }

    final cached = _aiCache[nodeId];
    if (cached != null && cached.isNotEmpty) {
      setState(() {
        _aiInsight = cached;
      });
      return;
    }

    setState(() {
      _aiLoading = true;
    });

    final glossaryPrompt = _buildGlossaryPrompt();
    final prompt = '''
Summarize the decision step and provide:
- concise explanation
- key risk/safety notes
- suggested next actions

$glossaryPrompt

Node: $nodeId
Domain: $domain
Risk: $risk
Roles: ${roles.isEmpty ? 'none' : roles.join(', ')}
Question: $question
''';

    final response = await _aiAgent.getAIResponse(
      prompt,
      context: 'Treeclick AI Insights',
    );

    if (!mounted) return;
    setState(() {
      _aiLoading = false;
      _aiInsight = response;
      _aiCache[nodeId] = response;
    });
  }

  Future<void> _loadGlossary() async {
    if (_glossaryLoaded) return;
    try {
      final data = await rootBundle.loadString('assets/glossary.json');
      final decoded = jsonDecode(data);
      if (decoded is Map) {
        _glossary = decoded.map(
          (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
        );
      }
    } catch (_) {
      _glossary = {};
    }
    _glossaryLoaded = true;
  }

  String _buildGlossaryPrompt() {
    if (!_glossaryLoaded || _glossary.isEmpty) {
      return 'Glossary: unavailable. Do not guess abbreviations; mark unknowns.';
    }

    final defined = <String, String>{};
    final undefined = <String>[];
    _glossary.forEach((key, value) {
      if (value.trim().isEmpty) {
        undefined.add(key);
      } else {
        defined[key] = value.trim();
      }
    });

    final definedLines = defined.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join('\n');
    final undefinedList = undefined.take(50).join(', ');

    return '''
Glossary (use definitions; do not guess unknown abbreviations):
$definedLines
Undefined abbreviations (if encountered, state \"unknown\"): $undefinedList
''';
  }

  List<String> _getAllTags(EnhancedDecisionTreeEngine engine) {
    final tags = <String>{};
    engine.intentsMap.forEach((_, value) {
      final list = _readList(value['tags']);
      tags.addAll(list);
    });
    final sorted = tags.toList()..sort();
    return sorted;
  }

  List<String> _getAllRoles(EnhancedDecisionTreeEngine engine) {
    final roles = <String>{};
    engine.intentsMap.forEach((_, value) {
      final list = _readList(value['roles']);
      roles.addAll(list);
    });
    final sorted = roles.toList()..sort();
    return sorted;
  }

  List<Map<String, dynamic>> _filterIntents(
      EnhancedDecisionTreeEngine engine) {
    final query = _searchQuery.toLowerCase();
    final results = <Map<String, dynamic>>[];

    engine.intentsMap.forEach((_, value) {
      final intent = value as Map<String, dynamic>;
      final id = intent['id']?.toString() ?? '';
      final question = intent['question']?.toString() ?? '';
      final name = intent['name']?.toString() ?? '';
      final tags = _readList(intent['tags']);
      final roles = _readList(intent['roles']);
      final risk = _readMap(intent['risk'])['level']?.toString() ?? 'unknown';
      final references = _readList(intent['references']);
      final actions = _readList(intent['actions']);
      final guards = _readList(intent['guards']);
      final evidence = _readList(intent['evidence_required']);
      final metadata = _readMap(intent['metadata']);
      final notes = intent['advice']?.toString() ?? '';

      if (_searchRisk != 'any' && risk != _searchRisk) return;
      if (_searchRole != 'any' && !roles.contains(_searchRole)) return;
      if (_searchTag != 'any' && !tags.contains(_searchTag)) return;

      if (query.isEmpty) {
        results.add(intent);
        return;
      }

      final haystack = <String>[
        id,
        name,
        question,
        ...tags,
        ...roles,
        ...references,
        ...actions,
        ...guards,
        ...evidence,
      ];

      if (_searchInNotes && notes.isNotEmpty) {
        haystack.add(notes);
      }

      if (_searchInMetadata) {
        haystack.addAll(metadata.values.map((e) => e.toString()));
      }

      final match = haystack.any(
        (value) => value.toLowerCase().contains(query),
      );

      if (match) results.add(intent);
    });

    results.sort((a, b) {
      final aid = a['id']?.toString() ?? '';
      final bid = b['id']?.toString() ?? '';
      return aid.compareTo(bid);
    });

    return results;
  }

  Widget _buildQuestionCard(EnhancedDecisionTreeEngine engine) {
    final intent = engine.currentIntent as Map<String, dynamic>?;
    final question = intent?['question']?.toString().trim();
    final nodeId = engine.currentIntentId ?? 'Unknown';
    final explanations = _readList(intent?['explanations']);
    final reasoning = _readMap(intent?['reasoning']);
    final confidence = reasoning['confidence']?.toString() ?? '0.5';

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Card(
        key: ValueKey(nodeId),
        elevation: 8,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [
                widget.theme.colorScheme.surface,
                widget.theme.colorScheme.surfaceVariant.withOpacity(0.4),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: widget.theme.colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Node: $nodeId',
                      style: widget.theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: widget.theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_showDeepReasoning && explanations.isNotEmpty)
                    Tooltip(
                      message: explanations.join('\n'),
                      child: const Icon(Icons.info_outline),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_mode != DisplayMode.basic)
                _buildConfidenceBar(confidence),
              const SizedBox(height: 12),
              Text(
                question?.isNotEmpty == true
                    ? question!
                    : 'No question available for this node.',
                style: widget.theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              if (intent?['advice'] != null && _mode != DisplayMode.basic)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: widget.theme.colorScheme.primaryContainer
                        .withOpacity(0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    intent?['advice']?.toString() ?? '',
                    style: widget.theme.textTheme.bodyMedium,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionPanel(EnhancedDecisionTreeEngine engine) {
    final canYes = engine.hasYesOption;
    final canNo = engine.hasNoOption;
    final isAtEnd = engine.isAtEnd;
    final currentId = engine.currentIntentId ?? '';
    final isSafetyInfo = currentId.endsWith('_info');

    return Column(
      children: [
        if (isSafetyInfo && !_showSafetyPrompts)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => engine.handleDecision(true),
              icon: const Icon(Icons.skip_next),
              label: const Text('Skip safety prompt'),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: canYes ? () => engine.handleDecision(true) : null,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Yes'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: widget.theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: canNo ? () => engine.handleDecision(false) : null,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('No'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: widget.theme.colorScheme.secondary,
                  foregroundColor: widget.theme.colorScheme.onSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: engine.canGoBack ? engine.goBack : null,
                icon: const Icon(Icons.undo),
                label: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: engine.resetTree,
                icon: const Icon(Icons.restart_alt),
                label: Text(isAtEnd ? 'Restart' : 'Reset'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailsPanel(EnhancedDecisionTreeEngine engine) {
    if (_mode == DisplayMode.basic) {
      return _buildModeCard(
        title: 'Basic mode',
        message: 'Switch to Guided or Analyst for more detail.',
      );
    }

    final intent = engine.currentIntent as Map<String, dynamic>?;
    final risk = _readMap(intent?['risk']);
    final metadata = _readMap(intent?['metadata']);
    final context = _readMap(intent?['context']);
    final guards = _readList(intent?['guards']);
    final actions = _readList(intent?['actions']);
    final references = _readList(intent?['references']);
    final evidence = _readList(intent?['evidence_required']);
    final tags = _readList(intent?['tags']);
    final scores = _readMap(intent?['scores']);
    final localization = _readMap(intent?['localization']);
    final timeEstimate = intent?['time_estimate_min']?.toString() ?? '-';
    final roles = _readList(intent?['roles']);
    final reasoning = _readMap(intent?['reasoning']);
    final transitions = _readListDynamic(intent?['transitions']);
    final related = _readList(intent?['related_nodes']);
    final fallback = _readList(intent?['fallback_nodes']);
    final escalation = _readList(intent?['escalation_nodes']);
    final stateUpdates = _readMap(intent?['state_updates']);
    final checks = _readListDynamic(intent?['checks']);
    final explanations = _readList(intent?['explanations']);
    final showAdvanced = _mode == DisplayMode.analyst ||
        _mode == DisplayMode.immersive;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Context',
              style: widget.theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildKeyValue('Domain', context['domain']?.toString() ?? '-'),
            _buildKeyValue('Type', context['type']?.toString() ?? '-'),
            if (_showRisk)
              _buildKeyValue('Risk', risk['level']?.toString() ?? 'unknown'),
            if (_showTime) _buildKeyValue('Estimate', '$timeEstimate min'),
            if (_showRole)
              _buildKeyValue('Roles', roles.isEmpty ? '-' : roles.join(', ')),
            const Divider(height: 24),
            if (_showActions && actions.isNotEmpty)
              _buildListSection('Actions', actions),
            if (_showGuards && guards.isNotEmpty)
              _buildListSection('Guards', guards),
            if (_showReferences && references.isNotEmpty)
              _buildListSection('References', references),
            if (_showEvidence && evidence.isNotEmpty)
              _buildListSection('Evidence', evidence),
            if (_showTags && tags.isNotEmpty && showAdvanced)
              _buildListSection('Tags', tags),
            if (_showScores && scores.isNotEmpty && showAdvanced)
              _buildMapSection('Scores', scores),
            if (_showLocalization && localization.isNotEmpty && showAdvanced)
              _buildMapSection('Localization', localization),
            if (_showDeepReasoning && showAdvanced) ...[
              if (reasoning.isNotEmpty)
                _buildMapSection('Reasoning', reasoning),
              if (checks.isNotEmpty)
                _buildDynamicListSection('Checks', checks),
              if (transitions.isNotEmpty)
                _buildDynamicListSection('Transitions', transitions),
              if (related.isNotEmpty)
                _buildListSection('Related nodes', related),
              if (fallback.isNotEmpty)
                _buildListSection('Fallback nodes', fallback),
              if (escalation.isNotEmpty)
                _buildListSection('Escalation nodes', escalation),
              if (stateUpdates.isNotEmpty)
                _buildMapSection('State updates', stateUpdates),
              if (explanations.isNotEmpty)
                _buildListSection('Explanations', explanations),
            ],
            if (_mode == DisplayMode.immersive)
              _buildMiniMap(engine),
            const Spacer(),
            _buildKeyValue('Version', metadata['version']?.toString() ?? '-'),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterPanel(EnhancedDecisionTreeEngine engine) {
    if (_mode == DisplayMode.basic) {
      return const SizedBox.shrink();
    }
    final history = engine.decisionHistory.reversed.toList();

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Recent Activity',
                  style: widget.theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text('${history.length} entries'),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: history.isEmpty
                  ? const Center(child: Text('No activity yet.'))
                  : ListView.separated(
                      itemCount: history.length.clamp(0, 6),
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = history[index];
                        return ListTile(
                          dense: true,
                          title: Text(
                            item['question']?.toString() ?? 'Unknown',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(item['action']?.toString() ?? ''),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyValue(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: widget.theme.textTheme.bodySmall
                  ?.copyWith(color: widget.theme.hintColor),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(value, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  Widget _buildListSection(String title, List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: widget.theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          ...items.map((item) => Text('- $item')),
        ],
      ),
    );
  }

  Widget _buildMapSection(String title, Map<String, dynamic> values) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: widget.theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          ...values.entries.map((entry) =>
              _buildKeyValue(entry.key, entry.value?.toString() ?? '-')),
        ],
      ),
    );
  }

  Widget _buildConfidenceBar(String confidence) {
    final value = double.tryParse(confidence) ?? 0.5;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Confidence ${(value * 100).round()}%'),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: 6,
          borderRadius: BorderRadius.circular(6),
        ),
      ],
    );
  }

  Widget _buildModeCard({required String title, required String message}) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: widget.theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(message),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMap(EnhancedDecisionTreeEngine engine) {
    final intent = engine.currentIntent as Map<String, dynamic>?;
    final onYes = intent?['on_yes']?.toString();
    final onNo = intent?['on_no']?.toString();
    final related = _readList(intent?['related_nodes']);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Node Map',
            style: widget.theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('Current: ${engine.currentIntentId ?? '-'}'),
          const SizedBox(height: 6),
          Text('Yes → ${onYes ?? '-'}'),
          Text('No  → ${onNo ?? '-'}'),
          if (related.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Related: ${related.join(', ')}'),
          ],
        ],
      ),
    );
  }

  Widget _buildThemedBackground(
      EnhancedDecisionTreeEngine engine, Widget child) {
    final intent = engine.currentIntent as Map<String, dynamic>?;
    final context = _readMap(intent?['context']);
    final domain = context['domain']?.toString() ?? 'general';
    final colors = _domainGradient(domain);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: child,
    );
  }

  Widget _buildAIInsightViz(EnhancedDecisionTreeEngine engine) {
    final intent = engine.currentIntent as Map<String, dynamic>?;
    final risk = _readMap(intent?['risk'])['level']?.toString() ?? 'unknown';
    final scores = _readMap(intent?['scores']);
    final priority = (scores['priority'] as num?)?.toDouble() ?? 1.0;
    final reasoning = _readMap(intent?['reasoning']);
    final confidence = (reasoning['confidence'] as num?)?.toDouble() ?? 0.5;

    double riskValue;
    switch (risk) {
      case 'high':
        riskValue = 1.0;
        break;
      case 'medium':
        riskValue = 0.6;
        break;
      case 'low':
        riskValue = 0.3;
        break;
      default:
        riskValue = 0.2;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Insight signals',
          style: widget.theme.textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        _buildSignalRow('Risk', riskValue),
        _buildSignalRow('Confidence', confidence.clamp(0.0, 1.0)),
        _buildSignalRow('Priority', (priority / 5).clamp(0.0, 1.0)),
      ],
    );
  }

  Widget _buildSignalRow(String label, double value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: value,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      ),
    );
  }

  List<Color> _domainGradient(String domain) {
    switch (domain) {
      case 'cbtc':
        return [const Color(0xFF0A1B2A), const Color(0xFF0E4D92)];
      case 'tbtc':
        return [const Color(0xFF1E0B2C), const Color(0xFF5A1A6E)];
      case 'pr0540':
        return [const Color(0xFF0B2A1A), const Color(0xFF0E6A3B)];
      case 'legacy':
        return [const Color(0xFF2A1A0B), const Color(0xFF8A4B1A)];
      default:
        return [
          widget.theme.scaffoldBackgroundColor,
          widget.theme.scaffoldBackgroundColor.withOpacity(0.8),
        ];
    }
  }

  Widget _buildDynamicListSection(String title, List<dynamic> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: widget.theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          ...items.map((item) => Text('- ${_stringifyDynamic(item)}')),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Loading treeclick.json...',
            style: widget.theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(EnhancedDecisionTreeEngine engine) {
    final message = engine.lastError ?? 'No usable nodes were loaded.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber_rounded,
                size: 46, color: widget.theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Treeclick cannot be displayed',
              style: widget.theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: widget.theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => engine.loadTreeFromAssets(_debugAssetPath),
              icon: const Icon(Icons.refresh),
              label: const Text('Reload treeclick.json'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDebug(EnhancedDecisionTreeEngine engine) async {
    setState(() {
      _showDebug = true;
      _debugLoading = true;
    });

    await engine.analyzeTreeAsset(_debugAssetPath);

    if (!mounted) return;
    setState(() {
      _debugLoading = false;
    });
  }

  Widget _buildDebugModal(EnhancedDecisionTreeEngine engine) {
    final errors = engine.assetErrors[_debugAssetPath] ?? [];
    final total = engine.assetTotalIntents[_debugAssetPath] ?? 0;
    final valid = engine.assetValidIntents[_debugAssetPath] ?? 0;
    final report = engine.buildDebugReport(_debugAssetPath);

    return Dialog(
      backgroundColor: widget.theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 600,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bug_report,
                      color: widget.theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Treeclick Diagnostics',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _showDebug = false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Total intents: $total  |  Valid intents: $valid  |  Errors: ${errors.length}',
                style: widget.theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (_debugLoading)
                const Center(child: CircularProgressIndicator())
              else if (errors.isEmpty)
                Text(
                  'No errors detected.',
                  style: widget.theme.textTheme.bodyMedium,
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: errors.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) => ListTile(
                      dense: true,
                      leading: Text('${index + 1}.'),
                      title: Text(errors[index]),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: report));
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Debug report copied')),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy report'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _showDebug = false),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _readMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    return {};
  }

  List<String> _readList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return [];
  }

  List<dynamic> _readListDynamic(dynamic value) {
    if (value is List) return value;
    return [];
  }

  String _stringifyDynamic(dynamic value) {
    if (value is Map) {
      return value.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(', ');
    }
    if (value is List) {
      return value.join(', ');
    }
    return value?.toString() ?? '-';
  }

  Future<void> _openFixer() async {
    await _loadTreeclickData();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => _buildFixerDialog(),
    );
  }

  Future<void> _loadTreeclickData() async {
    setState(() {
      _fixerLoading = true;
    });
    try {
      final data = await rootBundle.loadString('assets/treeclick.json');
      final decoded = jsonDecode(data);
      if (decoded is Map<String, dynamic>) {
        _treeclickData = decoded;
        _treeIssues = _lintTreeclickData(_treeclickData);
      }
    } catch (_) {
      _treeclickData = {};
      _treeIssues = [];
    }
    setState(() {
      _fixerLoading = false;
    });
  }

  List<_TreeIssue> _lintTreeclickData(Map<String, dynamic> data) {
    final intents = (data['intents'] as List?) ?? [];
    final issues = <_TreeIssue>[];
    final ids = <String>{};
    final idToIntent = <String, Map<String, dynamic>>{};
    final idOrder = <String>[];

    for (final raw in intents) {
      if (raw is! Map<String, dynamic>) continue;
      final id = raw['id'];
      if (id is String && id.isNotEmpty) {
        idOrder.add(id);
        ids.add(id);
        idToIntent[id] = raw;
      }
    }

    bool isEndpoint(Map<String, dynamic> intent) {
      final id = intent['id']?.toString() ?? '';
      final name = intent['name']?.toString() ?? '';
      final question = intent['question']?.toString() ?? '';
      final text = '$id $name $question'.toLowerCase();
      const markers = [
        'end',
        'final',
        'complete',
        'completed',
        'finish',
        'finished',
        'exit',
        'return'
      ];
      return markers.any(text.contains);
    }

    String prefixKey(String id) {
      final parts = id.split('_');
      if (parts.length <= 1) return id;
      return parts.sublist(0, parts.length - 1).join('_');
    }

    final prefixGroups = <String, List<String>>{};
    for (final id in idOrder) {
      prefixGroups.putIfAbsent(prefixKey(id), () => []).add(id);
    }

    String? neighbor(String id, bool next) {
      final group = prefixGroups[prefixKey(id)];
      if (group == null || group.length < 2) return null;
      final index = group.indexOf(id);
      if (index == -1) return null;
      final targetIndex = next ? index + 1 : index - 1;
      if (targetIndex < 0 || targetIndex >= group.length) return null;
      return group[targetIndex];
    }

    for (final id in ids) {
      final intent = idToIntent[id]!;
      if (isEndpoint(intent)) continue;
      final question = intent['question']?.toString() ?? '';
      final hasQuestion = question.contains('?');

      for (final key in ['on_yes', 'on_no']) {
        final target = intent[key];
        if (target == id) {
          issues.add(_TreeIssue(
            id: id,
            key: key,
            type: _IssueType.selfLoop,
            currentTarget: target,
            suggestion: key == 'on_yes'
                ? neighbor(id, true)
                : neighbor(id, false),
          ));
        } else if (target == 'treeclick_home') {
          issues.add(_TreeIssue(
            id: id,
            key: key,
            type: _IssueType.homeRoute,
            currentTarget: target,
            suggestion: key == 'on_yes'
                ? neighbor(id, true)
                : neighbor(id, false),
          ));
        } else if (target == 'treeclick_exit') {
          issues.add(_TreeIssue(
            id: id,
            key: key,
            type: _IssueType.exitRoute,
            currentTarget: target,
            suggestion: key == 'on_yes'
                ? neighbor(id, true)
                : neighbor(id, false),
          ));
        } else if (target == null && hasQuestion) {
          issues.add(_TreeIssue(
            id: id,
            key: key,
            type: _IssueType.nullBranch,
            currentTarget: null,
            suggestion: key == 'on_yes'
                ? neighbor(id, true)
                : neighbor(id, false),
          ));
        } else if (target is String && !ids.contains(target)) {
          issues.add(_TreeIssue(
            id: id,
            key: key,
            type: _IssueType.missingRef,
            currentTarget: target,
            suggestion: neighbor(id, true),
          ));
        }
      }
    }

    return issues;
  }

  void _applyIssueFix(_TreeIssue issue, String target) {
    final intents = (_treeclickData['intents'] as List?) ?? [];
    for (final raw in intents) {
      if (raw is! Map<String, dynamic>) continue;
      if (raw['id'] == issue.id) {
        raw[issue.key] = target;
        break;
      }
    }
    _treeIssues = _lintTreeclickData(_treeclickData);
  }

  void _applyAllFixes() {
    final ids = (_treeclickData['intents'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map((e) => e['id'])
            .whereType<String>()
            .toSet() ??
        {};
    for (final issue in List<_TreeIssue>.from(_treeIssues)) {
      final suggestion = issue.suggestion;
      if (suggestion != null && ids.contains(suggestion)) {
        _applyIssueFix(issue, suggestion);
      }
    }
    setState(() {});
  }

  Future<void> _saveTreeclickData() async {
    try {
      final file = File('assets/treeclick.json');
      await file.writeAsString(
        jsonEncode(_treeclickData),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('treeclick.json saved')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save failed (read-only path?)')),
      );
    }
  }

  Future<void> _exportTreeclickData() async {
    try {
      final exportDir = Directory('assets/exports');
      if (!exportDir.existsSync()) {
        exportDir.createSync(recursive: true);
      }
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '')
          .replaceAll('.', '');
      final file = File('assets/exports/treeclick_$timestamp.json');
      await file.writeAsString(jsonEncode(_treeclickData));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported to ${file.path}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Export failed')),
      );
    }
  }

  Future<void> _importTreeclickData() async {
    final text = _importController.text.trim();
    if (text.isEmpty) return;
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        _treeclickData = decoded;
        _treeIssues = _lintTreeclickData(_treeclickData);
        _importController.clear();
        setState(() {});
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Import loaded')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Import failed: invalid JSON')),
      );
    }
  }

  Future<void> _importTreeclickFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      String? contents;
      if (file.bytes != null) {
        contents = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        contents = await File(file.path!).readAsString();
      }
      if (contents == null || contents.trim().isEmpty) return;
      _importController.text = contents;
      await _importTreeclickData();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Import failed: could not read file')),
      );
    }
  }

  Future<void> _requestAIFix(_TreeIssue issue) async {
    if (!_aiEnabled) return;
    final intents = (_treeclickData['intents'] as List?) ?? [];
    final ids = intents
        .whereType<Map<String, dynamic>>()
        .map((e) => e['id'])
        .whereType<String>()
        .toList();
    final candidates = ids.take(50).join(', ');
    final prompt = '''
You are fixing a decision tree reference.
Issue: ${issue.type.name} for node ${issue.id} (${issue.key}).
Current target: ${issue.currentTarget ?? 'null'}.
Suggest the best target id from this list:
$candidates
Return ONLY the target id.
''';
    final response = await _aiAgent.getAIResponse(
      prompt,
      context: 'Treeclick fix suggestion',
    );
    final suggestion = response.trim();
    if (ids.contains(suggestion)) {
      issue.aiSuggestion = suggestion;
      setState(() {});
    }
  }

  Widget _buildFixerDialog() {
    return Dialog(
      backgroundColor: widget.theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 860,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.build_outlined),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Fix & Improve treeclick.json',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_fixerLoading)
                const Center(child: CircularProgressIndicator())
              else ...[
                Text('Issues found: ${_treeIssues.length}'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _applyAllFixes,
                      icon: const Icon(Icons.auto_fix_high),
                      label: const Text('Apply all suggestions'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _saveTreeclickData,
                      icon: const Icon(Icons.save),
                      label: const Text('Save'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _exportTreeclickData,
                      icon: const Icon(Icons.file_download),
                      label: const Text('Export'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _importController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Import JSON (paste)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _importTreeclickData,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Load import'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _importTreeclickFromFile,
                        icon: const Icon(Icons.folder_open),
                        label: const Text('Pick file'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final data =
                              await Clipboard.getData(Clipboard.kTextPlain);
                          if (data?.text != null) {
                          _importController.text = data!.text!;
                        }
                      },
                      icon: const Icon(Icons.paste),
                      label: const Text('Paste'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 360,
                  child: _treeIssues.isEmpty
                      ? const Center(child: Text('No issues found.'))
                      : ListView.separated(
                          itemCount: _treeIssues.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final issue = _treeIssues[index];
                            final suggestion =
                                issue.aiSuggestion ?? issue.suggestion;
                            return ListTile(
                              dense: true,
                              title: Text(
                                '${issue.id} (${issue.key})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${issue.type.name} -> ${issue.currentTarget ?? 'null'}',
                              ),
                              trailing: Wrap(
                                spacing: 8,
                                children: [
                                  if (_aiEnabled)
                                    IconButton(
                                      tooltip: 'AI suggest',
                                      onPressed: () => _requestAIFix(issue),
                                      icon: const Icon(Icons.auto_awesome),
                                    ),
                                  if (suggestion != null)
                                    OutlinedButton(
                                      onPressed: () => setState(() {
                                        _applyIssueFix(issue, suggestion);
                                      }),
                                      child: Text('Apply ${suggestion}'),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum _IssueType { selfLoop, homeRoute, exitRoute, nullBranch, missingRef }

class _TreeIssue {
  final String id;
  final String key;
  final _IssueType type;
  final dynamic currentTarget;
  final String? suggestion;
  String? aiSuggestion;

  _TreeIssue({
    required this.id,
    required this.key,
    required this.type,
    required this.currentTarget,
    this.suggestion,
  });
}
