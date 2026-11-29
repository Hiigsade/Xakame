# Xakame (Hakame) — Digital Wellbeing Application

**Xakame** (`so.xakame.app`) is a local-first Android digital wellbeing and screen-time management application engineered to help students and young professionals regain control over distracting social media habits through real-time app interception, mindful friction overlays, and actionable usage analytics.

> *"Adiga ayaa xakameeya waqtigaaga"* — Less Scrolling. More Living.

---

## Architecture & Technical Implementation

Xakame combines a cross-platform **Flutter / Dart** UI and analytics layer with a native **Android Kotlin** foreground enforcement service:

- **UI & State Layer (`lib/`):** Modular Flutter architecture organized into `models/`, `providers/` (`Provider` state management), `screens/`, `services/`, `theme/`, `utils/`, `widgets/`, and `l10n/` (localized Af-Soomaali and English support).
- **Native Enforcement Layer (`android/`):** Runs a specialized foreground service (`.BlockerService` with `foregroundServiceType="specialUse"`, subtype `focus_blocker`) that interfaces with Android's `PACKAGE_USAGE_STATS`, `BIND_ACCESSIBILITY_SERVICE`, and `SYSTEM_ALERT_WINDOW` APIs to detect restricted foreground app launches and render system-level intervention overlays.
- **100% On-Device Persistence:** All user goals, daily app limits, and historical usage statistics are persisted locally on the device via `SharedPreferences` with zero external data transmission or cloud tracking.

## Technology Stack

- **Framework & Language:** Flutter, Dart (`^3.10.7`), Native Android (Kotlin)
- **State Management & Storage:** `provider` (`^6.1.5+1`), `shared_preferences` (`^2.5.5`)
- **Data Visualization & Localization:** `fl_chart` (`^1.2.0`), `intl` (`^0.20.3`), `timezone` (`^0.11.1`)
- **Device & System Integration:** `usage_stats` (`^1.3.1`), `installed_apps` (`^2.1.1`), `permission_handler` (`^11.3.1`), `flutter_local_notifications` (`^22.3.0`)

## Core Features

- **Onboarding & 10-Year Time-Cost Reality Check (`usage_assessment_screen.dart`, `reality_check_screen.dart`):** Evaluates baseline daily screen time and projects its cumulative multi-year impact to establish intrinsic motivation.
- **Granular App Limits & Focus Mode (`app_selection_screen.dart`, `focus_screen.dart`):** Allows users to configure daily time allowances for distracting applications and lock in uninterrupted focus sessions.
- **Mindful Friction Overlays (`intercept_overlay.dart`, `friction_breath_overlay.dart`):** Introduces deliberate breathing pauses and intentional reflection prompts before granting temporary access extensions.
- **On-Device Analytics (`insights_screen.dart`, `app_usage_screen.dart`):** Visualizes daily and weekly screen-time trends using `fl_chart` alongside automated midnight quota resets and local notification alerts.

## Development Status

- **Current Version:** `1.0.1+2`
- **Release Stage:** Active in **Google Play Console Closed Testing** (Android 8.0+ / API 26+).

## Local Setup & Build Instructions

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```
2. **Run on a connected Android device:**
   ```bash
   flutter run
   ```
3. **Build release App Bundle:**
   ```bash
   flutter build appbundle --release
   ``` isticmaalka barnaamijyada moobilka ee qabatinka leh.
