---
name: calservices-mobile-architecture
description: >
  Master Flutter architecture skill for the CalServices customer Android app.
  Use this skill when making any structural, layering, routing, state-management,
  or project-organisation decisions. This is the first skill to read.
---

# CalServices Mobile — Architecture Skill

## Purpose
Define and enforce the Flutter project architecture for the CalServices customer
Android application. The app is a new Flutter client for an existing production
backend — it must never re-implement backend business logic.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Sections 17–20, 25)
- SECONDARY: Existing React web app at https://customer.caldimservices.online/
- NEVER: Legacy `/Caltrack` config, `caldimproducts.com`, or localhost URLs

## When to Use
- Creating any new file or directory in `lib/`
- Choosing a state-management solution
- Designing routing/navigation
- Adding a new dependency
- Deciding where a piece of logic lives (UI vs domain vs data vs core)

## Project Structure (canonical)
```
lib/
  core/
    network/          # Dio client, response normalizer, interceptors
    storage/          # Secure token storage, non-sensitive local cache
    websocket/        # WS client wrapper (reconnect, heartbeat, state)
    errors/           # Typed exceptions/failures
    utils/            # Formatters (money, date), validators (phone, OTP)
  config/
    env.dart          # API_BASE_URL / WS_BASE_URL per build flavor
  routing/
    app_router.dart   # Route table + guards
  shared/
    widgets/          # Buttons, cards, loading/empty/error state widgets
    theme/            # Design tokens
  features/
    auth/             # phone entry, OTP verify, profile completion
    home/             # category discovery
    catalog/          # service detail, package/add-on selection
    logistics/        # truck/2-wheeler/movers booking
    addresses/        # saved address list/add/edit
    booking/          # checkout, my bookings, booking detail
    payments/         # Razorpay payment sub-flow
    tracking/         # live tracking screen + WS integration
    support/          # tickets, complaints, feedback, work-extension
    profile/          # account settings
  main.dart
```

## Layers (strict, no shortcuts)
```
Presentation (Screens, Widgets, Notifiers)
    ↓
Domain (thin — server owns the business logic)
    ↓
Data (Repositories + Remote data sources over Dio)
    ↓
Core Infrastructure (Dio + Normalizer, WebSocket, Secure Storage)
```

## State Management: Riverpod
- Server state: repositories, cache invalidated on pull-to-refresh
- Client/UI state: local, ephemeral, not persisted beyond a flow
- Auth state: single source of truth for router guard + every authenticated screen
- Tracking state: explicit WebSocket lifecycle (connected/reconnecting/disconnected)

## Production Connectivity (NEVER change these)
- API_BASE_URL: `https://customer.caldimservices.online/api`
- WS_BASE_URL: `wss://customer.caldimservices.online/ws`

## Project-Specific Rules
1. Flutter ONLY — no React Native, Expo, Ionic, or WebView-primary app
2. Material 3 design system
3. Dio for all HTTP
4. `flutter_secure_storage` (Android Keystore-backed) for tokens
5. Declarative routing (go_router preferred)
6. Null safety enforced throughout
7. No hardcoded business rules — backend is authoritative
8. Feature code isolated — no cross-feature imports except through shared/core
9. Run `flutter analyze` and `dart format` before marking any phase complete
10. No `TODO` placeholders shipped as completed features

## Common Failure Modes
- Importing a feature's internals from another feature → use shared/ or define an interface
- Putting business logic in widgets → move to notifier/repository
- Hardcoding the booking state machine → drive from `available_actions`
- Using `SharedPreferences` for auth tokens → use `flutter_secure_storage`
- Connecting to localhost or the VPS private IP → use the production domain only

## Verification Checklist (per phase)
- [ ] `flutter analyze` passes with zero errors
- [ ] `dart format --set-exit-if-changed lib/` passes
- [ ] All new files placed in correct layer
- [ ] No business logic in presentation layer
- [ ] No secrets hardcoded
- [ ] Phase completion report produced
