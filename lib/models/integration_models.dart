/// Models for integrations and calendar sync
import 'package:scheduler/models/event.dart';

/// Represents a synced calendar integration
class CalendarIntegration {
  final String id;
  final String userId;
  final String platform; // 'google', 'outlook', 'ical'
  final String name; // "My Google Calendar", "Work Outlook", etc.
  final String email;
  final bool isActive;
  final DateTime connectedAt;
  final DateTime? lastSyncedAt;
  final String? accessToken;
  final String? refreshToken;
  final List<String> syncedCalendarIds; // Remote calendar IDs
  final bool bidirectional; // Two-way sync enabled
  final SyncDirection syncDirection; // Which way does data flow

  CalendarIntegration({
    required this.id,
    required this.userId,
    required this.platform,
    required this.name,
    required this.email,
    required this.isActive,
    required this.connectedAt,
    this.lastSyncedAt,
    this.accessToken,
    this.refreshToken,
    required this.syncedCalendarIds,
    required this.bidirectional,
    required this.syncDirection,
  });

  bool get isExpired => accessToken == null || refreshToken == null;
  bool get needsRefresh => lastSyncedAt == null || 
      DateTime.now().difference(lastSyncedAt!).inMinutes > 60;

  CalendarIntegration copyWith({
    String? id,
    String? userId,
    String? platform,
    String? name,
    String? email,
    bool? isActive,
    DateTime? connectedAt,
    DateTime? lastSyncedAt,
    String? accessToken,
    String? refreshToken,
    List<String>? syncedCalendarIds,
    bool? bidirectional,
    SyncDirection? syncDirection,
  }) {
    return CalendarIntegration(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      platform: platform ?? this.platform,
      name: name ?? this.name,
      email: email ?? this.email,
      isActive: isActive ?? this.isActive,
      connectedAt: connectedAt ?? this.connectedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      syncedCalendarIds: syncedCalendarIds ?? this.syncedCalendarIds,
      bidirectional: bidirectional ?? this.bidirectional,
      syncDirection: syncDirection ?? this.syncDirection,
    );
  }
}

enum SyncDirection {
  toScheduler, // External → Scheduler only
  toExternal, // Scheduler → External only
  bidirectional, // Both ways
}

/// Represents a sync job
class SyncJob {
  final String id;
  final String integrationId;
  final DateTime startedAt;
  final DateTime? completedAt;
  final SyncStatus status;
  final int eventsImported;
  final int eventsExported;
  final List<String> errors;
  final String? errorMessage;

  SyncJob({
    required this.id,
    required this.integrationId,
    required this.startedAt,
    this.completedAt,
    required this.status,
    required this.eventsImported,
    required this.eventsExported,
    required this.errors,
    this.errorMessage,
  });

  bool get isComplete => status == SyncStatus.completed || status == SyncStatus.failed;
  Duration get duration => completedAt != null ? completedAt!.difference(startedAt) : Duration.zero;
}

enum SyncStatus {
  pending,
  inProgress,
  completed,
  failed,
}

/// Notification/reminder settings
class NotificationSettings {
  final String id;
  final String userId;
  final bool enableNotifications;
  final int minutesBefore; // When to remind (5, 10, 15, 30, 60)
  final NotificationChannel channel; // 'push', 'email', 'both'
  final bool soundEnabled;
  final bool vibrationEnabled;
  final List<int> quietHours; // Hour range when notifications are silent (e.g., [22, 8])
  final bool muteWeekends;

  NotificationSettings({
    required this.id,
    required this.userId,
    required this.enableNotifications,
    required this.minutesBefore,
    required this.channel,
    required this.soundEnabled,
    required this.vibrationEnabled,
    required this.quietHours,
    required this.muteWeekends,
  });

  bool isInQuietHour() {
    if (quietHours.length < 2) return false;
    final now = DateTime.now();
    final start = quietHours[0];
    final end = quietHours[1];
    
    if (start < end) {
      return now.hour >= start && now.hour < end;
    } else {
      return now.hour >= start || now.hour < end;
    }
  }
}

enum NotificationChannel {
  push, // In-app/device notification
  email,
  both,
}

/// Reminder for an event
class EventReminder {
  final String id;
  final String eventId;
  final DateTime eventTime;
  final DateTime reminderTime;
  final int minutesBefore;
  final bool sent;
  final DateTime? sentAt;
  final String? notificationId;

  EventReminder({
    required this.id,
    required this.eventId,
    required this.eventTime,
    required this.reminderTime,
    required this.minutesBefore,
    required this.sent,
    this.sentAt,
    this.notificationId,
  });

  bool get isDue => DateTime.now().isAfter(reminderTime) && !sent;
  bool get isOverdue => DateTime.now().difference(reminderTime).inMinutes > 5;
}

/// Export format configuration
class ExportConfig {
  final String format; // 'ical', 'csv', 'json'
  final bool includeConflicts;
  final bool includeWellnessMetrics;
  final bool includeNotes;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<EventCategory> categories; // Empty = all

  ExportConfig({
    required this.format,
    required this.includeConflicts,
    required this.includeWellnessMetrics,
    required this.includeNotes,
    this.startDate,
    this.endDate,
    required this.categories,
  });
}

/// Share settings for schedules
class ScheduleShare {
  final String id;
  final String scheduleId;
  final String sharedBy; // User ID
  final String sharedWith; // Email or user ID
  final SharePermission permission;
  final bool canEdit;
  final bool canShare;
  final DateTime sharedAt;
  final DateTime? expiresAt;
  final String? shareCode; // Public link code

  ScheduleShare({
    required this.id,
    required this.scheduleId,
    required this.sharedBy,
    required this.sharedWith,
    required this.permission,
    required this.canEdit,
    required this.canShare,
    required this.sharedAt,
    this.expiresAt,
    this.shareCode,
  });

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get isActive => !isExpired;

  String get permissionLabel => switch (permission) {
    SharePermission.view => 'View only',
    SharePermission.comment => 'Can comment',
    SharePermission.edit => 'Can edit',
  };
}

enum SharePermission {
  view,
  comment,
  edit,
}

/// API connection status
class IntegrationStatus {
  final String integrationId;
  final bool isConnected;
  final DateTime? lastChecked;
  final String? statusMessage;
  final bool needsAuth;
  final DateTime? tokenExpiresAt;

  IntegrationStatus({
    required this.integrationId,
    required this.isConnected,
    this.lastChecked,
    this.statusMessage,
    required this.needsAuth,
    this.tokenExpiresAt,
  });

  bool get authExpiringSoon => tokenExpiresAt != null &&
      DateTime.now().difference(tokenExpiresAt!).inDays < 7;
}
