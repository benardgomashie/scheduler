# Blueprint: Scheduler - Life-Aware AI Planner

## Product Vision

Scheduler is an AI planner that builds realistic schedules from natural conversation.

It is not just a task calendar. It accounts for human constraints that are often left out of planners, including sleep, meals, commute/travel, recovery, family/social commitments, spiritual activities, and focus capacity.

### Positioning

Scheduler helps users plan around real life, not around empty calendar slots.

## Problem Statement

Most planners only schedule what users explicitly type. This leads to overbooking, burnout, and low adherence because invisible constraints are ignored.

Scheduler solves this by:
- Inferring missing but necessary time blocks.
- Protecting core life needs.
- Balancing priorities across life categories.
- Re-optimizing when plans change.

## Core Product Principles

- Human-first scheduling: Tasks are planned within biological, social, and practical limits.
- Minimal user effort: The AI makes safe assumptions and asks only when uncertainty is high.
- Transparency: The user can always see why a schedule decision was made.
- Adaptation over time: Scheduling quality improves as the system learns user patterns.

## Life Constraint Model

The engine must treat the following as first-class constraints:
- Sleep windows and minimum sleep duration
- Meal windows and meal duration
- Travel/commute buffer before and after location-based events
- Break and decompression time between cognitively intense blocks
- Fixed commitments (work shifts, classes, appointments, worship, family obligations)
- Personal preferences (morning/evening productivity, focus duration, preferred work hours)

### Constraint Priority Order

1. Hard constraints: fixed events, time boundaries, non-negotiable commitments
2. Health constraints: sleep minimums, meal windows, recovery and breaks
3. Capacity constraints: energy patterns, attention limits, context-switch cost
4. Goal constraints: user priorities (work, study, health, social, spiritual, personal growth)
5. Optimization constraints: convenience, batching, preference matching

## Scheduling Engine Logic

Instead of "find empty space and fill it," the planner should:

1. Ingest events, tasks, and user intent from chat.
2. Classify items into fixed vs flexible and estimate effort/duration.
3. Reserve required life constraints (sleep, meals, travel, breaks).
4. Model user energy profile by time of day and day of week.
5. Place deep work/study into high-energy windows.
6. Place lower-intensity tasks into lower-energy windows.
7. Add buffer time to reduce cascading delays.
8. Detect conflicts and explain tradeoffs.
9. Rebalance automatically when new items are added.
10. Present suggestions with rationale and allow quick user override.

## Orchestration Architecture

To avoid fragmented decision logic, the planning pipeline should be coordinated by a single orchestration layer:

```text
LifePlanningOrchestrator
- parseUserIntent()
- buildOrUpdateConstraintProfile()
- estimateDurations()
- generateOrRepairSchedule()
- generateUserExplanation()
```

### Service Responsibilities

- `generative_ai_service.dart`: LLM calls for intent extraction, clarifications, and explanation language.
- `constraint_engine_service.dart`: Validates hard and health constraints, detects violations.
- `scheduling_engine.dart`: Placement, optimization, and conflict resolution logic.
- `schedule_service.dart`: Persistence-facing orchestration helpers and transaction boundaries.
- `life_planning_orchestrator.dart` (new): Single entry point for planning/replanning flows.

## Duration Estimation Model

Duration estimation should be explicit, configurable, and learnable.

### Base Heuristics (initial defaults)

- Meeting: 60 minutes + 15 minutes prep/buffer
- Deep work: 90 minutes blocks
- Study: 90 minutes blocks
- Workout: 75 minutes + commute buffers
- Meal: 45 minutes
- Admin/light tasks: 30 minutes

### Estimation Layers

1. Category default baseline (cold start)
2. User override (explicit duration)
3. Context multipliers (location change, time of day, weekday/weekend)
4. Historical adjustment from user completion behavior

### Guardrails

- Minimum block length: 15 minutes
- Maximum uninterrupted deep block: configurable (default 120 minutes)
- Automatic split when estimated duration exceeds available healthy focus window

## Re-Optimization Triggers

The planner should rebalance on specific events, not only manual requests.

### Trigger Events

- New event or task created
- Existing event updated or deleted
- Event completed later than planned
- Event skipped/cancelled
- User marks low energy/high fatigue
- Sleep deficit threshold breached
- Start-of-day refresh
- Weekly planning reset

### Rebalance Policy

- Minor drift: local repair around affected window
- Major drift: regenerate day plan
- Repeated instability across days: regenerate rolling 7-day plan

