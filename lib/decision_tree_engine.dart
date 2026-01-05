// File: enhanced_decision_tree_engine.dart
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class EnhancedDecisionTreeEngine with ChangeNotifier {
  static const String treeclickAsset = 'assets/treeclick.json';
  Map<String, dynamic> intentsMap = {};
  String? currentIntentId;
  List<String> decisionPath = [];
  List<Map<String, dynamic>> decisionHistory = [];
  bool isLoading = true;
  String? lastError;
  final Map<String, List<String>> assetErrors = {};
  final Map<String, int> assetTotalIntents = {};
  final Map<String, int> assetValidIntents = {};
  String currentTree = '';
  final List<String> _availableTrees = ['assets/treeclick.json'];

  // Animation and celebration states
  bool _showCelebration = false;
  String _celebrationMessage = '';
  final List<String> _achievements = [];

  // Statistics and analytics
  final Map<String, int> _nodeVisitCount = {};
  final Map<String, Duration> _nodeTimeSpent = {};
  final Map<String, DateTime> _nodeStartTime = {};
  final Set<String> _completedPaths = {};

  Future<void> loadTreeFromAssets(String assetPath) async {
    if (assetPath != treeclickAsset) {
      assetPath = treeclickAsset;
    }
    try {
      isLoading = true;
      _nodeStartTime.clear();
      notifyListeners();

      final validation = await _loadAndValidateTree(assetPath);
      intentsMap = validation.intentsMap;
      assetErrors[assetPath] = validation.errors;
      assetTotalIntents[assetPath] = validation.totalIntents;
      assetValidIntents[assetPath] = validation.intentsMap.length;

      if (intentsMap.isNotEmpty) {
        currentTree = assetPath;
        currentIntentId = intentsMap.keys.first;
        decisionPath = [currentIntentId!];
        _startNodeTimer(currentIntentId!);
        _addToHistory(currentIntentId!, 'initialized');
        _trackNodeVisit(currentIntentId!);
        lastError = null;
      } else {
        lastError = 'No usable intents found in decision tree.';
      }
    } catch (e) {
      lastError = 'Error loading decision tree: $e';
      print('Error loading decision tree: $e');
      // Fallback to default tree if specified tree fails
      if (assetPath != 'assets/treeclick.json') {
        await loadTreeFromAssets('assets/treeclick.json');
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> analyzeTreeAsset(String assetPath) async {
    if (assetPath != treeclickAsset) {
      assetErrors[assetPath] = ['Only treeclick.json is supported.'];
      assetTotalIntents[assetPath] = 0;
      assetValidIntents[assetPath] = 0;
      notifyListeners();
      return;
    }
    try {
      final validation = await _loadAndValidateTree(assetPath);
      assetErrors[assetPath] = validation.errors;
      assetTotalIntents[assetPath] = validation.totalIntents;
      assetValidIntents[assetPath] = validation.intentsMap.length;
    } catch (e) {
      assetErrors[assetPath] = ['Error analyzing $assetPath: $e'];
      assetTotalIntents[assetPath] = 0;
      assetValidIntents[assetPath] = 0;
    }
    notifyListeners();
  }

  void switchTree(String treeAssetPath) {
    if (treeAssetPath == treeclickAsset) {
      loadTreeFromAssets(treeAssetPath);
    }
  }

  List<String> get availableTrees => _availableTrees;

  // Enhanced decision handling with analytics
  void handleDecision(bool answer) {
    if (currentIntentId == null) return;

    final currentIntent = intentsMap[currentIntentId];
    if (currentIntent == null) return;

    // Stop timer for current node
    _stopNodeTimer(currentIntentId!);

    final String? nextIntentId =
        answer ? currentIntent['on_yes'] : currentIntent['on_no'];

    if (nextIntentId != null && intentsMap.containsKey(nextIntentId)) {
      currentIntentId = nextIntentId;
      decisionPath.add(currentIntentId!);
      _startNodeTimer(currentIntentId!);
      _trackNodeVisit(currentIntentId!);
      _addToHistory(currentIntentId!, 'decision',
          decision: answer ? 'Yes' : 'No');

      // Check for achievements and celebrations
      _checkForAchievements();

      // Check if this is an endpoint for celebration
      if (_isEndpoint(currentIntentId!)) {
        _triggerCelebration();
        _markPathCompleted();
      }

      notifyListeners();
    } else {
      if (nextIntentId != null) {
        _addTreeError(
            'Missing referenced node "$nextIntentId" from "$currentIntentId".');
      }
      // This is an endpoint or a missing reference.
      _triggerCelebration();
      _markPathCompleted();
      notifyListeners();
    }
  }

  // Navigation methods
  void navigateToIntent(String intentId) {
    if (intentsMap.containsKey(intentId)) {
      _stopNodeTimer(currentIntentId);
      currentIntentId = intentId;
      if (!decisionPath.contains(intentId)) {
        decisionPath.add(intentId);
      }
      _startNodeTimer(intentId);
      _trackNodeVisit(intentId);
      _addToHistory(intentId, 'navigated');
      notifyListeners();
    }
  }

  void resetTree() {
    if (intentsMap.isNotEmpty) {
      _stopNodeTimer(currentIntentId);
      currentIntentId = intentsMap.keys.first;
      decisionPath = [currentIntentId!];
      _startNodeTimer(currentIntentId!);
      _addToHistory(currentIntentId!, 'reset');
      notifyListeners();
    }
  }

  void goBack() {
    if (decisionPath.length > 1) {
      _stopNodeTimer(currentIntentId);
      decisionPath.removeLast();
      currentIntentId = decisionPath.last;
      _startNodeTimer(currentIntentId!);
      _addToHistory(currentIntentId!, 'back');
      notifyListeners();
    }
  }

  String buildDebugReport(String assetPath) {
    final errors = assetErrors[assetPath] ?? [];
    final total = assetTotalIntents[assetPath] ?? 0;
    final valid = assetValidIntents[assetPath] ?? 0;
    final buffer = StringBuffer();
    buffer.writeln('Decision Tree Debug Report');
    buffer.writeln('Asset: $assetPath');
    buffer.writeln('Generated: ${DateTime.now().toIso8601String()}');
    buffer.writeln('Total intents: $total');
    buffer.writeln('Valid intents: $valid');
    buffer.writeln('Errors: ${errors.length}');
    if (errors.isEmpty) {
      buffer.writeln('No errors detected.');
    } else {
      for (var i = 0; i < errors.length; i++) {
        buffer.writeln('${i + 1}. ${errors[i]}');
      }
    }
    return buffer.toString();
  }

  void _addTreeError(String message) {
    final assetKey = currentTree.isEmpty ? 'unknown' : currentTree;
    final errors = assetErrors.putIfAbsent(assetKey, () => []);
    if (!errors.contains(message)) {
      errors.add(message);
    }
  }

  Future<_TreeValidationResult> _loadAndValidateTree(String assetPath) async {
    final String data = await rootBundle.loadString(assetPath);
    final Map<String, dynamic> jsonData = json.decode(data);
    return _validateTreeJson(jsonData);
  }

  _TreeValidationResult _validateTreeJson(Map<String, dynamic> jsonData) {
    final errors = <String>[];
    final intentsMap = <String, dynamic>{};
    final rawIntents = jsonData['intents'];

    if (rawIntents is! List) {
      errors.add('Root "intents" must be a list.');
      return _TreeValidationResult(intentsMap, errors, 0);
    }

    final ids = <String>{};
    for (var i = 0; i < rawIntents.length; i++) {
      final intent = rawIntents[i];
      if (intent is! Map<String, dynamic>) {
        errors.add('Intent at index $i is not an object.');
        continue;
      }

      final id = intent['id'];
      if (id is! String || id.trim().isEmpty) {
        errors.add('Intent at index $i is missing a valid "id".');
        continue;
      }

      if (ids.contains(id)) {
        errors.add('Duplicate intent id: "$id".');
        continue;
      }

      ids.add(id);
      intentsMap[id] = intent;

      final question = intent['question'];
      if (question is! String || question.trim().isEmpty) {
        errors.add('Intent "$id" is missing a valid "question".');
      }
    }

    for (final entry in intentsMap.entries) {
      final id = entry.key;
      final intent = entry.value as Map<String, dynamic>;
      final onYes = intent['on_yes'];
      final onNo = intent['on_no'];

      if (onYes != null && onYes is! String) {
        errors.add('Intent "$id" has a non-string "on_yes" value.');
      } else if (onYes is String && !intentsMap.containsKey(onYes)) {
        errors.add('Intent "$id" references missing "on_yes" id "$onYes".');
      }

      if (onNo != null && onNo is! String) {
        errors.add('Intent "$id" has a non-string "on_no" value.');
      } else if (onNo is String && !intentsMap.containsKey(onNo)) {
        errors.add('Intent "$id" references missing "on_no" id "$onNo".');
      }
    }

    return _TreeValidationResult(intentsMap, errors, rawIntents.length);
  }

  // Enhanced analytics methods
  Map<String, dynamic> getTreeStatistics() {
    final totalIntents = intentsMap.length;
    final visitedIntents = decisionPath.toSet().length;
    final percentageVisited =
        totalIntents > 0 ? (visitedIntents / totalIntents * 100) : 0;

    // Calculate total time spent
    final totalTime = _nodeTimeSpent.values
        .fold(Duration.zero, (prev, duration) => prev + duration);

    // Most visited nodes
    final mostVisited = _nodeVisitCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Time spent analysis
    final timeAnalysis = _nodeTimeSpent.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      'totalNodes': totalIntents,
      'visitedNodes': visitedIntents,
      'completionPercentage': percentageVisited,
      'totalTimeSpent': totalTime,
      'mostVisitedNodes': mostVisited
          .take(5)
          .map((e) => {
                'nodeId': e.key,
                'visits': e.value,
                'question': intentsMap[e.key]?['question']
                        ?.toString()
                        .substring(0, 50) ??
                    'Unknown'
              })
          .toList(),
      'timeSpentAnalysis': timeAnalysis
          .take(5)
          .map((e) => {
                'nodeId': e.key,
                'timeSpent': e.value,
                'question': intentsMap[e.key]?['question']
                        ?.toString()
                        .substring(0, 50) ??
                    'Unknown'
              })
          .toList(),
      'completedPaths': _completedPaths.length,
      'achievementsUnlocked': _achievements.length,
    };
  }

  // Path analysis methods
  List<Map<String, dynamic>> getAvailablePaths() {
    if (currentIntentId == null) return [];

    final currentIntent = intentsMap[currentIntentId];
    final paths = <Map<String, dynamic>>[];

    if (currentIntent?['on_yes'] != null) {
      final yesIntent = intentsMap[currentIntent!['on_yes']];
      paths.add({
        'type': 'yes',
        'destination': currentIntent['on_yes'],
        'question': yesIntent?['question'] ?? 'Unknown',
        'depth': _calculatePathDepth(currentIntent['on_yes']),
        'complexity': _calculatePathComplexity(currentIntent['on_yes']),
      });
    }

    if (currentIntent?['on_no'] != null) {
      final noIntent = intentsMap[currentIntent!['on_no']];
      paths.add({
        'type': 'no',
        'destination': currentIntent['on_no'],
        'question': noIntent?['question'] ?? 'Unknown',
        'depth': _calculatePathDepth(currentIntent['on_no']),
        'complexity': _calculatePathComplexity(currentIntent['on_no']),
      });
    }

    return paths;
  }

  // Celebration and achievement methods
  bool get showCelebration => _showCelebration;
  String get celebrationMessage => _celebrationMessage;
  List<String> get achievements => _achievements;

  void hideCelebration() {
    _showCelebration = false;
    notifyListeners();
  }

  // Node timing methods
  void _startNodeTimer(String nodeId) {
    _nodeStartTime[nodeId] = DateTime.now();
  }

  void _stopNodeTimer(String? nodeId) {
    if (nodeId != null && _nodeStartTime.containsKey(nodeId)) {
      final startTime = _nodeStartTime[nodeId]!;
      final timeSpent = DateTime.now().difference(startTime);
      _nodeTimeSpent[nodeId] =
          (_nodeTimeSpent[nodeId] ?? Duration.zero) + timeSpent;
      _nodeStartTime.remove(nodeId);
    }
  }

  void _trackNodeVisit(String nodeId) {
    _nodeVisitCount[nodeId] = (_nodeVisitCount[nodeId] ?? 0) + 1;
  }

  // Path completion methods
  void _markPathCompleted() {
    final pathKey = decisionPath.join('->');
    _completedPaths.add(pathKey);

    // Award achievement for path completion
    if (!_achievements.contains('Path Explorer')) {
      _achievements.add('Path Explorer');
      _triggerAchievement(
          'Path Explorer', 'Completed your first decision path!');
    }

    // Check for master explorer achievement
    if (_completedPaths.length >= 3 &&
        !_achievements.contains('Master Explorer')) {
      _achievements.add('Master Explorer');
      _triggerAchievement(
          'Master Explorer', 'Completed 3 different decision paths!');
    }
  }

  // Achievement system
  void _checkForAchievements() {
    final visitedCount = decisionPath.toSet().length;
    final totalCount = intentsMap.length;

    // Quick Learner achievement
    if (visitedCount >= 5 && !_achievements.contains('Quick Learner')) {
      _achievements.add('Quick Learner');
      _triggerAchievement('Quick Learner', 'Visited 5 different nodes!');
    }

    // Dedicated Student achievement
    if (visitedCount >= totalCount * 0.5 &&
        !_achievements.contains('Dedicated Student')) {
      _achievements.add('Dedicated Student');
      _triggerAchievement(
          'Dedicated Student', 'Explored 50% of the decision tree!');
    }

    // Completionist achievement
    if (visitedCount == totalCount &&
        !_achievements.contains('Completionist')) {
      _achievements.add('Completionist');
      _triggerAchievement('Completionist', 'Visited every node in the tree!');
    }

    // Time-based achievements
    final totalTime =
        _nodeTimeSpent.values.fold(Duration.zero, (a, b) => a + b);
    if (totalTime.inMinutes >= 30 && !_achievements.contains('Time Investor')) {
      _achievements.add('Time Investor');
      _triggerAchievement('Time Investor', 'Spent 30 minutes learning!');
    }
  }

  void _triggerAchievement(String title, String message) {
    _celebrationMessage = '$title: $message';
    _showCelebration = true;
    notifyListeners();

    // Auto-hide celebration after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      _showCelebration = false;
      notifyListeners();
    });
  }

  // Celebration methods
  bool _isEndpoint(String intentId) {
    final intent = intentsMap[intentId];
    return intent != null &&
        intent['on_yes'] == null &&
        intent['on_no'] == null;
  }

  void _triggerCelebration() {
    _celebrationMessage =
        '🎉 Path Completed! Great job exploring this decision path!';
    _showCelebration = true;
    notifyListeners();

    // Auto-hide celebration after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      _showCelebration = false;
      notifyListeners();
    });
  }

  // Path analysis utilities
  int _calculatePathDepth(String startIntentId) {
    int maxDepth = 0;
    final visited = <String>{};

    void calculateDepth(String intentId, int currentDepth) {
      if (visited.contains(intentId) || currentDepth > 50) {
        return; // Prevent infinite loops
      }
      visited.add(intentId);

      if (currentDepth > maxDepth) {
        maxDepth = currentDepth;
      }

      final intent = intentsMap[intentId];
      if (intent == null) return;

      if (intent['on_yes'] != null) {
        calculateDepth(intent['on_yes']!, currentDepth + 1);
      }

      if (intent['on_no'] != null) {
        calculateDepth(intent['on_no']!, currentDepth + 1);
      }
    }

    calculateDepth(startIntentId, 0);
    return maxDepth;
  }

  String _calculatePathComplexity(String startIntentId) {
    final depth = _calculatePathDepth(startIntentId);
    final branchFactor = _calculateBranchingFactor(startIntentId);
    final complexityScore = (depth * 0.6 + branchFactor * 0.4).toInt();

    if (complexityScore < 3) return 'Beginner';
    if (complexityScore < 7) return 'Intermediate';
    return 'Advanced';
  }

  double _calculateBranchingFactor(String startIntentId) {
    int totalNodes = 0;
    int totalBranches = 0;
    final visited = <String>{};

    void traverse(String intentId) {
      if (visited.contains(intentId)) return;
      visited.add(intentId);
      totalNodes++;

      final intent = intentsMap[intentId];
      if (intent == null) return;

      int branches = 0;
      if (intent['on_yes'] != null) branches++;
      if (intent['on_no'] != null) branches++;
      totalBranches += branches;

      if (intent['on_yes'] != null) traverse(intent['on_yes']!);
      if (intent['on_no'] != null) traverse(intent['on_no']!);
    }

    traverse(startIntentId);
    return totalNodes > 0 ? totalBranches / totalNodes : 0;
  }

  // History management
  void _addToHistory(String intentId, String action, {String? decision}) {
    decisionHistory.add({
      'intentId': intentId,
      'question': intentsMap[intentId]?['question'],
      'timestamp': DateTime.now(),
      'action': action,
      'decision': decision,
      'tree': currentTree,
    });

    // Keep history manageable (last 100 entries)
    if (decisionHistory.length > 100) {
      decisionHistory.removeAt(0);
    }
  }

  // Progress persistence (simplified)
  void _saveTreeProgress() {
    // In a real app, this would save to shared preferences or database
    print('Progress saved for tree: $currentTree');
  }

  // Tree search functionality
  List<Map<String, dynamic>> searchNodes(String query) {
    if (query.isEmpty) return [];

    final results = <Map<String, dynamic>>[];
    intentsMap.forEach((id, intent) {
      final question = intent['question']?.toString().toLowerCase() ?? '';
      final advice = intent['advice']?.toString().toLowerCase() ?? '';

      if (question.contains(query.toLowerCase()) ||
          advice.contains(query.toLowerCase()) ||
          id.toLowerCase().contains(query.toLowerCase())) {
        results.add({
          'id': id,
          'question': intent['question'],
          'advice': intent['advice'],
          'visited': decisionPath.contains(id),
          'visitCount': _nodeVisitCount[id] ?? 0,
        });
      }
    });

    return results;
  }

  // Get node recommendations based on current position
  List<Map<String, dynamic>> getRecommendedNodes() {
    if (currentIntentId == null) return [];

    final currentIntent = intentsMap[currentIntentId];
    final recommendations = <Map<String, dynamic>>[];

    // Recommend unvisited connected nodes
    final connectedNodes = [
      if (currentIntent?['on_yes'] != null) currentIntent!['on_yes'],
      if (currentIntent?['on_no'] != null) currentIntent!['on_no'],
    ].whereType<String>().toList();

    for (final nodeId in connectedNodes) {
      if (!decisionPath.contains(nodeId)) {
        final node = intentsMap[nodeId];
        recommendations.add({
          'id': nodeId,
          'question': node?['question'],
          'reason': 'Connected from current node',
          'priority': 'high',
        });
      }
    }

    // Recommend popular unvisited nodes
    final popularUnvisited = _nodeVisitCount.entries
        .where((e) => !decisionPath.contains(e.key))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final entry in popularUnvisited.take(3)) {
      final node = intentsMap[entry.key];
      recommendations.add({
        'id': entry.key,
        'question': node?['question'],
        'reason': 'Frequently visited by other paths',
        'priority': 'medium',
      });
    }

    return recommendations;
  }

  // Getters for UI
  dynamic get currentIntent =>
      currentIntentId != null ? intentsMap[currentIntentId!] : null;
  bool get hasYesOption =>
      currentIntent != null && currentIntent!['on_yes'] != null;
  bool get hasNoOption =>
      currentIntent != null && currentIntent!['on_no'] != null;
  bool get isAtEnd =>
      currentIntent != null &&
      currentIntent!['on_yes'] == null &&
      currentIntent!['on_no'] == null;
  bool get canGoBack => decisionPath.length > 1;

  // Get learning statistics
  Map<String, dynamic> getLearningStatistics() {
    final stats = getTreeStatistics();
    return {
      ...stats,
      'currentSessionTime': _calculateCurrentSessionTime(),
      'averageTimePerNode': _calculateAverageTimePerNode(),
      'learningEfficiency': _calculateLearningEfficiency(),
    };
  }

  Duration _calculateCurrentSessionTime() {
    return _nodeStartTime.values.fold<Duration>(Duration.zero,
        (total, startTime) => total + DateTime.now().difference(startTime));
  }

  Duration _calculateAverageTimePerNode() {
    final totalTime =
        _nodeTimeSpent.values.fold(Duration.zero, (a, b) => a + b);
    final visitedCount = _nodeVisitCount.values.fold(0, (a, b) => a + b);
    return visitedCount > 0
        ? Duration(seconds: totalTime.inSeconds ~/ visitedCount)
        : Duration.zero;
  }

  double _calculateLearningEfficiency() {
    final totalNodes = intentsMap.length;
    final visitedNodes = decisionPath.toSet().length;
    final totalTime =
        _nodeTimeSpent.values.fold(Duration.zero, (a, b) => a + b);

    if (totalTime.inMinutes == 0 || totalNodes == 0) return 0.0;

    final coverage = visitedNodes / totalNodes;
    final timeEfficiency = 1.0 -
        (totalTime.inMinutes /
            (totalNodes * 2.0)); // Assume 2 min per node ideal

    return (coverage * 0.7 + timeEfficiency * 0.3).clamp(0.0, 1.0);
  }

  // Export functionality for progress sharing
  Map<String, dynamic> exportProgress() {
    return {
      'tree': currentTree,
      'currentNode': currentIntentId,
      'decisionPath': decisionPath,
      'statistics': getLearningStatistics(),
      'achievements': _achievements,
      'completedPaths': _completedPaths.toList(),
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  // Import functionality (basic implementation)
  void importProgress(Map<String, dynamic> progressData) {
    // This would typically validate and load progress data
    print('Progress import functionality would be implemented here');
  }

  // Reset all progress
  void resetAllProgress() {
    _nodeVisitCount.clear();
    _nodeTimeSpent.clear();
    _nodeStartTime.clear();
    _completedPaths.clear();
    _achievements.clear();
    decisionHistory.clear();
    resetTree();
  }
}

class _TreeValidationResult {
  final Map<String, dynamic> intentsMap;
  final List<String> errors;
  final int totalIntents;

  _TreeValidationResult(this.intentsMap, this.errors, this.totalIntents);
}
