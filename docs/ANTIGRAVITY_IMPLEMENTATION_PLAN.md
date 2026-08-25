# CALSERVICES MOBILE — ANTIGRAVITY IMPLEMENTATION PLAN

**Document:** `docs/ANTIGRAVITY_IMPLEMENTATION_PLAN.md`
**Version:** Phase 0 Complete
**Date:** 2026-08-22
**Status:** Phase 0 readiness assessment — awaiting Flutter SDK installation

---

## Executive Summary

This document is the master implementation plan for the **CalServices Customer
Android Application** — a new, production-quality Flutter app for Google Play Store
that provides native mobile access to the existing CalServices production backend at
`https://customer.caldimservices.online`.

The plan is grounded in the **CalServices Mobile Handover Bible** (primary source of
truth), cross-referenced with direct inspection of the production web application
and verified backend source code analysis documented therein.

---

## Phase 0 — Environment & Skill Setup

### Status: 🟡 SUBSTANTIALLY COMPLETE — Flutter SDK installation required

### What was completed this session
1. ✅ Read the complete Handover Bible (`CalServices_Mobile_Handover_Bible.md`)
2. ✅ Visually inspected the production web app at https://customer.caldimservices.online/
3. ✅ Identified the brand design system (colors, typography, layout patterns)
4. ✅ Audited existing tooling environment
5. ✅ Created 10 project-specific skills under `.agents/skills/`
6. ✅ Created `docs/BACKEND_CHANGE_REQUESTS.md` with 6 documented BCRs
7. ✅ Created `docs/IMPLEMENTATION_STATUS.md` (living tracker)
8. ✅ Created this implementation plan

### Environment Audit Results

| Component | Status | Detail |
|-----------|--------|--------|
| Flutter SDK | ❌ NOT INSTALLED | Must install before Phase 1 |
| Dart SDK | ❌ NOT INSTALLED | Bundled with Flutter |
| Android Studio | ✅ D:\Android_Studio | JBR Java 25.0.2 bundled |
| Android SDK | ✅ D:\Android\Sdk | Platforms: android-36, android-37.0 |
| Build Tools | ✅ 35.0.0, 36.0.0 | Ready |
| ADB | ✅ Working | `D:\Android\Sdk\platform-tools\adb.exe` |
| System Images | ✅ android-37.2-beta3 | AVD can be created |
| ANDROID_HOME | ✅ Set | `C:\Users\USER\AppData\Local\Android\Sdk` |
| JAVA_HOME | ✅ Set | Android Studio JBR |
| Physical device | ❌ None connected | Use emulator |
| Existing Flutter project | ❌ None | Fresh project needed |

### 🚨 BLOCKER: Flutter SDK Not Installed

**`flutter` and `dart` commands are not in PATH and not found anywhere on the system.**

**Installation steps (to be done before Phase 1):**
```powershell
# Option A: Manual (recommended for Windows)
# 1. Download: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_stable.zip
# 2. Extract to D:\flutter
# 3. Add D:\flutter\bin to PATH (User environment variables)
# 4. Restart terminal
# 5. flutter doctor

# Option B: via winget
winget install --id Google.Flutter

# Option C: via Chocolatey (if installed)
choco install flutter
```

After installation, run:
```powershell
flutter doctor -v
flutter doctor --android-licenses  # accept licenses
```

Expected result after setup:
- Flutter channel: stable, version 3.x.x+
- Android toolchain: ✓
- Android Studio: ✓ (or just SDK, AS not required for CLI)
- Connected device: AVD or physical device

---

## Skills Created (Phase 0)

All 10 required skills have been created under `.agents/skills/`:

| Skill | Path | Purpose |
|-------|------|---------|
| `calservices-mobile-architecture` | `.agents/skills/calservices-mobile-architecture/SKILL.md` | Project structure, layers, routing, state management |
| `calservices-ui-ux` | `.agents/skills/calservices-ui-ux/SKILL.md` | Design system, colors, components, screens |
| `calservices-api-integration` | `.agents/skills/calservices-api-integration/SKILL.md` | Dio, normalizer, money parsing, all endpoints |
| `calservices-authentication` | `.agents/skills/calservices-authentication/SKILL.md` | OTP, tokens, refresh gap, Google login, guest |
| `calservices-booking` | `.agents/skills/calservices-booking/SKILL.md` | available_actions, lifecycle, technician, prices |
| `calservices-payment` | `.agents/skills/calservices-payment/SKILL.md` | Razorpay, order flow, amount handling |
| `calservices-websocket` | `.agents/skills/calservices-websocket/SKILL.md` | Tracking WS, OTP WS, backoff, fallback |
| `calservices-testing` | `.agents/skills/calservices-testing/SKILL.md` | Test strategy, required tests, commands |
| `calservices-security` | `.agents/skills/calservices-security/SKILL.md` | Token storage, transport, logging, secrets |
| `calservices-android-release` | `.agents/skills/calservices-android-release/SKILL.md` | Signing, ProGuard, Play Store checklist |

---

## Web App Design System (Extracted)

From visual inspection of https://customer.caldimservices.online/:

