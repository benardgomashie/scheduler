import 'package:cloud_firestore/cloud_firestore.dart';
import 'event.dart';
import 'constraint_profile.dart';
import 'user_preferences.dart';

class Schedule {
  final String id;
  final String userId;
  final String? timezone;
  final List<Event> events;
  final ConstraintProfile? constraints;
  final UserPreferences? preferences;
  final String status; // 'draft', 'active', 'archived'
  final DateTime createdAt;
  final DateTime updatedAt;

  Schedule({
    required this.id,
    required this.userId,
    this.timezone = 'UTC',
    this.events = const [],
    this.constraints,
    this.preferences,
    this.status = 'active',
    required this.createdAt,
    required this.updatedAt,
  });

  /// Get events for a specific date
  List<Event> getEventsForDate(DateTime date) {
    return events
        .where((event) =>
            event.startTime.year == date.year &&
            event.startTime.month == date.month &&
            event.startTime.day == date.day)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  /// Get events between two dates
  List<Event> getEventsBetween(DateTime start, DateTime end) {
    return events
        .where((event) =>
            event.startTime.isAfter(start) && event.startTime.isBefore(end) ||
            event.startTime.isAtSameMomentAs(start) ||
            event.startTime.isAtSameMomentAs(end))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  /// Check for conflicts
  List<List<Event>> getConflicts() {
    final conflicts = <List<Event>>[];
    for (int i = 0; i < events.length; i++) {
      for (int j = i + 1; j < events.length; j++) {
        if (_eventsOverlap(events[i], events[j])) {
          conflicts.add([events[i], events[j]]);
        }
      }
    }
    return conflicts;
  }

  /// Check if two events overlap
  bool _eventsOverlap(Event e1, Event e2) {
    return e1.startTime.isBefore(e2.endTime) && e2.startTime.isBefore(e1.endTime);
  }

  /// Add event to schedule
  Schedule addEvent(Event event) {
    return copyWith(
      events: [...events, event],
      updatedAt: DateTime.now(),
    );
  }

  /// Remove event from schedule
  Schedule removeEvent(String eventId) {
    return copyWith(
      events: events.where((e) => e.id != eventId).toList(),
      updatedAt: DateTime.now(),
    );
  }

  /// Update event in schedule
  Schedule updateEvent(Event updatedEvent) {
    return copyWith(
      events: events
          .map((e) => e.id == updatedEvent.id ? updatedEvent : e)
          .toList(),
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'timezone': timezone,
      'events': events.map((e) => e.toFirestore()).toList(),
      'constraints': constraints?.toFirestore(),
      'preferences': preferences?.toFirestore(),
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory Schedule.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    final eventsList = (data['events'] as List<dynamic>?)
            ?.map((e) => Event.fromMap(e as Map<String, dynamic>))
            .toList() ??
        [];

    return Schedule(
      id: data['id'] ?? doc.id,
      userId: data['userId'] ?? '',
      timezone: data['timezone'],
      events: eventsList,
      constraints: data['constraints'] != null
          ? ConstraintProfile.fromMap(data['constraints'] as Map<String, dynamic>)
          : null,
      preferences: data['preferences'] != null
          ? UserPreferences.fromMap(data['preferences'] as Map<String, dynamic>)
          : null,
      status: data['status'] ?? 'active',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Schedule copyWith({
    String? id,
    String? userId,
    String? timezone,
    List<Event>? events,
    ConstraintProfile? constraints,
    UserPreferences? preferences,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Schedule(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      timezone: timezone ?? this.timezone,
      events: events ?? this.events,
      constraints: constraints ?? this.constraints,
      preferences: preferences ?? this.preferences,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'Schedule(id: $id, userId: $userId, events: ${events.length})';
}
