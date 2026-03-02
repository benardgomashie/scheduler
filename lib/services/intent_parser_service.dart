import 'package:myapp/models/intent.dart';
import 'package:myapp/models/event.dart';
import 'package:myapp/services/generative_ai_service.dart';

class IntentParserService {
  static final IntentParserService _instance = IntentParserService._internal();
  final GenerativeAIService _aiService;

  IntentParserService._internal() : _aiService = GenerativeAIService.instance;

  factory IntentParserService() {
    return _instance;
  }

  /// Parse a chat message to extract scheduling intent
  Future<SchedulingIntent> parseSchedulingIntent(String message) async {
    final prompt = _buildIntentExtractionPrompt(message);

    try {
      final response = await _aiService.generateResponse(prompt);
      return _parseAIResponse(message, response);
    } catch (e) {
      // If AI fails, try basic pattern matching
      return _performBasicIntentExtraction(message);
    }
  }

  String _buildIntentExtractionPrompt(String message) {
    return '''Analyze this user message and extract scheduling intent information.
Message: "$message"

Extract and format as JSON with these optional fields:
{
  "eventTitle": "What is the task/event name? (string or null)",
  "eventDescription": "Any additional details about the task? (string or null)",
  "durationInMinutes": "How long will it take? Default 60 if not specified (number or null)",
  "category": "Which category? Choose from: work, study, health, social, spiritual, rest, personal (string or null)",
  "eventType": "Is it fixed time, flexible, or recurring? (fixed/flexible/recurring or null)",
  "effortLevel": "How much effort/energy required? (light/medium/heavy or null)",
  "timeHint": "When should this happen? morning/afternoon/evening/asap (string or null)",
  "keywords": "Key scheduling words found (array of strings)",
  "confidence": "How confident you are in this interpretation 0.0-1.0 (number)",
  "suggestedInterpretation": "Plain English summary of what you understood (string)"
}

Be concise. Only include fields that are clearly indicated in the message.''';
  }

  SchedulingIntent _parseAIResponse(String originalMessage, String jsonResponse) {
    try {
      // Extract JSON from response (AI might include explanation text)
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(jsonResponse);
      if (jsonMatch == null) {
        throw Exception('No JSON found in response');
      }

      final jsonStr = jsonMatch.group(0)!;

      // Simple JSON parsing (production should use json package)
      final eventTitle = _extractJsonString(jsonStr, 'eventTitle');
      final eventDescription = _extractJsonString(jsonStr, 'eventDescription');
      final duration = _extractJsonNumber(jsonStr, 'durationInMinutes') ?? 60;
      final categoryStr = _extractJsonString(jsonStr, 'category');
      final eventTypeStr = _extractJsonString(jsonStr, 'eventType');
      final effortStr = _extractJsonString(jsonStr, 'effortLevel');
      final timeHint = _extractJsonString(jsonStr, 'timeHint');
      final confidence = _extractJsonNumber(jsonStr, 'confidence') ?? 0.7;
      final keywords = _extractJsonArray(jsonStr, 'keywords');

      // Parse category
      EventCategory? category;
      if (categoryStr != null) {
        category = EventCategory.values.firstWhere(
          (e) => e.name == categoryStr.toLowerCase(),
          orElse: () => EventCategory.work,
        );
      }

      // Parse event type
      EventType? eventType;
      if (eventTypeStr != null) {
        eventType = EventType.values.firstWhere(
          (e) => e.name == eventTypeStr.toLowerCase(),
          orElse: () => EventType.flexible,
        );
      }

      // Parse effort level
      EffortLevel? effort;
      if (effortStr != null) {
        effort = EffortLevel.values.firstWhere(
          (e) => e.name == effortStr.toLowerCase(),
          orElse: () => EffortLevel.medium,
        );
      }

      // Calculate suggested time based on hint
      DateTime? suggestedTime;
      if (timeHint != null) {
        suggestedTime = _calculateTimeFromHint(timeHint);
      }

      return SchedulingIntent(
        originalMessage: originalMessage,
        eventTitle: eventTitle,
        eventDescription: eventDescription,
        durationInMinutes: duration.toInt(),
        category: category,
        eventType: eventType,
        estimatedEffort: effort,
        suggestedStartTime: suggestedTime,
        confidence: confidence.clamp(0.0, 1.0).toDouble(),
        extractedKeywords: keywords,
        suggestedResolution: eventTitle != null ? 'Create "$eventTitle" for $duration minutes' : null,
      );
    } catch (e) {
      // Fallback to basic extraction
      return _performBasicIntentExtraction(originalMessage);
    }
  }

