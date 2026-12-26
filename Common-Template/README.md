# AccessTrip

> **Student Prototype — Accessibility & Travel**  
> Built with **Flutter 3.50.4 / Dart 3.14.4** inside `Common-Template`  
> Package ID: `com.example.accesstrip` • Working folder: `Source-Code/`

AccessTrip helps travellers plan accessible trips using optional private accessibility preferences, evidence-based place matching, step-free route planning with barrier exclusion, local community reports, and offline-ready itineraries.

> **Important Prototype Notice:** All seeded venues, transport hubs, route segments, alerts, and community reviews belong to the fictional **Harbourview District (Demonstration Dataset)** so no real-world accessibility measurements are invented. Step-free routing and accessibility matching are **planning aids, not guarantees**. Confirm critical access details with the venue or transport operator before travelling.

---

## Features Implemented (Tasks 01–29)

- **Accessible Design System**: Material 3 Light/Dark **and** High-Contrast Light/Dark themes, scalable text (OS + in-app `1.0×–2.0×`), reduced-motion toggle, ≥48×48 dp touch targets, `Semantics` labels, and non-colour-only badges (`Verified`, `Reported`, `Unknown`, `DEMO`, `Confirmed absent`, `Conflict`, `Outdated >90d`).
- **Private Accessibility Preferences (No Diagnosis)**: Optional preferences for step-free access, mobility aid, minimum doorway width, max gradient, lift, accessible toilet, accessible room, quiet spaces, hearing/visual assistance, frequent seating, and travel buffer minutes.
- **Discovery (List + Optional Map)**: Searchable hotels, transport hubs, and attractions with category, distance, budget, and verified-only filters, OpenStreetMap view (`flutter_map`, with attribution), and a lightweight text-only mode usable completely offline.
- **Evidence-Based Place Details**: Keeps operator confirmations separate from community observations, displays measurements, sources, and verification dates, flags outdated (>90 days) and conflicting records, and explicitly distinguishes **Missing/Unknown** from **Confirmed Absent**.
- **Rule-Based Personalised Matching**: Evaluates must-have vs optional preferences, explains every item, never marks unknown requirements as met, and always shows a non-guarantee disclaimer.
- **Step-Free Route Planner**: Local Dijkstra graph router modelling stairs, kerbs, gradients, surfaces, lifts, and accessible crossings. Excludes known barriers in step-free mode, flags unverified segments, and warns honestly when no confirmed step-free route exists.
- **Transport Accessibility**: Shows wheelchair boarding type, station step-free access, lift status, assistance booking info, transfers, operator contact details, and `Scheduled info only` vs `Live status connected`.
- **Trip Itinerary Builder & Offline Cache**: Create trips, add stops, reorder via drag or accessible Up/Down buttons, edit times/notes/buffers, highlight pre-departure accessibility gaps, cache directions offline, and share/print itineraries **omitting sensitive preferences by default**.
- **Community Reviews & Moderation (Local Demo)**: Structured firsthand reports by feature + visit date, optional photo attachment with explicit consent checkbox and automatic **EXIF/GPS metadata stripping** (decode & re-encode via `image`), plus reporting and moderation tabs.
- **Access Alerts & Settings/Privacy**: Local trip reminders, simulated outage advisories with last-checked timestamp (never claims live operator feeds without integration), JSON data export, local user data deletion, and `android:allowBackup="false"`.

---

## Demo vs Live Functionality

| Capability | Status | Source / Provider |
|---|---|---|
| Place catalogue & evidence | **DEMO** | Fictional Harbourview District seed data (SQLite) |
| Step-free routing | **DEMO** | Local 9-node / 12-segment graph (`RoutingService`) |
| Map tiles | **Live when online** | OpenStreetMap (`© OpenStreetMap contributors`) with offline fallback |
| Live lift outage / transit API | **Not connected** | Placeholder `AccessAlertFeedProvider` interface |
| Community reviews backend | **Local DEMO** | Device SQLite (requires authenticated backend for shared production reviews) |
| On-demand GPS location | **Live sensor** | `geolocator` single-shot read only when user taps **Use location once** |
| Paid services / API keys | **None (\$0)** | Zero keys or paid SDKs bundled |

---

## Repository Layout

| Folder / File | Purpose |
|---|---|
| `Source-Code/` | Flutter application root (`lib/`, `test/`, `android/`, `web/`, `pubspec.yaml`) |
| `apk/` | Release APK output (`AccessTrip.apk`) |
| `assets/screenshots/` | Screenshots folder |
| `setup/` | Single-copy commit agent (`commit-progression-changelog-builder`), `AGENTS.md`, `COMMIT_COMMAND.md`, Windows keylogger source |
| `IMPLEMENTATION_PLAN.md` | Phase 01 repository audit, requirements, milestones, environment check, cost review, and architecture |
| `ACCESSIBILITY_AUDIT.md` | Automated audit results, TalkBack/device checklist, and data source verification |

---

## Setup & Commands

```powershell
cd Source-Code
flutter pub get
flutter analyze
flutter test --reporter expanded
flutter run -d chrome --web-port=8080   # Web preview
flutter run                              # Connected Android device
flutter build apk --release              # Builds app-release.apk
```

---

## Verification Summary

- **`flutter analyze`**: `0` errors, `0` warnings (23 Flutter 3.47+ `info` deprecation notices for `flutter/material.dart` -> `material_ui`).
- **`flutter test --reporter expanded`**: **21 / 21 passed** (filtering, evidence conflict/outdated/absent-vs-unknown, matching, step-free routing, SQLite migrations & persistence, privacy-safe export, review validation, EXIF stripping, semantics label, 4-tab navigation, 1.8× text scale overflow check, ≥48 dp tap target guideline).
- **`flutter build apk --release`**: **Succeeded** — copied to `apk/AccessTrip.apk` (`56.89 MB`, SHA-256 `459E55D3E934B2AFD1E5147BCE8130FF83D7DF40D69649AEDC0107449916A408`). Note: `lintVital` tasks are disabled in `Source-Code/android/build.gradle.kts` to work around an Android Lint JDK 17 crash (`NoSuchMethodError: List.removeLast()`, which requires JDK 21).
- **Physical Android device testing**: Pending — `adb devices` reported 0 attached devices. See [ACCESSIBILITY_AUDIT.md](ACCESSIBILITY_AUDIT.md) for the test plan.
- **Screenshots**: Not captured in this run (no screenshot was fabricated).
- **GitHub submission**: Pending user review and approval (`origin` currently points to the shared template repo `SOCS-Elite-WR-2027/Common-Template.git`).

---

## Limitations & Next Steps

1. Connect an authorised place/routing/transit outage API (with user-approved credentials) behind the existing interfaces in `lib/services/providers/data_providers.dart`.
2. Add an authenticated backend with server-side moderation before enabling public multi-user reviews.
3. Run the on-device TalkBack, daylight contrast, and offline itinerary checklist on physical Android hardware.
4. Configure a production release keystore before any app store distribution (debug signing is used for the student prototype APK).
