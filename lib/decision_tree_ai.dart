// File: enhanced_decision_tree_ai.dart
import 'dart:math';
import 'openai_agent.dart';

class EnhancedDecisionTreeAI {
  Map<String, dynamic> _intentsMap = {};
  String? _currentIntentId;
  List<String> _decisionPath = [];
  String currentInsights = '';
  final OpenAIAgent _openAIAgent = OpenAIAgent();
  bool _aiEnabled = false;

  // AI Agent Types
  final List<String> _aiAgents = [
    'Guide',
    'Technical Expert',
    'Learning Coach',
    'Troubleshooter'
  ];
  String _currentAgent = 'Guide';

  bool get aiEnabled => _aiEnabled;

  String get currentAgent => _currentAgent;

  void analyzeTree(Map<String, dynamic> intentsMap) {
    _intentsMap = intentsMap;
    _testAIConnection();
    _generateInitialInsights();
  }

  Future<void> _testAIConnection() async {
    final testResponse = await _openAIAgent.getAIResponse('Test connection');
    _aiEnabled = !testResponse.contains('Error') &&
        !testResponse.contains('Connection error');
  }

  void switchAgent(String agent) {
    _currentAgent = agent;
    _generateInitialInsights();
  }

  List<String> get availableAgents => _aiAgents;

  Future<String> getPathSuggestion(
      String currentPath, Map<String, dynamic> treeData) async {
    if (!_aiEnabled) return 'AI service is currently unavailable.';

    return await _openAIAgent.getPathSuggestion(currentPath, treeData);
  }

  Future<void> updateCurrentIntent(
      String? intentId, List<String> decisionPath) async {
    _currentIntentId = intentId;
    _decisionPath = List.from(decisionPath);
    await _generateEnhancedInsights();
  }

  void _generateInitialInsights() {
    if (_intentsMap.isEmpty) {
      currentInsights = 'Welcome! Load a decision tree to get started.';
      return;
    }

    currentInsights = '''
🚀 Welcome to the Enhanced Decision Tree App!

🌳 Tree Statistics:
- ${_intentsMap.length} decision points
- Multiple learning paths available
- AI-Powered guidance enabled: ${_aiEnabled ? '✅ Connected' : '❌ Offline'}

🤖 Available AI Agents:
${_aiAgents.map((a) => '• $a').join('\n')}

💡 Start exploring to unlock AI-powered insights!
''';
  }

  Future<void> _generateEnhancedInsights() async {
    if (_currentIntentId == null || _intentsMap.isEmpty) {
      currentInsights = 'No data available. Please load a decision tree.';
      return;
    }

    final currentIntent = _intentsMap[_currentIntentId];
    if (currentIntent == null) {
      currentInsights = 'Invalid current intent.';
      return;
    }

    final StringBuffer insights = StringBuffer();

    // Enhanced header with agent info
    insights.writeln('🎯 ${_currentAgent.toUpperCase()} MODE');
    insights.writeln('═' * 50);
    insights.writeln();

    // Current position info
    insights.writeln('📍 **Current Node:** `${currentIntent['id']}`');
    insights.writeln('🛣️  **Path:** ${_decisionPath.join(' ➔ ')}');
    insights.writeln();

    // AI-Generated insights based on agent type
    if (_aiEnabled) {
      insights.writeln('🤖 **AI Insights:**');
      final aiResponse = await _getAgentSpecificInsights(currentIntent);
      insights.writeln(aiResponse);
      insights.writeln();
    }

    // Enhanced options analysis
    _addEnhancedOptionsAnalysis(insights, currentIntent);

    // Statistical insights with visual indicators
    _addEnhancedStatisticalInsights(insights);

    // Interactive suggestions
    _addInteractiveSuggestions(insights);

    currentInsights = insights.toString();
  }

  Future<String> _getAgentSpecificInsights(
      Map<String, dynamic> currentIntent) async {
    final prompt = _buildAgentPrompt(currentIntent);
    return await _openAIAgent.getAIResponse(prompt,
        context: 'Agent: $_currentAgent');
  }

