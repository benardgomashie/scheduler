import 'package:flutter/material.dart';
import 'package:scheduler/models/conflict.dart';
import 'package:scheduler/models/constraint_profile.dart';
import 'package:scheduler/models/event.dart';
import 'package:scheduler/models/schedule.dart';
import 'package:scheduler/models/user_preferences.dart';
import 'package:scheduler/models/wellness_metrics.dart';
import 'package:scheduler/models/integration_models.dart';
import 'package:scheduler/services/constraint_engine_service.dart';
import 'package:scheduler/services/firestore_service.dart';
import 'package:scheduler/services/wellness_service.dart';
import 'package:scheduler/services/adherence_tracker_service.dart';
import 'package:scheduler/services/scheduling_optimizer_service.dart';
import 'package:scheduler/services/calendar_sync_service.dart';
import 'package:scheduler/services/notification_service.dart';
import 'package:scheduler/services/export_share_service.dart';

class ScheduleProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final ConstraintEngineService _constraintEngine = ConstraintEngineService();
  final WellnessService _wellnessService = WellnessService();
  final AdherenceTrackerService _adherenceTracker = AdherenceTrackerService();
  final SchedulingOptimizerService _optimizer = SchedulingOptimizerService();
  final CalendarSyncService _syncService = CalendarSyncService();
  final NotificationService _notificationService = NotificationService();
  final ExportShareService _exportService = ExportShareService();

  Schedule? _currentSchedule;
  List<Schedule> _userSchedules = [];
  List<ScheduleConflict> _currentConflicts = [];
  WellnessSummary? _currentWellnessSummary;
  List<CalendarIntegration> _connectedCalendars = [];
  Map<String, dynamic> _notificationPreferences = {};
  bool _isLoading = false;
  String? _error;
  DateTime _selectedDate = DateTime.now();
  bool _isSyncing = false;

  Schedule? get currentSchedule => _currentSchedule;
  List<Schedule> get userSchedules => _userSchedules;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime get selectedDate => _selectedDate;
  List<ScheduleConflict> get currentConflicts => _currentConflicts;
  WellnessSummary? get currentWellnessSummary => _currentWellnessSummary;
  List<CalendarIntegration> get connectedCalendars => _connectedCalendars;
  Map<String, dynamic> get notificationPreferences => _notificationPreferences;
  bool get isSyncing => _isSyncing;

  UserPreferences get userPreferences =>
      _currentSchedule?.preferences ??
      UserPreferences(
        id: 'default-prefs',
        userId: _currentSchedule?.userId ?? 'demo-user',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  ConstraintProfile get constraintProfile =>
      _currentSchedule?.constraints ??
      ConstraintProfile(
        id: 'default-constraints',
        userId: _currentSchedule?.userId ?? 'demo-user',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  int get criticalConflictCount =>
      _currentConflicts.where((c) => c.severity == Severity.critical).length;

  int get warningConflictCount =>
      _currentConflicts.where((c) => c.severity == Severity.warning).length;

  List<Event> get eventsForSelectedDate {
    if (_currentSchedule == null) return [];
    return _currentSchedule!.getEventsForDate(_selectedDate);
  }

  Future<void> loadUserSchedules(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _userSchedules = await _firestoreService.getSchedulesForUser(userId);
      if (_userSchedules.isNotEmpty) {
        _currentSchedule = _userSchedules.first;
        _validateCurrentSchedule();
      } else {
        _currentConflicts = [];
      }
    } catch (e) {
      _error = 'Failed to load schedules: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createSchedule(Schedule schedule) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final id = await _firestoreService.createSchedule(schedule);
      _currentSchedule = schedule.copyWith(id: id);
      _userSchedules.add(_currentSchedule!);
      _validateCurrentSchedule();
      return id;
    } catch (e) {
      _error = 'Failed to create schedule: $e';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectSchedule(Schedule schedule) {
    _currentSchedule = schedule;
    _selectedDate = DateTime.now();
    _validateCurrentSchedule();
    notifyListeners();
  }

  Future<bool> deleteSchedule(String scheduleId) async {
    try {
      await _firestoreService.deleteSchedule(scheduleId);
      _userSchedules.removeWhere((s) => s.id == scheduleId);
      if (_currentSchedule?.id == scheduleId) {
        _currentSchedule = _userSchedules.isNotEmpty ? _userSchedules.first : null;
      }
      _validateCurrentSchedule();
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete schedule: $e';
      return false;
    }
  }

  Future<bool> addEvent(Event event) async {
    if (_currentSchedule == null) {
      _error = 'No schedule selected';
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final eventToPersist = event.copyWith(
        userId: _currentSchedule!.userId,
        updatedAt: DateTime.now(),
      );
      await _firestoreService.addEventToSchedule(_currentSchedule!.id, eventToPersist);
      _currentSchedule = _currentSchedule!.addEvent(eventToPersist);
      _validateCurrentSchedule();
      await _maybeAutoRebalance();
      return true;
    } catch (e) {
      _error = 'Failed to add event: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateEvent(Event event) async {
    if (_currentSchedule == null) {
      _error = 'No schedule selected';
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final eventToPersist = event.copyWith(
        userId: _currentSchedule!.userId,
        updatedAt: DateTime.now(),
      );
      await _firestoreService.updateEventInSchedule(_currentSchedule!.id, eventToPersist);
      _currentSchedule = _currentSchedule!.updateEvent(eventToPersist);
      _validateCurrentSchedule();
      await _maybeAutoRebalance();
      return true;
    } catch (e) {
      _error = 'Failed to update event: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> removeEvent(String eventId) async {
    if (_currentSchedule == null) {
      _error = 'No schedule selected';
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _firestoreService.removeEventFromSchedule(_currentSchedule!.id, eventId);
      _currentSchedule = _currentSchedule!.removeEvent(eventId);
      _validateCurrentSchedule();
      await _maybeAutoRebalance();
      return true;
    } catch (e) {
      _error = 'Failed to remove event: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _validateCurrentSchedule() {
    if (_currentSchedule == null) {
      _currentConflicts = [];
      return;
    }

    _currentConflicts = _constraintEngine.validateSchedule(
      _currentSchedule!,
      _currentSchedule!.constraints,
      _currentSchedule!.preferences,
    );
  }

  void revalidateSchedule() {
    _validateCurrentSchedule();
    notifyListeners();
  }

  /// Update wellness metrics for current schedule
  Future<void> updateWellnessMetrics() async {
    if (_currentSchedule == null) return;

    try {
      // Generate wellness summary with last 14 days of events
      final last14Days = _currentSchedule!.events
          .where((e) => e.startTime.isAfter(DateTime.now().subtract(Duration(days: 14))))
          .toList();

      _currentWellnessSummary = _wellnessService.generateWeeklySummary(
        _currentSchedule!,
        last14Days,
        userPreferences,
      );
      notifyListeners();
    } catch (e) {
      _error = 'Failed to update wellness: $e';
    }
  }

  /// Record actual event completion for adherence tracking
  void recordEventCompletion(
    Event event, {
    required DateTime actualStartTime,
    required DateTime actualEndTime,
    required EventStatus finalStatus,
    String? notes,
  }) {
    _adherenceTracker.recordEventCompletion(
      event,
      actualStartTime: actualStartTime,
      actualEndTime: actualEndTime,
      finalStatus: finalStatus,
      notes: notes,
    );
    updateWellnessMetrics();
  }

  /// Mark event as completed
  Future<void> completeEvent(String eventId, {DateTime? actualEndTime}) async {
    if (_currentSchedule == null) return;

    try {
      final event = _currentSchedule!.events.firstWhere((e) => e.id == eventId);
      final completedEvent = event.copyWith(status: EventStatus.completed);

      await _firestoreService.updateEventInSchedule(_currentSchedule!.id, completedEvent);
      _currentSchedule = _currentSchedule!.updateEvent(completedEvent);

      // Record for adherence tracking
      recordEventCompletion(
        event,
        actualStartTime: event.startTime,
        actualEndTime: actualEndTime ?? DateTime.now(),
        finalStatus: EventStatus.completed,
      );

      _validateCurrentSchedule();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to complete event: $e';
    }
  }

  /// Get learning adjustments based on adherence patterns
  List<LearningAdjustment> getLearningAdjustments() {
    return _adherenceTracker.generateLearningAdjustments();
  }

  Future<void> _maybeAutoRebalance() async {
    final schedule = _currentSchedule;
    if (schedule == null || !userPreferences.allowAutoReschedule) return;

    final rebalanced = await _optimizer.rebalanceSchedule(
      schedule,
      userPreferences,
      constraintProfile,
    );

    if (!_isScheduleEquivalent(schedule, rebalanced)) {
      _currentSchedule = rebalanced.copyWith(updatedAt: DateTime.now());
      await _firestoreService.updateSchedule(_currentSchedule!.id, _currentSchedule!);
      _validateCurrentSchedule();
    }
  }

  bool _isScheduleEquivalent(Schedule a, Schedule b) {
    if (a.events.length != b.events.length) return false;

    final byIdA = {for (final e in a.events) e.id: e};
    final byIdB = {for (final e in b.events) e.id: e};
    if (byIdA.length != byIdB.length) return false;

    for (final id in byIdA.keys) {
      final e1 = byIdA[id];
      final e2 = byIdB[id];
      if (e1 == null || e2 == null) return false;
      if (e1.startTime != e2.startTime || e1.endTime != e2.endTime) return false;
      if (e1.status != e2.status) return false;
    }

    return true;
  }

  void selectDate(DateTime date) {
    _selectedDate = date;
    notifyListeners();
  }

  void goToToday() {
    _selectedDate = DateTime.now();
    notifyListeners();
  }

  void goToPreviousDay() {
    _selectedDate = _selectedDate.subtract(const Duration(days: 1));
    notifyListeners();
  }

  void goToNextDay() {
    _selectedDate = _selectedDate.add(const Duration(days: 1));
    notifyListeners();
  }

  void goToPreviousWeek() {
    _selectedDate = _selectedDate.subtract(const Duration(days: 7));
    notifyListeners();
  }

  void goToNextWeek() {
    _selectedDate = _selectedDate.add(const Duration(days: 7));
    notifyListeners();
  }

  // Calendar Integration Methods
  Future<void> loadConnectedCalendars(String userId) async {
    try {
      _connectedCalendars = _syncService.getIntegrations(userId);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load calendar integrations: $e';
      notifyListeners();
    }
  }

  Future<void> disconnectCalendar(String integrationId) async {
    try {
      await _syncService.disconnectCalendar(integrationId);
      _connectedCalendars.removeWhere((cal) => cal.id == integrationId);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to disconnect calendar: $e';
      notifyListeners();
    }
  }

  Future<void> syncCalendars() async {
    if (_isSyncing || _connectedCalendars.isEmpty) return;

    _isSyncing = true;
    notifyListeners();

    try {
      for (final calendar in _connectedCalendars) {
        if (calendar.isActive) {
          await _syncService.bidirectionalSync(calendar.id);
        }
      }
      // Reload schedules after sync
      if (_currentSchedule != null) {
        await loadUserSchedules(_currentSchedule!.userId);
      }
    } catch (e) {
      _error = 'Calendar sync failed: $e';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // Notification Preferences Methods
  Future<void> loadNotificationPreferences(String userId) async {
    try {
      _notificationPreferences = {
        'enabled': true,
        'minutesBefore': 15,
        'soundEnabled': true,
        'vibrationEnabled': true,
        'muteWeekends': false,
        'quietHoursStart': '23:00',
        'quietHoursEnd': '08:00',
      };
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load notification preferences: $e';
      notifyListeners();
    }
  }

  Future<void> updateNotificationPreferences(Map<String, dynamic> prefs) async {
    try {
      _notificationPreferences.addAll(prefs);
      // Apply notification settings
      if (prefs['enabled'] == false) {
        // Cancel all scheduled notifications
      } else if (prefs.containsKey('minutesBefore')) {
        // Update reminder lead time for all future events
        if (_currentSchedule != null) {
          for (final event in _currentSchedule!.events) {
            if (event.startTime.isAfter(DateTime.now())) {
              // Update notification for this event
            }
          }
        }
      }
      notifyListeners();
    } catch (e) {
      _error = 'Failed to update notification preferences: $e';
      notifyListeners();
    }
  }

  // Export Methods
  Future<String?> exportSchedule({
    required ExportFormat format,
    DateTime? startDate,
    DateTime? endDate,
    bool includeWellnessData = false,
  }) async {
    try {
      if (_currentSchedule == null) return null;

      final fileName = _exportService.exportSchedule(
        scheduleId: _currentSchedule!.id,
        format: format,
        startDate: startDate ?? _selectedDate.subtract(const Duration(days: 30)),
        endDate: endDate ?? _selectedDate.add(const Duration(days: 30)),
        fileName: 'schedule_${DateTime.now().millisecondsSinceEpoch}',
        includeWellnessData: includeWellnessData,
        includePastEvents: false,
      );

      return await fileName;
    } catch (e) {
      _error = 'Export failed: $e';
      notifyListeners();
      return null;
    }
  }

  Future<String?> generateShareLink({
    int expiresInDays = 7,
    List<String> permissions = const ['view'],
  }) async {
    try {
      if (_currentSchedule == null) return null;

      return await _exportService.generateShareLink(
        scheduleId: _currentSchedule!.id,
        expiresInDays: expiresInDays,
        permissions: permissions,
      );
    } catch (e) {
      _error = 'Failed to generate share link: $e';
      notifyListeners();
      return null;
    }
  }

  void clearData() {
    _currentSchedule = null;
    _userSchedules = [];
    _currentConflicts = [];
    _selectedDate = DateTime.now();
    _error = null;
    notifyListeners();
  }
}
