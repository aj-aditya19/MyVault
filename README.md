<div align="center">

<img src="MyVault_%20Organised%20Life%2C%20Securely.png" alt="MyVault: Organised Life, Securely" width="100%"/>

**Tasks, study, money and schedule in one offline-first app, built with Flutter and Firebase.**

[Download](#download) • [Features](#features) • [Screenshots](#screenshots) • [Architecture](#architecture) • [Setup](#setup) • [Security](#security)

</div>

## Download

- [Android APK](https://github.com/aj-aditya19/MyVault/releases/download/v.22.12/MyVault.apk): allow **Install unknown apps** when asked.
- [Windows](https://github.com/aj-aditya19/MyVault/releases/download/v.21.9/MyVault-exe.zip): if SmartScreen appears, choose **More info**, then **Run anyway**.

Release builds may not include the newest features. Build from source to get them all.

## Features

| Area         | What you can do                                                                  |
| ------------ | -------------------------------------------------------------------------------- |
| **Tasks**    | Daily and weekly tasks with priority and history, constant goals, daily check-in |
| **Study**    | Log sessions by subject and topic, view charts and totals                        |
| **Money**    | Weekly budget by category, account sectors, earnings, history                    |
| **Schedule** | Week, month and day views with reminders                                         |
| **Journal**  | Daily diary, wins and failures, plus and negative points                         |
| **Progress** | Daily and monthly streaks for tasks, study and earnings                          |
| **Personal** | Projects, quotes and values                                                      |

- **Date ranges:** totals and histories show this year by default. You can also pick days, weeks, months, last year, all time or custom dates.
- **Weeks:** every week runs Friday to Thursday.
- **Lock:** PIN or biometrics for private sections.
- **Sync:** optional. The app works without an account.

## Screenshots

|                                  Dashboard                                  |                                Tasks                                |                                 Schedule                                  |                                Money                                |
| :-------------------------------------------------------------------------: | :-----------------------------------------------------------------: | :-----------------------------------------------------------------------: | :-----------------------------------------------------------------: |
| <img src="app/docs/screenshots/dashboard.png" width="180" alt="Dashboard"/> | <img src="app/docs/screenshots/tasks.png" width="180" alt="Tasks"/> | <img src="app/docs/screenshots/schedule.png" width="180" alt="Schedule"/> | <img src="app/docs/screenshots/money.png" width="180" alt="Money"/> |

## Architecture

```mermaid
flowchart LR
    UI[Screens] --> SS[StorageService]
    UI --> U[Week, date range and streak helpers]
    SS --> F[(AES-encrypted files)]
    SS <--> SM[SyncManager]
    SM <--> C[(Cloud Firestore)]
    UI --> P[PIN gate]
    R[Reminder service] --> SS
    R --> N[Notifications]
```

### Saving and syncing

```mermaid
sequenceDiagram
    participant UI as Screen
    participant SS as StorageService
    participant D as Device
    participant SM as SyncManager
    participant C as Firestore
    UI->>SS: write(box, value)
    SS->>D: encrypt and save
    SS->>SM: sync box
    SM->>C: upload when signed in and online
    C-->>SM: newer data
    SM-->>SS: merge by updatedAt
```

A detailed map of functions, data types and connections is in [FigJam](https://www.figma.com/board/db7fISWktF2jRhToOiJ9vd).

### Project structure

```text
app/
├── assets/
│   ├── points.json          # Your plus and negative points
│   └── data/                # Motivation messages
└── lib/
    ├── main.dart, myapp.dart
    ├── core/                # models, services, utils, widgets
    ├── Screens/             # Auth, Dashboard, Task, Study, Money,
    │                        # Schedule, Journal, Project, Quotes, Values
    ├── Other/               # App bar, drawer, navigation, settings
    └── theme/
```

## Setup

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install). A Firebase project is needed for sign-in and sync.

```bash
git clone https://github.com/aj-aditya19/MyVault.git
cd MyVault/app
flutter pub get
```

1. Create `app/.env` and add it to `.gitignore`:

   ```env
   FIREBASE_WEB_API_KEY=your_web_api_key
   FIREBASE_ANDROID_API_KEY=your_android_api_key
   FIREBASE_IOS_API_KEY=your_ios_api_key
   FIREBASE_WINDOWS_API_KEY=your_windows_api_key
   ```

2. Declare the assets in `pubspec.yaml`:

   ```yaml
   flutter:
     assets:
       - .env
       - assets/data/motivation_messages.json
       - assets/points.json
   ```

3. In Firebase, enable **Email/Password** sign-in and create a **Firestore** database. Then run `flutterfire configure`.
4. Start the app with `flutter run`.

### Points file

```json
{
  "plus": [{ "title": "Woke up on time", "points": 5 }],
  "negative": [{ "title": "Skipped exercise", "points": 3 }]
}
```

Rebuild the app after changing this file.

## Security

- Local data files are AES-encrypted. The key is currently built into the app, so this is not strong protection against someone who has the source code.
- The PIN is kept in the platform's secure storage.
- Without sign-in, your data is not synced to the cloud.
- Cloud data is not encrypted by the app before upload. Set Firestore rules so that each user can read only their own data.

## Contributing

Fork the repository, create a branch, commit your changes and open a pull request.
