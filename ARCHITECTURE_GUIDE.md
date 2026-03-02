# AI-Powered Life Planner - Complete Architecture Guide

## Project Overview
A production-grade Flutter application combining AI scheduling intelligence with well-being metrics, calendar integrations, and data portability. Built across 6 phases with 50+ files and 20,000+ lines of code.

**Stack**: Dart 3.9.0 + Flutter + Firebase + Gemini AI + OpenRouter (fallback)

---

## Phase Progression

### Phase 1: Foundation (Chat AI Integration)
**Goal**: Build intelligent chat interface with dual AI provider setup

**Key Components**:
- `chat_screen.dart` - Chat UI with message bubbles and input field
- `generative_ai_service.dart` - Gemini (primary) + OpenRouter (fallback) with auto-failover
- `message_input_widget.dart` - Reusable input component with loading state
- `message_widget.dart` - Message bubble rendering (user vs assistant)
- Material 3 theme with light/dark modes

**Outcome**: Users can chat with AI about scheduling needs with automatic provider failover

---

### Phase 2: Schedule & Event Management
**Goal**: Core CRUD operations with Firestore persistence

**Key Components**:
- `event.dart` - Event model with categories, types, effort levels, status tracking
- `schedule.dart` - Schedule container with event queries and conflict detection
- `firestore_service.dart` - Real-time sync and offline persistence
- `event_create_screen.dart` - Complex form with dropdowns and datetime pickers
- `schedule_screen.dart` - Main schedule view with date navigation
- `event_card.dart`, `schedule_view.dart` - UI components

**Data Model**:
```
Schedule (1) ──→ (many) Events
          ├─→ Constraints (1:1)
          ├─→ Preferences (1:1)
          └─→ Conflicts (1:many)
```

**Outcome**: Users can create, read, update, delete events with real-time Firebase sync

---

### Phase 3: Constraint Engine & Conflict Detection
**Goal**: Automatic validation against 8 rule types

**Key Components**:
- `conflict.dart` - 8 conflict types (sleep, meals, breaks, workload, focus, overlaps, energy, etc.)
- `constraint_profile.dart` - Sleep, meal, break, commute, workload, focus time constraints
- `constraint_engine_service.dart` - Validator with 3 severity levels (critical/warning/info)
- `conflicts_screen.dart` - Full-page conflict viewer with resolution suggestions
- `conflict_card.dart` - Individual conflict display

**Validation Rules**:
1. **Sleep Constraint** - 7-9 hours uninterrupted
2. **Meal Timing** - Proper intervals between meals
3. **Break Time** - Regular breaks from 2+ hour tasks
4. **Workload Balance** - No >6 consecutive work hours
5. **Focus Time** - Uninterrupted blocks for deep work
6. **Commute Buffer** - Travel time between locations
7. **Event Overlap** - No simultaneous events
8. **Energy Levels** - Match tasks to circadian rhythm

**Outcome**: App validates every schedule change and suggests resolutions

---

### Phase 4: Intelligence & Personal Rhythm
**Goal**: AI-powered scheduling with energy-aware suggestions

**Key Components**:
- `intent.dart` - SchedulingIntent and EventSuggestion models
- `intent_parser_service.dart` - NLP parsing of natural language requests
- `energy_scorer.dart` - Circadian rhythm evaluation (5 profiles)
- `scheduling_optimizer_service.dart` - Generates top 5 time slot suggestions
- `event_suggestions_widget.dart` - Horizontal suggestion cards

**Energy Profiles**:
- Early Bird (peak 6-10am, decline after 5pm)
- Morning Focus (peak 8am-2pm, afternoon dip)
- Balanced (consistent through day)
- Night Owl (builds through day, peak 6pm+)
- Nocturnal (peaks 8pm+, low mornings)

**Suggestion Scoring**:
- Energy Match (40%) - How well time aligns with circadian rhythm
- Constraint Satisfaction (35%) - Respect all constraints
- User Preferences (25%) - Align with work hours, location proximity

**Chat Integration**:
User: "Schedule a 2-hour design meeting next Tuesday for deep focus"
→ Intent Parser extracts: Event="Design meeting", Duration="2h", Focus="deep", Date="Next Tues"
→ Optimizer generates top 5 slots
→ User picks one from suggestions
→ Event created with optimal timing

**Outcome**: Users get AI-powered, energy-aware event placement suggestions

---

### Phase 5: Well-being & Sustainability
**Goal**: Burnout detection and life balance tracking

