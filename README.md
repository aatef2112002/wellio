حط ده مكان الـ README:

# Wellio

A bilingual Arabic/English health companion app built with Flutter and Firebase.

## What it does

- Sign up and sign in with Firebase Authentication.
- A personal health profile: conditions, allergies and current medicines.
- Medicine reminders using timezone-aware local notifications.
- A disease and nutrition guide, loaded live from Cloud Firestore.
- Dark mode and full Arabic/English switching, Arabic by default.
- A separate admin app for managing the guide's content.

## Tech

Flutter and Dart, Firebase Authentication, Cloud Firestore, flutter_local_notifications with timezone, shared_preferences, flutter_localizations.

## Project structure

    lib/main.dart                 consumer app entry point
    lib/main_admin.dart           admin app entry point
    lib/auth_pages.dart           sign in, sign up, password reset
    lib/health_profile_page.dart  health profile form and reminder scheduling
    lib/medicine_reminders.dart   local notification scheduling
    lib/account_page.dart         account details
    lib/settings_page.dart        language, theme, reminder toggle
    lib/shared.dart               Firebase init and Firestore access
    lib/app_text.dart             Arabic and English strings
    assets/diseases.json          seed data for the guide

## Running it

Two entry points, one Firebase project.

    flutter pub get
    flutter run -t lib/main.dart
    flutter run -t lib/main_admin.dart

Run `flutterfire configure` first to generate your own lib/firebase_options.dart.

## Firestore rules

`firestore.rules` restricts each user to their own document and health subcollection, allows public read of the disease guide, and allows writes to it only from the admin account.

## Author

Ahmed Atef