  SchedulingIntent _performBasicIntentExtraction(String message) {
    final lowerMessage = message.toLowerCase();

    // Basic keyword matching
    final keywords = <String>[];
    final isWorkRelated = lowerMessage.contains(RegExp(r'\b(meeting|call|email|presentation|report|code|fix|deploy)\b'));
    final isHealthRelated =
        lowerMessage.contains(RegExp(r'\b(gym|exercise|run|yoga|swim|walk|workout|train)\b'));
    final isSocialRelated = lowerMessage.contains(RegExp(r'\b(lunch|coffee|dinner|call|meeting|catch up)\b'));
    final isRest = lowerMessage.contains(RegExp(r'\b(relax|chill|rest|break|nap|sleep)\b'));

    if (isWorkRelated) keywords.add('work');
    if (isHealthRelated) keywords.add('health');
    if (isSocialRelated) keywords.add('social');
    if (isRest) keywords.add('rest');

    // Extract duration
    int? duration;
    final durationMatch = RegExp(r'(\d+)\s*(hour|hr|minute|min|h|m)').firstMatch(lowerMessage);
    if (durationMatch != null) {
      final number = int.tryParse(durationMatch.group(1)!);
      final unit = durationMatch.group(2)!;
      if (number != null) {
        duration = unit.contains('hour') || unit.contains('hr') || unit.contains('h') ? number * 60 : number;
      }
    }

    // Extract title (first few meaningful words)
    final titleTokens = message.split(' ').where((w) => w.length > 2 && !['need', 'have', 'want', 'must'].contains(w.toLowerCase())).take(4).toList();
    String? title = titleTokens.isNotEmpty ? titleTokens.join(' ') : null;

    // Determine category
    EventCategory category;
    if (isWorkRelated) {
      category = EventCategory.work;
    } else if (isHealthRelated) {
      category = EventCategory.health;
    } else if (isSocialRelated) {
      category = EventCategory.social;
    } else {
      category = EventCategory.personal;
    }

    return SchedulingIntent(
      originalMessage: message,
      eventTitle: title,
      durationInMinutes: duration ?? 60,
      category: category,
      eventType: EventType.flexible,
      estimatedEffort: EffortLevel.medium,
      confidence: 0.4, // Low confidence for basic extraction
      extractedKeywords: keywords,
      suggestedResolution: title != null ? 'Create "$title"' : 'Could not understand this scheduling request',
    );
  }

  DateTime _calculateTimeFromHint(String hint) {
    final now = DateTime.now();
    final lowerHint = hint.toLowerCase();

    if (lowerHint.contains('morning')) {
      return DateTime(now.year, now.month, now.day, 9, 0);
    } else if (lowerHint.contains('afternoon')) {
      return DateTime(now.year, now.month, now.day, 14, 0);
    } else if (lowerHint.contains('evening')) {
      return DateTime(now.year, now.month, now.day, 18, 0);
    } else if (lowerHint.contains('tomorrow')) {
      final tomorrow = now.add(Duration(days: 1));
      return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9, 0);
    } else if (lowerHint.contains('asap') || lowerHint.contains('soon')) {
      return now.add(Duration(hours: 1));
    }

    return now;
  }

  // JSON parsing helpers
  String? _extractJsonString(String json, String key) {
    final pattern = RegExp('"$key"\\s*:\\s*"([^"]*)');
    final match = pattern.firstMatch(json);
    return match?.group(1);
  }

  num? _extractJsonNumber(String json, String key) {
    final pattern = RegExp('"$key"\\s*:\\s*([\\d.]+)');
    final match = pattern.firstMatch(json);
    if (match != null) {
      final value = match.group(1)!;
      return value.contains('.') ? double.tryParse(value) : int.tryParse(value);
    }
    return null;
  }

  List<String> _extractJsonArray(String json, String key) {
    final pattern = RegExp('"$key"\\s*:\\s*\\[([^\\]]*)\\]');
    final match = pattern.firstMatch(json);
    if (match != null) {
      final content = match.group(1)!;
      return content
          .split(',')
          .map((s) => s.replaceAll('"', '').trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return [];
  }
}