### Brand Colors
| Token | Value | Usage |
|-------|-------|-------|
| Primary Green | `#1A7C5A` | Logo, CTA buttons, nav links, checkmarks |
| Primary Dark | `#0D4D38` | Hover states |
| Accent | `#00A878` | Highlights, success badges |
| Background | `#F0F4F8` | Page background |
| Surface | `#FFFFFF` | Cards, modals |
| Text Primary | `#1A1A2E` | Headings, important text |
| Text Secondary | `#6B7280` | Body copy, subtitles, captions |
| Error | `#EF4444` | Error banners ("Failed to fetch") |
| Success | `#10B981` | Success states |
| Warning | `#F59E0B` | Warnings |

### Typography
- Font family: Clean sans-serif (Inter or Plus Jakarta Sans via Google Fonts)
- Hero: Bold, large — "Professional Services Made Simple"
- Subhead: Regular, secondary color
- Price: Bold, primary color, ₹ prefix
- CTA buttons: Medium weight, white on primary green

### Key UI Patterns Observed
- Card radius: ~12dp
- "ADD" button: primary green, bottom of card thumbnail
- Status tags: "Popular" (warm amber), "Essential" (cool blue)
- Search bar: rounded, light background
- Login modal: clean white card, step indicator, primary CTA
- Navigation: horizontal top nav on web → becomes bottom nav on mobile
- Location selector: prominent location chip in header

---

## Phase-by-Phase Implementation Plan

### Phase 1 — Flutter Project Foundation
**Prerequisite:** Flutter SDK installed and `flutter doctor` passing

```bash
cd D:\Caldim\Caldim\calservices_mobile
flutter create calservices_customer \
  --org com.caldim \
  --project-name calservices_customer \
  --platforms android
```

**Deliverables:**
- Flutter project at `D:\Caldim\Caldim\calservices_mobile\calservices_customer\`
- `lib/` structure per architecture skill
- `pubspec.yaml` with all required dependencies
- `lib/config/env.dart` with production URLs
- `lib/shared/theme/` with Material 3 theme + brand tokens
- `lib/routing/app_router.dart` skeleton
- App shell: bottom navigation + guest-accessible home route
- `flutter analyze` passes, `flutter run` launches blank home screen

**Key dependencies (pubspec.yaml):**
```yaml
dependencies:
  flutter:
    sdk: flutter
  # State management
  flutter_riverpod: ^2.x.x
  riverpod_annotation: ^2.x.x
  # Networking
  dio: ^5.x.x
  # Routing
  go_router: ^13.x.x
  # Secure storage
  flutter_secure_storage: ^9.x.x
  # UI
  google_fonts: ^6.x.x
  shimmer: ^3.x.x
  # Maps
  google_maps_flutter: ^2.x.x
  # Payment
  razorpay_flutter: ^1.x.x
  # Decimal math
  decimal: ^2.x.x
  # Image/PDF
  cached_network_image: ^3.x.x
  flutter_pdfview: ^1.x.x
  image_picker: ^1.x.x
  # WebSocket
  web_socket_channel: ^2.x.x
  # Connectivity
  connectivity_plus: ^5.x.x
  # Google Sign-In
  google_sign_in: ^6.x.x

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.x.x
  riverpod_generator: ^2.x.x
  build_runner: ^2.x.x
  json_serializable: ^6.x.x
  freezed: ^2.x.x
  mocktail: ^1.x.x
