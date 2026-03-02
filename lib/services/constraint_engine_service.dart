import 'package:myapp/models/event.dart';
import 'package:myapp/models/schedule.dart';
import 'package:myapp/models/constraint_profile.dart';
import 'package:myapp/models/user_preferences.dart';
import 'package:myapp/models/conflict.dart';

class ConstraintEngineService {
  static final ConstraintEngineService _instance = ConstraintEngineService._internal();

  ConstraintEngineService._internal();

  factory ConstraintEngineService() {
    return _instance;
  }

  /// Validate entire schedule against constraints
  List<ScheduleConflict> validateSchedule(
    Schedule schedule,
    ConstraintProfile? constraints,
    UserPreferences? preferences,
  ) {
    final conflicts = <ScheduleConflict>[];

    // Check direct time overlaps
    conflicts.addAll(_detectTimeOverlaps(schedule.events));

    // Check break constraints
    conflicts.addAll(_validateBreakRules(schedule.events, constraints?.breakRules));

    // Check travel/commute buffers between location-based events.
    conflicts.addAll(_validateTravelBuffers(schedule.events, constraints?.commuteDefaults));

    // Check sleep constraints
    if (constraints != null) {
      conflicts.addAll(_validateSleepConstraints(schedule.events, constraints));
    }

    // Check meal constraints
    if (constraints != null) {
      conflicts.addAll(_validateMealConstraints(schedule.events, constraints));
    }

    // Check overall workload
    conflicts.addAll(_validateDailyWorkload(schedule.events, preferences));

    // Check focus time limits
    conflicts.addAll(_validateFocusLimits(schedule.events, constraints?.breakRules));

    return conflicts;
  }

  /// Detect overlapping events
  List<ScheduleConflict> _detectTimeOverlaps(List<Event> events) {
    final conflicts = <ScheduleConflict>[];
    for (int i = 0; i < events.length; i++) {
      for (int j = i + 1; j < events.length; j++) {
        if (_eventsOverlap(events[i], events[j])) {
          final affectedEvents = [events[i], events[j]];
          conflicts.add(
            ScheduleConflict(
              type: ConflictType.timeOverlap,
              title: 'Time Conflict',
              description:
                  '"${events[i].title}" overlaps with "${events[j].title}"',
              severity: Severity.critical,
              affectedEvents: affectedEvents,
              detectedAt: DateTime.now(),
              suggestedResolution:
                  'Move one event to a different time or split the overlapping time.',
            ),
          );
        }
      }
    }
    return conflicts;
  }

  /// Validate break rules between tasks
  List<ScheduleConflict> _validateBreakRules(
      List<Event> events, BreakRules? rules) {
    final conflicts = <ScheduleConflict>[];
    if (rules == null) return conflicts;

    final sortedEvents = [...events]..sort((a, b) => a.startTime.compareTo(b.startTime));

    for (int i = 0; i < sortedEvents.length - 1; i++) {
      final current = sortedEvents[i];
      final next = sortedEvents[i + 1];

      final breakMinutes = next.startTime.difference(current.endTime).inMinutes;

      if (breakMinutes < rules.minMinutesBetweenTasks) {
        conflicts.add(
          ScheduleConflict(
            type: ConflictType.insufficientBreak,
            title: 'Insufficient Break',
            description:
                'Only $breakMinutes minutes between "${current.title}" and "${next.title}". Need at least ${rules.minMinutesBetweenTasks}.',
            severity: Severity.warning,
            affectedEvents: [current, next],
            detectedAt: DateTime.now(),
            suggestedResolution:
                'Add ${rules.minMinutesBetweenTasks - breakMinutes} more minutes of break time.',
          ),
        );
      }
    }

    return conflicts;
  }

