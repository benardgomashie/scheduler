import 'package:myapp/models/event.dart';

/// Evaluates energy levels and optimal task placement based on user rhythm
class EnergyScorer {
  /// Get energy score for a specific hour (0.0 = low, 1.0 = peak)
  /// Based on user's energy profile and natural circadian rhythm
  static double getEnergyAtHour(
    int hour,
    String profile,
    List<Event> completedEvents,
  ) {
    double baseScore = _getCircadianEnergyScore(hour, profile);
    double fatigueAdjustment = _getFatigueAdjustment(hour, completedEvents);
    double preferenceBoost = _getPreferenceBoost(hour, profile);

    // Combine scores: circadian (60%) + fatigue (25%) + preference (15%)
    final combinedScore = (baseScore * 0.6) + (fatigueAdjustment * 0.25) + (preferenceBoost * 0.15);

    return combinedScore.clamp(0.0, 1.0);
  }

  /// Base circadian rhythm pattern (peak mid-morning and early evening)
  static double _getCircadianEnergyScore(int hour, String profile) {
    switch (profile) {
      case 'early_bird':
        if (hour >= 5 && hour < 8) return 0.95; // Peak morning
        if (hour >= 8 && hour < 12) return 0.85;
        if (hour >= 12 && hour < 15) return 0.6;
        if (hour >= 15 && hour < 18) return 0.7;
        if (hour >= 18 && hour < 21) return 0.65;
        return 0.4;

      case 'morning_person':
        if (hour >= 6 && hour < 9) return 0.95; // Peak morning
        if (hour >= 9 && hour < 13) return 0.85;
        if (hour >= 13 && hour < 15) return 0.65;
        if (hour >= 15 && hour < 17) return 0.75;
        if (hour >= 17 && hour < 20) return 0.7;
        return 0.45;

      case 'consistent':
        if (hour >= 8 && hour < 11) return 0.9;
        if (hour >= 11 && hour < 13) return 0.85;
        if (hour >= 13 && hour < 15) return 0.65; // Post-lunch dip
        if (hour >= 15 && hour < 17) return 0.8;
        if (hour >= 17 && hour < 20) return 0.85;
        return 0.5;

      case 'night_owl':
        if (hour >= 9 && hour < 12) return 0.75;
        if (hour >= 12 && hour < 15) return 0.6;
        if (hour >= 15 && hour < 18) return 0.65;
        if (hour >= 18 && hour < 21) return 0.85;
        if (hour >= 21 && hour < 23) return 0.95; // Peak evening
        if (hour >= 23 || hour < 3) return 0.85;
        return 0.4;

      case 'nocturnal':
        if (hour >= 14 && hour < 16) return 0.65;
        if (hour >= 16 && hour < 19) return 0.7;
        if (hour >= 19 && hour < 22) return 0.85;
        if (hour >= 22 || hour < 2) return 0.95; // Peak night
        if (hour >= 2 && hour < 5) return 0.8;
        return 0.3;

      default:
        if (hour >= 8 && hour < 11) return 0.85;
        if (hour >= 11 && hour < 13) return 0.8;
        if (hour >= 13 && hour < 15) return 0.65;
        if (hour >= 15 && hour < 18) return 0.8;
        return 0.55;
    }
  }

  /// Adjust for fatigue buildup from completed tasks
  static double _getFatigueAdjustment(int currentHour, List<Event> completedEvents) {
    // Events completed in past 2 hours
    final recentLoad = completedEvents
        .where((e) {
          final hoursSince = DateTime.now().difference(e.endTime).inHours;
          return hoursSince >= 0 && hoursSince <= 2;
        })
        .fold<int>(0, (sum, e) => sum + (e.endTime.difference(e.startTime).inMinutes));

    // High recent load causes fatigue
    if (recentLoad > 120) return 0.6; // Heavy work, energy dips
    if (recentLoad > 60) return 0.75;
    return 0.9;
  }

  /// Boost score if hour matches user's preferred task times
  static double _getPreferenceBoost(int hour, String profile) {
    // This integrates with user's preferredTaskTimes if available
    // For now, basic pattern matching
    if (hour >= 6 && hour < 12) {
      // Morning generally good for deep work
      return 1.0;
    }
    if (hour >= 13 && hour < 14) {
      // Post-lunch slump
      return 0.7;
    }
    return 1.0;
  }

  /// Score task type for a specific hour
  /// Considers: focus level required (deep work needs peak energy)
  static double scoreTaskForHour(
    Event event,
    int hour,
    String profile,
    List<Event> completedEvents,
  ) {
    final energyAvailable = getEnergyAtHour(hour, profile, completedEvents);

    // Match effort level to energy availability
    double requiredEnergy;
    switch (event.effortLevel) {
      case EffortLevel.light:
        requiredEnergy = 0.3;
        break;
      case EffortLevel.medium:
        requiredEnergy = 0.6;
        break;
      case EffortLevel.heavy:
        requiredEnergy = 0.85;
        break;
    }

    if (energyAvailable >= requiredEnergy) {
      // Good match
      return energyAvailable;
    } else {
      // Energy too low for this task
      return energyAvailable * 0.5;
    }
  }

  /// Get daily energy distribution as hours ranked by energy level
  static Map<String, List<int>> getDailyEnergyDistribution(String profile) {
    final hours = List<int>.generate(24, (i) => i);
    final energyMap = <int, double>{};

    for (final hour in hours) {
      energyMap[hour] = _getCircadianEnergyScore(hour, profile);
    }

    // Sort by energy level
    final sorted = energyMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return {
      'peak': sorted.sublist(0, (sorted.length * 0.3).ceil()).map((e) => e.key).toList(),
      'normal': sorted
          .sublist((sorted.length * 0.3).ceil(), (sorted.length * 0.7).ceil())
          .map((e) => e.key)
          .toList(),
      'low': sorted.sublist((sorted.length * 0.7).ceil()).map((e) => e.key).toList(),
    };
  }

  /// Calculate fatigue score (0 = fresh, 1 = exhausted)
  static double calculateFatigueScore(
    List<Event> completedEvents,
    int totalWorkHoursToday,
  ) {
    // 8 hours is normal, >10 is exhausted
    if (totalWorkHoursToday > 10) return 1.0;
    if (totalWorkHoursToday > 8) return 0.7;
    if (totalWorkHoursToday > 6) return 0.4;
    return 0.0;
  }
}
