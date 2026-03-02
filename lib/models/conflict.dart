import 'package:flutter/material.dart' as material;
import 'package:myapp/models/event.dart';

enum ConflictType {
  timeOverlap,              // Two events overlap in time
  insufficientBreak,        // Less than minimum break between tasks
  sleepInterruption,        // Event during sleep window
  mealInterruption,         // Event during meal window
  travelBufferViolation,    // Travel time not accounted for
  maxFocusExceeded,         // Exceeded max consecutive focus time
  sleepDeficit,             // Not enough sleep hours
  overallWorkload,          // Too many events for the day
}

class ScheduleConflict {
  final ConflictType type;
  final String title;
  final String description;
  final Severity severity;
  final List<Event> affectedEvents;
  final DateTime detectedAt;
  final String? suggestedResolution;

  ScheduleConflict({
    required this.type,
    required this.title,
    required this.description,
    required this.severity,
    required this.affectedEvents,
    required this.detectedAt,
    this.suggestedResolution,
  });

  @override
  String toString() => '$title - $description';
}

enum Severity {
  info,      // Just a note
  warning,   // Should fix
  critical;  // Must fix

  material.Color toColor() {
    switch (this) {
      case Severity.info:
        return material.Colors.blue;
      case Severity.warning:
        return material.Colors.orange;
      case Severity.critical:
        return material.Colors.red;
    }
  }
}

extension SeverityColor on Severity {
  material.Color toFlutterColor() {
    switch (this) {
      case Severity.info:
        return material.Colors.blue;
      case Severity.warning:
        return material.Colors.orange;
      case Severity.critical:
        return material.Colors.red;
    }
  }
}

class ConflictResolution {
  final String id;
  final ScheduleConflict conflict;
  final String action;
  final List<EventChange> proposedChanges;
  final DateTime createdAt;
  bool isApplied;

  ConflictResolution({
    required this.id,
    required this.conflict,
    required this.action,
    required this.proposedChanges,
    required this.createdAt,
    this.isApplied = false,
  });
}

class EventChange {
  final Event originalEvent;
  final Event proposedEvent;
  final String reason;

  EventChange({
    required this.originalEvent,
    required this.proposedEvent,
    required this.reason,
  });
}
