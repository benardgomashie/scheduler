import 'package:myapp/models/event.dart';
import 'package:myapp/models/wellness_metrics.dart';

/// Tracks actual event completion vs planned schedules and learns patterns
class AdherenceTrackerService {
  static final AdherenceTrackerService _instance = AdherenceTrackerService._internal();

  final Map<String, EventTrackingRecord> _eventRecords = {};

  AdherenceTrackerService._internal();

  factory AdherenceTrackerService() {
    return _instance;
  }

  /// Record when an event was actually completed
  void recordEventCompletion(
    Event event, {
    required DateTime actualStartTime,
    required DateTime actualEndTime,
    required EventStatus finalStatus,
    String? notes,
  }) {
    final record = EventTrackingRecord(
      eventId: event.id,
      eventTitle: event.title,
      category: event.category,
      plannedStartTime: event.startTime,
      actualStartTime: actualStartTime,
      plannedEndTime: event.endTime,
      actualEndTime: actualEndTime,
      status: finalStatus,
      recordedAt: DateTime.now(),
      notes: notes,
      delayMinutes: actualStartTime.difference(event.startTime).inMinutes,
      durationVarianceMinutes: actualEndTime.difference(actualStartTime).inMinutes - event.endTime.difference(event.startTime).inMinutes,
    );

    _eventRecords[event.id] = record;
  }

  /// Get timing variance patterns
  TimingPattern getTimingPattern(EventCategory category, int? estimatedHourOfDay) {
    final records = _eventRecords.values
        .where((r) => r.category == category && r.status == EventStatus.completed)
        .toList();

    if (records.isEmpty) {
      return TimingPattern(
        category: category.toString(),
        hourOfDay: estimatedHourOfDay,
        averageDelayMinutes: 0,
        delayStdDev: 0,
        onTimeRate: 1.0,
        averageDurationVariance: 0,
        sampleSize: 0,
        recommendation: 'Insufficient data',
      );
    }

    // Calculate statistics
    final delayTimes = records.map((r) => r.delayMinutes).toList();
    final avgDelay = delayTimes.reduce((a, b) => a + b) / delayTimes.length;
    final variance = delayTimes
        .map((d) => (d - avgDelay) * (d - avgDelay))
        .reduce((a, b) => a + b) /
        delayTimes.length;
    final stdDev = stdDeviation(variance);

    final onTime = records.where((r) => r.delayMinutes.abs() <= 15).length;
    final onTimeRate = onTime / records.length;

    final durationVariances = records.map((r) => r.durationVarianceMinutes).toList();
    final avgDurationVariance = durationVariances.isEmpty ? 0 : durationVariances.reduce((a, b) => a + b) / durationVariances.length;

    // Generate recommendation
    var recommendation = '';
    if (onTimeRate < 0.7) {
      recommendation = 'Tasks usually start ${avgDelay.toStringAsFixed(0)} min late - consider blocking 15 min buffer';
    } else if (avgDurationVariance > 15) {
      recommendation = 'Tasks usually run ${avgDurationVariance.toStringAsFixed(0)} min over - adjust duration estimates';
    } else if (avgDurationVariance < -15) {
      recommendation = 'Tasks usually finish ${(-avgDurationVariance).toStringAsFixed(0)} min early - you have buffer capacity';
    } else {
      recommendation = 'On-track: ${(onTimeRate * 100).toStringAsFixed(0)}% on-time rate';
    }

    return TimingPattern(
      category: category.toString(),
      hourOfDay: estimatedHourOfDay,
      averageDelayMinutes: avgDelay.toInt(),
      delayStdDev: stdDev.toInt(),
      onTimeRate: onTimeRate,
      averageDurationVariance: avgDurationVariance.toInt(),
      sampleSize: records.length,
      recommendation: recommendation,
    );
  }

  /// Identify optimal times for task types
  List<HourlyCompletionRate> getIdealTaskTimes(EventCategory category) {
    final records = _eventRecords.values.where((r) => r.category == category).toList();

    if (records.isEmpty) return [];

    // Group by hour of day
    final byHour = <int, List<EventTrackingRecord>>{};
    for (final record in records) {
      final hour = record.plannedStartTime.hour;
      byHour.putIfAbsent(hour, () => []).add(record);
    }

    // Calculate completion rate per hour
    final rates = <HourlyCompletionRate>[];
    for (final entry in byHour.entries) {
      final completed = entry.value.where((r) => r.status == EventStatus.completed).length;
      final rate = completed / entry.value.length;
      final avgQuality = entry.value
          .whereType<EventTrackingRecord>()
          .fold<int>(0, (sum, r) => sum + (r.delayMinutes.abs() <= 15 ? 1 : 0)) /
          entry.value.length;

      rates.add(HourlyCompletionRate(
        hour: entry.key,
        completionRate: rate,
        qualityScore: avgQuality,
        sampleSize: entry.value.length,
      ));
    }

    rates.sort((a, b) => (b.completionRate * b.qualityScore).compareTo(a.completionRate * a.qualityScore));
    return rates;
  }

