# DormNet Mini — Project Context

## 1. Project Overview

DormNet Mini is an Android-only Flutter application that monitors Wi-Fi interface traffic through manually controlled sessions.

The application allows users to:
- Monitor download and upload traffic.
- Start and stop usage sessions manually.
- Save Wi-Fi network profiles and reuse them.
- Select a saved network to classify a session.
- View usage summaries for selected periods.
- Review previous sessions with network and date filters.

**Core principle:** Keep the MVP simple, local-first, reliable, and focused on essential functionality.

## 2. Final MVP Scope

The MVP has exactly two main screens:

1. Dashboard
2. History

Network management is integrated into Dashboard. There is no separate Networks screen.

### Included Features

- Wi-Fi interface traffic monitoring.
- Manual Start / Stop sessions.
- Live download, upload, total usage, and duration.
- Manually saved Wi-Fi network profiles.
- Reuse previously saved networks.
- Select a saved network before starting a session.
- Link each session to a selected network using `networkId`.
- Local session history.
- History filters by network and date range.
- Dashboard usage overview with a period filter.
- Simple usage chart in Dashboard.
- Local SQLite persistence using Drift.

### Out of Scope

Do not implement these features in the MVP:

- Authentication or user accounts.
- Backend, cloud synchronization, or remote database.
- Mobile data monitoring.
- Per-application traffic tracking.
- Monitoring other devices.
- Automatic Wi-Fi connection.
- Automatic SSID discovery.
- Notifications or background usage alerts.
- Usage limits / data caps.
- Multi-dorm support.
- A separate Networks screen.
- A separate Statistics screen.
- Advanced analytics or complicated charting.

## 3. Important Traffic Measurement Limitation

The Android native implementation currently uses:

`TrafficStats.getRxBytes("wlan0")`

`TrafficStats.getTxBytes("wlan0")`

These counters measure cumulative traffic for the Wi-Fi network interface, not traffic isolated to a specific SSID.

**Selecting a saved network does NOT isolate or attribute traffic to that network.**

The selected network is organizational metadata used to classify sessions.

Display this disclaimer in an appropriate location:

"Traffic is measured for the entire Wi-Fi interface. Selecting a network is used only to organize sessions and does not isolate traffic for that network."

Additional considerations:
- The interface name may vary between Android devices.
- Counters may be unavailable on some devices.
- Handle unsupported or unavailable counters gracefully.
- Do not claim per-network traffic measurement.
- Network-based summaries represent sessions classified by the user's selected network, not verified SSID-specific traffic.

## 4. Technology Stack

- Flutter / Dart for the application.
- Kotlin for native Android traffic access.
- MethodChannel for Flutter-native communication.
- Drift + SQLite for local persistence.
- ChangeNotifier for lightweight state management.

Avoid introducing unnecessary dependencies or architectural complexity.

Do not add Bloc, Cubit, Riverpod, Provider, or a dependency injection framework.

## 5. Architecture

Use a lightweight Feature-First architecture.

Suggested structure:

```text
lib/
├── main.dart
├── core/
│   ├── database/
│   ├── services/
│   └── utils/
├── models/
├── repositories/
├── features/
│   ├── dashboard/
│   │   └── widgets/
│   └── history/
│       └── widgets/
└── shared/
    └── widgets/
```

Keep code readable and responsibilities clear. Do not create extra abstraction layers unless they solve an actual problem.

## 6. Native Android Integration

Package name:

`com.dormnet.dormnet_mini`

MethodChannel:

`com.dormnet/device`

Method:

`getWifiTraffic`

The existing Kotlin implementation returns:
- `downloadBytes`
- `uploadBytes`
- `available`

Existing implementation:

```kotlin
val rx = TrafficStats.getRxBytes("wlan0")
val tx = TrafficStats.getTxBytes("wlan0")

val supported = rx != TrafficStats.UNSUPPORTED.toLong() &&
                tx != TrafficStats.UNSUPPORTED.toLong()

return mapOf(
    "downloadBytes" to rx,
    "uploadBytes" to tx,
    "available" to supported
)
```

