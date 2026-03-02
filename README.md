# Scheduler

Scheduler is a life-aware AI planner built with Flutter.

It helps users plan around real human constraints, not just task lists. The assistant can account for sleep, meals, commute buffers, breaks, fixed commitments, and energy patterns while generating and adjusting schedules through chat.

## Why Scheduler

Most planners only place what users type and ignore invisible constraints. Scheduler is designed to reduce overbooking and improve adherence by automatically considering practical and well-being factors.

## Current Product Direction

- Chat-first scheduling UX
- AI-backed conversational planning
- Life-constraint-aware scheduling model
- Rebalancing when plans change

## Current Status

Completed:
- Flutter chat interface
- Firebase Gemini integration
- OpenRouter fallback integration
- Light/dark theme support

In progress:
- Schedule and event data models
- Calendar and agenda views
- Event CRUD and status management
- Firestore persistence layer

## Core Scheduling Constraints

The planner is being designed to account for:
- Sleep windows and minimum sleep
- Meal windows
- Travel/commute time
- Breaks and decompression
- Fixed commitments
- User productivity preferences

## Tech Stack

- Flutter (Material 3)
- Firebase (`firebase_core`, `firebase_ai`)
- OpenRouter fallback via `http`
- Firestore (planned/in progress)
- SharedPreferences (planned/in progress)

## Project Structure (Planned)

```text
lib/
- models/
- screens/
- services/
- widgets/
- constants/
- utils/
- main.dart
- theme.dart
- firebase_options.dart
```

## Setup

1. Install Flutter SDK and platform dependencies.
2. Run `flutter pub get`.
3. Configure Firebase for your target platforms.
4. Provide API credentials for AI providers.
5. Run the app with `flutter run`.

## Security Notes

- Do not commit production API keys.
- Use environment-based or secure secret management for non-local builds.

## Roadmap (High Level)

1. Scheduling data layer and calendar UI
2. Constraint engine (sleep, meals, travel, breaks)
3. Personal rhythm learning and adaptive suggestions
4. Well-being and sustainability metrics
5. Calendar integrations and automation

## Documentation

- Product blueprint: `blueprint.md`
