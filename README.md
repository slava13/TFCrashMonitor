# Crash Monitor

Crash Monitor is a macOS menu bar app for watching TestFlight crash submissions from App Store Connect. It lets you connect one app once, poll for new crash reports on a schedule, filter by build, and receive desktop notifications when new crashes appear.

![Crash Monitor screenshot](docs/images/image.png)

## What It Does

- Polls App Store Connect for recent beta crash submissions.
- Tracks which crashes are new since the last refresh.
- Supports monitoring all builds or a specific build version.
- Sends local macOS notifications for newly discovered crashes.
- Provides a lightweight onboarding flow plus a Preferences screen for updates later.
- Exposes a menu bar view for quick review and crash log download.

## Product Flow

1. Launch the app and complete onboarding with your App Store Connect API credentials.
2. Select your `.p8` private key file.
3. Save setup and optionally grant notification permission.
4. The app starts polling App Store Connect immediately, then repeats on the configured interval.
5. New crashes are highlighted in the menu bar UI and can also trigger a local notification.

## Requirements

- macOS
- Xcode 16 or later recommended
- An App Store Connect API key with:
  - `Key ID`
  - `Issuer ID`
  - `.p8` private key file
- Your target App Store `App ID`

## Setup

During onboarding or later in Preferences, provide:

- `App ID`: the numeric App Store Connect app identifier
- `Key ID`: the 10-character API key identifier
- `Issuer ID`: the API issuer UUID
- `Private Key (.p8)`: the key file downloaded from App Store Connect

Optional configuration:

- `Build filter`: leave empty to monitor all builds, or enter a specific build version
- `Polling interval`: selectable in Preferences
- `Notifications`: enabled after permission is granted

## Build

```sh
cd CrashMonitor
xcodebuild -project CrashMonitor.xcodeproj -scheme CrashMonitor -configuration Debug build
```

Open the Xcode project at:

```text
CrashMonitor/CrashMonitor.xcodeproj
```

## Architecture Overview

The app is a SwiftUI macOS app built around a small composition root and coordinator-driven flow.

- `CrashMonitorAppCompositionRoot` wires repositories, services, view models, and coordinators.
- `CrashMonitorAppCoordinator` owns startup, onboarding presentation, polling, refresh, and menu/preferences coordination.
- `OnboardingFlowCoordinator` handles credential entry, private key selection, permission request timing, and completion.
- `CrashMonitoringService` fetches crashes, resolves build filters, and determines which crashes are newly discovered.
- `DefaultRefreshCrashFeedUseCase` persists the resolved build ID after each refresh.
- `CrashPollingScheduler` runs the refresh loop on the configured interval.
- `CrashNotificationManager` and `LocalNotificationService` request notification authorization and deliver local macOS notifications.

## Storage

Current local persistence uses `UserDefaults`.

- App Store Connect credentials are currently base64-obfuscated before being stored in `UserDefaults`.
- Monitoring configuration such as app ID, build filter, polling interval, notification toggle, and resolved build ID is also stored in `UserDefaults`.

Important note: this is convenient for local development, but not the final security model. A future migration to Keychain is planned for credentials.

## Polling Behavior

- The first refresh runs immediately when polling starts.
- Later refreshes run on the selected interval.
- If the monitored app ID or build filter changes, the known-crash cache is reset so the app can establish a fresh baseline.
- The initial fetch establishes baseline state and does not mark existing crashes as new.
- Only crashes discovered after the baseline refresh are treated as new and eligible for notification/badging.

## Notifications

- Notification permission is requested after successful first-time setup, not on first launch.
- If permission is granted, the app can send local notifications for new crashes.
- A single crash notification includes reporter email and comment when available.
- Multiple new crashes are grouped into a count-based notification.

## Project Layout

```text
CrashMonitor/
├── CrashMonitor/
│   ├── CrashMonitor/
│   │   ├── App/
│   │   ├── AppStoreConnect/
│   │   ├── Models/
│   │   ├── Services/
│   │   ├── Support/
│   │   ├── UseCases/
│   │   ├── ViewModels/
│   │   └── Views/
│   ├── CrashMonitorTests/
│   └── CrashMonitor.xcodeproj/
├── Design/
└── Tools/
```

## Notes For Development

- Available polling intervals are currently defined in code as `1`, `15`, `20`, `25`, and `30` minutes.
- The fetch limit is currently `50` crash submissions per refresh.
- JWT tokens minted for App Store Connect currently use a 10-minute expiration window.

## Roadmap

- Move stored credentials from `UserDefaults` to Keychain.
- Expand notification and crash triage controls.
- Add stronger automated test coverage around onboarding, polling, and menu bar state.