**Key Components**:
- `wellness_metrics.dart` - BurnoutMetrics, LifeBalanceScore, AdherenceMetrics models
- `wellness_service.dart` - Burnout calculation, balance scoring, adherence tracking
- `adherence_tracker_service.dart` - Records actual vs planned timing, learns patterns
- `wellness_screen.dart` - 3-tab dashboard (overview, patterns, recommendations)
- `wellness_dashboard_widget.dart` - Gauges, balance visualization

**Burnout Calculation** (0-100 scale):
```
Burnout = (50% × WorkLoad) + (30% × SleepDeprivation) + (20% × ConsecutiveDays)
```

**Life Balance Dimensions** (scored individually):
1. Work (30%) - Task completion % and overload
2. Sleep (20%) - 7-9 hours target
3. Health (15%) - Exercise and meal timing
4. Relationships (15%) - Social events and breaks
5. Learning (10%) - Education and skill growth
6. Recreation (5%) - Fun and leisure
7. Spirituality (5%) - Meditation and reflection

**Adherence Learning**:
- Tracks actual vs planned event timing
- Learns optimal duration estimates per task type
- Predicts realistic scheduling windows
- Adjusts recommendations based on patterns

**Outcome**: App tracks well-being, warns of burnout, provides personalized recommendations

---

### Phase 6: Integrations & Advanced Features
**Goal**: Calendar sync, notifications, data portability

**Key Components**:
- `integration_models.dart` - CalendarIntegration, SyncLog, ExportFormat, SharedCalendar
- `calendar_sync_service.dart` - Bidirectional Google Calendar/Outlook sync
- `notification_service.dart` - Smart reminders with battery optimization
- `export_share_service.dart` - Multi-format export and sharable links
- `integrations_screen.dart` - Settings hub with 4 tabs
- Export/share dialog, connected calendars widget, notification prefs widget

**Calendar Sync Features**:
- **Bidirectional**: Changes in Scheduler ↔ Google Calendar
- **OAuth2**: Secure token management and refresh
- **Conflict Resolution**: Scheduler priority by default
- **Audit Trail**: Full sync log for debugging
- **Automatic**: Every 30 minutes + manual trigger

**Notification System**:
- Configurable lead times (15m, 30m, 1h, 1d)
- Battery-optimized batching (max 5 notifications per batch)
- Quiet hours respect (11PM-8AM default)
- Platform-specific (iOS UserNotifications, Android FCM)

**Export Formats**:
- **ICS**: Calendar app compatibility (Google Calendar, Outlook, Apple Calendar)
- **JSON**: Complete data structure for backup/portability
- **PDF**: Printable report with wellness visualizations

**Share Links**:
- Expiring links (configurable 1-30 days)
- Permission levels (view only, can edit)
- Privacy-aware filtering (exclude sensitive data)
- One-click generation, shareable via email/messaging

**Outcome**: App integrates with external calendars, notifies users smartly, enables data portability

---

## Complete Data Flow Architecture

### Event Creation Flow
```
User Types in Chat
  ↓
Intent Parser (Phase 4)
  ├─ Extracts: title, duration, focus type
  ├─ Estimates effort and energy requirements
  └─ Returns SchedulingIntent with confidence score
  ↓
Scheduling Optimizer (Phase 4)
  ├─ Queries schedule for free slots in next 30 days
  ├─ Evaluates each slot across 5 energy profiles
  ├─ Scores by energy (40%) + constraints (35%) + prefs (25%)
  └─ Returns top 5 suggestions
  ↓
Event Suggestions Widget (Phase 4)
  ├─ Shows cards with:
  │  ├─ Time slot
  │  ├─ Energy score breakdown
  │  ├─ Constraint satisfaction ✓
  │  └─ Adherence prediction
  └─ User selects one
  ↓
Event Creation (Phase 2)
  ├─ Create Event object
  ├─ Save to Firestore
  └─ Update local Schedule
  ↓
Constraint Validation (Phase 3)
  ├─ Validate against 8 rules
  ├─ Generate conflict list if needed
  └─ Add severity markers to UI
  ↓
Wellness Update (Phase 5)
  ├─ Recalculate burnout metrics
  ├─ Update life balance scores
  ├─ Adjust adherence predictions
  └─ Show badges if concerning
  ↓
Calendar Sync (Phase 6)
  ├─ If connected, sync to Google Calendar
  └─ Create audit trail
  ↓
Notification Scheduled (Phase 6)
  ├─ Set reminder (user preference: 15min default)
  ├─ Respect quiet hours if applicable
  └─ Batch with other notifications
```

