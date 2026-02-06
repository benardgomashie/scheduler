
# Blueprint: Scheduler - AI Life Planner

## Overview

Scheduler is an AI-powered life planner that automatically builds and maintains a user's schedule through a conversational chat interface. Unlike traditional calendar or to-do list apps, Scheduler understands natural language, learns user patterns, and prioritizes well-being by treating sleep as a first-class citizen. The AI makes intelligent assumptions to reduce the user's cognitive load and proactively offers suggestions to optimize their schedule.

## Style, Design, and Features

### Theming and UI

*   **Theme:** A centralized theme is defined in `lib/theme.dart` using `ThemeData` with both light and dark modes.
*   **Color Scheme:** The color scheme is generated from a seed color (`Colors.deepPurple`) using `ColorScheme.fromSeed` for a Material 3 look and feel.
*   **Typography:** Custom fonts are implemented using the `google_fonts` package, with specific styles for different text elements.
*   **Chat Interface:** The main screen is a chat interface (`lib/screens/chat_screen.dart`) with a message input field.
*   **Theme Toggle:** A button in the app bar allows users to toggle between light and dark modes.

### Firebase Integration and Generative AI

*   **Firebase Project:** The app is connected to the Firebase project `scheduler-91ec5`.
*   **Firebase App:** A web app named `scheduler_app` has been created in the Firebase project.
*   **Firebase Dependencies:** The `firebase_core` and `firebase_ai` packages have been added to the project.
*   **Firebase Initialization:** The app initializes Firebase in `lib/main.dart` using the generated `firebase_options.dart` file.
*   **Generative AI Service:** A service in `lib/services/generative_ai_service.dart` interacts with the Gemini API via `firebase_ai`.
*   **Chat Functionality:** The chat screen is fully connected to the AI service, allowing users to send messages and receive AI-generated responses.

## Current Plan

**Firebase Integration and Generative AI - COMPLETED**

1.  **Add Firebase Dependencies:** Added `firebase_core` and `firebase_ai` to `pubspec.yaml`.
2.  **Initialize Firebase:** Initialized Firebase in `lib/main.dart`.
3.  **Implement Generative AI Service:** Created a service to interact with the Gemini API.
4.  **Update Chat Screen:** Connected the UI to the AI service.
5.  **Enable Firebase in the Project:** Configured the Flutter project to connect to the `scheduler-91ec5` Firebase project.
