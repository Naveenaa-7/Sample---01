# AccessTrip — Accessibility & Data Audit (Tasks 27 & 28)

> **Date**: 23 December 2026  
> **App Version**: `1.0.0` (`com.example.accesstrip`)  
> **Build & Test Environment**: Flutter 3.50.4 / Dart 3.14.4 / Windows 10

## 1. Automated Static Analysis (`flutter analyze`)
- **Errors**: `0`
- **Warnings**: `0`
- **Info**: `23` deprecation notices (`package:flutter/material.dart` -> `package:material_ui/material_ui.dart` advisory introduced in Flutter 3.47+; retained `flutter/material.dart` for compatibility with third-party packages).
- **Fixed during audit**:
  - Replaced deprecated `ReorderableListView.builder(onReorder: ...)` with `onReorderItem:` and simplified index clamping in `trip_controller.dart`.
  - Fixed `StatusBadge` semantics merging by adding `excludeSemantics: true` so TalkBack announces a single concise label instead of repeating badge text twice.

## 2. Automated Test Suite (`flutter test --reporter expanded`)
- **Result**: **21 / 21 PASSED (exit code 0)**
  - `matching_and_filtering_test.dart`: category, budget, distance, verified-only, search query, conflicting operator vs community detection, >90 day outdated flag, confirmed absent vs missing/unknown, rule-based matcher (never marks unknown as met, flags narrow doorway, strong match scoring, disclaimer).
  - `routing_service_test.dart`: excludes stairs shortcut in step-free mode, honest failure when only outage-lift/barrier paths exist, strict exclusion of unverified alley vs flagged opt-in fallback.
  - `persistence_privacy_review_test.dart`: SQLite v1 schema & migrations via `sqflite_common_ffi`, demo seeding, trip/stop persistence & travel+buffer math, privacy-safe export omitting preferences by default, review validation (short comment, missing photo consent, future visit date), EXIF/GPS metadata stripping via image re-encoding.
  - `widget_test.dart`: `StatusBadge` explicit text + semantics label, 4-tab bottom navigation (`Explore`, `Trips`, `Reviews`, `Settings`), 1.8× large text scale rendering without overflow, `androidTapTargetGuideline` (≥48×48 dp touch targets).

## 3. Accessibility Checklist Status
| Check | Status | Notes |
|---|---|---|
| High-contrast Material 3 themes (Light + Dark) | **Implemented** | Dedicated `ColorScheme.highContrastLight/Dark` with thicker borders (`2.0 px`) |
| Non-colour-only accessibility communication | **Verified** | All `StatusBadge` chips pair border + icon + explicit text label + semantics label |
| Scalable text (OS + in-app 1.0×–2.0×) | **Verified** | Tested at `1.8×` on `412×915` viewport — 0 overflow exceptions |
| Touch targets ≥ 48×48 dp | **Verified** | Passed `androidTapTargetGuideline` in `widget_test.dart` |
| Reduced motion toggle | **Implemented** | Drives `MediaQuery.disableAnimations` and `themeAnimationDuration: Duration.zero` |
| Screen-reader labels (`Semantics`) | **Verified (automated)** | Fixed `StatusBadge` double-read; explicit Up/Down buttons provided alongside drag reordering |
| Lightweight text-only Explore mode | **Implemented** | Disables `flutter_map` rendering entirely so planning works on low-end devices / offline |
| Contrast ratio manual check on device | **Pending physical device** | Requires on-device check in bright daylight and dark room |
| Live TalkBack walkthrough on Android | **Not yet executed** | `adb devices` reported **0 attached Android devices** |

## 4. Data Source & Honesty Audit
| Data Domain | Source | Live or Demo? |
|---|---|---|
| Places (hotels, transport, attractions) | `DemoSeedData` — Harbourview District (fictional) | **DEMO** (clearly labelled in UI, badges, and exports) |
| Accessibility evidence & measurements | `DemoSeedData` — fictional operator confirmations & community observations | **DEMO** (includes intentional conflict, outdated >90d, confirmed absent, and unknown examples) |
| Step-free routing graph | Local Dijkstra graph (9 nodes, 12 segments) | **DEMO** (no paid/keyed routing API called) |
| Map tiles | OpenStreetMap (`tile.openstreetmap.org`) via `flutter_map` | **Live tiles when online** (`© OpenStreetMap contributors`); graceful offline fallback |
| Live lift outages & transit feeds | `UnconfiguredLiveAlertFeed` placeholder interface | **Not connected** (never claims real-time status) |
| Community reviews & moderation | Local SQLite (`community_reviews`, `review_reports`) | **Local DEMO** (no authenticated cloud backend) |
| On-demand GPS location | `geolocator` single-shot request on user tap only | **Live device sensor** (not started automatically, no history saved) |

## 5. Physical Device Testing Plan (Task 28 — Pending Hardware)
No Android phone or emulator was connected (`adb devices` list was empty). Once `apk/AccessTrip.apk` is installed on a physical Android device (`adb install -r apk/AccessTrip.apk`), test:
1. Launch app without granting location permission → confirm full manual Explore/Search works.
2. Tap **Use location once** → verify permission prompt, deny once → confirm graceful fallback message.
3. Enable **Simulate offline mode** (or Airplane Mode) → confirm saved trip, evidence dates, and text directions work.
4. Plan **Harbourview Central Station → Quayside Step-Free Hotel** (excludes 18-step shortcut) and **→ Cliffside Heritage Terrace** (honestly warns no confirmed step-free route exists).
5. Turn on **TalkBack** and **Large Text (1.8×–2.0×)** → traverse `Explore`, `Place Details`, `Trips` (reorder via Up/Down buttons), `Reviews`, and `Settings`.
6. Invite voluntary accessibility feedback from real users — **never require anyone to attempt an unverified route**.
