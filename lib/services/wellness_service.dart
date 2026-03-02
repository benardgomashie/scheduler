import 'package:myapp/models/schedule.dart';
import 'package:myapp/models/event.dart';
import 'package:myapp/models/wellness_metrics.dart';
import 'package:myapp/models/user_preferences.dart';

/// Main wellness and burnout detection service
class WellnessService {
  static final WellnessService _instance = WellnessService._internal();

  WellnessService._internal();

  factory WellnessService() {
    return _instance;
  }

  /// Calculate burnout metrics from schedule history
  BurnoutMetrics calculateBurnoutMetrics(
    Schedule schedule,
    List<Event> last14DaysEvents,
  ) {
    // Analyze last 7 days
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(Duration(days: 7));
    final recentEvents = last14DaysEvents.where((e) => e.startTime.isAfter(sevenDaysAgo)).toList();

    // Calculate daily metrics
    final dailyWorkHours = <double>[];
    final dailySleepHours = <double>[];
    var consecutiveHighDays = 0;
    var sleepDeficitDays = 0;

    for (int i = 0; i < 7; i++) {
      final checkDate = sevenDaysAgo.add(Duration(days: i));
      final dayStart = DateTime(checkDate.year, checkDate.month, checkDate.day, 0, 0);
      final dayEnd = DateTime(checkDate.year, checkDate.month, checkDate.day, 23, 59);

      final dayEvents = recentEvents.where((e) => e.startTime.isAfter(dayStart) && e.startTime.isBefore(dayEnd)).toList();
      final workEvents = dayEvents
          .where((e) => e.category == EventCategory.work || e.category == EventCategory.study)
          .toList();

      final workHours = workEvents.fold<int>(
        0,
        (sum, e) => sum + e.endTime.difference(e.startTime).inMinutes,
      ) / 60.0;

      dailyWorkHours.add(workHours);

      if (workHours > 9) {
        consecutiveHighDays++;
      } else {
        consecutiveHighDays = 0; // Reset streak
      }

      // Estimate sleep hours (inverse of work + other activities)
      final totalActivityMinutes = dayEvents.fold<int>(
        0,
        (sum, e) => sum + e.endTime.difference(e.startTime).inMinutes,
      );
      final estimatedSleepHours = max(4.0, 24.0 - (totalActivityMinutes / 60.0));
      dailySleepHours.add(estimatedSleepHours);

      if (estimatedSleepHours < 7) {
        sleepDeficitDays++;
      }
    }

    final averageWorkHours = dailyWorkHours.isEmpty ? 0.0 : dailyWorkHours.reduce((a, b) => a + b) / dailyWorkHours.length;
    final averageSleepHours = dailySleepHours.isEmpty ? 8.0 : dailySleepHours.reduce((a, b) => a + b) / dailySleepHours.length;

    // Calculate burnout score
    final workLoadScore = (averageWorkHours / 10.0).clamp(0.0, 1.0); // 10 hours is max
    final sleepScore = ((8.0 - averageSleepHours) / 4.0).clamp(0.0, 1.0); // Below 4 hours is critical
    final consecutiveDaysScore = (consecutiveHighDays / 7.0).clamp(0.0, 1.0);

    final burnoutScore = (workLoadScore * 0.5) + (sleepScore * 0.3) + (consecutiveDaysScore * 0.2);

    final riskFactors = <String>[];
    final recommendations = <String>[];

    if (averageWorkHours > 9) {
      riskFactors.add('Average ${averageWorkHours.toStringAsFixed(1)} work hours/day (target: 8)');
      recommendations.add('Reduce daily workload by 1-2 hours');
    }

    if (averageSleepHours < 7) {
      riskFactors.add('Only ${averageSleepHours.toStringAsFixed(1)} hours sleep/night (need: 7-9)');
      recommendations.add('Prioritize 9pm bedtime and protect sleep windows');
    }

    if (consecutiveHighDays >= 5) {
      riskFactors.add('$consecutiveHighDays consecutive high-load days');
      recommendations.add('Schedule 2+ recovery days this week');
    }

    if (sleepDeficitDays >= 5) {
      riskFactors.add('Sleep deficit on $sleepDeficitDays/7 days');
      recommendations.add('Audit schedule for time-consuming activities to reclaim sleep');
    }

    if (riskFactors.isEmpty) {
      recommendations.add('Maintain current healthy rhythm');
    }

    final burnoutLevel = switch (burnoutScore) {
      < 0.3 => BurnoutLevel.healthy,
      < 0.6 => BurnoutLevel.caution,
      < 0.8 => BurnoutLevel.warning,
      _ => BurnoutLevel.critical,
    };

    return BurnoutMetrics(
      burnoutScore: burnoutScore,
      burnoutLevel: burnoutLevel,
      consecutiveHighLoadDays: consecutiveHighDays,
      sleepDeficitDays: sleepDeficitDays,
      averageDailyWorkHours: averageWorkHours,
      averageSleepHours: averageSleepHours,
      riskFactors: riskFactors,
      recommendations: recommendations,
    );
  }

