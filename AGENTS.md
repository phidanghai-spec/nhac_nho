# AGENTS.md — Nhắc Nhở (Flutter Offline Smart Schedule, Nutrition, Sleep & Medication)

## 1. Overview
**Nhắc Nhở** is a 100% offline Flutter mobile app (iOS App Store & Android) for circadian scheduling, Vietnamese nutrition planning, sleep hygiene, and personal medication reminders, tailored for **3 age modes**: Standard (`standard`), Senior Easy (`seniorEasy`), and Kids Fun (`kidsFun`).

## 2. Tech Stack
- **Flutter / Dart:** Dart SDK `^3.14.0`, decoupled `package:material_ui/material_ui.dart` (do NOT mix `package:flutter/material.dart` unless already used by a file; prefer `package:material_ui/material_ui.dart`).
- **State & Routing:** `flutter_riverpod` (`^3.5.0`), `go_router` (`^18.1.4`).
- **Storage:** `sqflite` (`^2.4.6`, schema v2), `shared_preferences` (`^2.5.6`), `sqflite_common_ffi` (dev tests).
- **Notifications & Time:** `flutter_local_notifications` (`^23.0.2`), `timezone`, `flutter_timezone`, `permission_handler`.
- **UI & Charts:** `flex_color_scheme`, `dynamic_color`, `google_fonts`, `fl_chart`, `lucide_icons_flutter`, `flutter_slidable`, `flutter_animate`.

## 3. Dev & Verification Commands
Run all commands from `d:\03_Projects\nhac_nho_workspace\nhac_nho`:
```powershell
flutter pub get
flutter analyze
flutter test
```

## 4. Core Architecture Boundaries
Strict 1-way Clean Architecture: `presentation → application → domain ← data`
- `lib/domain/**`: Pure Dart ONLY. Zero Flutter, SQLite, or platform plugin imports.
- `lib/data/**`: Implements domain repository & service interfaces (`sqflite`, `shared_preferences`, `flutter_local_notifications`).
- `lib/application/**`: Riverpod providers & controllers orchestrating domain + data.
- `lib/presentation/**`: Warm Editorial Bento + Notebook UI, 3 `ExperiencePersona` modes, responsive iPad (`>= 600dp`), WCAG AA/AAA contrast, `textScaler = 2.0` safe.

## 5. Key Constraints & App Store Guardrails
- **100% Offline:** Never add cloud login, remote tracking, or hidden network calls.
- **iOS App Store Compliance:**
  - Never show Android-only permissions (`Exact Alarm`, `Battery Optimization`, `dontkillmyapp.com`, Samsung/Xiaomi/Oppo) on iOS (`defaultTargetPlatform == TargetPlatform.iOS`).
  - Keep `ios/Runner/PrivacyInfo.xcprivacy` updated and registered in Xcode resources.
  - Prioritize `medication` notifications first inside the iOS 60-notification sliding window.
  - Always display scientific citations & non-diagnostic medical disclaimer (Guideline 1.4.1).
- **Accessibility:** Minimum tap target `48x48dp` (`56dp` height in `seniorEasy` mode). Vietnamese `Semantics` labels on icon buttons. No overflow at `textScaler = 2.0`.
- **Zero-Slop Rule:** Write tests first or alongside every domain/data change. No justification comments for hacks.

## 6. Additional Documentation Index
- Architecture & Phase 0–8 history: `docs/DEV_GUIDE.md`
- Visual Tokens & Multi-Age UX Spec: `docs/DESIGN_TOKENS.md`
- iOS App Store Release Checklist: `docs/APP_STORE_CHECKLIST.md`
- Offline Privacy Policy (App Store URL): `docs/PRIVACY_POLICY.md`
