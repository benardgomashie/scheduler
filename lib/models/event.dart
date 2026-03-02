import 'package:cloud_firestore/cloud_firestore.dart';

enum EventCategory {
  work,
  study,
  health,
  social,
  spiritual,
  rest,
  personal;

  @override
  String toString() => name;
}

enum EventType {
  fixed,      // Cannot be moved (work shift, class, appointment)
  flexible,   // Can be moved if needed
  recurring;  // Repeats on schedule

  @override
  String toString() => name;
}

enum EventStatus {
  pending,     // Not yet started
  completed,   // Finished
  cancelled;   // Not happening

  @override
  String toString() => name;
}

enum EffortLevel {
  light,    // Low energy required (45 min focus)
  medium,   // Standard effort (90 min focus)
  heavy;    // Deep work (120+ min focus)

  @override
  String toString() => name;
}

class Event {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final EventCategory category;
  final EventType type;
  final DateTime startTime;
  final DateTime endTime;
  final String? location;
  final EffortLevel effortLevel;
  final EventStatus status;
  final bool? isRecurring;
  final int? estimatedDurationMinutes;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  Event({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    required this.category,
    required this.type,
    required this.startTime,
    required this.endTime,
    this.location,
    this.effortLevel = EffortLevel.medium,
    this.status = EventStatus.pending,
    this.isRecurring = false,
    this.estimatedDurationMinutes,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Calculate duration in minutes
  int get durationMinutes {
    return endTime.difference(startTime).inMinutes;
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'category': category.toString(),
      'type': type.toString(),
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'location': location,
      'effortLevel': effortLevel.toString(),
      'status': status.toString(),
      'isRecurring': isRecurring,
      'estimatedDurationMinutes': estimatedDurationMinutes,
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create Event from Firestore document
  factory Event.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    return Event.fromMap(data, fallbackId: doc.id);
  }

  factory Event.fromMap(Map<String, dynamic> data, {String? fallbackId}) {
    return Event(
      id: data['id'] ?? fallbackId ?? '',
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'],
      category: EventCategory.values.firstWhere(
        (e) => e.toString() == data['category'],
        orElse: () => EventCategory.personal,
      ),
      type: EventType.values.firstWhere(
        (e) => e.toString() == data['type'],
        orElse: () => EventType.flexible,
      ),
      startTime: _timestampToDateTime(data['startTime']) ?? DateTime.now(),
      endTime: _timestampToDateTime(data['endTime']) ?? DateTime.now().add(const Duration(hours: 1)),
      location: data['location'],
      effortLevel: EffortLevel.values.firstWhere(
        (e) => e.toString() == data['effortLevel'],
        orElse: () => EffortLevel.medium,
      ),
      status: EventStatus.values.firstWhere(
        (e) => e.toString() == data['status'],
        orElse: () => EventStatus.pending,
      ),
      isRecurring: data['isRecurring'] ?? false,
      estimatedDurationMinutes: data['estimatedDurationMinutes'],
      metadata: data['metadata'],
      createdAt: _timestampToDateTime(data['createdAt']) ?? DateTime.now(),
      updatedAt: _timestampToDateTime(data['updatedAt']) ?? DateTime.now(),
    );
  }

  static DateTime? _timestampToDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  /// Create a copy with modifications
  Event copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    EventCategory? category,
    EventType? type,
    DateTime? startTime,
    DateTime? endTime,
    String? location,
    EffortLevel? effortLevel,
    EventStatus? status,
    bool? isRecurring,
    int? estimatedDurationMinutes,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Event(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      type: type ?? this.type,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      effortLevel: effortLevel ?? this.effortLevel,
      status: status ?? this.status,
      isRecurring: isRecurring ?? this.isRecurring,
      estimatedDurationMinutes: estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'Event(id: $id, title: $title, startTime: $startTime)';
}
