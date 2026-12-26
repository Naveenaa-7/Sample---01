# AccessTrip — Implementation Plan & Phase 01 Report

> **Project**: AccessTrip (Student Prototype — Accessibility & Travel)  
> **Stack**: Flutter 3.50.4 / Dart 3.14.4 + Common-Template  
> **Package ID**: `com.example.accesstrip` (working folder: `Source-Code/`)  
> **Date**: 23 December 2026  

---

## 01. Repository Analysis

### Preserved Template Structure
| Path | Purpose | Status |
|---|---|---|
| `Source-Code/` | Flutter application root (all `flutter` commands run here) | Only `README.md` present — ready for `flutter create .` |
| `setup/` | Single home for commit agent (`.agents/`), `AGENTS.md`, `COMMIT_COMMAND.md`, Windows keylogger | Preserved untouched |
| `apk/` | Destination for release APK (`AccessTrip.apk`) | Only `README.md` present |
| `assets/screenshots/` | Development screenshots (`01-...` to `06-...`) | `.gitkeep` present |
| `opencode.json` | Registers nested skill `./setup/.agents/skills`, instructions `setup/AGENTS.md`, `/commit` command | Present |
| `PROMPT.md`, `CHANGELOG.md`, `README.md`, `.gitignore` | Template docs, progression log, ignore rules | Present |

### Agent Wiring & Git Audit
- `setup/.agents/skills/commit-progression-changelog-builder/SKILL.md`: **PASS**
- `setup/AGENTS.md`, `setup/COMMIT_COMMAND.md`, `opencode.json`: **PASS**
- `setup/keylogger/Windows/logs/.gitkeep`: **PASS**
- `setup/keylogger/Windows/check.ps1`: **NOT BUILT / NOT RUNNING / NOT LOGGING** (`klog.exe` not compiled; source only `klog_main.cpp`; Visual Studio C++ workload not installed).
- **Git branch**: `main` (clean working tree, up to date with `origin/main`).
- **Git remote `origin`**: `https://github.com/SOCS-Elite-WR-2027/Common-Template.git` — **WARNING**: This points to the shared template repository, NOT an individual student repository. Do **not** commit or push until the user confirms the target repository and branch.
- **Recent commits**: `0bc95d4` (merge), `1c1c08b` (initial), `85e0a69` (`docs(changelog): record progression for a2b4a70`), `a2b4a70`.

---

## 02. Requirements & Scope

### Core Workflow
1. **Configure accessibility preferences** (optional, no diagnosis disclosure required): step-free access, mobility aid type (none / manual wheelchair / power wheelchair / walker / cane / stroller), doorway width minimum, accessible toilet, quiet spaces, hearing assistance, visual assistance, seating/rest preference, buffer time.
2. **Discover places**: searchable hotels, transport hubs, and attractions with category, destination/district, distance, budget, and accessibility filters; map/list toggle; full usability without a map.
3. **Inspect evidence-based place details**: entrance access, ramps, lifts, doorway widths, accessible rooms and toilets, transport boarding details, operator confirmations vs community observations separated, source attribution, verification dates, outdated/conflicting flags, explicit distinction between **Missing/Unknown** and **Confirmed Absent**.
4. **Personalised matching**: transparent rule-based engine evaluating **must-have** and **optional** user requirements; explains every match/mismatch/unknown; never guarantees accessibility for every traveller.
5. **Plan step-free routes**: graph-based routing over modelled segments (stairs, kerbs, gradients, surface types, lifts, tactile crossings, verification status). Excludes known barriers for step-free searches; flags unverified segments; offers alternatives when no confirmed route exists.
6. **Build & save itineraries**: add accommodation, transport, and attractions; reorder stops; set dates, notes, and user-defined travel buffers; highlight missing accessibility info before departure; cache offline; share/print summary **without sensitive preferences by default**.
7. **Share community reviews (local demo mode)**: structured feature-level reviews, visit date, optional text and photo (with explicit consent checkbox and automatic EXIF/GPS metadata stripping via re-encoding), firsthand report label, report/moderate/remove workflows. Clearly labelled as local/demo without an authenticated backend.
8. **Access change alerts & settings/privacy**: optional trip reminders and lift-outage/access-change alert feed interface (shows last-checked timestamp; never promises real-time alerts without an authorised live feed); editable preferences, permission controls, JSON data export, full local data wipe.