```

---

### Phase 2 — Networking + Response Normalisation + Money Parsing

**Deliverables:**
- `lib/core/network/api_client.dart` — Dio with interceptors
- `lib/core/network/auth_interceptor.dart` — Bearer token injection + 401 handling
- `lib/core/network/error_interceptor.dart` — typed errors
- `lib/core/network/logging_interceptor.dart` — debug-only, no token logging
- `lib/core/network/response_normalizer.dart` — handles shapes A, B, C, D
- `lib/core/errors/api_error.dart` — typed error hierarchy
- `lib/core/utils/money_parser.dart` — per-field, string+number→Decimal
- `lib/core/utils/validators.dart` — phone, OTP
- `test/core/network/response_normalizer_test.dart` — all 4 shapes
- `test/core/utils/money_parser_test.dart` — all money type combinations

---

### Phase 3 — Authentication + Secure Storage

**Screens:** PhoneAuthScreen, OtpVerificationScreen, ProfileCompletionScreen

**Key implementation notes:**
- OTP WS fast-lane with REST fallback
- Tokens stored in `flutter_secure_storage`
- Session bootstrap: call `GET /api/auth/me/` on every app launch
- Refresh gap handling: 401 → attempt refresh → failure → re-auth
- Google Sign-In UI: mark as "coming soon" until BCR-002 deployed
- Router guard: auth-required routes redirect to phone entry if no token

---

### Phase 4 — Home + Catalog

**Screens:** HomeScreen, category grid

**Key notes:**
- Home is guest-accessible (no auth wall)
- Categories from `GET /api/catalog/categories/` — bare array response (Shape C)
- Services from `GET /api/catalog/services/?category_slug=...`
- Location selector: city/area dropdown (not live GPS on home)

---

### Phase 5 — Service Detail + Package/Add-on Selection

**Screens:** ServiceDetailScreen, PackageSelectorSheet (bottom sheet)

**Key notes:**
- Packages + add-ons from single endpoint: `GET /api/settings/catalog/public/packages/?service_slug=...`
- Cart state: local, ephemeral — not persisted to backend until booking creation
- Price display: `CatalogServiceSerializer.price` is a **String** ("499.00") — parse with `Decimal.parse()`

---

### Phase 6 — Saved Addresses + Logistics Booking

**Screens:** AddressListScreen, AddAddressMapScreen, LogisticsBookingScreen

**Key notes:**
- Google Maps API key: Android-restricted (package name + SHA-1)
- Logistics category enum: **VERIFY against backend enum values** before wiring — known bug with `mini_truck` not matching real enum
- Address endpoints require auth

---

### Phase 7 — Booking + Checkout (excluding payment)

**Screens:** BookingCheckoutScreen, BookingConfirmationScreen

**Key notes:**
- No login wall before `POST /api/booking/`
- Coupon validation: advisory only — backend may not enforce all eligibility rules
- Cart data sent as JSON array of `{id, quantity, price}` items
- Photo field: optional, not server-enforced

---

### Phase 8 — Razorpay Payment (NOT BLOCKED)

**Key notes:**
- Use `razorpay_flutter` SDK
- `POST /api/v1/payment/order/` → get `amount` (integer Paise) + `key_id`
- Use `amount` verbatim — **never multiply by 100**
- After client callback: poll booking status for authoritative confirmation
- Never embed Razorpay secret key

---

### Phase 9 — My Bookings + Booking Detail

**Screens:** MyBookingsScreen, BookingDetailScreen, RescheduleModalSheet, RefundRequestSheet

**Key notes:**
- All action buttons driven by `available_actions`
- Technician: null/empty → "will be assigned" placeholder
- 599.0 fallback → "Amount unavailable" display
- Rescheduling: verify slots endpoint contract before building live-availability UI
- Refund evidence: disclose known bug (BCR-003)

---

### Phase 10 — Live Tracking + WebSocket

**Screens:** LiveTrackingScreen

**Key notes:**
- WS auth via `?token=` query param (not header)
- Reconnect: `min(1000 * 1.5^n, 8000)` ms
- Heartbeat: 25s ping
- REST fallback: `GET /api/booking/{identifier}/live-location/`
- App lifecycle: disconnect on background, reconnect on foreground
- Do NOT recompute ETA client-side — use tracking payload value

---

### Phase 11 — Support + Complaints + Feedback + Work Extension

**Screens:** SupportCenterScreen, TicketChatScreen, FeedbackModal, WorkExtensionDecisionScreen, LegalPolicyScreen

**Key notes:**
- Ticket add_message contract: VERIFY before building
- Work extension: deep-link only, tokenized, no login required
- Feedback: deep-link entry, tokenized
- Legal: static content or simple WebView

---

### Phase 12 — PDF / Media / Files

**Key notes:**
- Invoice: in-app PDF viewer (`flutter_pdfview`)
- Complaint evidence: multipart upload
- Ticket attachments: multipart upload
- Camera: `image_picker` with `ImageSource.camera`
- Never expose server filesystem paths

---

### Phase 13 — Testing + Production Hardening

**Key notes:**
- Full test suite per testing skill
- `flutter analyze` zero errors
- Release APK for internal testing
- Release AAB for Play Store
- No debug logging in release build
- All security checklist items confirmed

---

## Known Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|-----------|
| Flutter not installed | Blocks Phase 1 | Install immediately — instructions above |
| Refresh token gap (BCR-001) | Users log out on token expiry | Force re-auth; document in KNOWN_ISSUES |
| Google login gap (BCR-002) | Google Sign-In non-functional | Show "coming soon" state |
| 4 response envelope shapes | Parsing crashes if any missed | Comprehensive normalizer + tests |
| Mixed money types | Silent wrong prices | Per-field parsing + tests |
| 599.0 fallback | Wrong price shown | Detect + show "unavailable" message |
| unverified endpoint contracts | Wrong request crashes app | Stop and verify before implementing |

---

## Acceptance Criteria for Full Completion

Per Handover Bible Section 40:
1. All 24 customer-facing screens implemented
2. All implemented API contracts verified against backend
3. OTP authentication working end-to-end
4. Guest booking working end-to-end
5. Authenticated booking working end-to-end
6. Real Razorpay payment working (verified live integration)
7. Live tracking working with WS + REST fallback
8. File/PDF functionality working
9. All error/loading/empty states implemented
10. Android back navigation natural throughout
11. Deep links working (tracking, feedback, work-extension)
12. No production secrets in code
13. `flutter analyze` passing
14. All tests passing
15. Release build succeeds
16. Real-device testing completed
17. Web/mobile functional parity checklist completed

---

*This plan will be updated at the start of each phase with verification results and
any discovered discrepancies from the Handover Bible.*
