# Nutri360 — Complete Project, Technical & Feature Guide

**Nutri360** (`com.nutri360.app`) is a Flutter mobile application for **pediatric health surveillance, nutrition tracking, growth monitoring, immunization tracking, developmental milestone checks, and Anganwadi health worker clinical triage**. It is built as a dual-portal app serving both **Parents/Guardians** and **Anganwadi/ICDS Health Workers**, ported from an earlier React Native (Expo) codebase to Flutter with offline-first storage and cloud backend integration.

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Features Breakdown](#2-features-breakdown)
   - [Authentication & Multi-Language Support](#21-authentication--multi-language-support)
   - [Parent Portal Features](#22-parent-portal-features)
   - [Anganwadi Health Worker Portal Features](#23-anganwadi-health-worker-portal-features)
3. [How the App Works (End-to-End Flows)](#3-how-the-app-works-end-to-end-flows)
   - [App Startup Sequence](#31-app-startup-sequence)
   - [Navigation & Role-Based Route Guards](#32-navigation--role-based-route-guards)
   - [Parent-to-Worker Data Sharing Flow](#33-parent-to-worker-data-sharing-flow)
   - [Offline-First Sync Architecture](#34-offline-first-sync-architecture)
4. [Technical Stack & Dependencies](#4-technical-stack--dependencies)
5. [Project Folder Structure](#5-project-folder-structure)
6. [Core Technical Components](#6-core-technical-components)
   - [Data Models](#61-data-models)
   - [Services Layer](#62-services-layer)
   - [Clinical & Scientific Algorithms](#63-clinical--scientific-algorithms)
   - [Theme & Shared UI System](#64-theme--shared-ui-system)
7. [Database Schema (Supabase PostgreSQL)](#7-database-schema-supabase-postgresql)
8. [Dual-Backend Architecture (Supabase + MongoDB Atlas)](#8-dual-backend-architecture-supabase--mongodb-atlas)
9. [Android Configuration & Permissions](#9-android-configuration--permissions)
10. [CI/CD Build Pipeline (GitHub Actions)](#10-cicd-build-pipeline-github-actions)
11. [Demo Credentials & Quick Setup](#11-demo-credentials--quick-setup)
12. [Current Implementation Status & Known Gaps](#12-current-implementation-status--known-gaps)

---

## 1. Project Overview

| Property | Value |
| :--- | :--- |
| **App Name** | Nutri360 |
| **Package / Application ID** | `com.nutri360.app` |
| **Version** | `1.0.0+1` |
| **Framework** | Flutter (Dart SDK `>=3.3.0 <4.0.0`) |
| **Target Platform** | Android (`minSdk 24`, portrait-locked) |
| **Primary Backend** | Supabase (PostgreSQL + Auth + RLS) |
| **Secondary Backend** | MongoDB Atlas App Services / Data API (optional analytics & AI referral summaries) |
| **Local Offline Store** | Hive (`children`, `growth_queue`, `nutrition_queue`) + `SharedPreferences` |
| **Languages Supported** | 7 (English, Hindi, Telugu, Tamil, Kannada, Bengali, Marathi) |
| **CI/CD** | GitHub Actions (`ubuntu-latest`) building standalone release APK |

**Why Nutri360 exists:**  
In India, early childhood malnutrition, Vitamin D deficiency, missed immunizations, and delayed developmental screening often go unnoticed between clinic visits. Nutri360 gives:
- **Parents** a simple mobile app to log meals, sunlight exposure, growth measurements, vaccines, milestones, and visual attention sessions.
- **Anganwadi workers (ICDS)** a fast caseload dashboard to redeem parent share codes, record MUAC/edema evaluations, classify SAM/MAM risk, and generate referral slips for Nutrition Rehabilitation Centres (NRCs) or Primary Health Centres (PHCs).
- **Offline resilience** so core workflows do not crash in low-connectivity rural areas.

---

## 2. Features Breakdown

### 2.1 Authentication & Multi-Language Support
- **Role Selection Screen** (`role_selection_screen.dart`): Landing page with animated logo, two portal cards (**Parent Portal** and **Worker Portal**), and a language selector.
- **Parent Login** (`parent_login_screen.dart`):
  - Email + password sign-in via Supabase Auth.
  - Registration support & password reset email modal.
  - Password visibility toggle.
  - **Remember Me** session persistence using `SharedPreferences` (fixes the React Native bug where logins didn't persist across restarts).
  - One-tap **Demo Login** (`pooja.parent@nutri360.org` / `demo12345`).
- **Health Worker Login** (`worker_login_screen.dart`):
  - Two-field ICDS-style login: **Worker ID** + **Centre Code** (no email/password needed).
  - Queries Supabase `health_workers` table in live mode.
  - One-tap **Demo Login** (`HW-ANG-4019` / `ANG-4019`).
- **7-Language Internationalization** (`easy_localization`):
  - Translation files in `assets/translations/`: `en.json`, `hi.json`, `te.json`, `ta.json`, `kn.json`, `bn.json`, `mr.json`.
  - Fallback locale is English (`en`).

### 2.2 Parent Portal Features
1. **Parent Dashboard** (`parent_dashboard_screen.dart`):
   - Quick summary stats (enrolled children, alerts, checkups).
   - List of registered children with age, weight, height, and status badges.
   - **Generate Share Code**: Creates a `NTR-XXXXXX` code (valid for 7 days) so an Anganwadi worker can access that child's record.
   - Offline-first loading: pulls from Supabase when online, falls back to Hive cache when offline.
2. **Add Child** (`add_child_screen.dart`):
   - Form to register a child with name, date of birth, sex, birth status, height (cm), weight (kg), and screening location.
   - Live BMI calculation preview while typing.
   - Auto-generates a human-readable ID (`CHD-YYYY-XXX`).
   - Saves to Supabase and caches locally in Hive (falls back to offline save if Supabase is unreachable).
3. **Child Profile Hub** (`child_profile_screen.dart`):
   - Top banner with child name, ID, formatted age, and WHO BMI summary.
   - Health indicator cards (SAM/MAM risk status, Vitamin D progress).
   - Gateway tiles to the **5 clinical modules** below:
4. **Module 1 — Nutrition Tracker & Vitamin D Engine** (`nutrition_screen.dart`):
   - **Age-locked feeding modes** following WHO/UNICEF IYCF guidelines:
     - `0–5 months`: Exclusive breastfeeding guidance (volumetric target `150 mL/kg/day`).
     - `6–8 months`: Early weaning / semi-solid complementary foods (2–3 meals/day).
     - `9–11 months`: Complementary feeding (3–4 meals/day).
     - `12+ months`: Diverse feeding using WHO **8-food-group Minimum Dietary Diversity (MDD >= 5)**.
   - **Built-in Indian Food Catalog** (`nutrition_guidance.dart`): 45 food entries sourced from IFCT 2017 conventions with multilingual names (English / Telugu / Hindi) and macro/micronutrient profiles.
   - **Dual-Source Vitamin D Calculator** (`vitamin_d_formula.dart`): Combines **dietary Vitamin D** + **sunlight UV-B skin synthesis** (using duration, UVI, and DuBois Body Surface Area).
   - **Meal Photo Capture**: Opens camera/gallery via `image_picker` for meal photo preview.
5. **Module 2 — Growth Charts & WHO Z-Scores** (`growth_screen.dart`):
   - Computes WHO **LMS (Box-Cox)** Z-scores and percentiles for:
     - **WAZ** (Weight-for-Age)
     - **HAZ** (Height-for-Age)
     - **BAZ** (BMI-for-Age)
     - **HCZ** (Head Circumference-for-Age)
   - Traffic-light clinical status classification (`Normal`, `Monitor`, `High Priority / SAM`, `Insufficient Data`).
   - Interactive growth curve line chart powered by `fl_chart`.
   - Modal to log a new height/weight measurement with instant recalculation and persistence attempt via `DatabaseService.saveGrowthRecord`.
6. **Module 3 — Vaccination Schedule** (`vaccination_screen.dart`):
   - Toggle between two Indian immunization schedules:
     - **UIP** (Government Universal Immunization Programme)
     - **IAP** (Indian Academy of Pediatrics)
   - Status tracking (`GIVEN`, `Due`, `Overdue`) with modal to record vaccination date and clinic details.
7. **Module 4 — Developmental Milestones** (`development_screen.dart`):
   - Checklist aligned with CDC/AIIMS surveillance domains:
     - Gross Motor
     - Fine Motor
     - Language & Speech
     - Social & Cognitive
   - Includes red-flag markers for early developmental delay awareness.
8. **Module 5 — Visual Attention & Gaze Screening** (`attention_screen.dart`):
   - Kid-friendly animated visual tracking targets driven by Flutter's `AnimationController`.
   - Responsive coordinate layout using `MediaQuery` (replacing the React Native WebGazer DOM approach).
   - Displays dwell percentage and saccade latency metrics with **non-diagnostic observational framing**.

### 2.3 Anganwadi Health Worker Portal Features
1. **Worker Dashboard** (`worker_dashboard_screen.dart`):
   - Centre-level summary metrics (total screened, severe flags).
   - **Caseload Roster** with priority triage filters: `All`, `High Priority (SAM)`, `Monitor (MAM)`.
   - **Redeem Share Code Dialog**: Worker enters a parent's `NTR-XXXXXX` code to link and view that child.
2. **Worker Child Clinical Evaluation** (`worker_child_screen.dart`):
   - Input fields for weight, height, and **MUAC (Mid-Upper Arm Circumference)** tape measurement.
   - **Bilateral pitting edema** toggle.
   - Automatic triage classification:
     - **SAM (Severe Acute Malnutrition)**: MUAC `< 11.5 cm` OR bilateral edema present.
     - **MAM (Moderate Acute Malnutrition)**: MUAC `11.5 – 12.4 cm`.
     - **Normal**: MUAC `>= 12.5 cm` and no edema.
   - **AI Referral Slip Generator**: Calls `StitchService.generateReferralSummary(...)` to produce NRC/PHC referral text.

---

## 3. How the App Works (End-to-End Flows)

### 3.1 App Startup Sequence

Everything runs inside `main()` in [lib/main.dart](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/lib/main.dart) before the first UI frame renders:

```mermaid
flowchart TD
    A["App Launch (main.dart)"] --> B["WidgetsFlutterBinding.ensureInitialized()"]
    B --> C["dotenv.load('assets/app.env')"]
    C --> D["Supabase.initialize(url, anonKey)"]
    D --> E["Hive.initFlutter() + OfflineStore.init()"]
    E --> F["EasyLocalization.ensureInitialized()"]
    F --> G["AuthService.init() (restore saved session)"]
    G --> H["StitchService.init() (optional MongoDB Atlas)"]
    H --> I["Lock Orientation to Portrait"]
    I --> J["runApp: EasyLocalization -> MultiProvider -> Nutri360App"]
    J --> K["GoRouter evaluates route guard -> '/' or Dashboard"]
```

Key design detail: If MongoDB Atlas environment variables are missing, `StitchService` logs a warning and silently disables itself instead of crashing the app.

### 3.2 Navigation & Role-Based Route Guards

Defined in [lib/core/router.dart](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/lib/core/router.dart) using `go_router`:

| Route Path | Screen Widget | Access Rule |
| :--- | :--- | :--- |
| `/` | `RoleSelectionScreen` | Public |
| `/auth/parent-login` | `ParentLoginScreen` | Public |
| `/auth/worker-login` | `WorkerLoginScreen` | Public |
| `/parent` | `ParentDashboardScreen` | Parent only |
| `/parent/add-child` | `AddChildScreen` | Parent only |
| `/parent/child/:id` | `ChildProfileScreen` | Parent only |
| `/parent/child/:id/nutrition` | `NutritionScreen` | Parent only |
| `/parent/child/:id/growth` | `GrowthScreen` | Parent only |
| `/parent/child/:id/vaccination` | `VaccinationScreen` | Parent only |
| `/parent/child/:id/development` | `DevelopmentScreen` | Parent only |
| `/parent/child/:id/attention` | `AttentionScreen` | Parent only |
| `/worker` | `WorkerDashboardScreen` | Worker only |
| `/worker/child/:id` | `WorkerChildScreen` | Worker only |

**Guard Logic:**
- If `authService.currentUser == null` and route is protected -> redirect to `/`.
- If a `parent` navigates to `/worker*` -> redirect to `/parent`.
- If a `healthWorker` navigates to `/parent*` -> redirect to `/worker`.
- Unknown routes show a fallback 404 screen.

### 3.3 Parent-to-Worker Data Sharing Flow

```mermaid
sequenceDiagram
    participant P as Parent App
    participant DB as Supabase DB
    participant W as Worker App

    P->>DB: generateShareCode(childId, childName, parentId)
    DB-->>P: ShareCode "NTR-K3X9PW" (is_active=true, 7-day TTL)
    P-->>W: Parent shares "NTR-K3X9PW" verbally / WhatsApp
    W->>DB: redeemShareCode("NTR-K3X9PW", workerId)
    DB-->>W: Verify code exists, is_active=true, age < 7 days
    W->>DB: upsert into health_worker_access (worker_id, child_id)
    DB-->>W: Return linked Child record
```

- Share codes use a 32-character ambiguity-free alphabet (`ABCDEFGHJKLMNPQRSTUVWXYZ23456789` — excludes `0`, `O`, `1`, `I`).
- Expiry is enforced by `ShareCode.isExpired` (code is valid for 7 days from `createdAt`).
- Parents can soft-revoke a code by setting `is_active = false`.

### 3.4 Offline-First Sync Architecture

Implemented across [offline_store.dart](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/lib/core/services/offline_store.dart) and [database_service.dart](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/lib/core/services/database_service.dart):

- **3 Hive Boxes** store raw JSON maps (no `build_runner` code generation required):
  1. `children` — cached list of child profiles.
  2. `growth_queue` — growth measurements waiting to upload.
  3. `nutrition_queue` — nutrition screening records waiting to upload.
- **Automatic Fallback on Errors**:
  - `getParentChildren()` tries Supabase -> caches result in Hive; on failure, returns cached children.
  - `getChildById()` tries Supabase -> falls back to searching cached children.
  - `addChild()` tries Supabase -> caches locally; on failure, assigns an `offline-<timestamp>` ID and saves to Hive so the user is never blocked.
  - `saveGrowthRecord()` tries Supabase -> on failure, pushes record into `growth_queue`.
- **Connectivity Watcher**: `connectivity_plus` listens for network recovery and triggers `_flushQueues()` automatically to retry uploading queued records.

---

## 4. Technical Stack & Dependencies

From [pubspec.yaml](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/pubspec.yaml):

| Category | Package | Version | Purpose |
| :--- | :--- | :--- | :--- |
| **Backend & Auth** | `supabase_flutter` | `^2.5.0` | PostgreSQL REST client, Auth, RLS integration |
| **Env Config** | `flutter_dotenv` | `^5.1.0` | Loads `assets/app.env` at startup |
| **Navigation** | `go_router` | `^14.0.0` | Declarative URL routing & role guards |
| **State Management** | `provider` | `^6.1.0` | Exposes `AuthService` (`ChangeNotifier`) to widget tree |
| **Local Storage** | `hive`, `hive_flutter` | `^2.2.3`, `^1.1.0` | Embedded NoSQL offline cache & sync queues |
| **Key-Value Prefs** | `shared_preferences` | `^2.3.0` | Persists logged-in user session for "Remember Me" |
| **Charts** | `fl_chart` | `^0.69.0` | Growth curve line charts |
| **Camera / Media** | `image_picker` | `^1.1.0` | Meal photo capture & gallery selection |
| **Localization** | `easy_localization`, `intl` | `^3.0.7`, `any` | 7-language JSON translations & date formatting |
| **Networking** | `http` | `^1.2.0` | MongoDB Atlas Data API / Functions requests |
| **Connectivity** | `connectivity_plus` | `^6.0.3` | Detects online/offline transitions for queue flushing |
| **Animations** | `flutter_animate` | `^4.5.0` | Declarative entrance animations |
| **Linting** | `flutter_lints` | `^4.0.0` | Dart static analysis rules |

---

## 5. Project Folder Structure

```text
nutri360_flutter/
├── .github/workflows/
│   └── build_apk.yml              # GitHub Actions CI pipeline for Android APK
├── android/
│   ├── app/
│   │   ├── build.gradle           # App-level Gradle (minSdk 24, Java/Kotlin 17)
│   │   └── src/main/
│   │       └── AndroidManifest.xml # Internet, Camera, BLE permissions
│   ├── build.gradle               # Root build dir & clean task config
│   ├── gradle.properties          # JVM heap, AndroidX, Jetifier
│   ├── gradle/wrapper/
│   │   └── gradle-wrapper.properties # Gradle 8.14.3
│   └── settings.gradle            # AGP 8.11.1, Kotlin 2.2.20, Flutter plugin loader
├── assets/
│   ├── app.env                    # Bundled environment variables (Supabase/Atlas)
│   ├── images/                    # icon.png, logo.png, splash.png, adaptive-icon.png, favicon.png
│   └── translations/              # en, hi, te, ta, kn, bn, mr JSON files
├── lib/
│   ├── main.dart                  # Entry point & initialization pipeline
│   ├── core/
│   │   ├── router.dart            # GoRouter routes & role-based guards
│   │   ├── models/                # child, growth_record, nutrient_breakdown, nutrition_record, share_code, user
│   │   ├── services/              # auth_service, database_service, offline_store, stitch_service
│   │   ├── theme/                 # app_colors, app_typography, app_theme
│   │   └── utils/                 # formatters, growth_calculations, nutrition_guidance, vitamin_d_formula
│   ├── features/
│   │   ├── auth/                  # role_selection, parent_login, worker_login
│   │   ├── parent/                # dashboard, add_child, child_profile + 5 modules
│   │   └── worker/                # dashboard, worker_child evaluation
│   └── shared/widgets/            # app_button, app_card, app_header, status_badge
├── pubspec.yaml                   # Dependencies and bundled assets
├── supabase_schema.sql            # Complete PostgreSQL schema + RLS + seed data
├── CODEBASE_EXPLANATION.md        # Short file-by-file architecture summary
└── NUTRI360_COMPLETE_GUIDE.md     # This document
```

---

## 6. Core Technical Components

### 6.1 Data Models (`lib/core/models/`)

| File | Class / Enums | Key Details |
| :--- | :--- | :--- |
| `user.dart` | `User`, `UserRole` (`parent`, `healthWorker`, `clinician`, `admin`) | Includes static `User.demoParent` and `User.demoWorker` accounts, `isDemo`, `fullName`, `centreCode` |
| `child.dart` | `Child`, `Sex` (`male`, `female`, `other`) | Computed `ageInMonths` & `ageDisplay`; supports both `snake_case` (Postgres) and `camelCase` JSON; provides `toInsertJson()` & `toUpdateJson()` |
| `growth_record.dart` | `GrowthRecord` | Stores anthropometrics, BMI, Z-scores (`hc`, `bmi`, `weight`, `height`), WHO interpretation, and `growthFlag`; provides `toInsertJson()` |
| `share_code.dart` | `ShareCode` | `NTR-XXXXXX` code with computed `isExpired` (7-day TTL) and `isRedeemable` (`isActive && !isExpired`); dual `snake_case`/`camelCase` parsing |
| `nutrient_breakdown.dart` | `NutrientBreakdown` | Immutable value object for macros, minerals, and vitamins with `operator +`, `scale()`, and `NutrientBreakdown.zero` |
| `nutrition_record.dart` | `NutritionScreeningRecord`, `SyncSource` (`manual`, `esp32Wifi`, `esp32Ble`, `nutribandWifi`) | Captures DDS, food groups, meal frequency, sunlight minutes, Vitamin D totals, and device provenance |

### 6.2 Services Layer (`lib/core/services/`)

All services use the **Singleton pattern** (`ServiceName.instance`):

- **`AuthService`** (extends `ChangeNotifier`):
  - `init()`, `loginParent()`, `loginWorker()`, `logout()`, `resetPassword()`, `_persistUser()`
  - Hides Supabase's `User` class to avoid naming conflict with Nutri360's `core/models/user.dart`.
  - Restores demo and real sessions from `SharedPreferences`.
- **`DatabaseService`**:
  - Children: `getParentChildren()`, `getChildById()`, `addChild()`, `updateChild()`, `deleteChild()`
  - Growth: `getGrowthHistory()`, `saveGrowthRecord()`
  - Share Codes: `generateShareCode()`, `redeemShareCode()`, `revokeShareCode()`
  - Worker Caseload: `getWorkerChildren()` (PostgREST inner join with `health_worker_access`)
- **`OfflineStore`**:
  - `init()`, `cacheChildren()`, `saveChildLocally()`, `getCachedChildren()`, `queueGrowthRecord()`, `queueNutritionRecord()`, `manualSync()`, `pendingSyncCount`, `dispose()`
- **`StitchService`**:
  - `init()`, `syncScreeningRecord()`, `generateReferralSummary()`, `logAnalyticsEvent()`
  - Uses HTTP calls to MongoDB Atlas Data API endpoints; fails gracefully if unconfigured.

### 6.3 Clinical & Scientific Algorithms (`lib/core/utils/`)

1. **WHO Child Growth Standards (`growth_calculations.dart`)**
   - Uses the **Box-Cox Power Exponential (LMS)** method from the WHO 2006 MGRS reference to transform raw weight, height, BMI, and head circumference into Z-scores (clamped to `[-6, +6]`) and percentiles (via Abramowitz & Stegun normal CDF approximation).
   - Traffic-light thresholds:
     - `Z >= -1 SD`: **Normal** (Green `#4CAF50`)
     - `-2 SD <= Z < -1 SD`: **Monitor** (Amber `#FF9800`)
     - `Z < -2 SD`: **High Priority / SAM** (Red `#F44336`)
     - Missing/invalid input: **Insufficient Data** (Grey `#9E9E9E`)

2. **Dual-Source Vitamin D Biophysical Model (`vitamin_d_formula.dart`)**
   - Based on DuBois & DuBois (1916) and Webb & Holick (1988):
     $$\text{BSA (m}^2\text{)} = 0.007184 \times \text{weight(kg)}^{0.425} \times \text{height(cm)}^{0.725}$$
     $$\text{Sunlight Vitamin D (IU)} = \text{minutes} \times \text{UVI} \times \text{BSA} \times 16$$
     $$\text{Total Vitamin D (IU)} = \text{dietary IU} + \text{sunlight IU}$$
     $$\%\,\text{RDA} = \left(\frac{\text{Total Vitamin D}}{400}\right) \times 100$$
   - Status tiers: `< 100 IU` **Deficient**, `< 200 IU` **Insufficient**, `< 400 IU` **Adequate**, `>= 400 IU` **Optimal**.

3. **Indian Food Database & WHO IYCF Engine (`nutrition_guidance.dart`)**
   - 45 offline Indian `FoodItem` entries across the **8 WHO food groups**: `grains`, `legumes`, `dairy`, `eggs`, `meatFish`, `fruitsVeg`, `vitaminARich`, `other`.
   - Nutrient profiles modeled per 100 g using IFCT 2017 conventions.
   - Determines age-locked `NutritionMode` (`exclusiveBreastfeeding`, `earlyWeaning`, `complementaryFeeding`, `diverseFeeding`).

4. **Shared Formatters (`formatters.dart`)**
   - Pure-static helpers for compact/verbose age strings, localized dates/times, signed Z-scores (`+0.4` / `-2.5`), auto-precision nutrient units, and canonical `NTR-XXXXXX` share codes.

### 6.4 Theme & Shared UI System

- **Theme (`lib/core/theme/`)**:
  - `app_colors.dart`: Brand sky blue (`#0EA5E9`), health worker teal (`#14B8A6`), amber warnings (`#F59E0B`), parent indigo (`#6366F1`), and semantic green/amber/red traffic-light palettes.
  - `app_typography.dart`: Centralized scale (`11` to `36` pt), weights (`400–700`), and line heights (`1.2–1.75`) using the `Inter` font family with system sans-serif fallback.
  - `app_theme.dart`: Single Material 3 `AppTheme.light()` configuration consumed in `MaterialApp.router`.
- **Reusable Widgets (`lib/shared/widgets/`)**:
  - `AppButton` — Consistent primary/secondary button with loading state support.
  - `AppCard` — Rounded surface container with Nutri360 border & padding conventions.
  - `AppHeader` — Custom `PreferredSizeWidget` top navigation bar.
  - `StatusBadge` — Color-coded pill badge for clinical flags (`Normal`, `Monitor`, `High Priority`, `GIVEN`, etc.).

---

## 7. Database Schema (Supabase PostgreSQL)

Defined in [supabase_schema.sql](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/supabase_schema.sql). It creates **16 tables**, enables **Row Level Security (RLS)** on every table, adds permissive policies for testing/demo clients (`anon` and `authenticated`), and inserts initial seed data:

| Table | Purpose |
| :--- | :--- |
| `users` | Parent, health worker, clinician, and admin profiles |
| `health_workers` | Worker ID + Centre Code lookup table for worker login |
| `children` | Core child profile, demographics, latest anthropometrics, and `parent_id` |
| `growth_records` | Historical weight, height, head circumference, BMI, and Z-scores |
| `share_codes` | `NTR-XXXXXX` codes linking parents' children to workers |
| `health_worker_access` | Active access grants between `worker_id` and `child_id` |
| `parent_child_access` | Parent-to-child relationship mapping |
| `vaccinations` | UIP/IAP schedule items with two-sided worker admin & parent confirmation fields |
| `development_records` | Developmental milestone responses and review flags |
| `nutrition_screenings` | Full dietary diversity, sunlight exposure, Vitamin D, and IoT sync source logs |
| `nutrition_records` | Legacy simplified nutrition records table |
| `visual_attention_sessions` | 10-second gaze/stimulus tracking telemetry (JSONB frames) |
| `vision_sessions` | Legacy/worker vision engagement session records |
| `screening_outputs` | Combined NutriScore priority triage outputs across all domains |
| `referrals` | Worker referrals to NRC/DEIC/PHC facilities |
| `audit_logs` | Event audit trail |

---

## 8. Dual-Backend Architecture (Supabase + MongoDB Atlas)

| Layer | Technology | Role |
| :--- | :--- | :--- |
| **Primary Transactional DB** | Supabase (PostgreSQL) | Source of truth for users, workers, children, growth history, share codes, and access grants |
| **Analytics & Serverless Layer** | MongoDB Atlas (optional) | Mirrors screening records for analytics, logs events, and runs serverless AI referral summary generation |
| **Local Offline Layer** | Hive + SharedPreferences | Caches children, queues offline records, and persists login state |

---

## 9. Android Configuration & Permissions

Configured for Flutter 3.47+ toolchain compatibility:

- **Gradle Wrapper**: `8.14.3` (`gradle-8.14.3-all.zip`)
- **Android Gradle Plugin (AGP)**: `8.11.1`
- **Kotlin**: `2.2.20` using the modern `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }` DSL
- **Java Compatibility**: `JavaVersion.VERSION_17`
- **SDK Levels**: `minSdk = 24` (required for CameraX/ML Kit/BLE), `compileSdk` and `targetSdk` inherited from Flutter
- **Build Flags** (`android/gradle.properties`): `org.gradle.jvmargs=-Xmx4G`, `android.useAndroidX=true`, `android.enableJetifier=true`
- **Release Signing**: Currently uses `signingConfigs.debug` so test APKs can be installed directly without a production keystore (`minifyEnabled = false`, `shrinkResources = false`).

**Declared Permissions (`AndroidManifest.xml`):**
- `INTERNET`, `ACCESS_NETWORK_STATE`
- `CAMERA` (optional hardware feature — for AI Meal Snap & future gaze tracking)
- `BLUETOOTH`, `BLUETOOTH_ADMIN`, `BLUETOOTH_SCAN` (`neverForLocation`), `BLUETOOTH_CONNECT`, `ACCESS_FINE_LOCATION` (maxSdk 30), `ACCESS_COARSE_LOCATION` (maxSdk 30) — prepared for BLE **NutriBand / NutriWatch** IoT device sync.

---

## 10. CI/CD Build Pipeline (GitHub Actions)

Defined in [.github/workflows/build_apk.yml](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/.github/workflows/build_apk.yml) (**Build & Release Nutri360 APK**):

- **Triggers**: Every push to `main`, or manual `workflow_dispatch`.
- **Steps**:
  1. Checks out repository (`actions/checkout@v4`).
  2. Sets up Java 17 Temurin (`actions/setup-java@v5`).
  3. Sets up Flutter stable channel with cache (`subosito/flutter-action@v2`).
  4. Runs `flutter doctor -v`.
  5. Generates `android/local.properties` (`flutter.sdk`, `versionCode=1`, `versionName=1.0`).
  6. Runs `flutter pub get`.
  7. Runs `flutter analyze --no-fatal-infos --no-fatal-warnings`.
  8. Builds release APK: `flutter build apk --release --no-tree-shake-icons`.
  9. Uploads `build.log` (7-day retention) and `app-release.apk` as `nutri360-android-apk` (30-day retention).

---

## 11. Demo Credentials & Quick Setup

### Demo Accounts (work offline / without Supabase Auth)
| Portal | Credentials |
| :--- | :--- |
| **Parent Portal** | Email: `pooja.parent@nutri360.org` · Password: `demo12345` |
| **Worker Portal** | Worker ID: `HW-ANG-4019` · Centre Code: `ANG-4019` |

### Connecting a Real Supabase Project
1. Run [supabase_schema.sql](file:///home/sivaguru/.gemini/antigravity/scratch/nutri360_flutter/supabase_schema.sql) in **Supabase Dashboard -> SQL Editor -> New query -> Run**.
2. Go to **Project Settings -> API** and copy:
   - `Project URL`
   - `anon` / publishable **public** key *(never commit the `service_role` secret key to Git!)*
3. Update `assets/app.env`:
   ```properties
   SUPABASE_URL=https://<your-project>.supabase.co
   SUPABASE_ANON_KEY=<your-anon-public-key>
   APP_ENV=development
   ENABLE_DEMO_MODE=true
   ```
4. Push to `main` to trigger GitHub Actions and download the updated APK artifact.

---

## 12. Current Implementation Status & Known Gaps

Being transparent about what is already live vs. what still uses sample/local data helps prioritize the next round of fixes:

| Area | Current Status |
| :--- | :--- |
| **Android APK Build (CI/CD)** | Working — GitHub Actions builds `nutri360-android-apk` cleanly |
| **Supabase Connection (`assets/app.env`)** | **Needs real credentials** — currently still contains `https://your-project.supabase.co` placeholder |
| **Local Offline Fallback (`addChild`, `getParentChildren`, `saveGrowthRecord`)** | Implemented locally in commit `9a8eb14` (**pending push to GitHub**) |
| **Share Code `snake_case` Parsing** | Fixed locally in commit `9a8eb14` (**pending push to GitHub**) |
| **Nutrition Screen (`nutrition_screen.dart`)** | Interactive UI + live calculations working; **not yet saving/loading** nutrition logs to Supabase/Hive |
| **Growth Screen (`growth_screen.dart`)** | WHO Z-scores + chart working; starts with sample points and calls `saveGrowthRecord` on new entries |
| **Vaccination & Development Screens** | Interactive checklists working with **local in-memory sample lists** (not yet synced to Supabase tables) |
| **Attention Screen (`attention_screen.dart`)** | Animated stimulus tracking simulation working; **live camera/ML gaze inference** and DB session saving not yet wired |
| **Worker Dashboard (`worker_dashboard_screen.dart`)** | Uses a sample caseload list initially alongside `DatabaseService` hooks |
| **Offline Nutrition Queue (`_flushNutritionQueue`)** | Placeholder — deletes queued entries without uploading until the Supabase endpoint is connected |
| **Font Asset (`Inter`)** | Referenced in `app_typography.dart`, falls back to system sans-serif if font files are not added to `pubspec.yaml` |
| **Security (RLS & Release Signing)** | `supabase_schema.sql` uses permissive `anon`/`authenticated` RLS policies for testing, and release APK is debug-signed; tighten both before production deployment |
| **GitHub Actions `build_apk.yml`** | Still contains the `dpaste.org` error log upload step on failure (can be replaced with inline `tail` output if preferred) |
| **Local Commit Pending Push** | Commit `9a8eb14` (`supabase_schema.sql`, offline fallback, `share_code.dart` fix) is currently local (`main` ahead of `origin/main` by 1 commit) |