  /// Validate sleep window constraints
  List<ScheduleConflict> _validateSleepConstraints(
      List<Event> events, ConstraintProfile constraints) {
    final conflicts = <ScheduleConflict>[];

    // Check if sleep window is defined
    if (constraints.sleepStartTime == null || constraints.sleepEndTime == null) {
      return conflicts;
    }

    final sleepStart = constraints.sleepStartTime!;
    final sleepEnd = constraints.sleepEndTime!;

    // Collect events that overlap with sleep window
    final eventsDuringSleep = <Event>[];
    for (final event in events) {
      if (_isEventInTimeWindow(event, sleepStart, sleepEnd)) {
        eventsDuringSleep.add(event);
      }
    }

    if (eventsDuringSleep.isNotEmpty) {
      conflicts.add(
        ScheduleConflict(
          type: ConflictType.sleepInterruption,
          title: 'Sleep Schedule Conflict',
          description:
              '${eventsDuringSleep.length} event(s) scheduled during sleep window (${_formatTime(sleepStart)} - ${_formatTime(sleepEnd)})',
          severity: Severity.critical,
          affectedEvents: eventsDuringSleep,
          detectedAt: DateTime.now(),
          suggestedResolution:
              'Move these events outside the sleep window to protect your rest.',
        ),
      );
    }

    // Check minimum sleep hours
    final totalSleepTime = _calculateSleepTime(events, sleepStart, sleepEnd);
    if (totalSleepTime < constraints.minimumSleepHours * 60) {
      conflicts.add(
        ScheduleConflict(
          type: ConflictType.sleepDeficit,
          title: 'Sleep Deficit',
          description:
              'Only $totalSleepTime minutes of sleep available. Need ${constraints.minimumSleepHours * 60} minutes.',
          severity: Severity.critical,
          affectedEvents: [],
          detectedAt: DateTime.now(),
          suggestedResolution:
              'Remove or reschedule events to ensure ${constraints.minimumSleepHours} hours of sleep.',
        ),
      );
    }

    return conflicts;
  }

  /// Validate meal window constraints
  List<ScheduleConflict> _validateMealConstraints(
      List<Event> events, ConstraintProfile constraints) {
    final conflicts = <ScheduleConflict>[];

    if (constraints.mealWindows.isEmpty) return conflicts;

    for (final mealWindow in constraints.mealWindows) {
      final windowStart = DateTime(2024, 1, 1, mealWindow.startHour, mealWindow.startMinute);
      final windowEnd = DateTime(2024, 1, 1, mealWindow.endHour, mealWindow.endMinute);

      // Find food/meal events
      final mealEvents =
          events.where((e) => e.category == EventCategory.health).toList();

      final eventsOverlappingMealWindow = mealEvents
          .where((e) => _isEventInTimeWindow(e, windowStart, windowEnd))
          .toList();

      if (eventsOverlappingMealWindow.isEmpty && mealEvents.isEmpty) {
        conflicts.add(
          ScheduleConflict(
            type: ConflictType.mealInterruption,
            title: 'No Meal Scheduled',
            description:
                'No meal scheduled during meal window (${mealWindow.startHour}:${mealWindow.startMinute.toString().padLeft(2, '0')} - ${mealWindow.endHour}:${mealWindow.endMinute.toString().padLeft(2, '0')})',
            severity: Severity.warning,
            affectedEvents: [],
            detectedAt: DateTime.now(),
            suggestedResolution: 'Consider adding a meal event during this window.',
          ),
        );
      }
    }

    return conflicts;
  }

  /// Validate overall daily workload
  List<ScheduleConflict> _validateDailyWorkload(
      List<Event> events, UserPreferences? prefs) {
    final conflicts = <ScheduleConflict>[];

    if (prefs == null) return conflicts;

    final totalWorkMinutes = events.fold<int>(0, (sum, e) => sum + e.durationMinutes);
    const maxHealthyWorkHours = 10;
    const maxHealthyWorkMinutes = maxHealthyWorkHours * 60;

    if (totalWorkMinutes > maxHealthyWorkMinutes) {
      conflicts.add(
        ScheduleConflict(
          type: ConflictType.overallWorkload,
          title: 'Overloaded Day',
          description:
              'Total scheduled time is ${totalWorkMinutes ~/ 60} hours ${totalWorkMinutes % 60} minutes. Recommended maximum is $maxHealthyWorkHours hours.',
          severity: Severity.warning,
          affectedEvents: events,
          detectedAt: DateTime.now(),
          suggestedResolution:
              'Consider moving some events to other days to maintain a healthy workload.',
        ),
      );
    }

    return conflicts;
  }

