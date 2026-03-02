import 'dart:convert';
import 'package:scheduler/models/integration_models.dart';
import 'package:scheduler/models/schedule.dart';
import 'package:scheduler/models/event.dart';

/// Handles schedule export, import, and sharing
class ExportShareService {
  static final ExportShareService _instance = ExportShareService._internal();

  final Map<String, ScheduleShare> _shares = {};
  final List<ScheduleShare> _shareHistory = [];

  ExportShareService._internal();

  factory ExportShareService() {
    return _instance;
  }

  /// Export schedule to file
  Future<String> exportSchedule(Schedule schedule, ExportConfig config) async {
    switch (config.format.toLowerCase()) {
      case 'ical':
        return _exportToIcal(schedule, config);
      case 'csv':
        return _exportToCsv(schedule, config);
      case 'json':
        return _exportToJson(schedule, config);
      default:
        throw Exception('Unsupported format: ${config.format}');
    }
  }

  /// Import schedule from file
  Future<Schedule> importSchedule(String fileContent, String format) async {
    switch (format.toLowerCase()) {
      case 'ical':
        return _importFromIcal(fileContent);
      case 'csv':
        return _importFromCsv(fileContent);
      case 'json':
        return _importFromJson(fileContent);
      default:
        throw Exception('Unsupported format: $format');
    }
  }

  /// Create a share link
  Future<ScheduleShare> createShare({
    required String scheduleId,
    required String sharedBy,
    required String sharedWith,
    required SharePermission permission,
    Duration? expiresIn,
  }) async {
    final shareId = DateTime.now().millisecondsSinceEpoch.toString();
    final shareCode = _generateShareCode();

    final share = ScheduleShare(
      id: shareId,
      scheduleId: scheduleId,
      sharedBy: sharedBy,
      sharedWith: sharedWith,
      permission: permission,
      canEdit: permission == SharePermission.edit,
      canShare: permission == SharePermission.edit,
      sharedAt: DateTime.now(),
      expiresAt: expiresIn != null ? DateTime.now().add(expiresIn) : null,
      shareCode: shareCode,
    );

    _shares[shareId] = share;
    _shareHistory.add(share);
    return share;
  }

  /// Get share by code
  ScheduleShare? getShareByCode(String code) {
    try {
      return _shares.values.firstWhere((s) => s.shareCode == code && s.isActive);
    } catch (e) {
      return null;
    }
  }

  /// Revoke share
  Future<bool> revokeShare(String shareId) async {
    _shares.remove(shareId);
    return true;
  }

  /// Get all shares for a schedule
  List<ScheduleShare> getScheduleShares(String scheduleId) {
    return _shares.values
        .where((s) => s.scheduleId == scheduleId && s.isActive)
        .toList();
  }

  /// Check if user can access shared schedule
  bool canUserAccessShare(String shareCode, String userId) {
    final share = getShareByCode(shareCode);
    if (share == null) return false;

    // In production, validate userId matches share target or has edit permission
    return share.sharedWith == userId || share.canEdit;
  }

  // Private export methods

  String _exportToIcal(Schedule schedule, ExportConfig config) {
    final events = _filterEvents(schedule.events, config);
    final buffer = StringBuffer();

    buffer.writeln('BEGIN:VCALENDAR');
    buffer.writeln('VERSION:2.0');
    buffer.writeln('PRODID:-//Scheduler//EN');
    buffer.writeln('CALSCALE:GREGORIAN');
    buffer.writeln('METHOD:PUBLISH');
    buffer.writeln('X-WR-CALNAME:${schedule.name ?? "Schedule"}');

    for (final event in events) {
      buffer.writeln('BEGIN:VEVENT');
      buffer.writeln('UID:${event.id}@scheduler');
      buffer.writeln('DTSTAMP:${_formatIcalDateTime(DateTime.now())}');
      buffer.writeln('DTSTART:${_formatIcalDateTime(event.startTime)}');
      buffer.writeln('DTEND:${_formatIcalDateTime(event.endTime)}');
      buffer.writeln('SUMMARY:${_escapeIcalText(event.title)}');
      if (event.description != null) {
        buffer.writeln('DESCRIPTION:${_escapeIcalText(event.description!)}');
      }
      if (event.location != null) {
        buffer.writeln('LOCATION:${_escapeIcalText(event.location!)}');
      }
      buffer.writeln('CATEGORIES:${event.category.name}');
      buffer.writeln('STATUS:${_mapEventStatusToIcal(event.status)}');
      buffer.writeln('END:VEVENT');
    }

    buffer.writeln('END:VCALENDAR');
    return buffer.toString();
  }

