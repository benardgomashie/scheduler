import 'package:scheduler/models/integration_models.dart';
import 'package:scheduler/models/event.dart';
import 'package:scheduler/models/schedule.dart';

/// Orchestrates calendar sync with external providers
class CalendarSyncService {
  static final CalendarSyncService _instance = CalendarSyncService._internal();

  final Map<String, CalendarIntegration> _integrations = {};
  final List<SyncJob> _syncHistory = [];

  CalendarSyncService._internal();

  factory CalendarSyncService() {
    return _instance;
  }

  /// Connect a calendar integration
  Future<CalendarIntegration> connectCalendar({
    required String platform, // 'google', 'outlook', 'ical'
    required String name,
    required String email,
    required String accessToken,
    String? refreshToken,
    required List<String> calendarIds,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();

    final integration = CalendarIntegration(
      id: id,
      userId: 'current-user', // In production, get from auth
      platform: platform,
      name: name,
      email: email,
      isActive: true,
      connectedAt: DateTime.now(),
      accessToken: accessToken,
      refreshToken: refreshToken,
      syncedCalendarIds: calendarIds,
      bidirectional: false,
      syncDirection: SyncDirection.toScheduler,
    );

    _integrations[id] = integration;
    return integration;
  }

  /// Disconnect a calendar
  Future<bool> disconnectCalendar(String integrationId) async {
    _integrations.remove(integrationId);
    return true;
  }

  /// Get all integrations for a user
  List<CalendarIntegration> getIntegrations(String userId) {
    return _integrations.values.where((i) => i.userId == userId).toList();
  }

  /// Sync events from external calendar
  Future<SyncJob> syncFromExternal(String integrationId, Schedule schedule) async {
    final integration = _integrations[integrationId];
    if (integration == null) throw Exception('Integration not found');

    final jobId = DateTime.now().millisecondsSinceEpoch.toString();
    final job = SyncJob(
      id: jobId,
      integrationId: integrationId,
      startedAt: DateTime.now(),
      status: SyncStatus.inProgress,
      eventsImported: 0,
      eventsExported: 0,
      errors: [],
    );

    try {
      // Fetch events from external calendar
      final externalEvents = await _fetchExternalEvents(integration);

      // Map to scheduler events
      int imported = 0;
      for (final extEvent in externalEvents) {
        try {
          final schedulerEvent = _mapExternalToSchedulerEvent(extEvent);
          schedule.addEvent(schedulerEvent);
          imported++;
        } catch (e) {
          job.errors.add('Failed to import event: $e');
        }
      }

      _syncHistory.add(SyncJob(
        id: jobId,
        integrationId: integrationId,
        startedAt: job.startedAt,
        completedAt: DateTime.now(),
        status: SyncStatus.completed,
        eventsImported: imported,
        eventsExported: 0,
        errors: job.errors,
      ));

      // Update integration
      _integrations[integrationId] = integration.copyWith(
        lastSyncedAt: DateTime.now(),
      );

      return _syncHistory.last;
    } catch (e) {
      _syncHistory.add(SyncJob(
        id: jobId,
        integrationId: integrationId,
        startedAt: job.startedAt,
        completedAt: DateTime.now(),
        status: SyncStatus.failed,
        eventsImported: 0,
        eventsExported: 0,
        errors: [e.toString()],
        errorMessage: e.toString(),
      ));
      return _syncHistory.last;
    }
  }

  /// Export events to external calendar
  Future<SyncJob> syncToExternal(String integrationId, Schedule schedule) async {
    final integration = _integrations[integrationId];
    if (integration == null) throw Exception('Integration not found');

    final jobId = DateTime.now().millisecondsSinceEpoch.toString();

    try {
      int exported = 0;
      for (final event in schedule.events) {
        try {
          await _pushEventToExternal(integration, event);
          exported++;
        } catch (e) {
          // Continue with other events
        }
      }

      final job = SyncJob(
        id: jobId,
        integrationId: integrationId,
        startedAt: DateTime.now(),
        completedAt: DateTime.now(),
        status: SyncStatus.completed,
        eventsImported: 0,
        eventsExported: exported,
        errors: [],
      );

      _syncHistory.add(job);
      return job;
    } catch (e) {
      final job = SyncJob(
        id: jobId,
        integrationId: integrationId,
        startedAt: DateTime.now(),
        completedAt: DateTime.now(),
        status: SyncStatus.failed,
        eventsImported: 0,
        eventsExported: 0,
        errors: [e.toString()],
        errorMessage: e.toString(),
      );
      _syncHistory.add(job);
      return job;
    }
  }

  /// Check integration status
  Future<IntegrationStatus> checkStatus(String integrationId) async {
    final integration = _integrations[integrationId];
    if (integration == null) {
      return IntegrationStatus(
        integrationId: integrationId,
        isConnected: false,
        needsAuth: true,
        statusMessage: 'Integration not found',
      );
    }

    final isValid = await _validateToken(integration);
    return IntegrationStatus(
      integrationId: integrationId,
      isConnected: isValid,
      lastChecked: DateTime.now(),
      statusMessage: isValid ? 'Connected' : 'Connection failed',
      needsAuth: !isValid,
      tokenExpiresAt: _calculateTokenExpiry(integration),
    );
  }

  /// Get sync history
  List<SyncJob> getSyncHistory(String integrationId, {int limit = 10}) {
    return _syncHistory
        .where((j) => j.integrationId == integrationId)
        .toList()
        .reversed
        .take(limit)
        .toList();
  }

  // Private helper methods
  Future<List<Map<String, dynamic>>> _fetchExternalEvents(
    CalendarIntegration integration,
  ) async {
    // In production, would call actual API
    // For now, return empty list
    return [];
  }

  Event _mapExternalToSchedulerEvent(Map<String, dynamic> externalEvent) {
    return Event(
      id: externalEvent['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: externalEvent['title'] ?? 'Imported Event',
      description: externalEvent['description'],
      startTime: externalEvent['startTime'] ?? DateTime.now(),
      endTime: externalEvent['endTime'] ?? DateTime.now().add(Duration(hours: 1)),
      category: EventCategory.personal,
      type: EventType.fixed,
      status: EventStatus.pending,
    );
  }

  Future<void> _pushEventToExternal(
    CalendarIntegration integration,
    Event event,
  ) async {
    // In production, would call external calendar API
    // For now, just simulate
    await Future.delayed(Duration(milliseconds: 100));
  }

  Future<bool> _validateToken(CalendarIntegration integration) async {
    // In production, would validate against provider
    return integration.accessToken != null && integration.accessToken!.isNotEmpty;
  }

  DateTime? _calculateTokenExpiry(CalendarIntegration integration) {
    // In production, would parse token expiry from JWT or metadata
    if (integration.connectedAt == null) return null;
    // Assume 1 year expiry
    return integration.connectedAt.add(Duration(days: 365));
  }
}
