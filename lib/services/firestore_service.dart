import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:myapp/models/event.dart';
import 'package:myapp/models/schedule.dart';
import 'package:myapp/models/user_preferences.dart';
import 'package:myapp/models/constraint_profile.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  
  late final FirebaseFirestore _db;
  String? _currentUserId;

  FirestoreService._internal();

  factory FirestoreService() {
    return _instance;
  }

  /// Initialize Firestore
  void initialize() {
    _db = FirebaseFirestore.instance;
    // Enable offline persistence
    _db.settings = Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  /// Set current user ID for context
  void setUserId(String userId) {
    _currentUserId = userId;
  }

  String get userId => _currentUserId ?? 'anonymous';

  // ============ SCHEDULE OPERATIONS ============

  /// Create a new schedule
  Future<String> createSchedule(Schedule schedule) async {
    try {
      final docRef = await _db.collection('schedules').add(schedule.toFirestore());
      return docRef.id;
    } catch (e) {
      throw FirestoreException('Failed to create schedule: $e');
    }
  }

  /// Get schedule by ID
  Future<Schedule?> getSchedule(String scheduleId) async {
    try {
      final doc = await _db.collection('schedules').doc(scheduleId).get();
      if (!doc.exists) return null;
      return Schedule.fromFirestore(doc, null);
    } catch (e) {
      throw FirestoreException('Failed to fetch schedule: $e');
    }
  }

  /// Get all schedules for user
  Future<List<Schedule>> getSchedulesForUser(String userId) async {
    try {
      final query = await _db
          .collection('schedules')
          .where('userId', isEqualTo: userId)
          .get();
      return query.docs.map((doc) => Schedule.fromFirestore(doc, null)).toList();
    } catch (e) {
      throw FirestoreException('Failed to fetch user schedules: $e');
    }
  }

  /// Update schedule
  Future<void> updateSchedule(String scheduleId, Schedule schedule) async {
    try {
      await _db
          .collection('schedules')
          .doc(scheduleId)
          .set(schedule.toFirestore(), SetOptions(merge: false));
    } catch (e) {
      throw FirestoreException('Failed to update schedule: $e');
    }
  }

  /// Delete schedule
  Future<void> deleteSchedule(String scheduleId) async {
    try {
      await _db.collection('schedules').doc(scheduleId).delete();
    } catch (e) {
      throw FirestoreException('Failed to delete schedule: $e');
    }
  }

  /// Stream schedules for user (real-time updates)
  Stream<List<Schedule>> streamSchedulesForUser(String userId) {
    return _db
        .collection('schedules')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((query) => query.docs.map((doc) => Schedule.fromFirestore(doc, null)).toList());
  }

  // ============ EVENT OPERATIONS ============

  /// Add event to schedule
  Future<void> addEventToSchedule(String scheduleId, Event event) async {
    try {
      final schedule = await getSchedule(scheduleId);
      if (schedule == null) throw FirestoreException('Schedule not found');
      
      final updatedSchedule = schedule.addEvent(event);
      await updateSchedule(scheduleId, updatedSchedule);
    } catch (e) {
      throw FirestoreException('Failed to add event: $e');
    }
  }

  /// Update event in schedule
  Future<void> updateEventInSchedule(String scheduleId, Event event) async {
    try {
      final schedule = await getSchedule(scheduleId);
      if (schedule == null) throw FirestoreException('Schedule not found');
      
      final updatedSchedule = schedule.updateEvent(event);
      await updateSchedule(scheduleId, updatedSchedule);
    } catch (e) {
      throw FirestoreException('Failed to update event: $e');
    }
  }

  /// Remove event from schedule
  Future<void> removeEventFromSchedule(String scheduleId, String eventId) async {
    try {
      final schedule = await getSchedule(scheduleId);
      if (schedule == null) throw FirestoreException('Schedule not found');
      
      final updatedSchedule = schedule.removeEvent(eventId);
      await updateSchedule(scheduleId, updatedSchedule);
    } catch (e) {
      throw FirestoreException('Failed to remove event: $e');
    }
  }

  /// Get events for date
  Future<List<Event>> getEventsForDate(String scheduleId, DateTime date) async {
    try {
      final schedule = await getSchedule(scheduleId);
      if (schedule == null) return [];
      return schedule.getEventsForDate(date);
    } catch (e) {
      throw FirestoreException('Failed to fetch events: $e');
    }
  }

  // ============ USER PREFERENCES OPERATIONS ============

  /// Set user preferences
  Future<void> setUserPreferences(UserPreferences prefs) async {
    try {
      await _db
          .collection('user_preferences')
          .doc(prefs.id)
          .set(prefs.toFirestore());
    } catch (e) {
      throw FirestoreException('Failed to save preferences: $e');
    }
  }

  /// Get user preferences
  Future<UserPreferences?> getUserPreferences(String prefsId) async {
    try {
      final doc = await _db.collection('user_preferences').doc(prefsId).get();
      if (!doc.exists) return null;
      return UserPreferences.fromFirestore(doc, null);
    } catch (e) {
      throw FirestoreException('Failed to fetch preferences: $e');
    }
  }

  // ============ CONSTRAINT PROFILE OPERATIONS ============

  /// Set constraint profile
  Future<void> setConstraintProfile(ConstraintProfile profile) async {
    try {
      await _db
          .collection('constraint_profiles')
          .doc(profile.id)
          .set(profile.toFirestore());
    } catch (e) {
      throw FirestoreException('Failed to save constraint profile: $e');
    }
  }

  /// Get constraint profile
  Future<ConstraintProfile?> getConstraintProfile(String profileId) async {
    try {
      final doc = await _db.collection('constraint_profiles').doc(profileId).get();
      if (!doc.exists) return null;
      return ConstraintProfile.fromFirestore(doc, null);
    } catch (e) {
      throw FirestoreException('Failed to fetch constraint profile: $e');
    }
  }

  // ============ BATCH OPERATIONS ============

  /// Create schedule with nested data (user prefs and constraints)
  Future<String> createCompleteSchedule({
    required String userId,
    required Schedule baseSchedule,
    UserPreferences? preferences,
    ConstraintProfile? constraints,
  }) async {
    try {
      final batch = _db.batch();

      // Create schedule
      final scheduleRef = _db.collection('schedules').doc();
      batch.set(scheduleRef, baseSchedule.copyWith(id: scheduleRef.id).toFirestore());

      // Create preferences if provided
      if (preferences != null) {
        final prefsRef = _db.collection('user_preferences').doc();
        batch.set(prefsRef, preferences.copyWith(id: prefsRef.id).toFirestore());
      }

      // Create constraints if provided
      if (constraints != null) {
        final constraintsRef = _db.collection('constraint_profiles').doc();
        batch.set(
            constraintsRef, constraints.copyWith(id: constraintsRef.id).toFirestore());
      }

      await batch.commit();
      return scheduleRef.id;
    } catch (e) {
      throw FirestoreException('Failed to create complete schedule: $e');
    }
  }

  // ============ UTILITY METHODS ============

  /// Clear local cache (for testing)
  Future<void> clearCache() async {
    // Not supported in current cloud_firestore API surface.
    // Keep as a no-op helper to avoid breaking callers.
  }

  /// Enable offline persistence
  Future<void> enableOfflinePersistence() async {
    try {
      _db.settings = Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    } catch (e) {
      print('Failed to enable offline persistence: $e');
    }
  }
}

class FirestoreException implements Exception {
  final String message;

  FirestoreException(this.message);

  @override
  String toString() => 'FirestoreException: $message';
}