  String _exportToCsv(Schedule schedule, ExportConfig config) {
    final events = _filterEvents(schedule.events, config);
    final buffer = StringBuffer();

    // Headers
    buffer.writeln('Title,Start Time,End Time,Category,Type,Status,Duration (min),Description');

    for (final event in events) {
      final duration = event.endTime.difference(event.startTime).inMinutes;
      final row = [
        _escapeCsv(event.title),
        event.startTime.toIso8601String(),
        event.endTime.toIso8601String(),
        event.category.name,
        event.type.name,
        event.status.name,
        duration.toString(),
        _escapeCsv(event.description ?? ''),
      ].join(',');
      buffer.writeln(row);
    }

    return buffer.toString();
  }

  String _exportToJson(Schedule schedule, ExportConfig config) {
    final events = _filterEvents(schedule.events, config);

    final data = {
      'schedule': {
        'id': schedule.id,
        'name': schedule.name,
        'description': schedule.description,
        'exportedAt': DateTime.now().toIso8601String(),
      },
      'events': events
          .map((e) => {
                'id': e.id,
                'title': e.title,
                'description': e.description,
                'startTime': e.startTime.toIso8601String(),
                'endTime': e.endTime.toIso8601String(),
                'category': e.category.name,
                'type': e.type.name,
                'status': e.status.name,
                'location': e.location,
                'effortLevel': e.effortLevel.name,
              })
          .toList(),
    };

    return jsonEncode(data);
  }

  // Private import methods

  Future<Schedule> _importFromIcal(String content) async {
    // Parse iCal format
    final events = <Event>[];
    // Simplified parser - in production would use proper library
    return Schedule(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'imported-user',
      name: 'Imported Schedule',
      events: events,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  Future<Schedule> _importFromCsv(String content) async {
    // Parse CSV format
    final lines = content.split('\n');
    final events = <Event>[];

    // Skip header
    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      final parts = line.split(',');
      if (parts.length >= 5) {
        events.add(Event(
          id: DateTime.now().millisecondsSinceEpoch.toString() + i.toString(),
          title: parts[0].replaceAll('"', ''),
          startTime: DateTime.parse(parts[1]),
          endTime: DateTime.parse(parts[2]),
          category: _parseCategory(parts[3]),
          type: EventType.flexible,
          status: EventStatus.pending,
        ));
      }
    }

    return Schedule(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'imported-user',
      name: 'Imported Schedule',
      events: events,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  Future<Schedule> _importFromJson(String content) async {
    final data = jsonDecode(content) as Map<String, dynamic>;
    final eventsList = (data['events'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final events = eventsList
        .map((e) => Event(
              id: e['id'] as String? ?? '',
              title: e['title'] as String? ?? '',
              description: e['description'] as String?,
              startTime: DateTime.parse(e['startTime'] as String),
              endTime: DateTime.parse(e['endTime'] as String),
              category: _parseCategory(e['category']),
              type: _parseEventType(e['type']),
              status: _parseEventStatus(e['status']),
              location: e['location'] as String?,
            ))
        .toList();

    return Schedule(
      id: data['schedule']['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: 'imported-user',
      name: data['schedule']['name'] ?? 'Imported Schedule',
      events: events,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // Helper methods

  List<Event> _filterEvents(List<Event> events, ExportConfig config) {
    return events.where((e) {
      if (config.categories.isNotEmpty && !config.categories.contains(e.category)) {
        return false;
      }
      if (config.startDate != null && e.startTime.isBefore(config.startDate!)) {
        return false;
      }
      if (config.endDate != null && e.endTime.isAfter(config.endDate!)) {
        return false;
      }
      return true;
    }).toList();
  }

  String _formatIcalDateTime(DateTime dt) {
    return dt.toUtc().toIso8601String().replaceAll('-', '').replaceAll(':', '').split('.')[0] + 'Z';
  }

  String _escapeIcalText(String text) {
    return text.replaceAll('\n', '\\n').replaceAll(',', '\\,');
  }

  String _escapeCsv(String text) {
    if (text.contains(',') || text.contains('"')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  String _mapEventStatusToIcal(EventStatus status) {
    return switch (status) {
      EventStatus.completed => 'COMPLETED',
      EventStatus.cancelled => 'CANCELLED',
      EventStatus.pending => 'TENTATIVE',
    };
  }

  String _generateShareCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return List.generate(8, (index) => chars[(DateTime.now().millisecond + index) % chars.length]).join();
  }

  EventCategory _parseCategory(dynamic value) {
    if (value is String) {
      try {
        return EventCategory.values.firstWhere((e) => e.name == value);
      } catch (e) {
        return EventCategory.personal;
      }
    }
    return EventCategory.personal;
  }

  EventType _parseEventType(dynamic value) {
    if (value is String) {
      try {
        return EventType.values.firstWhere((e) => e.name == value);
      } catch (e) {
        return EventType.flexible;
      }
    }
    return EventType.flexible;
  }

  EventStatus _parseEventStatus(dynamic value) {
    if (value is String) {
      try {
        return EventStatus.values.firstWhere((e) => e.name == value);
      } catch (e) {
        return EventStatus.pending;
      }
    }
    return EventStatus.pending;
  }
}
