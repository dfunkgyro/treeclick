// File: openai_agent.dart
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class OpenAIAgent {
  static final String? _apiKey = dotenv.env['OPENAI_API_KEY'];
  static const String _baseUrl = 'https://api.openai.com/v1/chat/completions';

  Future<String> getAIResponse(String prompt, {String context = ''}) async {
    if (_apiKey == null || _apiKey!.isEmpty) {
      return 'OpenAI API key not configured. Please check your .env file.';
    }

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are an expert decision tree assistant specializing in cable testing, verification procedures, and technical guidance. Provide clear, concise, and helpful responses.'
            },
            {'role': 'user', 'content': '$context\n\nUser Question: $prompt'}
          ],
          'max_tokens': 500,
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'];
      } else {
        return 'Error: ${response.statusCode}. Please check your API key and internet connection.';
      }
    } catch (e) {
      return 'Connection error: $e';
    }
  }

  Future<String> analyzeDecisionTree(Map<String, dynamic> treeData) async {
    final prompt = '''
    Analyze this decision tree structure and provide insights:
    - Total nodes: ${treeData.length}
    - Key topics covered
    - Potential learning paths
    - Complexity assessment
    - Recommendations for users
    ''';

    return await getAIResponse(prompt, context: 'Decision Tree Analysis');
  }

  Future<String> getPathSuggestion(
      String currentPath, Map<String, dynamic> treeData) async {
    final prompt = '''
    User is currently at: $currentPath
    Suggest the most educational or important paths to explore next.
    Consider both foundational knowledge and advanced topics.
    ''';

    return await getAIResponse(prompt,
        context: 'Path Suggestion for Cable Testing Decision Tree');
  }
}