Flutter service communicates through:

```dart
static const platform = MethodChannel('com.dormnet/device');

platform.invokeMapMethod<String, dynamic>('getWifiTraffic');
```

The native implementation has already been tested successfully on an OPPO CPH2687 device.

Do not modify the native implementation unless a real issue requires it.

Kotlin changes require a full rebuild. Hot reload is not sufficient.

## 7. Saved Networks — Business Logic

Users manually add a Wi-Fi network name once.

Example:
- Dorm WiFi
- Home WiFi
- University WiFi

Rules:

1. A saved network remains stored locally until explicitly deleted.
2. Users can select an existing saved network before starting a new session.
3. Users do not need to enter the same network name again.
4. Users can add another network whenever they need to.
5. Prevent duplicate names after trimming whitespace and comparing case-insensitively.
6. Reject empty network names.
7. Do not automatically detect or connect to Wi-Fi networks.
8. Do not allow changing the selected network during an active session.
9. A session references its selected network through `networkId`.
10. Saved networks exist independently of sessions.

Network management must be accessible from Dashboard, preferably through a network selector and an Add Network action.

Do not create a separate Networks screen.

Deleting a network must not accidentally delete its historical sessions. Use a safe relationship strategy, such as a nullable foreign key with appropriate deletion behavior.

Network deletion is optional for the MVP. Do not implement it unless necessary.

## 8. Database Design

Use Drift with SQLite.

### Networks Table

Fields:
- `id`
- `name`
- `createdAt`

Network names must be unique case-insensitively after trimming whitespace.

### Sessions Table

Create this table in Phase 4 when session persistence is implemented.

Suggested fields:
- `id`
- `networkId`
- `startedAt`
- `endedAt`
- `downloadBytes`
- `uploadBytes`
- `totalBytes`
- `durationSeconds`

Requirements:
- Each completed session references the selected saved network.
- Preserve historical sessions if a network is deleted.
- Store timestamps consistently.
- Store traffic values as bytes.
- Calculate total usage from download and upload values.
- Handle unfinished or interrupted sessions safely if applicable.

## 9. Session Lifecycle and Traffic Calculation

A session is started manually after the user selects a saved network.

### Starting a Session

1. Ensure there is no active session.
2. Ensure the selected network is valid.
3. Read the initial traffic snapshot.
4. Verify that traffic counters are available.
5. Save initial download and upload baselines.
6. Reset session usage counters to zero.
7. Record the start time.
8. Start periodic polling.

### During a Session

Read traffic snapshots periodically.

Calculate the difference between the current cumulative counter and the previous baseline:

`delta = currentCounter - previousCounter`

Add valid deltas to the session accumulator and update the baseline.

If a counter decreases:
- Update the baseline to the new counter.
- Do not add a negative delta.
- Preserve previously accumulated session usage.

Avoid overlapping polling calls.

Handle unavailable snapshots and platform errors safely.

### Stopping a Session

1. Prevent additional polling.
2. Wait for any ongoing polling operation to finish.
3. Take a final traffic snapshot when possible.
4. Apply the final valid delta.
5. Calculate final duration.
6. Persist the completed session when Phase 4 is implemented.
7. Update the UI to the idle state.

Stopping must not lose accumulated usage or allow duplicate stop operations.

## 10. Application Screens

### A. Dashboard

Purpose: Show the current session and a quick usage overview.

Dashboard must contain:

**Network Selector**
- Display the currently selected saved network.
- Allow selecting another saved network while no session is active.
- Provide an Add Network action.
- Prevent network changes during an active session.

**Current Session**
- Selected network name.
- Active / Idle status.
- Session duration.
- Download usage.
- Upload usage.
- Total session usage.
- Start / Stop controls.

**Usage Overview**
- Date range filter.
- Total download usage for the selected period.
- Total upload usage for the selected period.
- Total usage.
- A simple chart showing usage over time.

Suggested filters:
- Today
- Yesterday
- Last 7 Days
- Last 30 Days
- This Month
- Custom