  /// Validate focus time limits
  List<ScheduleConflict> _validateFocusLimits(
      List<Event> events, BreakRules? rules) {
    final conflicts = <ScheduleConflict>[];

    if (rules == null) return conflicts;

    final sortedEvents = [...events]..sort((a, b) => a.startTime.compareTo(b.startTime));

    int consecutiveMinutes = 0;
    List<Event> currentBlock = [];

    for (final event in sortedEvents) {
      if (event.category == EventCategory.work || event.category == EventCategory.study) {
        if (currentBlock.isEmpty ||
            currentBlock.last.endTime.add(Duration(minutes: 15)).isAfter(event.startTime)) {
          consecutiveMinutes += event.durationMinutes;
          currentBlock.add(event);
        } else {
          consecutiveMinutes = event.durationMinutes;
          currentBlock = [event];
        }

        if (consecutiveMinutes > rules.maxConsecutiveFocusMinutes) {
          conflicts.add(
            ScheduleConflict(
              type: ConflictType.maxFocusExceeded,
              title: 'Too Much Consecutive Focus',
              description:
                  'Consecutive focus time is ${consecutiveMinutes ~/ 60} hours. Recommended maximum is ${rules.maxConsecutiveFocusMinutes ~/ 60} hours.',
              severity: Severity.warning,
              affectedEvents: currentBlock,
              detectedAt: DateTime.now(),
              suggestedResolution:
                  'Add a break or lower-intensity activity to avoid burnout.',
            ),
          );
        }
      }
    }

    return conflicts;
  }

  /// Validate travel buffers for events with different locations.
  List<ScheduleConflict> _validateTravelBuffers(
    List<Event> events,
    CommuteDefaults? commuteDefaults,
  ) {
    final conflicts = <ScheduleConflict>[];
    if (commuteDefaults == null) return conflicts;

    final sortedEvents = [...events]..sort((a, b) => a.startTime.compareTo(b.startTime));
    for (int i = 0; i < sortedEvents.length - 1; i++) {
      final current = sortedEvents[i];
      final next = sortedEvents[i + 1];

      if (!_hasLocation(current) || !_hasLocation(next)) continue;
      if (_sameLocation(current.location!, next.location!)) continue;

      final gapMinutes = next.startTime.difference(current.endTime).inMinutes;
      final requiredGap =
          commuteDefaults.afterEventMinutes + commuteDefaults.beforeEventMinutes;

      if (gapMinutes < requiredGap) {
        conflicts.add(
          ScheduleConflict(
            type: ConflictType.travelBufferViolation,
            title: 'Travel Buffer Conflict',
            description:
                'Only $gapMinutes minutes between "${current.title}" and "${next.title}" at different locations.',
            severity: Severity.warning,
            affectedEvents: [current, next],
            detectedAt: DateTime.now(),
            suggestedResolution:
                'Leave at least $requiredGap minutes between these events for commute.',
          ),
        );
      }
    }

    return conflicts;
  }

  // ============ HELPER METHODS ============

  bool _eventsOverlap(Event e1, Event e2) {
    return e1.startTime.isBefore(e2.endTime) && e2.startTime.isBefore(e1.endTime);
  }

  bool _hasLocation(Event event) {
    final location = event.location;
    return location != null && location.trim().isNotEmpty;
  }

  bool _sameLocation(String a, String b) {
    return a.trim().toLowerCase() == b.trim().toLowerCase();
  }

  bool _isEventInTimeWindow(Event event, DateTime windowStart, DateTime windowEnd) {
    final eventStart = _timeOnly(event.startTime);
    final eventEnd = _timeOnly(event.endTime);

    return (eventStart.isBefore(windowEnd) || eventStart.isAtSameMomentAs(windowStart)) &&
        (eventEnd.isAfter(windowStart) || eventEnd.isAtSameMomentAs(windowEnd));
  }

  DateTime _timeOnly(DateTime dt) {
    return DateTime(2024, 1, 1, dt.hour, dt.minute);
  }

  int _calculateSleepTime(List<Event> events, DateTime sleepStart, DateTime sleepEnd) {
    int sleepMinutes = sleepEnd.difference(sleepStart).inMinutes;

    for (final event in events) {
      if (_isEventInTimeWindow(event, sleepStart, sleepEnd)) {
        sleepMinutes -= event.durationMinutes;
      }
    }

    return sleepMinutes;
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  /// Get severity color for UI display
  String getSeverityLabel(Severity severity) {
    switch (severity) {
      case Severity.info:
        return 'Info';
      case Severity.warning:
        return 'Warning';
      case Severity.critical:
        return 'Critical';
    }
  }

  /// Generate suggested resolution for a conflict
  String generateResolution(ScheduleConflict conflict) {
    return conflict.suggestedResolution ?? 'Review and adjust your schedule.';
  }
}
