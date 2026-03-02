import 'package:myapp/models/intent.dart';
import 'package:myapp/models/event.dart';
import 'package:myapp/models/schedule.dart';
import 'package:myapp/models/user_preferences.dart';
import 'package:myapp/models/constraint_profile.dart';
import 'package:myapp/models/conflict.dart';
import 'package:myapp/services/energy_scorer.dart';
import 'package:myapp/services/constraint_engine_service.dart';

class SchedulingOptimizerService {
  static final SchedulingOptimizerService _instance = SchedulingOptimizerService._internal();

  SchedulingOptimizerService._internal();

  factory SchedulingOptimizerService() {
    return _instance;
  }

  /// Suggest optimal time slots for an event
  List<EventSuggestion> suggestEventTimes(
    SchedulingIntent intent,
    Schedule currentSchedule,
    UserPreferences userPreferences,
    ConstraintProfile constraintProfile, {
    required int daysAhead,
  }) {
    if (intent.durationInMinutes == null || intent.durationInMinutes! <= 0) {
      return [];
    }

    final suggestions = <EventSuggestion>[];
    final now = DateTime.now();
    final searchStartDate = DateTime(now.year, now.month, now.day);

    // Generate candidate slots for next N days
    for (int dayOffset = 0; dayOffset < daysAhead; dayOffset++) {
      final searchDate = searchStartDate.add(Duration(days: dayOffset));
      final daySlots = _findOptimalSlotsForDay(
        searchDate,
        intent,
        currentSchedule,
        userPreferences,
        constraintProfile,
      );
      suggestions.addAll(daySlots);
    }

    // Sort by overall score and return top 5
    suggestions.sort((a, b) => b.score.compareTo(a.score));
    return suggestions.take(5).toList();
  }

  List<EventSuggestion> _findOptimalSlotsForDay(
    DateTime date,
    SchedulingIntent intent,
    Schedule currentSchedule,
    UserPreferences userPreferences,
    ConstraintProfile constraintProfile,
  ) {
    final suggestions = <EventSuggestion>[];
    final duration = Duration(minutes: intent.durationInMinutes!);
    final completedToday =
        currentSchedule.getEventsForDate(date).where((e) => e.status == EventStatus.completed).toList();

    // Search work hours + preferences
    final startHour = userPreferences.preferredWorkStartHour;
    final endHour = userPreferences.preferredWorkEndHour;

    // Try each hour in work window
    for (int hour = startHour; hour < endHour; hour++) {
      final slotStart = DateTime(date.year, date.month, date.day, hour, 0);
      final slotEnd = slotStart.add(duration);

      // Skip if outside preferences
      if (slotEnd.hour > endHour || (slotEnd.day != date.day && slotEnd.hour > 0)) {
        continue;
      }

      // Check constraints
      final constraintEngine = ConstraintEngineService();
      final testEvent = intent.toEvent(startTime: slotStart);
      final testSchedule = currentSchedule.addEvent(testEvent);
      final conflicts = constraintEngine.validateSchedule(
        testSchedule,
        constraintProfile,
        userPreferences,
      );

      // Calculate scores
      final energyScore = EnergyScorer.getEnergyAtHour(
        hour,
        userPreferences.energyProfile,
        completedToday,
      );

      final taskEnergyScore = EnergyScorer.scoreTaskForHour(
        testEvent,
        hour,
        userPreferences.energyProfile,
        completedToday,
      );

      final constraintScore = _calculateConstraintScore(conflicts);
      final preferenceScore = _calculatePreferenceScore(testEvent, userPreferences);

      // Weighted overall score
      final overallScore = (taskEnergyScore * 0.4) + (constraintScore * 0.35) + (preferenceScore * 0.25);

      final considerations = <String>[];
      if (constraintScore < 0.9) {
        considerations.add('Some constraints present');
      }
      if (energyScore < 0.6) {
        considerations.add('Lower energy at this time');
      }

      String dayLabel = 'Today';
      if (DateTime.now().difference(date).inDays == -1) {
        dayLabel = 'Tomorrow';
      } else if (date.weekday == 1) {
        dayLabel = 'Monday';
      } else if (date.weekday == 2) {
        dayLabel = 'Tuesday';
      } else if (date.weekday == 3) {
        dayLabel = 'Wednesday';
      } else if (date.weekday == 4) {
        dayLabel = 'Thursday';
      } else if (date.weekday == 5) {
        dayLabel = 'Friday';
      } else if (date.weekday == 6) {
        dayLabel = 'Saturday';
      } else if (date.weekday == 7) {
        dayLabel = 'Sunday';
      }

      final timeStr = _formatTime(hour);

      suggestions.add(
        EventSuggestion(
          suggestedTime: '$dayLabel at $timeStr',
          startTime: slotStart,
          endTime: slotEnd,
          reason: _generateReason(
            taskEnergyScore,
            constraintScore,
            preferenceScore,
            hour,
            userPreferences.energyProfile,
          ),
          considerations: considerations,
          score: overallScore,
          energyScore: taskEnergyScore,
          constraintScore: constraintScore,
          preferenceScore: preferenceScore,
        ),
      );
    }

    return suggestions;
  }