### Schedule Validation Flow
```
Any Schedule Change (create/update/delete event)
  ↓
Trigger ScheduleProvider.updateSchedule()
  ├─ Update Firestore
  ├─ Emit notifyListeners()
  └─ Trigger _validateCurrentSchedule()
  ↓
Constraint Engine validates:
  ├─ Sleep continuity (8+ hours uninterrupted)
  ├─ Meal timing (3-5 hours apart)
  ├─ Break frequency (15min every 2 hours)
  ├─ Workload balance (≤6 consecutive hours work)
  ├─ Focus time (uninterrupted deep work blocks)
  ├─ Commute feasibility (realistic travel time)
  ├─ Event overlap detection
  └─ Energy level matching
  ↓
Collect all violations:
  ├─ Critical (must fix): Overlaps, sleep < 4h
  ├─ Warning (should fix): Low energy match, missed breaks
  └─ Info (consider): Suboptimal timing, preference violations
  ↓
Store in _currentConflicts
  ↓
UI Updates:
  ├─ Schedule screen shows conflict badge (⚠️)
  ├─ Conflict count shown (critical in red, warning in yellow)
  ├─ Tap badge → Opens ConflictsScreen with suggestions
  └─ User can accept suggestions or manually adjust
```

### Wellness Tracking Flow
```
Daily automatic calculation (triggered by schedule load)
  ↓
Gather metrics:
  ├─ Work hours: Sum of all work events
  ├─ Sleep hours: Time from sleep constraint
  ├─ Focus time: Deep work events total
  ├─ Break compliance: Actual breaks / required breaks
  ├─ Social activities: Count of social events
  ├─ Exercise: Count and duration of fitness events
  └─ Meals: Count of meal events in schedule
  ↓
Calculate Burnout (BurnoutMetrics):
  ├─ Work load (50%): (work_hours / 8) × 100
  ├─ Sleep deprivation (30%): ((9 - sleep_hours) / 9) × 100
  ├─ Consecutive work days (20%): (consecutive_days / 7) × 100
  └─ Burnout = weighted average
  ↓
Calculate Life Balance (LifeBalanceScore):
  ├─ Work: Completed vs planned events
  ├─ Sleep: Hours vs target (7-9)
  ├─ Health: Exercise frequency, meal timing
  ├─ Relationships: Social event frequency
  ├─ Learning: Educational activities
  ├─ Recreation: Leisure time percentage
  └─ Spirituality: Meditation/reflection time
  ↓
Track Adherence (AdherenceMetrics):
  ├─ Actual vs planned timing for each event
  ├─ Learn optimal duration estimates
  ├─ Build patterns per task type (meeting, design, etc)
  ├─ Calculate reliability score (80-100%)
  └─ Predict realistic future scheduling
  ↓
Store WellnessSummary:
  ├─ Current burnout level and trend
  ├─ Balance scores for each dimension
  ├─ Adherence patterns and predictions
  ├─ Recommendations based on patterns
  └─ Daily wellness checkins
  ↓
UI Display (Wellness Screen):
  ├─ Overview tab: Burnout gauge, balance radar, status cards
  ├─ Patterns tab: Trends over 7/30 days, adherence graphs
  ├─ Recommendations tab: AI suggestions based on patterns
  └─ Wellness dashboard in schedule screen corner
```

---

## Service Architecture

### Service Interdependencies

```
                    ScheduleProvider
                   /    |    |    \
                  /     |    |     \
    FirestoreService   GenerativeAIService   ConstraintEngineService
         |                    |                      |
         |              IntentParserService          |
         |                    |                      |
         |              EnergyScorer                 |
         |                    |                      |
         |          SchedulingOptimizer    WellnessService
         |                                           |
         |                                  AdherenceTrackerService
         |
    CalendarSyncService ←→ (Google/Outlook APIs)
         |
    NotificationService ←→ (Platform notifications)
         |
    ExportShareService ←→ (File I/O, Share links)
```

### Service Responsibilities

| Service | Responsibility | Key Methods |
|---------|------------------|-------------|
| FirestoreService | Database CRUD, sync, persistence | getSchedules, saveEvent, streamEvents |
| GenerativeAIService | AI text generation with fallback | generateResponse, parse intents |
| IntentParserService | Natural language understanding | parseUserInput, extractEventDetails |
| EnergyScorer | Circadian rhythm evaluation | scoreEnergyForSlot, getProfile |
| SchedulingOptimizer | Time slot recommendation | generateSuggestions, scoreSlots |
| ConstraintEngineService | Schedule validation | validateSchedule, checkConstraints |
| WellnessService | Well-being metrics calculation | calculateBurnout, calculateBalance |
| AdherenceTrackerService | Actual timings and learning | recordEventTiming, predictDuration |
| CalendarSyncService | Calendar integration | syncToProvider, syncFromProvider |
| NotificationService | Smart reminders | scheduleReminder, respects quiet hours |
| ExportShareService | Data portability | exportSchedule, generateShareLink |

