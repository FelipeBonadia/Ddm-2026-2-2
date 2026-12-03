# ReadFlow

A personal reading companion for organizing your library, recording reading sessions, tracking reading goals, and saving notes.

Made by Felipe Bonadia and Rick Robert

Built with **Flutter**, **Riverpod**, **GoRouter**, **SharedPreferences**, **Firebase Authentication**, and **Cloud Firestore**.

## Getting Started

### Prerequisites

- Flutter SDK
- Firebase CLI
- FlutterFire CLI

### Run locally

```powershell
flutter pub get
flutter gen-l10n
flutter run -d chrome
```

## Development

### Analyze and test

```powershell
flutter analyze
flutter test
```

## Data and Authentication

- **Guest users:** Books, reading sessions, notes, and goals are stored locally using SharedPreferences.
- **Authenticated users:** Data is synchronized with Cloud Firestore under `users/<uid>/books`, `readingSessions`, and `notes`. The profile document stores the user's email, preferences, and reading goals.
- **Data migration:** Guest records use stable IDs and are removed locally only after all cloud writes succeed. Failed migrations can safely be retried.
- **Authentication:** Email/password, Google sign-in, password recovery, account deletion, and guest access are supported.

Before using account features, enable **Email/Password** and **Google** under:

`Firebase Console > Authentication > Sign-in method`

### Firebase configuration

The web application is registered in the Firebase project `focusflow-fc395`.

Generated Firebase options are available in `lib/firebase_options.dart`.

To regenerate them:

```powershell
flutterfire configure --project=focusflow-fc395 --platforms=web
```

Additional configuration:

- Set a support email for Google sign-in.
- Add the production hostname under `Authentication > Settings > Authorized domains`.
- The default Firestore database already exists.

Deploy the user-isolated Firestore rules:

```powershell
firebase deploy --only firestore:rules --project=focusflow-fc395
```

### Data compatibility

Previous FocusFlow task data is left untouched on-device. Tasks cannot be reliably converted into books.

## Web Deployment

Build the production web application:

```powershell
flutter build web --release
```

Deploy to Firebase Hosting:

```powershell
firebase deploy --only hosting --project=focusflow-fc395
```

**Production URL:** https://focusflow-fc395.web.app

Hosting rewrites are configured to support direct navigation to book details.

## Project Structure

| Directory / File | Description |
|---|---|
| `lib/models/` | Books, reading sessions, notes, and goals |
| `lib/services/read_repository.dart` | Guest storage, Firestore access, and data migration |
| `lib/providers/` | Reading data, timer, authentication, and settings state |
| `lib/pages/` | Home, library, book details, reading, notes, statistics, login, and settings |
| `lib/l10n/*.arb` | Localization resources for 23 supported locales |
| `lib/l10n/gen/` | Generated localization files |