  double _calculateConstraintScore(List<ScheduleConflict> conflicts) {
    if (conflicts.isEmpty) return 1.0;

    int criticalCount = 0;
    int warningCount = 0;
    int infoCount = 0;

    for (final conflict in conflicts) {
      if (conflict.severity == Severity.critical) {
        criticalCount++;
      } else if (conflict.severity == Severity.warning) {
        warningCount++;
      } else {
        infoCount++;
      }
    }

    // Penalties for conflicts
    double score = 1.0;
    score -= (criticalCount * 0.3); // Critical heavily penalized
    score -= (warningCount * 0.15);
    score -= (infoCount * 0.05);

    return score.clamp(0.0, 1.0);
  }

  double _calculatePreferenceScore(Event event, UserPreferences preferences) {
    var score = 1.0;

    // Bonus for matching preferred task times by category when available.
    final hour = event.startTime.hour;
    final preferredHour = preferences.preferredTaskTimes[event.category.name];
    if (preferredHour != null) {
      final distance = (hour - preferredHour).abs();
      if (distance <= 1) {
        score += 0.1;
      } else if (distance <= 2) {
        score += 0.05;
      }
    } else if (hour >= preferences.preferredTaskStartHour &&
        hour < preferences.preferredTaskEndHour) {
      score += 0.1;
    }

    // Bonus for matching category preference
    if (preferences.planningStyle == 'time_blocking' && event.type == EventType.fixed) {
      score += 0.05;
    }

    return score.clamp(0.0, 1.0);
  }

  String _generateReason(
    double energyScore,
    double constraintScore,
    double preferenceScore,
    int hour,
    String profile,
  ) {
    final reasons = <String>[];

    if (energyScore > 0.8) {
      reasons.add('Peak energy time');
    } else if (energyScore > 0.6) {
      reasons.add('Good energy for this task');
    }

    if (constraintScore > 0.95) {
      reasons.add('No scheduling conflicts');
    } else if (constraintScore > 0.85) {
      reasons.add('Minimal conflicts');
    }

    if (preferenceScore > 1.0) {
      reasons.add('Matches your preferences');
    }

    if (reasons.isEmpty) {
      reasons.add('Available slot');
    }

    return reasons.join(', ');
  }

  String _formatTime(int hour) {
    if (hour < 12) {
      return '${hour}:00 AM';
    } else if (hour == 12) {
      return '12:00 PM';
    } else {
      return '${hour - 12}:00 PM';
    }
  }

  /// Auto-rebalance schedule by moving flexible events to better slots
  Future<Schedule> rebalanceSchedule(
    Schedule schedule,
    UserPreferences preferences,
    ConstraintProfile constraints,
  ) async {
    var rebalancedSchedule = schedule;
    final flexibleEventIds = schedule.events
        .where((e) => e.type == EventType.flexible && e.status == EventStatus.pending)
        .map((e) => e.id)
        .toList();

    for (final eventId in flexibleEventIds) {
      final event = rebalancedSchedule.events.where((e) => e.id == eventId).firstOrNull;
      if (event == null) continue;

      final intent = SchedulingIntent(
        originalMessage: 'Rebalance: ${event.title}',
        eventTitle: event.title,
        durationInMinutes: event.endTime.difference(event.startTime).inMinutes,
        category: event.category,
        eventType: event.type,
        estimatedEffort: event.effortLevel,
        confidence: 1.0,
        extractedKeywords: [],
      );

      // Get suggestions (excluding current time)
      final suggestions = suggestEventTimes(
        intent,
        rebalancedSchedule,
        preferences,
        constraints,
        daysAhead: 7,
      );

      if (suggestions.isNotEmpty && suggestions.first.score > 0.85) {
        // Move event to better slot if score is significantly better
        final currentScore = _calculateEventScore(event, rebalancedSchedule, preferences);
        if (suggestions.first.score > currentScore + 0.1) {
          final updatedEvent = event.copyWith(
            startTime: suggestions.first.startTime,
            endTime: suggestions.first.endTime,
            updatedAt: DateTime.now(),
          );
          rebalancedSchedule = rebalancedSchedule.updateEvent(updatedEvent);
        }
      }
    }

    return rebalancedSchedule;
  }

  double _calculateEventScore(Event event, Schedule schedule, UserPreferences preferences) {
    final completedToday = schedule.events.where((e) => e.status == EventStatus.completed).toList();

    final energyScore = EnergyScorer.scoreTaskForHour(
      event,
      event.startTime.hour,
      preferences.energyProfile,
      completedToday,
    );

    return energyScore;
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