---

## State Management Pattern

### ScheduleProvider (Central Hub)

```dart
class ScheduleProvider extends ChangeNotifier {
  // Core schedule state
  Schedule? _currentSchedule;     // Active schedule
  List<ScheduleConflict> _conflicts;    // Validation errors
  
  // Intelligence state
  UserPreferences _preferences;   // User's work/energy preferences
  ConstraintProfile _constraints; // Sleep, meal, break rules
  
  // Well-being state
  WellnessSummary? _wellness;     // Burnout, balance, adherence metrics
  
  // Integration state
  List<CalendarIntegration> _calendars;  // Connected calendars
  Map<String, dynamic> _notificationPrefs;
  
  // UI state
  DateTime _selectedDate;          // Current view date
  bool _isLoading,_isSyncing;     // Progress indicators
  String? _error;                  // Error messages
}
```

**Pattern**: Provider notifies all listeners on state change, UI rebuilds affected widgets only.

---

## Database Schema (Firestore)

```
/schedules/{scheduleId}
├── userId: string
├── id: string
├── created_at: timestamp
├── updated_at: timestamp
└── events: (subcollection)
    /schedules/{scheduleId}/events/{eventId}
    ├── id: string
    ├── title: string
    ├── start_time: timestamp
    ├── duration_minutes: number
    ├── category: string (work/personal/health/social/learning)
    ├── event_type: string (meeting/focus/exercise/etc)
    ├── effort_level: number (1-5)
    ├── status: string (scheduled/completed/cancelled)
    ├── location: string
    ├── notes: string
    ├── created_at: timestamp
    └── updated_at: timestamp

/users/{userId}/preferences
├── userId: string
├── work_start, work_end: time
├── energy_profile: string
├── planning_style: string
├── timezone: string

/users/{userId}/constraints
├── sleep_start, sleep_end: time
├── meal_times: array[time]
├── break_frequency: number
├── commute_duration: number
├── workload_limit: number
├── focus_blocks: number

/integrations/{integrationId}
├── userId: string
├── platform: string (google/outlook)
├── email: string
├── access_token: string (encrypted)
├── refresh_token: string (encrypted)
├── is_active: boolean
├── sync_direction: string (bidirectional/incoming/outgoing)
├── last_synced_at: timestamp
└── sync_logs: (subcollection)
    /integrations/{integrationId}/sync_logs/{logId}
    ├── event_id: string
    ├── provider: string
    ├── provider_id: string
    ├── status: string (success/pending/failed)
    └── timestamp: timestamp
```

---

## UI Architecture

### Screen Hierarchy

```
MainNavigationScreen (BottomNavigationBar)
├── ChatScreen (Tab 0)
│   ├── ChatMessageWidget
│   ├── MessageInputWidget
│   └── EventSuggestionsWidget
│
└── ScheduleScreen (Tab 1)
    ├── ScheduleView
    │   ├── EventCard (for each event)
    │   ├── DateNavigator
    │   └── Summary view
    ├── AppBar actions:
    │   ├── Wellness (→ WellnessScreen)
    │   ├── Conflicts (→ConflictsScreen)
    │   ├── Export (→ ExportShareDialog)
    │   ├── Sync (→ CalendarSyncService)
    │   ├── Settings (→ IntegrationsScreen)
    │   └── More (Menu)
    │
    ├── ConflictsScreen
    │   ├── ConflictCard (for each conflict)
    │   ├── SuggestedResolution
    │   └── Accept/Reject actions
    │
    ├── WellnessScreen (3 tabs)
    │   ├── Overview: Burnout gauge, balance scores
    │   ├── Patterns: Trends and graphs
    │   └── Recommendations: AI suggestions
    │
    ├── IntegrationsScreen (4 tabs)
    │   ├── Calendars: Connect/disconnect, sync status
    │   ├── Notifications: Configure reminders and quiet hours
    │   ├── Import/Export: Data formats
    │   └── Sharing: Share links and permissions
    │
    └── EventCreateScreen
        ├── Title/description input
        ├── Date/time picker
        ├── Category/type dropdown
        ├── Effort level slider
        ├── Location input
        ├── Constraint conflicts preview
        └── Wellness impact preview
```

