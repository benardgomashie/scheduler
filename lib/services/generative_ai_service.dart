import 'package:firebase_ai/firebase_ai.dart';

class GenerativeAIService {
  final _model = FirebaseVertexAI.instance.generativeModel(
    model: 'gemini-1.5-flash',
  );

  Future<String> generateText(String promptText) async {
    try {
      final response = await _model.generateContent([Content.text(promptText)]);
      return response.text ?? 'No response from model.';
    } catch (e) {
      return 'Error generating text: $e';
    }
  }
}
