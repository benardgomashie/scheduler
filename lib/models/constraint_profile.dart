import 'package:cloud_firestore/cloud_firestore.dart';

class MealWindow {
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final int durationMinutes;

  MealWindow({
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    this.durationMinutes = 45,
  });

  Map<String, dynamic> toMap() => {
    'startHour': startHour,
    'startMinute': startMinute,
    'endHour': endHour,
    'endMinute': endMinute,
    'durationMinutes': durationMinutes,
  };

  factory MealWindow.fromMap(Map<String, dynamic> map) => MealWindow(
    startHour: map['startHour'] ?? 0,
    startMinute: map['startMinute'] ?? 0,
    endHour: map['endHour'] ?? 23,
    endMinute: map['endMinute'] ?? 59,
    durationMinutes: map['durationMinutes'] ?? 45,
  );
}

class CommuteDefaults {
  final int beforeEventMinutes;
  final int afterEventMinutes;

  CommuteDefaults({
    this.beforeEventMinutes = 15,
    this.afterEventMinutes = 15,
  });

  Map<String, dynamic> toMap() => {
    'beforeEventMinutes': beforeEventMinutes,
    'afterEventMinutes': afterEventMinutes,
  };

  factory CommuteDefaults.fromMap(Map<String, dynamic> map) => CommuteDefaults(
    beforeEventMinutes: map['beforeEventMinutes'] ?? 15,
    afterEventMinutes: map['afterEventMinutes'] ?? 15,
  );
}

class BreakRules {
  final int minMinutesBetweenTasks;
  final int breakMinutesPerHour;
  final int maxConsecutiveFocusMinutes;

  BreakRules({
    this.minMinutesBetweenTasks = 5,
    this.breakMinutesPerHour = 10,
    this.maxConsecutiveFocusMinutes = 120,
  });

  Map<String, dynamic> toMap() => {
    'minMinutesBetweenTasks': minMinutesBetweenTasks,
    'breakMinutesPerHour': breakMinutesPerHour,
    'maxConsecutiveFocusMinutes': maxConsecutiveFocusMinutes,
  };

  factory BreakRules.fromMap(Map<String, dynamic> map) => BreakRules(
    minMinutesBetweenTasks: map['minMinutesBetweenTasks'] ?? 5,
    breakMinutesPerHour: map['breakMinutesPerHour'] ?? 10,
    maxConsecutiveFocusMinutes: map['maxConsecutiveFocusMinutes'] ?? 120,
  );
}

class ConstraintProfile {
  final String id;
  final String userId;
  final int minimumSleepHours;
  final DateTime? sleepStartTime;
  final DateTime? sleepEndTime;
  final List<MealWindow> mealWindows;
  final CommuteDefaults commuteDefaults;
  final BreakRules breakRules;
  final List<int> fixedCommitmentDaysOfWeek; // 0=Monday, 6=Sunday
  final DateTime createdAt;
  final DateTime updatedAt;

  ConstraintProfile({
    required this.id,
    required this.userId,
    this.minimumSleepHours = 7,
    this.sleepStartTime,
    this.sleepEndTime,
    this.mealWindows = const [],
    CommuteDefaults? commuteDefaults,
    BreakRules? breakRules,
    this.fixedCommitmentDaysOfWeek = const [],
    required this.createdAt,
    required this.updatedAt,
  })  : commuteDefaults = commuteDefaults ?? CommuteDefaults(),
        breakRules = breakRules ?? BreakRules();

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'minimumSleepHours': minimumSleepHours,
      'sleepStartTime': sleepStartTime != null ? Timestamp.fromDate(sleepStartTime!) : null,
      'sleepEndTime': sleepEndTime != null ? Timestamp.fromDate(sleepEndTime!) : null,
      'mealWindows': mealWindows.map((m) => m.toMap()).toList(),
      'commuteDefaults': commuteDefaults.toMap(),
      'breakRules': breakRules.toMap(),
      'fixedCommitmentDaysOfWeek': fixedCommitmentDaysOfWeek,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory ConstraintProfile.fromFirestore(DocumentSnapshot doc, SnapshotOptions? options) {
    final data = doc.data() as Map<String, dynamic>;
    return ConstraintProfile.fromMap(data, fallbackId: doc.id);
  }

  factory ConstraintProfile.fromMap(Map<String, dynamic> data, {String? fallbackId}) {
    return ConstraintProfile(
      id: data['id'] ?? fallbackId ?? '',
      userId: data['userId'] ?? '',
      minimumSleepHours: data['minimumSleepHours'] ?? 7,
      sleepStartTime: data['sleepStartTime'] != null 
          ? (data['sleepStartTime'] as Timestamp).toDate() 
          : null,
      sleepEndTime: data['sleepEndTime'] != null 
          ? (data['sleepEndTime'] as Timestamp).toDate() 
          : null,
      mealWindows: (data['mealWindows'] as List<dynamic>?)
          ?.map((m) => MealWindow.fromMap(m as Map<String, dynamic>))
          .toList() ?? [],
      commuteDefaults: data['commuteDefaults'] != null
          ? CommuteDefaults.fromMap(data['commuteDefaults'] as Map<String, dynamic>)
          : CommuteDefaults(),
      breakRules: data['breakRules'] != null
          ? BreakRules.fromMap(data['breakRules'] as Map<String, dynamic>)
          : BreakRules(),
      fixedCommitmentDaysOfWeek: List<int>.from(data['fixedCommitmentDaysOfWeek'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  ConstraintProfile copyWith({
    String? id,
    String? userId,
    int? minimumSleepHours,
    DateTime? sleepStartTime,
    DateTime? sleepEndTime,
    List<MealWindow>? mealWindows,
    CommuteDefaults? commuteDefaults,
    BreakRules? breakRules,
    List<int>? fixedCommitmentDaysOfWeek,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ConstraintProfile(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      minimumSleepHours: minimumSleepHours ?? this.minimumSleepHours,
      sleepStartTime: sleepStartTime ?? this.sleepStartTime,
      sleepEndTime: sleepEndTime ?? this.sleepEndTime,
      mealWindows: mealWindows ?? this.mealWindows,
      commuteDefaults: commuteDefaults ?? this.commuteDefaults,
      breakRules: breakRules ?? this.breakRules,
      fixedCommitmentDaysOfWeek: fixedCommitmentDaysOfWeek ?? this.fixedCommitmentDaysOfWeek,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