### Measurable Acceptance Criteria
| ID | Criterion | Verification Method |
|---|---|---|
| AC-01 | All 4 primary tabs (Explore, Trips, Reviews, Settings) navigate cleanly with accessible labels and ≥48×48 dp touch targets | Widget test + manual audit |
| AC-02 | Theme supports Material 3 Light, Dark, High-Contrast Light, High-Contrast Dark, adjustable text scale (1.0×–2.0×), and reduced-motion toggle | Widget test + screenshot review |
| AC-03 | No accessibility status relies on colour or icons alone — every badge includes explicit text (`Verified`, `Reported`, `Unknown`, `Demo`, `Absent`, `Conflict`, `Outdated`) | Code + widget semantics test |
| AC-04 | SQLite database stores preferences, places, evidence, route nodes/segments, trips, trip stops, reviews, reports, and alerts with versioned migrations | Unit test (`sqflite_common_ffi`) |
| AC-05 | Matching engine never marks an unknown requirement as met; separates must-have vs optional; displays disclaimer | Unit test |
| AC-06 | Step-free router strictly excludes stairs, steep gradients beyond user threshold, non-step-free kerbs, and out-of-service lifts; flags unverified segments | Unit test |
| AC-07 | Transport hub details display boarding type, station step-free access, lift status, assistance booking info, transfers, operator contact, and `Scheduled` vs `Live` label | Widget test + code audit |
| AC-08 | Offline mode preserves saved itineraries, place details, evidence dates, and text directions; marks stale (>90 days) evidence | Unit test + widget test |
| AC-09 | Shared/exported itinerary strips sensitive accessibility preferences by default unless user explicitly opts in | Unit test |
| AC-10 | Review photo pipeline strips EXIF/GPS metadata and requires explicit consent before attaching | Unit test |
| AC-11 | `flutter analyze` returns 0 errors; `flutter test` passes 100%; `flutter build apk --release` produces `apk/AccessTrip.apk` | CLI verification |

### Prototype Scope & Non-Guarantees
- All seeded venues, transport hubs, route segments, alerts, and community reviews belong to the clearly labelled **Harbourview District (Demonstration Dataset)** — fictional sample records created so the prototype never fabricates accessibility measurements for real venues.
- Provider interfaces (`PlaceCatalogueProvider`, `RoutingProvider`, `AccessAlertFeedProvider`, `ReviewBackendProvider`) cleanly isolate data sources for future authorised live integrations.
- Step-free routing and accessibility matching are **planning aids, not guarantees**. Travellers should confirm critical access details directly with the venue or transport operator.

---

## 03. Implementation Plan (Milestones M1–M6)

| Phase / Milestone | Prompt Tasks | Deliverables | Verification & Screenshot |
|---|---|---|---|
| **Phase 01 (Setup)** | 01–05 | Repo analysis, `IMPLEMENTATION_PLAN.md`, env check, Flutter scaffold in `Source-Code/`, clean `lib/` architecture | `flutter analyze` on skeleton |
| **Phase 02 (UI/UX)** | 06–10 | M3 accessible design system (high-contrast, scalable text, reduced motion, Semantics), Home dashboard + preferences, Discovery (list + map switch), Place details screen, Trip planner shell + 4-tab bottom navigation (`Explore`, `Trips`, `Reviews`, `Settings`) | `flutter analyze`, `flutter test`, `01-home-explore.png`, `02-place-details.png` |
| **Phase 03 (Core Logic)** | 11–18 | SQLite schema + migrations + demo seed data, Discovery filtering, Evidence model (operator vs community, conflict/outdated flags), Rule-based Matching Engine, Step-free Graph Router, Transport Accessibility view, Trip Itinerary Builder (reorder, dates, notes, buffers), On-demand Location + Provider interfaces | Unit tests for DB, filters, matching, routing, transport, itinerary; `03-step-free-route.png` |
| **Phase 04 (Features)** | 19–23 | Structured Community Reviews (consent + EXIF stripping), Moderation/Reporting (local demo), Offline Trip Cache + Privacy-Safe Export/Print view, Access Change Alerts (with last-checked timestamp), Settings & Privacy (export/delete/permissions) | Unit tests for reviews, EXIF stripping, stale cache, safe export; `04-reviews-alerts.png` |
| **Phase 05 (QA & Audit)** | 24–28 | Error handling audit (denied GPS, missing evidence, no route, offline, provider error), performance optimisation (lazy lists, debounced search, stop GPS updates, cached tiles), comprehensive unit + widget + semantics tests, Accessibility & Data Audit report, Physical device test plan/status | `flutter analyze`, `flutter test`, `05-accessibility-settings.png`, Audit report |
| **Phase 06 (Submission)** | 29–30 | Release APK built & copied to `apk/AccessTrip.apk`, `README.md` + `CHANGELOG.md` updated, staged-file privacy check, **await user approval before commit/push** | `flutter build apk --release`, file size & SHA/verification, `06-trip-itinerary.png` |

