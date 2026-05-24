# Streak Tracker

A habit-consistency tracker for iOS (and web). Built with Flutter + Firebase per the spec in `../Streak Tracker App Specifications.md.pdf`.

## What's in this folder

This is a complete Flutter app **source tree** — Dart code, pubspec, and tests. Because the build machine doesn't have Flutter or Xcode installed yet, the iOS native scaffolding (`ios/Runner.xcodeproj`, `Podfile`, etc.) hasn't been generated. The one-command step below regenerates it from your `pubspec.yaml` without touching `lib/` or `test/`.

## First-time setup (one-time on your Mac)

```bash
# 1. Install Flutter + Xcode + CocoaPods
brew install --cask flutter
sudo xcode-select --install            # or install full Xcode from the App Store
sudo gem install cocoapods

# 2. Verify
flutter doctor

# 3. From this directory, generate the iOS + web scaffolding
cd streak_tracker
flutter create --platforms=ios,web --org com.ameliaengineers .

# 4. Pull packages
flutter pub get
```

## Firebase setup (one-time)

```bash
# Install the Firebase CLI + FlutterFire CLI
brew install firebase-cli
dart pub global activate flutterfire_cli

# Log in, create a Firebase project, and wire it into the app
firebase login
flutterfire configure       # pick "Create new project" → enable iOS + web
```

In the [Firebase console](https://console.firebase.google.com):
- **Authentication** → Sign-in method → enable Email/Password, Google, and Apple.
- **Firestore Database** → create in production mode → paste the rules from `firestore.rules` below.
- Drop the generated `GoogleService-Info.plist` into `ios/Runner/` (FlutterFire does this for you).

## Run it

```bash
# iOS Simulator
open -a Simulator
flutter run -d "iPhone 15"

# Web
flutter run -d chrome
```

## Run tests

```bash
flutter test
```

The streak-engine test suite (`test/streak_engine_test.dart`) is the load-bearing safety net — it locks down the consistency rules from §4 of the spec for every schedule type.

## Project layout

```
lib/
  main.dart                       Firebase init, auth gate, app root
  app/
    router.dart                   go_router routes
    theme.dart                    Cupertino theme
  models/
    goal.dart                     Goal + Schedule (sealed) + Reward + GoalPhase
    log_entry.dart
    user_settings.dart
  services/
    auth_service.dart             FirebaseAuth (email, Google, Apple)
    goal_repository.dart          Firestore CRUD
    streak_engine.dart            PURE Dart — streak + per-day state
    notification_service.dart     flutter_local_notifications scheduling
  state/
    auth_provider.dart
    goals_provider.dart
  ui/
    auth/                         login + signup
    onboarding/                   3-step onboarding (skippable)
    home/                         home screen + goal card
    goal/                         create/edit form, detail+calendar+history,
                                  celebration, log-hours sheet
    settings/                     account + notifications
test/
  streak_engine_test.dart
```

## Firestore rules (paste into the console)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

## Spec coverage map

| Spec § | Where it lives |
|---|---|
| §2 Auth & onboarding | `lib/services/auth_service.dart`, `lib/ui/auth/*`, `lib/ui/onboarding/*` |
| §3 Goals (schedule types, reward, target duration) | `lib/models/goal.dart`, `lib/ui/goal/goal_form_screen.dart` |
| §3 Logging (tap, hours, 7-day retro) | `lib/ui/home/goal_card.dart`, `lib/ui/goal/log_hours_sheet.dart` |
| §4 Streaks (with miss-2-resets rule, per type) | `lib/services/streak_engine.dart` + `test/streak_engine_test.dart` |
| §5 Lifecycle (complete/continue/edit/archive/delete) | `lib/services/goal_repository.dart`, `lib/ui/goal/celebration_screen.dart` |
| §6 Goal history (phases + edits) | `lib/ui/goal/goal_history_view.dart` |
| §7 Calendar (Logged/Missed/Not required) | `lib/ui/goal/goal_calendar.dart` |
| §8 Notifications (default + per-goal override) | `lib/services/notification_service.dart`, `lib/ui/settings/notifications_screen.dart` |
| §9 Home screen + goal card spec | `lib/ui/home/home_screen.dart`, `lib/ui/home/goal_card.dart` |