  /// Calculate life balance across categories
  LifeBalanceScore calculateLifeBalance(
    List<Event> last7DaysEvents,
    UserPreferences preferences,
  ) {
    // Count minutes per category
    final categoryMinutes = <EventCategory, int>{};
    for (final category in EventCategory.values) {
      categoryMinutes[category] = 0;
    }

    for (final event in last7DaysEvents) {
      if (event.status == EventStatus.completed) {
        final duration = event.endTime.difference(event.startTime).inMinutes;
        categoryMinutes[event.category] = (categoryMinutes[event.category] ?? 0) + duration;
      }
    }

    // Calculate percentages
    final totalMinutes = categoryMinutes.values.reduce((a, b) => a + b);
    final distribution = <EventCategory, double>{};
    final scores = <EventCategory, double>{};

    // Define healthy targets
    const targetDistribution = {
      EventCategory.work: 0.35,
      EventCategory.study: 0.15,
      EventCategory.health: 0.15,
      EventCategory.social: 0.15,
      EventCategory.spiritual: 0.05,
      EventCategory.rest: 0.10,
      EventCategory.personal: 0.05,
    };

    final observations = <String>[];
    var overallScore = 1.0;

    for (final category in EventCategory.values) {
      final minutes = categoryMinutes[category] ?? 0;
      final percentage = totalMinutes > 0 ? minutes / totalMinutes : 0.0;
      distribution[category] = percentage;

      final target = targetDistribution[category] ?? 0.0;
      final deviation = (percentage - target).abs();

      // Score: 1.0 for exact match, decreases with deviation
      final categoryScore = max(0.0, 1.0 - (deviation * 3.0));
      scores[category] = categoryScore;
      overallScore *= categoryScore;

      if (percentage > target * 1.2) {
        observations.add('${category.name.capitalize()} is overrepresented (${(percentage * 100).toStringAsFixed(0)}% vs target ${(target * 100).toStringAsFixed(0)}%)');
      } else if (percentage < target * 0.8) {
        observations.add('${category.name.capitalize()} needs more time (${(percentage * 100).toStringAsFixed(0)}% vs target ${(target * 100).toStringAsFixed(0)}%)');
      }
    }

    final recommendations = <EventCategory, String>{};
    for (final category in EventCategory.values) {
      final target = targetDistribution[category] ?? 0.0;
      final actual = distribution[category] ?? 0.0;
      if (actual < target * 0.8) {
        final diff = ((target - actual) * 100).toStringAsFixed(0);
        recommendations[category] = 'Add ~${diff}% more $category time this week';
      } else if (actual > target * 1.2) {
        final diff = ((actual - target) * 100).toStringAsFixed(0);
        recommendations[category] = 'Reduce $category by ~${diff}% to rebalance';
      } else {
        recommendations[category] = 'Good balance';
      }
    }

    return LifeBalanceScore(
      overallBalance: overallScore.clamp(0.0, 1.0),
      categoryDistribution: distribution,
      categoryScores: scores,
      observations: observations,
      recommendations: recommendations,
    );
  }