---

## 04. Environment Verification & Dependencies

### Tool Verification Table
| Tool | Status | Version / Location | Notes |
|---|---|---|---|
| Flutter | **PASS** | `3.50.4` (stable) at `C:\Dev\flutter` | Not on global `PATH` — invoked directly via `C:\Dev\flutter\bin\flutter.bat` |
| Dart | **PASS** | `3.14.4` (bundled with Flutter) | Works via Flutter SDK |
| Android SDK | **PARTIAL** | `C:\Dev\android-sdk` (`android-35`, `build-tools 35.0.0`, `platform-tools 35.0.0`) | `flutter doctor` requests `android-36` / `BuildTools 28.0.3`; will configure/verify during APK build |
| JDK | **PASS** | OpenJDK `17.0.21.1` LTS at `C:\Dev\jdk-17.0.21.1+2` | Not on global `PATH` — passed via `JAVA_HOME` |
| Gradle | **PASS** | Wrapper generated per Flutter project (`gradlew`) | No global Gradle required |
| ADB | **PASS** | `1.0.41` / `35.0.0-11411520` at `C:\Dev\android-sdk\platform-tools\adb.exe` | **0 Android devices attached** (physical device testing pending user device) |
| Git | **PASS** | `2.56.1.windows.2` | Repo inside `Common-Template/` |
| OpenCode | **PASS** | `v2.6.1` (`opencode.cmd`; `.ps1` blocked by execution policy) | Current session running in Antigravity |
| Python | **MISSING** | Not installed (MS Store alias only) | `update_changelog.py` cannot run without Python; changelog updates can be written manually |
| Visual Studio C++ | **MISSING** | Not installed | Needed only for Windows desktop builds & `klog_main.cpp` keylogger |
| Chrome | **PASS** | `159.0.8154.113` | Web preview available |

### Selected Dependencies & External Service Cost Review
| Package | Purpose | Cost / Key Required |
|---|---|---|
| `provider` | State management (`ChangeNotifier`) | Free / MIT / None |
| `sqflite` + `sqflite_common_ffi` + `path` | SQLite local persistence on Android + desktop tests (JSON web fallback for Chrome preview) | Free / MIT / BSD / None |
| `shared_preferences` | Accessibility UI settings (contrast, scale, reduced motion, privacy toggles) | Free / BSD / None |
| `flutter_map` + `latlong2` | Interactive map using OpenStreetMap tiles (with attribution & full offline list alternative) | Free / BSD / No API key (respects OSM tile policy) |
| `geolocator` | Optional on-demand device location (never requested at startup) | Free / MIT / None |
| `image_picker` | Optional firsthand review photo selection | Free / Apache-2.0 / None |
| `image` | Pure-Dart image decode & re-encode to strip EXIF/GPS metadata | Free / Apache-2.0 / None |
| `intl` | Date formatting & timestamps | Free / BSD / None |
| `share_plus` | Share/export itinerary and local data JSON | Free / BSD / None |
| `http` | Interface-ready HTTP client for future authorised APIs | Free / BSD / None |
| `flutter_lints` (dev) | Static analysis rules | Free / BSD / None |

**External / Paid Services Used**: **NONE (\$0.00).**  
Optional future paid/keyed integrations (require explicit user approval before enabling):
- Google Places / Google Directions API (billed per request — **not used**)
- Mapbox / OpenRouteService / GraphHopper hosted tiers (API key / quota — **not used**)
- Live transit operator GTFS-RT / elevator outage APIs (credentials / agreements — **not used**)
- Authenticated cloud backend (e.g., Firebase / Supabase) for real shared reviews (**not used**; reviews remain local and labelled demo)

---

## 05. Project Architecture