Important separation:
- Current Session always displays the currently active session, regardless of the selected date filter.
- Usage Overview displays persisted session data for the selected period.
- Do not mix current live session values with historical totals unless clearly labeled.

When no session is active:
- Show an idle state.
- Allow selecting a saved network.
- Provide the Start Session action.

### B. History

Purpose: Display previously saved sessions.

Features:
- List sessions in descending date order.
- Show network name.
- Show start date/time.
- Show duration.
- Show download, upload, and total usage.
- Allow viewing session details.
- Filter by saved network.
- Filter by date range.

Suggested date filters:
- All Time
- Today
- Yesterday
- Last 7 Days
- Last 30 Days
- This Month
- Custom

History filters must work together. For example, users can select a saved network and a date range simultaneously.

History must use persisted database records.

### C. Network Management

Network management is part of Dashboard, not a separate screen.

Provide a clear network selector and an Add Network dialog or bottom sheet.

Users must be able to add a network once and reuse it later.

## 11. UI / UX Guidelines

Use a modern, clean Glassmorphism-inspired interface.

Design direction:
- Dark navy background.
- Subtle translucent cards.
- Soft borders and restrained shadows.
- Clear typography and readable usage values.
- Consistent spacing.
- Simple icons.
- Material 3 foundations.

Bottom navigation must contain exactly:

1. Dashboard
2. History

Do not add Networks, Statistics, or Limits as navigation destinations.

Keep the UI practical and avoid decorative elements that complicate implementation.

## 12. State Management

Use ChangeNotifier for the necessary application state.

Keep responsibilities focused:
- SessionController manages session lifecycle and live traffic.
- Network-related logic manages saved networks and selection.
- History logic retrieves and filters persisted sessions.

Avoid unnecessary global state and excessive controllers.

## 13. Development Rules for AI Coding Agents

Before making changes:

1. Read this `PROJECT_CONTEXT.md` completely.
2. Inspect the existing project structure and implementation.
3. Understand the current code before modifying it.
4. Reuse existing services, models, controllers, and widgets where possible.

Implementation rules:

- Work only on the requested phase.
- Do not rewrite working features unnecessarily.
- Do not change the technology stack.
- Do not add features outside the MVP.
- Do not create a separate Networks or Statistics screen.
- Do not implement Limits in the MVP.
- Do not add unnecessary packages.
- Keep code simple and maintainable.
- Follow existing naming and coding conventions.
- Handle loading, empty, and error states.
- Avoid breaking existing session and traffic logic.
- Do not use fake data in production UI.
- Do not claim per-network traffic attribution.
- Run `flutter analyze` after implementation.
- Fix issues introduced by the changes.
- Summarize changed files and any remaining issues.

If a requirement is unclear, inspect the existing implementation and ask only when a decision is genuinely necessary.

## 14. Development Roadmap

Implement incrementally:

- Phase 1: Project setup and native Wi-Fi traffic integration.
- Phase 2: Traffic service and SessionController with safe Start / Stop behavior.
- Phase 3: Local database and saved Networks management integrated into Dashboard.
- Phase 4: Session persistence and linking sessions to saved networks.
- Phase 5: History screen with network and date filters.
- Phase 6: Dashboard usage overview, filters, and chart.
- Phase 7: Final testing, bug fixes, and UI polish.

Do not start future phases until the current phase is implemented and tested.

## 15. Definition of Done

The MVP is considered ready when:

- Users can add and reuse saved network profiles.
- Users can select a saved network before starting a session.
- Users can start and stop sessions reliably.
- Download and upload usage are calculated correctly from interface counter differences.
- Completed sessions are saved locally.
- Sessions remain available after app restart.
- History displays correct session information.
- History filters by network and date range work together.
- Dashboard shows current session information and a useful usage overview.
- Bottom navigation contains only Dashboard and History.
- The app handles unsupported counters and errors gracefully.
- `flutter analyze` passes.
- The app has been tested on a real Android device.

**Final MVP principle:** Deliver a reliable, simple traffic-tracking app. Prefer working core functionality over extra screens, advanced analytics, or unnecessary architecture.