  /// Get learning adjustments based on patterns
  List<LearningAdjustment> generateLearningAdjustments() {
    final adjustments = <LearningAdjustment>[];

    // Analyze per category
    for (final category in [
      EventCategory.work,
      EventCategory.study,
      EventCategory.health,
      EventCategory.social,
      EventCategory.spiritual,
      EventCategory.rest,
      EventCategory.personal,
    ]) {
      final pattern = getTimingPattern(category, null);

      if (pattern.sampleSize >= 5) {
        // Sufficient data
        if (pattern.onTimeRate > 0.85) {
          adjustments.add(LearningAdjustment(
            categoryOrTimeWindow: category.toString(),
            currentPattern: '${category.name} tasks: ${(pattern.onTimeRate * 100).toStringAsFixed(0)}% on-time',
            recommendation: 'Keep current timing strategy - ${category.name} works well in your schedule',
            confidenceScore: min(1.0, pattern.sampleSize / 20.0),
            dataPointsUsed: pattern.sampleSize,
          ));
        } else if (pattern.delayStdDev > 30) {
          adjustments.add(LearningAdjustment(
            categoryOrTimeWindow: category.toString(),
            currentPattern: '${category.name}: Inconsistent timing (±${pattern.delayStdDev} min)',
            recommendation: 'Add structure: time-box ${category.name} or move to more consistent time window',
            confidenceScore: min(1.0, pattern.sampleSize / 20.0),
            dataPointsUsed: pattern.sampleSize,
          ));
        }
      }
    }

    return adjustments;
  }

  /// Predict duration for similar tasks
  int predictDuration(Event similarEvent, EventCategory category) {
    final records = _eventRecords.values
        .where((r) => r.category == category && r.status == EventStatus.completed)
        .toList();

    if (records.isEmpty) {
      // Fallback to default estimates
      return _defaultDuration(category);
    }

    final durations = records.map((r) => r.actualEndTime.difference(r.actualStartTime).inMinutes).toList();
    final median = _calculateMedian(durations);

    return median;
  }

  int _defaultDuration(EventCategory category) {
    return switch (category) {
      EventCategory.work => 60,
      EventCategory.study => 90,
      EventCategory.health => 60,
      EventCategory.social => 60,
      EventCategory.spiritual => 30,
      EventCategory.rest => 45,
      EventCategory.personal => 30,
    };
  }

  int _calculateMedian(List<int> values) {
    values.sort();
    if (values.isEmpty) return 60;
    if (values.length.isOdd) {
      return values[values.length ~/ 2];
    }
    return ((values[values.length ~/ 2 - 1] + values[values.length ~/ 2]) / 2).toInt();
  }

  double stdDeviation(double variance) => variance > 0 ? variance.sqrt() : 0;
}

double min(double a, double b) => a < b ? a : b;

extension SqrtExt on double {
  double sqrt() {
    if (this < 0) return 0;
    var x = this;
    var y = (x + 1) / 2;
    while (y < x) {
      x = y;
      y = (x + this / x) / 2;
    }
    return x;
  }
}

/// Record of an event's planned vs actual performance
class EventTrackingRecord {
  final String eventId;
  final String eventTitle;
  final EventCategory category;
  final DateTime plannedStartTime;
  final DateTime actualStartTime;
  final DateTime plannedEndTime;
  final DateTime actualEndTime;
  final EventStatus status;
  final DateTime recordedAt;
  final String? notes;
  final int delayMinutes; // Negative = early, positive = late
  final int durationVarianceMinutes; // Negative = finished early, positive = ran over

  EventTrackingRecord({
    required this.eventId,
    required this.eventTitle,
    required this.category,
    required this.plannedStartTime,
    required this.actualStartTime,
    required this.plannedEndTime,
    required this.actualEndTime,
    required this.status,
    required this.recordedAt,
    this.notes,
    required this.delayMinutes,
    required this.durationVarianceMinutes,
  });

  bool get wasOnTime => delayMinutes.abs() <= 15;
  bool get finishedOnTime => durationVarianceMinutes.abs() <= 15;
}

/// Timing pattern insights for a category
class TimingPattern {
  final String category;
  final int? hourOfDay;
  final int averageDelayMinutes;
  final int delayStdDev;
  final double onTimeRate;
  final int averageDurationVariance;
  final int sampleSize;
  final String recommendation;

  TimingPattern({
    required this.category,
    required this.hourOfDay,
    required this.averageDelayMinutes,
    required this.delayStdDev,
    required this.onTimeRate,
    required this.averageDurationVariance,
    required this.sampleSize,
    required this.recommendation,
  });
}

/// Completion rate by hour of day
class HourlyCompletionRate {
  final int hour;
  final double completionRate; // 0.0 to 1.0
  final double qualityScore; // 0.0 to 1.0 (on-time quality)
  final int sampleSize;

  HourlyCompletionRate({
    required this.hour,
    required this.completionRate,
    required this.qualityScore,
    required this.sampleSize,
  });

  String get timeLabel {
    if (hour < 12) return '${hour}AM';
    if (hour == 12) return '12PM';
    return '${hour - 12}PM';
  }

  double get combinedScore => (completionRate * 0.6) + (qualityScore * 0.4);
}