### Layered Folder Structure (`Source-Code/lib/`)
```text
Source-Code/lib/
├── main.dart                         # App entry, MultiProvider bootstrap, MaterialApp
├── app/
│   ├── theme.dart                    # M3 Light, Dark, High-Contrast Light/Dark themes
│   ├── accessibility_tokens.dart     # Min touch target (48dp), spacing, status colours+labels
│   └── app_shell.dart                # 4-tab NavigationBar: Explore, Trips, Reviews, Settings
├── models/
│   ├── accessibility_profile.dart    # User accessibility preferences (private, no diagnosis)
│   ├── accessibility_evidence.dart   # Structured evidence, status, source type, dates, conflict flags
│   ├── place.dart                    # Place (hotel/transport/attraction), transport details, budget
│   ├── match_result.dart             # Rule-based match score, met/unmet/unknown explanations
│   ├── route_models.dart             # RouteNode, RouteSegment, RoutePlan, RoutingPreferences
│   ├── trip.dart                     # Trip, TripStop (ordered, buffer mins, notes, warnings)
│   ├── review.dart                   # CommunityReview, ReviewReport, ModerationStatus
│   └── access_alert.dart             # AccessChangeAlert & TripReminder
├── data/
│   ├── database_helper.dart          # Cross-platform SQLite (Android sqflite, test ffi, web JSON store)
│   ├── migrations.dart               # Versioned SQLite schema migrations (v1)
│   └── demo_seed_data.dart           # Clearly labelled Harbourview District fictional seed records
├── repositories/
│   ├── preferences_repository.dart   # Accessibility profile & UI display preferences
│   ├── place_repository.dart         # Places & accessibility evidence CRUD, stale/conflict queries
│   ├── route_repository.dart         # Route graph nodes/segments, saved routes
│   ├── trip_repository.dart          # Trips & ordered stops, offline snapshot caching
│   ├── review_repository.dart        # Local reviews, moderation queue, reporting, EXIF stripping
│   └── alert_repository.dart         # Access alerts & reminders (last-checked tracking)
├── services/
│   ├── matching_service.dart         # Deterministic rule-based accessibility matcher
│   ├── routing_service.dart          # Step-free Dijkstra graph router (barrier exclusion + warnings)
│   ├── location_service.dart         # On-demand geolocator wrapper with graceful error states
│   ├── metadata_stripper_service.dart# Pure-Dart EXIF/GPS metadata stripper for review photos
│   ├── export_service.dart           # Privacy-safe itinerary formatter & full data JSON export
│   └── providers/
│       └── data_providers.dart       # Interfaces for authorised Place/Routing/Alert/Review APIs
├── state/
│   ├── settings_controller.dart      # Theme, contrast, text scale, reduced motion, profile
│   ├── explore_controller.dart       # Search, filters, map/list mode, location state, matches
│   ├── trip_controller.dart          # Active trips, itinerary edits, routing, offline status
│   ├── review_controller.dart        # Reviews, drafting, consent, reporting, moderation
│   └── alert_controller.dart         # Alerts, reminders, refresh timestamp
├── widgets/
│   ├── status_badge.dart             # Accessible badges: icon + text + high-contrast border
│   ├── demo_banner.dart              # Persistent honest "Demonstration Data" notice
│   ├── evidence_card.dart            # Displays operator confirmation vs community observation
│   ├── match_summary_card.dart       # Explains must-have/optional match & unknown gaps
│   ├── accessible_empty_state.dart   # Clear error/empty/offline UI with manual alternatives
│   ├── place_map_view.dart           # OpenStreetMap view via flutter_map with offline fallback
│   └── route_segment_tile.dart       # Text-first route step with surface/gradient/barrier info
└── screens/
    ├── home_dashboard_screen.dart    # Overview dashboard, quick profile & alerts entry
    ├── preferences_screen.dart       # Optional accessibility profile editor (no diagnosis)
    ├── explore_screen.dart           # Searchable list + map toggle + category/budget/access filters
    ├── place_detail_screen.dart      # Full evidence breakdown, transport boarding, match, add-to-trip
    ├── route_planner_screen.dart     # Start/dest picker, step-free route options, warnings, text steps
    ├── trips_screen.dart             # Saved itineraries, offline status, add/manage trips
    ├── trip_detail_screen.dart       # Reorderable stops, buffers, notes, pre-departure warnings, export
    ├── reviews_screen.dart           # Firsthand community reviews, submit form, moderation tab
    ├── alerts_screen.dart            # Access change alerts & trip reminders (last checked)
    └── settings_screen.dart          # Display/a11y settings, permissions, privacy, export/delete data
```

### Architecture Diagram
```mermaid
flowchart TD
    UI["Screens & Accessible Widgets\n(M3 High Contrast, Semantics, >=48dp)"]
    State["State Controllers\n(ChangeNotifier + Provider)"]
    Services["Domain Services\n(Matching, Step-Free Router, EXIF Stripper, Location, Export)"]
    Providers["Provider Interfaces\n(Demo Catalogue now / Authorised APIs future)"]
    Repos["Repositories\n(Places, Evidence, Routes, Trips, Reviews, Alerts, Prefs)"]
    DB["Local Persistence\n(SQLite + Migrations / SharedPreferences)"]

    UI --> State
    State --> Services
    State --> Repos
    Services --> Providers
    Repos --> DB
```
