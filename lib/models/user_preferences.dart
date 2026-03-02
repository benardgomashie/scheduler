import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationSettings {
  final bool enableNotifications;
  final int minutesBeforeEvent;
  final bool notifyOnConflicts;
  final bool notifyOnOverload;

  NotificationSettings({
    this.enableNotifications = true,
    this.minutesBeforeEvent = 15,
    this.notifyOnConflicts = true,
    this.notifyOnOverload = true,
  });

  Map<String, dynamic> toMap() => {
    'enableNotifications': enableNotifications,
    'minutesBeforeEvent': minutesBeforeEvent,
    'notifyOnConflicts': notifyOnConflicts,
    'notifyOnOverload': notifyOnOverload,
  };

  factory NotificationSettings.fromMap(Map<String, dynamic> map) => NotificationSettings(
    enableNotifications: map['enableNotifications'] ?? true,
    minutesBeforeEvent: map['minutesBeforeEvent'] ?? 15,
    notifyOnConflicts: map['notifyOnConflicts'] ?? true,
    notifyOnOverload: map['notifyOnOverload'] ?? true,
  );
}

class UserPreferences {
  final String id;
  final String userId;
  
  // Schedule preferences
  final List<int> preferredWorkDaysOfWeek;     // 0=Monday, 6=Sunday
  final int preferredWorkStartHour;
  final int preferredWorkEndHour;
  final int focusBlockDurationMinutes;
  final int preferredTaskStartHour;
  final int preferredTaskEndHour;
  
  // Energy and rhythm
  final String energyProfile;  // 'morning_person', 'night_owl', 'consistent'
  final Map<String, int> preferredTaskTimes;  // category -> hour (24-hour format)
  
  // Notifications
  final NotificationSettings notificationSettings;
  
  // Planning style
  final String planningStyle; // 'aggressive', 'balanced', 'conservative'
  final bool allowAutoReschedule;
  
  final DateTime createdAt;
  final DateTime updatedAt;

  UserPreferences({
    required this.id,
    required this.userId,
    this.preferredWorkDaysOfWeek = const [0, 1, 2, 3, 4], // Mon-Fri
    this.preferredWorkStartHour = 9,
    this.preferredWorkEndHour = 17,
    this.focusBlockDurationMinutes = 90,
    this.preferredTaskStartHour = 9,
    this.preferredTaskEndHour = 18,
    this.energyProfile = 'consistent',
    this.preferredTaskTimes = const {},
    NotificationSettings? notificationSettings,
    this.planningStyle = 'balanced',
    this.allowAutoReschedule = true,
    required this.createdAt,
    required this.updatedAt,
  }) : notificationSettings = notificationSettings ?? NotificationSettings();

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'preferredWorkDaysOfWeek': preferredWorkDaysOfWeek,
      'preferredWorkStartHour': preferredWorkStartHour,
      'preferredWorkEndHour': preferredWorkEndHour,
      'focusBlockDurationMinutes': focusBlockDurationMinutes,
      'preferredTaskStartHour': preferredTaskStartHour,
      'preferredTaskEndHour': preferredTaskEndHour,
      'energyProfile': energyProfile,
      'preferredTaskTimes': preferredTaskTimes,
      'notificationSettings': notificationSettings.toMap(),
      'planningStyle': planningStyle,
      'allowAutoReschedule': allowAutoReschedule,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory UserPreferences.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    return UserPreferences.fromMap(data, fallbackId: doc.id);
  }

  factory UserPreferences.fromMap(Map<String, dynamic> data, {String? fallbackId}) {
    return UserPreferences(
      id: data['id'] ?? fallbackId ?? '',
      userId: data['userId'] ?? '',
      preferredWorkDaysOfWeek: List<int>.from(data['preferredWorkDaysOfWeek'] ?? [0, 1, 2, 3, 4]),
      preferredWorkStartHour: data['preferredWorkStartHour'] ?? 9,
      preferredWorkEndHour: data['preferredWorkEndHour'] ?? 17,
      focusBlockDurationMinutes: data['focusBlockDurationMinutes'] ?? 90,
      preferredTaskStartHour: data['preferredTaskStartHour'] ?? 9,
      preferredTaskEndHour: data['preferredTaskEndHour'] ?? 18,
      energyProfile: data['energyProfile'] ?? 'consistent',
      preferredTaskTimes: Map<String, int>.from(data['preferredTaskTimes'] ?? {}),
      notificationSettings: data['notificationSettings'] != null
          ? NotificationSettings.fromMap(data['notificationSettings'] as Map<String, dynamic>)
          : NotificationSettings(),
      planningStyle: data['planningStyle'] ?? 'balanced',
      allowAutoReschedule: data['allowAutoReschedule'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  UserPreferences copyWith({
    String? id,
    String? userId,
    List<int>? preferredWorkDaysOfWeek,
    int? preferredWorkStartHour,
    int? preferredWorkEndHour,
    int? focusBlockDurationMinutes,
    int? preferredTaskStartHour,
    int? preferredTaskEndHour,
    String? energyProfile,
    Map<String, int>? preferredTaskTimes,
    NotificationSettings? notificationSettings,
    String? planningStyle,
    bool? allowAutoReschedule,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserPreferences(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      preferredWorkDaysOfWeek: preferredWorkDaysOfWeek ?? this.preferredWorkDaysOfWeek,
      preferredWorkStartHour: preferredWorkStartHour ?? this.preferredWorkStartHour,
      preferredWorkEndHour: preferredWorkEndHour ?? this.preferredWorkEndHour,
      focusBlockDurationMinutes: focusBlockDurationMinutes ?? this.focusBlockDurationMinutes,
      preferredTaskStartHour: preferredTaskStartHour ?? this.preferredTaskStartHour,
      preferredTaskEndHour: preferredTaskEndHour ?? this.preferredTaskEndHour,
      energyProfile: energyProfile ?? this.energyProfile,
      preferredTaskTimes: preferredTaskTimes ?? this.preferredTaskTimes,
      notificationSettings: notificationSettings ?? this.notificationSettings,
      planningStyle: planningStyle ?? this.planningStyle,
      allowAutoReschedule: allowAutoReschedule ?? this.allowAutoReschedule,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
