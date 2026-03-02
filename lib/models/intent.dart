import 'package:myapp/models/event.dart';

/// Represents an extracted scheduling intent from natural language
class SchedulingIntent {
  final String originalMessage;
  final String? eventTitle;
  final String? eventDescription;
  final DateTime? suggestedStartTime;
  final DateTime? suggestedEndTime;
  final int? durationInMinutes;
  final EventCategory? category;
  final EventType? eventType;
  final EffortLevel? estimatedEffort;
  final double confidence; // 0.0 to 1.0
  final List<String> extractedKeywords;
  final String? suggestedResolution;

  SchedulingIntent({
    required this.originalMessage,
    this.eventTitle,
    this.eventDescription,
    this.suggestedStartTime,
    this.suggestedEndTime,
    this.durationInMinutes,
    this.category,
    this.eventType,
    this.estimatedEffort,
    required this.confidence,
    required this.extractedKeywords,
    this.suggestedResolution,
  });

  /// Check if intent has enough information to create an event
  bool canCreateEvent() {
    return eventTitle != null && eventTitle!.isNotEmpty && durationInMinutes != null && durationInMinutes! > 0;
  }

  /// Create an event from this intent
  Event toEvent({required DateTime startTime}) {
    final endTime = startTime.add(Duration(minutes: durationInMinutes ?? 60));
    final now = DateTime.now();

    return Event(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      title: eventTitle ?? 'New Event',
      description: eventDescription,
      startTime: startTime,
      endTime: endTime,
      category: category ?? EventCategory.work,
      type: eventType ?? EventType.flexible,
      effortLevel: estimatedEffort ?? EffortLevel.medium,
      status: EventStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Copy with modifications
  SchedulingIntent copyWith({
    String? originalMessage,
    String? eventTitle,
    String? eventDescription,
    DateTime? suggestedStartTime,
    DateTime? suggestedEndTime,
    int? durationInMinutes,
    EventCategory? category,
    EventType? eventType,
    EffortLevel? estimatedEffort,
    double? confidence,
    List<String>? extractedKeywords,
    String? suggestedResolution,
  }) {
    return SchedulingIntent(
      originalMessage: originalMessage ?? this.originalMessage,
      eventTitle: eventTitle ?? this.eventTitle,
      eventDescription: eventDescription ?? this.eventDescription,
      suggestedStartTime: suggestedStartTime ?? this.suggestedStartTime,
      suggestedEndTime: suggestedEndTime ?? this.suggestedEndTime,
      durationInMinutes: durationInMinutes ?? this.durationInMinutes,
      category: category ?? this.category,
      eventType: eventType ?? this.eventType,
      estimatedEffort: estimatedEffort ?? this.estimatedEffort,
      confidence: confidence ?? this.confidence,
      extractedKeywords: extractedKeywords ?? this.extractedKeywords,
      suggestedResolution: suggestedResolution ?? this.suggestedResolution,
    );
  }

  @override
  String toString() => 'SchedulingIntent(title: $eventTitle, duration: ${durationInMinutes}m, confidence: ${(confidence * 100).toStringAsFixed(0)}%)';
}

/// Provider model for suggesting where to place an event
class EventSuggestion {
  final String suggestedTime; // Human-readable: "Tomorrow at 2 PM"
  final DateTime startTime;
  final DateTime endTime;
  final String reason; // Why this time is good
  final List<String> considerations; // Potential concerns
  final double score; // 0.0 to 1.0 overall fit score
  final double energyScore; // How well it matches user's energy
  final double constraintScore; // How well it avoids conflicts
  final double preferenceScore; // How well it matches preferences

  EventSuggestion({
    required this.suggestedTime,
    required this.startTime,
    required this.endTime,
    required this.reason,
    required this.considerations,
    required this.score,
    required this.energyScore,
    required this.constraintScore,
    required this.preferenceScore,
  });

  @override
  String toString() => 'EventSuggestion($suggestedTime, score: ${(score * 100).toStringAsFixed(0)}%)';
}
