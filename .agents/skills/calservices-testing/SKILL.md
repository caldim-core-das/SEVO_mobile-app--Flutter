---
name: calservices-testing
description: >
  Testing strategy skill for the CalServices Flutter app. Covers required
  unit, repository, model, widget, and integration tests. Use before
  marking any phase complete.
---

# CalServices Mobile — Testing Skill

## Purpose
Ensure all implemented features are tested thoroughly before phase completion.
No phase is complete without the required tests passing.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Section 24)

## When to Use
- Starting any new phase
- Completing any phase
- Adding a new feature or fixing a bug

## Required Test Categories

### 1. Unit Tests (core/)
```
test/core/network/response_normalizer_test.dart
  - Shape A: {success, data, error, meta}
  - Shape B: {success, data, message}
  - Shape C: bare array, bare object
  - Shape D: {detail: "..."}, {field: ["error"]}
  - All four shapes produce consistent Result<T, ApiError>

test/core/utils/money_parser_test.dart
  - Input: int → Decimal
  - Input: double → Decimal (no precision loss)
  - Input: "499.00" string → Decimal
  - Input: "499" string → Decimal
  - Input: unexpected type → ApiError thrown
  - Input: null → ApiError thrown
  - Never silently truncate decimal places

test/core/utils/validators_test.dart
  - Phone number validation (10 digits, Indian format)
  - OTP validation (6 digits)
```

### 2. Repository / API Tests
```
test/features/auth/auth_repository_test.dart
  - OTP request success/failure
  - OTP verify success → tokens stored
  - OTP verify with profile_complete=false → profile completion route
  - 401 on any call → refresh attempt → still 401 → re-auth route
  - Refresh endpoint 401 (current state) → tokens cleared, re-auth

test/features/booking/booking_repository_test.dart
  - Guest booking creation (no auth header)
  - Authenticated booking creation (with auth header)
  - available_actions parsing (various statuses)
  - Booking total 599.0 fallback detection
  - Technician object: present, null, partial
```

### 3. Model Parsing Tests
```
test/features/booking/models/booking_model_test.dart
  - Parse booking with available_actions present
  - Parse booking with available_actions absent/null
  - Parse technician: full object, null, empty name
  - Parse total_amount as number
  - Parse price as string ("499.00")
  - Parse price as number (499.0)
  - Detect 599.0 fallback with empty cart_data

test/features/payment/models/payment_order_model_test.dart
  - Parse order_id, amount (integer Paise), key_id
  - Verify amount is integer (not float, not string)
```

### 4. Authentication Tests
```
test/features/auth/
  - Happy path: OTP request → OTP verify → tokens stored
  - Invalid OTP → error displayed, no tokens stored
  - Expired OTP → error displayed
  - Refresh endpoint returns 401 (current backend) → re-authentication triggered
  - Access token expired → single refresh attempt → redirect to phone entry
  - Google login: response has no tokens in body → handled gracefully (not crash)
  - Logout: all tokens cleared, cache cleared
```

### 5. Booking Flow Tests
```
  - Guest booking (no auth): POST /api/booking/ with no Authorization header
  - Authenticated booking: Authorization header sent
  - available_actions = ['cancel', 'track'] → only Cancel and Track shown
  - available_actions = ['pay'] → only Pay shown
  - available_actions = [] → no action buttons shown
  - available_actions absent → no buttons shown (fail-safe)
```

### 6. WebSocket Tests
```
test/core/websocket/ws_client_test.dart
  - Connect → connected state
  - Disconnect → reconnecting state
  - Backoff: delay is min(1000 * 1.5^n, 8000) ms
  - After max retries → disconnected-fallback state
  - REST polling fallback triggered on tracking WS disconnect
  - WS reconnect → REST polling stopped
  - Heartbeat ping every 25s
  - App background → disconnect
  - App foreground → reconnect
```

### 7. Widget Tests
```
test/features/*/
  Every network-driven screen must have widget tests for:
  - Loading state (shows shimmer/spinner, no content)
  - Empty state (shows empty illustration + message)
  - Error state (shows error message + Retry button)
  - Success state (shows content)
  - Technician null → "Technician will be assigned" text visible
  - 599.0 fallback → "Amount unavailable" text visible
```

### 8. Integration Tests
```
integration_test/
  - Full OTP login flow (mock backend)
  - Guest booking creation → confirmation screen
  - Authenticated booking → My Bookings → Booking Detail
  - Payment flow: order creation → Razorpay mock → booking status poll
  - Live tracking: WS connect → receive update → display on map
  - WS disconnect → REST polling fallback → WS reconnect
  - File upload: invoice PDF → in-app viewer
  - Deep link: /track/{token} → LiveTrackingScreen
  - Deep link: /feedback/{token} → FeedbackModal
  - Deep link: /work-extension/{token} → WorkExtensionDecisionScreen
```

### 9. Critical Negative Cases
```
  - Malformed API response (missing fields) → error state, not crash
  - Network timeout → error state with retry
  - 500 server error → error state with message
  - Mixed money: some fields string, some number in same response → all parse correctly
  - Technician object: {} empty object → "will be assigned" state
  - Razorpay payment cancelled → failure handled gracefully
  - Razorpay payment failure → failure handled gracefully
  - WS auth token expired → reconnect fails → REST polling
  - Guest booking then trying to view My Bookings → redirect to login
```

### 10. Release Build Tests
```
  - No debug logging of tokens in release build
  - API_BASE_URL = https://customer.caldimservices.online/api (not localhost)
  - WS_BASE_URL = wss://customer.caldimservices.online/ws (not ws://)
  - No Razorpay secret key in compiled code
  - flutter analyze passes with zero errors
```

## Test Commands
```bash
flutter test                                    # All unit + widget tests
flutter test --coverage                         # With coverage report
flutter test integration_test/                  # Integration tests
flutter analyze                                 # Static analysis
dart format --set-exit-if-changed lib/ test/   # Format check
```

## Common Failure Modes
- Skipping normalizer tests → envelope mismatch crashes app at runtime
- Skipping money parser tests → silent precision loss or parse crash
- No error-state widget tests → blank screens ship in production
- No WebSocket reconnect tests → users stuck on stale tracking screen
- No release-build token-logging test → tokens appear in production logs

## Verification Checklist (per phase)
- [ ] All new unit tests written and passing
- [ ] All new widget tests include loading/empty/error states
- [ ] All new repository tests mock Dio responses correctly
- [ ] `flutter test` passes with zero failures
- [ ] `flutter analyze` passes with zero errors
- [ ] Coverage ≥ 70% for new code (target, not hard requirement)