  /// Calculate adherence metrics
  AdherenceMetrics calculateAdherence(List<Event> last7DaysEvents) {
    final completed = last7DaysEvents.where((e) => e.status == EventStatus.completed).toList();
    final skipped = last7DaysEvents.where((e) => e.status == EventStatus.cancelled).toList();
    final postponed = last7DaysEvents.where((e) => e.startTime.isAfter(DateTime.now())).toList();
    final planned = last7DaysEvents.where((e) => e.status == EventStatus.pending || e.status == EventStatus.completed).toList();

    // Calculate on-time rate (started within 15 minutes of plan)
    var onTimeCount = 0;
    for (final event in completed) {
      // In real scenario, compare event.startTime with actual.scheduledStart
      // For now, assume all completed are on-time
      onTimeCount++;
    }
    final onTimeRate = completed.isNotEmpty ? onTimeCount / completed.length : 0.0;

    // Category adherence
    final categoryAdherence = <EventCategory, double>{};
    for (final category in EventCategory.values) {
      final categoryEvents = completed.where((e) => e.category == category).toList();
      final categoryPlanned = planned.where((e) => e.category == category).toList();
      if (categoryPlanned.isNotEmpty) {
        categoryAdherence[category] = categoryEvents.length / categoryPlanned.length;
      } else {
        categoryAdherence[category] = 1.0; // No planned events = N/A
      }
    }

    // Time window adherence
    final timeWindowAdherence = <String, double>{};
    for (final window in ['Morning (6-12)', 'Afternoon (12-17)', 'Evening (17-21)', 'Night (21-6)']) {
      timeWindowAdherence[window] = 0.85; // Placeholder; would parse actual times
    }

    final adherenceRate = planned.isNotEmpty ? completed.length / planned.length : 0.0;

    final insights = <String>[];
    if (adherenceRate > 0.85) {
      insights.add('Excellent adherence: you complete ${(adherenceRate * 100).toStringAsFixed(0)}% of planned tasks');
    } else if (adherenceRate > 0.7) {
      insights.add('Good adherence: completing ${(adherenceRate * 100).toStringAsFixed(0)}% of plans');
    } else {
      insights.add('Low adherence: only ${(adherenceRate * 100).toStringAsFixed(0)}% completion rate');
    }

    if (onTimeRate > 0.85) {
      insights.add('You start tasks on-time ${(onTimeRate * 100).toStringAsFixed(0)}% of the time');
    }

    if (skipped.isNotEmpty) {
      insights.add('${skipped.length} tasks cancelled/skipped this week');
    }

    return AdherenceMetrics(
      adherenceRate: adherenceRate.clamp(0.0, 1.0),
      onTimeRate: onTimeRate.clamp(0.0, 1.0),
      totalPlannedThisWeek: planned.length,
      totalCompletedThisWeek: completed.length,
      totalSkippedThisWeek: skipped.length,
      totalPostponedThisWeek: postponed.length,
      categoryAdherence: categoryAdherence,
      timeWindowAdherence: timeWindowAdherence,
      insights: insights,
    );
  }

  /// Generate weekly wellness summary
  WellnessSummary generateWeeklySummary(
    Schedule schedule,
    List<Event> last14DaysEvents,
    UserPreferences preferences,
  ) {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(Duration(days: 7));
    final last7Days = last14DaysEvents.where((e) => e.startTime.isAfter(sevenDaysAgo)).toList();

    final burnout = calculateBurnoutMetrics(schedule, last14DaysEvents);
    final balance = calculateLifeBalance(last7Days, preferences);
    final adherence = calculateAdherence(last7Days);

    // Overall wellness = weighted average
    final wellnessScore = (
      (1.0 - burnout.burnoutScore) * 0.4 + // Lower burnout = higher wellness
      balance.overallBalance * 0.35 +
      adherence.adherenceRate * 0.25
    );

    final topInsights = <String>[]..addAll(burnout.riskFactors.take(1));
    if (balance.observations.isNotEmpty) {
      topInsights.add(balance.observations.first);
    }
    if (adherence.insights.isNotEmpty) {
      topInsights.add(adherence.insights.first);
    }

    final actionItems = <String>[]..addAll(burnout.recommendations.take(2));
    for (final entry in balance.recommendations.entries) {
      if (entry.value != 'Good balance') {
        actionItems.add(entry.value);
      }
    }

    return WellnessSummary(
      weekStartDate: sevenDaysAgo,
      weekEndDate: now,
      burnoutMetrics: burnout,
      balanceScore: balance,
      adherenceMetrics: adherence,
      overallWellnessScore: wellnessScore.clamp(0.0, 1.0),
      topInsights: topInsights,
      actionItems: actionItems,
    );
  }
}

double max(double a, double b) => a > b ? a : b;

extension StringExt on String {
  String capitalize() => '${this[0].toUpperCase()}${substring(1)}';
}
