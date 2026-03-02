import 'package:firebase_ai/firebase_ai.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:myapp/constants/api_keys.dart';

class GenerativeAIService {
  static final GenerativeAIService instance = GenerativeAIService();

  final _model = FirebaseAI.vertexAI().generativeModel(
    model: 'gemini-1.5-flash',
  );

  Future<String> generateText(String promptText) async {
    // Try Firebase first
    try {
      final response = await _model.generateContent([Content.text(promptText)]);
      return response.text ?? 'No response from model.';
    } catch (e) {
      print('Firebase AI failed: $e. Attempting OpenRouter fallback...');
      // Fallback to OpenRouter
      return _generateTextWithOpenRouter(promptText);
    }
  }

  Future<String> generateResponse(String promptText) {
    return generateText(promptText);
  }

  /// Fallback: Generate text using OpenRouter API
  Future<String> _generateTextWithOpenRouter(String promptText) async {
    try {
      final response = await http.post(
        Uri.parse(ApiKeys.openRouterUrl),
        headers: {
          'Authorization': 'Bearer ${ApiKeys.openRouterApiKey}',
          'HTTP-Referer': ApiKeys.openRouterReferer,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': ApiKeys.openRouterModel,
          'messages': [
            {
              'role': 'user',
              'content': promptText,
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        return json['choices'][0]['message']['content'] ??
            'No response from OpenRouter.';
      } else {
        return 'OpenRouter error: ${response.statusCode} - ${response.body}';
      }
    } catch (e) {
      return 'Both AI services failed. Error: $e';
    }
  }
}