  String _buildAgentPrompt(Map<String, dynamic> currentIntent) {
    switch (_currentAgent) {
      case 'Technical Expert':
        return 'Provide technical analysis of this cable testing step: "${currentIntent['question']}". Include safety considerations and best practices.';
      case 'Learning Coach':
        return 'Create a learning strategy for understanding this concept: "${currentIntent['question']}". Suggest related topics and practice exercises.';
      case 'Troubleshooter':
        return 'What are common mistakes or issues at this step: "${currentIntent['question']}"? Provide troubleshooting tips and solutions.';
      default: // Guide
        return 'Explain this step in simple terms: "${currentIntent['question']}". Provide context and next steps guidance.';
    }
  }

  void _addEnhancedOptionsAnalysis(
      StringBuffer insights, Map<String, dynamic> currentIntent) {
    insights.writeln('📊 **Decision Options:**');

    final options = <String, String?>{};
    if (currentIntent['on_yes'] != null) {
      options['✅ Yes'] = currentIntent['on_yes'];
    }
    if (currentIntent['on_no'] != null) {
      options['❌ No'] = currentIntent['on_no'];
    }

    if (options.isNotEmpty) {
      options.forEach((label, destination) {
        final destIntent = _intentsMap[destination];
        if (destIntent != null) {
          insights.writeln(
              '$label → ${destIntent['question']?.toString().substring(0, 60)}...');
        }
      });
    } else {
      insights.writeln('🎉 **Endpoint reached!** This path is complete.');
    }
    insights.writeln();
  }

  void _addEnhancedStatisticalInsights(StringBuffer insights) {
    final totalIntents = _intentsMap.length;
    final visitedIntents = _decisionPath.toSet().length;
    final percentageVisited =
        totalIntents > 0 ? (visitedIntents / totalIntents * 100) : 0;

    insights.writeln('📈 **Exploration Progress:**');
    insights.writeln('```');
    insights.writeln(
        'Progress: [${'█' * (percentageVisited ~/ 10)}${'░' * (10 - (percentageVisited ~/ 10))}] ${percentageVisited.toStringAsFixed(1)}%');
    insights.writeln('Visited: $visitedIntents / $totalIntents nodes');
    insights.writeln('Remaining: ${totalIntents - visitedIntents} nodes');
    insights.writeln('```');
    insights.writeln();
  }

  void _addInteractiveSuggestions(StringBuffer insights) {
    insights.writeln('💡 **Smart Suggestions:**');

    // Path complexity analysis
    final complexity = _calculatePathComplexity();
    insights.writeln(
        '• Path complexity: ${complexity['level']} (${complexity['score']}/10)');

    // Learning recommendations
    if (_decisionPath.length > 3) {
      insights.writeln('• Consider reviewing previous steps for reinforcement');
    }

    // Exploration tips
    final unexplored =
        _intentsMap.keys.where((k) => !_decisionPath.contains(k)).length;
    insights.writeln('• $unexplored unexplored nodes available');

    insights.writeln();
  }

  Map<String, dynamic> _calculatePathComplexity() {
    final depth = _decisionPath.length;
    final branchFactor = _calculateAverageBranchingFactor();
    final score = min(10, (depth * 0.3 + branchFactor * 0.7).toInt());

    return {
      'score': score,
      'level': score < 3
          ? 'Beginner'
          : score < 7
              ? 'Intermediate'
              : 'Advanced'
    };
  }

  double _calculateAverageBranchingFactor() {
    int totalBranches = 0;
    _intentsMap.forEach((key, value) {
      int branches = 0;
      if (value['on_yes'] != null) branches++;
      if (value['on_no'] != null) branches++;
      totalBranches += branches;
    });

    return totalBranches / _intentsMap.length;
  }

  // Additional enhanced methods...
  Future<String> askAIQuestion(String question) async {
    if (!_aiEnabled) return 'AI service is currently unavailable.';

    final context =
        'Current position: ${_currentIntentId ?? 'Start'}. Path: ${_decisionPath.join(' -> ')}';
    return await _openAIAgent.getAIResponse(question, context: context);
  }
}
