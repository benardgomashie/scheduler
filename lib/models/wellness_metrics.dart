import 'package:myapp/models/event.dart';

/// Tracks burnout risk and recovery status
class BurnoutMetrics {
  final double burnoutScore; // 0.0 (fresh) to 1.0 (critical)
  final BurnoutLevel burnoutLevel;
  final int consecutiveHighLoadDays; // Days with >9 hours work
  final int sleepDeficitDays; // Days with <7 hours available sleep
  final double averageDailyWorkHours; // Last 7 days
  final double averageSleepHours; // Last 7 days
  final List<String> riskFactors; // Warnings: "5+ consecutive heavy days", etc.
  final List<String> recommendations; // Action items: "Plan 2 rest days this week"

  BurnoutMetrics({
    required this.burnoutScore,
    required this.burnoutLevel,
    required this.consecutiveHighLoadDays,
    required this.sleepDeficitDays,
    required this.averageDailyWorkHours,
    required this.averageSleepHours,
    required this.riskFactors,
    required this.recommendations,
  });

  bool get isCritical => burnoutLevel == BurnoutLevel.critical;
  bool get isWarning => burnoutLevel == BurnoutLevel.warning;
  bool get isHealthy => burnoutLevel == BurnoutLevel.healthy;
}

enum BurnoutLevel {
  healthy, // Score 0.0-0.3
  caution, // Score 0.3-0.6
  warning, // Score 0.6-0.8
  critical, // Score 0.8-1.0
}

/// Tracks how well user category balance is maintained
class LifeBalanceScore {
  final double overallBalance; // 0.0 (imbalanced) to 1.0 (balanced)
  final Map<EventCategory, double> categoryDistribution; // % time per category
  final Map<EventCategory, double> categoryScores; // Individual category health scores
  final List<String> observations; // "Work is 65% of schedule (target 50%)"
  final Map<EventCategory, String> recommendations; // Per-category suggestions

  LifeBalanceScore({
    required this.overallBalance,
    required this.categoryDistribution,
    required this.categoryScores,
    required this.observations,
    required this.recommendations,
  });

  String get balanceLevel {
    if (overallBalance > 0.85) return 'Excellent';
    if (overallBalance > 0.70) return 'Good';
    if (overallBalance > 0.50) return 'Fair';
    return 'Needs Work';
  }
}

/// Tracks actual vs planned adherence
class AdherenceMetrics {
  final double adherenceRate; // % of planned events completed on time
  final double onTimeRate; // % of completed events started within 15 min of planned
  final int totalPlannedThisWeek;
  final int totalCompletedThisWeek;
  final int totalSkippedThisWeek;
  final int totalPostponedThisWeek;
  final Map<EventCategory, double> categoryAdherence; // By category
  final Map<String, double> timeWindowAdherence; // By time of day
  final List<String> insights; // "You complete morning tasks 92% on-time"

  AdherenceMetrics({
    required this.adherenceRate,
    required this.onTimeRate,
    required this.totalPlannedThisWeek,
    required this.totalCompletedThisWeek,
    required this.totalSkippedThisWeek,
    required this.totalPostponedThisWeek,
    required this.categoryAdherence,
    required this.timeWindowAdherence,
    required this.insights,
  });

  String get quality {
    if (adherenceRate > 0.85) return 'Excellent';
    if (adherenceRate > 0.70) return 'Good';
    if (adherenceRate > 0.50) return 'Fair';
    return 'Low';
  }
}

/// Weekly wellness summary combining all metrics
class WellnessSummary {
  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final BurnoutMetrics burnoutMetrics;
  final LifeBalanceScore balanceScore;
  final AdherenceMetrics adherenceMetrics;
  final double overallWellnessScore; // 0.0 to 1.0
  final List<String> topInsights;
  final List<String> actionItems;

  WellnessSummary({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.burnoutMetrics,
    required this.balanceScore,
    required this.adherenceMetrics,
    required this.overallWellnessScore,
    required this.topInsights,
    required this.actionItems,
  });

  @override
  String toString() => 'WellnessSummary(score: ${(overallWellnessScore * 100).toStringAsFixed(0)}%, burnout: ${burnoutMetrics.burnoutLevel})';
}

/// Daily wellness check-in
class DailyWellnessCheckIn {
  final DateTime date;
  final int energyLevel; // 1-10 scale
  final int moodLevel; // 1-10 scale
  final int stressLevel; // 1-10 scale
  final String? notes; // User notes
  final int sleepQuality; // 1-10
  final bool completedPlannedTasks; // Rough completion rate

  DailyWellnessCheckIn({
    required this.date,
    required this.energyLevel,
    required this.moodLevel,
    required this.stressLevel,
    this.notes,
    required this.sleepQuality,
    required this.completedPlannedTasks,
  });

  double get overallWellness => (energyLevel + moodLevel + (10 - stressLevel) + sleepQuality) / 4.0 / 10.0;
}

/// Comparative analysis for insights
class LearningAdjustment {
  final String categoryOrTimeWindow;
  final String currentPattern; // "Morning tasks complete 92% on-time"
  final String recommendation; // "Shift heavy work to morning slots"
  final double confidenceScore; // Based on sample size
  final int dataPointsUsed;

  LearningAdjustment({
    required this.categoryOrTimeWindow,
    required this.currentPattern,
    required this.recommendation,
    required this.confidenceScore,
    required this.dataPointsUsed,
  });
}
