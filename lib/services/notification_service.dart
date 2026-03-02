import 'package:scheduler/models/integration_models.dart';
import 'package:scheduler/models/event.dart';

/// Manages notifications and reminders
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  final Map<String, EventReminder> _reminders = {};
  NotificationSettings? _settings;
  final List<String> _sentNotifications = [];

  NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  /// Initialize notification settings
  void initializeSettings(NotificationSettings settings) {
    _settings = settings;
  }

  /// Schedule reminder for an event
  EventReminder scheduleReminder(Event event, int minutesBefore) {
    final reminderId = '${event.id}_${DateTime.now().millisecondsSinceEpoch}';
    final reminderTime = event.startTime.subtract(Duration(minutes: minutesBefore));

    final reminder = EventReminder(
      id: reminderId,
      eventId: event.id,
      eventTime: event.startTime,
      reminderTime: reminderTime,
      minutesBefore: minutesBefore,
      sent: false,
    );

    _reminders[reminderId] = reminder;
    return reminder;
  }

  /// Get all pending reminders
  List<EventReminder> getPendingReminders() {
    return _reminders.values
        .where((r) => r.isDue && !r.sent)
        .toList();
  }

  /// Process and send pending reminders
  Future<List<String>> processPendingReminders() async {
    final pending = getPendingReminders();
    final sent = <String>[];

    for (final reminder in pending) {
      try {
        if (_shouldSendNotification(reminder)) {
          await _sendReminder(reminder);
          _reminders[reminder.id] = reminder.copyWith(
            sent: true,
            sentAt: DateTime.now(),
          );
          sent.add(reminder.id);
          _sentNotifications.add(reminder.id);
        }
      } catch (e) {
        print('Failed to send reminder: $e');
      }
    }

    return sent;
  }

  /// Get notification settings
  NotificationSettings? getSettings() {
    return _settings;
  }

  /// Update notification settings
  void updateSettings(NotificationSettings settings) {
    _settings = settings;
  }

  /// Check if notifications are muted
  bool isNotificationsMuted() {
    if (_settings == null) return false;
    if (!_settings!.enableNotifications) return true;

    // Check quiet hours
    if (_settings!.isInQuietHour()) {
      return true;
    }

    // Check if weekend muting is enabled
    if (_settings!.muteWeekends) {
      final now = DateTime.now();
      if (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday) {
        return true;
      }
    }

    return false;
  }

  /// Get notification history
  List<String> getNotificationHistory({int limit = 50}) {
    return _sentNotifications.reversed.take(limit).toList();
  }

  /// Clear old reminders (older than 7 days)
  void clearOldReminders() {
    final sevenDaysAgo = DateTime.now().subtract(Duration(days: 7));
    _reminders.removeWhere((_, reminder) => reminder.sentAt != null && reminder.sentAt!.isBefore(sevenDaysAgo));
  }

  /// Cancel a scheduled reminder
  void cancelReminder(String reminderId) {
    _reminders.remove(reminderId);
  }

  /// Cancel all reminders for an event
  void cancelEventReminders(String eventId) {
    _reminders.removeWhere((_, r) => r.eventId == eventId);
  }

  // Private methods

  bool _shouldSendNotification(EventReminder reminder) {
    if (isNotificationsMuted()) {
      return false;
    }

    if (_settings == null || !_settings!.enableNotifications) {
      return false;
    }

    return !reminder.sent;
  }

  Future<void> _sendReminder(EventReminder reminder) async {
    if (_settings == null) return;

    final notification = {
      'title': 'Reminder',
      'body': 'Event in ${reminder.minutesBefore} minutes',
      'timestamp': DateTime.now(),
      'channel': _settings!.channel.name,
    };

    // In production, would integrate with actual notification service
    // Could use flutter_local_notifications, Firebase Cloud Messaging, etc.
    await Future.delayed(Duration(milliseconds: 100));
  }
}

extension EventReminderCopy on EventReminder {
  EventReminder copyWith({
    String? id,
    String? eventId,
    DateTime? eventTime,
    DateTime? reminderTime,
    int? minutesBefore,
    bool? sent,
    DateTime? sentAt,
    String? notificationId,
  }) {
    return EventReminder(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      eventTime: eventTime ?? this.eventTime,
      reminderTime: reminderTime ?? this.reminderTime,
      minutesBefore: minutesBefore ?? this.minutesBefore,
      sent: sent ?? this.sent,
      sentAt: sentAt ?? this.sentAt,
      notificationId: notificationId ?? this.notificationId,
    );
  }
}