## AI Behavior Requirements

- Infer invisible tasks when reasonable (prep, travel, cooldown).
- Ask clarification only when assumptions could materially change output.
- Surface sustainability warnings (for example, overloaded days or repeated sleep deficits).
- Recommend alternatives rather than only reporting conflicts.
- Track and report category balance weekly (work, study, health, social, spiritual, rest).

## Adherence Feedback Loop

The system should learn from what users actually do, not only from planned schedules.

### Signals

- Planned vs actual start/end time
- Completion rate by category and time window
- Repeated postponement patterns
- Frequent cancellations by task type/time
- Manual edits after AI plan generation

### Adaptive Updates

- Shift preferred work/study windows based on sustained behavior
- Adjust duration defaults per category for each user
- Reduce load when repeated overload is detected
- Reposition tasks to higher-adherence slots

### Feedback Outputs

- Weekly adherence summary
- Schedule quality score (realism + completion + overload)
- Suggested preference updates requiring one-tap confirmation

## Current Build Status

### Completed (Phase 1 Foundation)
- Chat interface and message flow
- Firebase Gemini integration
- OpenRouter fallback integration
- Light/dark theme support

### Completed (Phase 2 Schedule Data Layer)
- Schedule and event models
- Calendar and list views
- Event CRUD flows
- Firestore persistence
- Event status lifecycle (pending, completed, cancelled)

### Completed (Phase 3 Constraint Engine)
- Hard constraint handling
- Sleep, meal, travel, and break validation
- Conflict detection with rationale and severity levels
- Automatic conflict validation on schedule changes
- Conflict UI and display

### Completed (Phase 4 Intelligence & Personal Rhythm)
- AI intent parsing from natural language
- Energy-aware scheduling optimization
- Circadian rhythm and energy profiling
- Intelligent time slot suggestions with scoring

### Completed (Phase 5 Well-being & Sustainability)
- Burnout risk and overload detection
- Weekly life-balance scoring
- Recovery recommendations and insights
- Adherence tracking and pattern learning
- Comprehensive wellness dashboard

## Updated Development Roadmap

### Phase 1: Foundation ✅ COMPLETED
- Chat-first UX
- AI provider integration and fallback
- Core app theming and messaging components

### Phase 2: Scheduling Data and UI ✅ COMPLETED
- Event, schedule, and preferences schema
- Calendar + agenda/list interfaces
- Event creation/editing/status updates
- Firestore read/write and sync basics

### Phase 3: Constraint Engine 🔄 IN PROGRESS
- Hard constraint handling ✅
- Sleep, meal, travel, and break validation ✅
- Conflict detection with rationale ✅
- Automatic validation on schedule changes ✅
- Conflict resolution suggestions ✅
- Auto-rebalancing after changes ✅

### Phase 4: Intelligence and Personal Rhythm ✅ COMPLETED
- Intent extraction and schedule generation from natural language ✅
- Energy-aware placement of tasks ✅
- Pattern learning by day/time/context ✅
- Personalized defaults and adaptive suggestions ✅

**Deliverables:**
- `lib/models/intent.dart` - SchedulingIntent and EventSuggestion models
- `lib/services/energy_scorer.dart` - Circadian rhythm and energy profiling
- `lib/services/intent_parser_service.dart` - AI-powered NLP parsing with fallback
- `lib/services/scheduling_optimizer_service.dart` - Optimal slot suggestion engine
- `lib/widgets/event_suggestions_widget.dart` - Suggestions UI and full suggestions screen
- Updated `lib/screens/chat_screen.dart` - Intent parsing and suggestion integration
- Updated `lib/providers/schedule_provider.dart` - userPreferences and constraintProfile getters
- Updated `lib/widgets/message_input.dart` - Loading state support

**Key Features:**
- Extracts scheduling intent from chat messages (title, duration, category, effort)
- Generates 5+ time slot suggestions scored by energy match, constraints, preferences
- Circadian rhythm modeling (early bird, morning person, balanced, night owl, nocturnal)
- Energy fatigue adjustment based on recent task completion
- Preference-based scoring (work style, task category affinity)
- Suggestions UI with detailed breakdown of energy/constraint/preference scores
- Full-screen suggestions view with considerations and breakdown metrics

### Phase 5: Well-being and Sustainability ✅ COMPLETED
- Burnout risk and overload detection ✅
- Weekly life-balance scoring ✅
- Recovery recommendations ✅
- Adherence tracking and schedule quality feedback ✅