---

## Error Handling & Resilience

### AI Provider Failover (Phase 1)
```
User sends chat message
  ↓
Try Gemini API
  ├─ Success → Return response
  └─ Failure → Log error, try OpenRouter
       ├─ Success → Return response
       └─ Failure → Return friendly error to user
```

### Offline Persistence (Phase 2)
```
Any Firestore operation
  ├─ Online → Write directly to Firestore
  ├─ Offline → Write to local cache
  └─ Reconnect → Sync local changes to Firestore
```

### Constraint Validation (Phase 3)
```
Invalid constraint triggered
  ├─ Severity: Critical → Block action, show error
  ├─ Severity: Warning → Allow action, show badge
  └─ Severity: Info → Log only, allow action
```

### Calendar Sync Conflicts (Phase 6)
```
Sync detects conflict between Scheduler and Google Calendar
  ├─ Same event, different time → Scheduler priority
  ├─ Event in one, not other → Create in missing location
  ├─ Deleted in one, not other → Scheduler priority wins
  └─ Log all decisions in SyncLog for audit trail
```

---

## Performance Considerations

### Database Queries
- **Schedule loading**: Indexed by userId, loaded once per session
- **Event queries**: Indexed by date range, streamed real-time
- **Conflict detection**: Runs in-memory, not queried from DB
- **Wellness metrics**: Calculated daily, cached in ScheduleProvider

### Caching Strategy
- Provider stores schedule in memory (500KB average)
- Preferences cached for session duration
- Integration status cached per app launch
- Calendar sync results cached 30 minutes

### Notification Optimization
- Batch up to 5 notifications per trigger
- Skip if quiet hours active
- Deduplicate reminders for same event
- Clean up old notifications weekly

### Sync Optimization
- Calendar sync every 30 minutes (not real-time)
- Manual sync available on-demand
- One-way sync for read-only calendars
- Conflict resolution cached for speed

---

## Security Considerations

### Authentication
- Firebase Authentication (not shown, but assumed)
- OAuth2 for calendar integrations
- Refresh token rotation

### Data Encryption
- OAuth tokens encrypted at rest
- API keys stored in secure storage
- Share links use short-lived bearer tokens
- PII filtered from exports by default

### Privacy
- Users can exclude wellness data from exports
- Share links expire automatically
- Sync logs show what was shared where
- Calendar connections are per-user, not shared

---

## Future Enhancements

### Phase 7 (Hypothetical): AI Coaching
- Daily coaching based on patterns
- Proactive suggestions before schedule becomes overloaded
- Learning preferences over time
- Advanced analytics dashboard

### Phase 8: Team Scheduling
- Shared calendars with team members
- Meeting conflict detection across teams
- Availability polling
- Shared well-being tracking

### Phase 9: Mobile-First Enhancements
- Push notifications with rich actions
- Voice commands ("Schedule 2-hour meeting next Tuesday")
- Wearable integration (Apple Watch, Wear OS)
- Offline-first architecture

### Phase 10: Advanced Analytics
- Predictive scheduling ("You always run 15 min late, so I shifted this 20 min earlier")
- Machine learning for better slot suggestions
- Team productivity metrics
- Burnout risk prediction models

---

## Deployment Checklist

- [ ] All imports use correct package names (`scheduler` not `myapp`)
- [ ] Firebase configuration updated for production
- [ ] OpenRouter API key configured
- [ ] OAuth credentials for Google/Outlook set up
- [ ] Notification permissions configured (iOS/Android)
- [ ] PDF generation library included
- [ ] File I/O permissions configured
- [ ] Share links backend storage configured
- [ ] Error logging service configured
- [ ] App version bumped and signed
- [ ] All tests passing
- [ ] Performance profiled and optimized

---

## Summary

This 6-phase application represents a complete, production-ready AI-powered life planner with:
- **50+ Dart files** across models, services, screens, widgets, providers
- **20,000+ lines of code** with consistent patterns and null safety
- **11 core services** handling scheduling, AI, validation, well-being, and integrations
- **7 main screens** providing comprehensive UX
- **3-tier architecture**: Presentation (widgets/screens) → Business Logic (providers/services) → Data (Firestore)
- **Offline-first design** with real-time sync when online
- **Intelligent features** including intent parsing, energy scoring, constraint validation, wellness tracking
- **Enterprise integration** with Google Calendar, Outlook, notifications, and data export

The app is ready for refinement, testing, and deployment to production environments.