**Deliverables:**
- `lib/models/wellness_metrics.dart` - BurnoutMetrics, LifeBalanceScore, AdherenceMetrics, WellnessSummary models
- `lib/services/wellness_service.dart` - Calculates burnout score, life balance across categories, adherence rate
- `lib/services/adherence_tracker_service.dart` - Records actual vs planned events, learns timing patterns
- `lib/widgets/wellness_dashboard_widget.dart` - Displays all wellness metrics in card-based dashboard
- `lib/screens/wellness_screen.dart` - Full wellness insights screen with overview, patterns, and recommendations tabs
- Updated `lib/providers/schedule_provider.dart` - Wellness tracking integration, event completion recording
- Updated `lib/screens/schedule_screen.dart` - Added wellness button in AppBar, navigates to WellnessScreen

**Key Features:**
- Burnout scoring (0-1 scale) based on work hours, sleep deficit, consecutive high-load days
- 5 burnout levels: healthy, caution, warning, critical
- Life balance tracking: work, study, health, social, spiritual, rest, personal
- Per-category adherence rates and on-time completion metrics
- Timing pattern learning: identifies optimal hours for task types
- Daily wellness check-ins (energy, mood, stress, sleep quality)
- Comparative analysis with learning adjustments
- Weekly wellness summary with top insights and action items
- Comprehensive dashboard with burnout gauge, balance scores, adherence metrics
- Three-tab wellness screen: Overview, Patterns, Recommendations

### Phase 6: Integrations and Advanced Features ⏳ PLANNED
- Google Calendar and Outlook sync
- Notification and reminder orchestration
- Wearable/health signals (optional)
- Shared schedules and collaboration support

## Architecture Overview

### Key Data Models

```text
Schedule
- id
- userId
- timezone
- events: List<Event>
- constraints: ConstraintProfile
- preferences: UserPreferences
- createdAt
- updatedAt

Event
- id
- title
- description
- category (work, study, health, social, spiritual, rest, personal)
- type (fixed, flexible, recurring)
- startTime
- endTime
- location
- effortLevel
- status (pending, completed, cancelled)
- metadata

ConstraintProfile
- minimumSleepHours
- mealWindows
- commuteDefaults
- breakRules
- fixedCommitments

UserPreferences
- preferredWorkHours
- focusBlockDuration
- preferredTaskTimes
- notificationSettings
- planningStyle
```

### Technology Stack

- Frontend: Flutter (Material 3)
- State management: Provider (current), evaluate Riverpod for scaling
- AI/LLM: Firebase Gemini primary, OpenRouter fallback
- Persistence: Firestore
- Local settings cache: SharedPreferences
- Network: `http`
- Notifications: `flutter_local_notifications` (planned)

### Planned File Structure

```text
lib/
- models/
  - chat_message.dart
  - event.dart
  - schedule.dart
  - constraint_profile.dart
  - user_preferences.dart
- screens/
  - chat_screen.dart
  - schedule_screen.dart
  - calendar_screen.dart
  - settings_screen.dart
- services/
  - generative_ai_service.dart
  - schedule_service.dart
  - firestore_service.dart
  - life_planning_orchestrator.dart
  - constraint_engine_service.dart
  - notification_service.dart
- widgets/
  - chat_message_widget.dart
  - message_input.dart
  - calendar_widget.dart
  - event_card.dart
  - schedule_view.dart
- constants/
  - api_keys.dart
- utils/
  - date_utils.dart
  - scheduling_engine.dart
- main.dart
- theme.dart
- firebase_options.dart
```

## Success Metrics

- Scheduling realism: percentage of plans that include required life constraints
- User adherence: planned vs completed events ratio
- Overload reduction: fewer days that exceed healthy workload thresholds
- Conflict quality: percentage of conflicts resolved by AI suggestions
- Personalization quality: improved acceptance rate of AI-proposed schedules over time
- Reliability: successful AI response rate with provider fallback support

## MVP Validation Goal

Primary MVP question:

Can Scheduler generate a realistic daily plan that users accept with minimal manual editing?

### MVP Acceptance Targets

- At least 70% of generated day plans accepted with only minor edits
- At least 80% of accepted plans include core life constraints (sleep, meals, buffers)
- Median manual edit time under 5 minutes per generated day plan

## Operational Notes

- Do not hardcode production API keys in source control.
- Keep key management environment-based for non-local builds.
- Keep AI scheduling decisions explainable in UI for trust and debugging.
