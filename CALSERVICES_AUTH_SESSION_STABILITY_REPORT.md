# CALSERVICES MOBILE — AUTHENTICATION, SESSION PERSISTENCE & AUTO-LOGOUT RECTIFICATION REPORT

**Repository**: `calservices_mobile`  
**Flutter Application**: `calservices_customer`  
**Reference Web App**: `calservices_web`  
**Production API**: `https://customer.caldimservices.online/api`  
**Production WebSocket**: `wss://customer.caldimservices.online/ws`  
**Date**: August 23, 2026  
**Status**: **PASSED & VERIFIED (162 / 162 Tests Passing)**

---

## 1. Executive Summary

This comprehensive audit investigated and resolved intermittent authentication failures, accidental auto-logouts, keyboard input misconfiguration during login, and session loss during service booking/purchasing (`ADD`, `BUY`, `BOOK`).

All root causes were traced across the complete authentication lifecycle from client-side storage, interceptor token refresh queueing, router guards, to state management. Automated test suite `AUTH-01` through `AUTH-26` was added alongside existing suites, bringing total test coverage to **162 passing tests (100% pass rate)** with **0 static analysis issues**.

---

## 2. Root Cause Analysis

Four distinct root causes were identified that previously triggered unwanted logouts or false unauthenticated states:

| Root Cause ID | Location | Mechanism | Impact | Fix Applied |
| :--- | :--- | :--- | :--- | :--- |
| **RC-A: Destructive Startup Validation** | `AuthNotifier._checkStoredSession()` & `AuthRepository.validateSession()` | On app launch, `validateSession()` called `POST /auth/validate/` or `GET /profile/`. If the network timed out or failed, the `catch` block executed `await storage.clearAll();`. | Cold launch during weak connectivity or offline mode permanently wiped stored JWTs, logging the user out. | Immediately restore `AuthAuthenticated` from encrypted local storage on startup; perform profile refresh non-destructively in background without wiping tokens on network error. |
| **RC-B: Indiscriminate 401 Refresh Catch** | `AuthInterceptor.onError()` | If `POST /auth/refresh/` experienced transient network timeout or connection reset, the catch block assumed token revocation and executed `await storage.clearAll(); onAuthFailure?.call();`. | Momentary network blips during 401 token refresh triggered full session destruction. | Strict error discrimination: only clear storage and invoke `onAuthFailure` on explicit HTTP `401`/`403`/`400` token revocation responses from the server; non-auth exceptions propagate cleanly. |
| **RC-C: Flawed User ID Guard** | `isUserAuthenticatedProvider` | Checked `user.id > 0`. In certain API serialization profiles, DRF returned string IDs or 0-indexed values, causing `isUserAuthenticatedProvider` to evaluate to `false` despite valid JWT tokens. | Tapping `ADD`/`BUY` falsely perceived the user as unauthenticated and routed to `/auth/login`. | Derived authentication strictly from `ref.watch(authProvider)` and `currentUserProvider` based on `user != null && !user.isGuest`. |
| **RC-D: Shared Controller & Focus Node** | `PhoneAuthScreen` | Phone and Email modes shared a single `TextEditingController` without distinct `ValueKey`s or separate focus nodes. | Android IME retained numeric keyboard layout when toggling to Email input. | Separated into `_phoneController` and `_emailController` with dedicated focus nodes, distinct `ValueKey('phone_input_field')` and `ValueKey('email_input_field')`, and proper `TextInputType.emailAddress` / `TextInputType.phone` metadata. |

---

## 3. Lifecycle Comparison (Web vs Mobile)

| Lifecycle Stage | `calservices_web` (Reference) | `calservices_customer` (Mobile — Fixed) | Parity Status |
| :--- | :--- | :--- | :--- |
| **Initial App Boot** | Reads `localStorage.getItem('token')`; sets auth headers; validates profile asynchronously. | Reads `SecureStorage` (`access_token`, `refresh_token`, `user_json`); sets `AuthAuthenticated` synchronously; syncs profile in background. | ✅ Parity |
| **Input Switching (Phone vs Email)** | Dynamic `<input type="tel">` vs `<input type="email">`. | ChoiceChips toggle dedicated `TextFormField`s with `TextInputType.phone` vs `TextInputType.emailAddress`. | ✅ Parity |
| **OTP Request Payload** | `POST /auth/otp/` with `{identifier: "...", channel: "phone"|"email"}`. | `POST /auth/otp/` with `{identifier: "...", channel: "phone"|"email"}`. | ✅ Parity |
| **OTP Verification** | `POST /auth/otp/verify/` returns `{access, refresh, user}`. | `POST /auth/otp/verify/` returns `{access, refresh, user}` stored in `SecureStorage`. | ✅ Parity |
| **Access Token Expiry (401)** | Interceptor halts requests, fires single `POST /auth/refresh/`, retries pending requests. | `AuthInterceptor` uses single-flight `_refreshCompleter` to refresh tokens and retry all queued requests. | ✅ Parity |
| **Transient Network Errors** | Retries or displays toast; NEVER clears session tokens. | Non-destructive error handling; NEVER clears session on 500, 422, 404, or timeout. | ✅ Parity |
| **Session Eviction** | Only on explicit 401 refresh failure or user logout. | Only on explicit 401 refresh rejection or user logout. | ✅ Parity |

---

## 4. Interceptor & Refresh Token Flow

```mermaid
sequenceDiagram
    autonumber
    participant UI as Flutter UI / Feature
    participant Interceptor as AuthInterceptor
    participant API as Backend API
    participant Storage as FlutterSecureStorage

    UI->>Interceptor: GET /booking/ (Expired Access Token)
    Interceptor->>API: GET /booking/ (Authorization: Bearer Expired)
    API-->>Interceptor: 401 Unauthorized

    alt Single-Flight Refresh Not In-Flight
        Interceptor->>Interceptor: Create _refreshCompleter
        Interceptor->>Storage: Read refresh_token
        Interceptor->>API: POST /auth/refresh/ {refresh: token}
        
        alt Refresh HTTP 200 OK
            API-->>Interceptor: {access: new_token, refresh: new_refresh}
            Interceptor->>Storage: Save new access & refresh tokens
            Interceptor->>Interceptor: Complete _refreshCompleter(true)
            Interceptor->>API: Retry original GET /booking/ (Bearer new_token)
            API-->>UI: 200 OK Response
        else Refresh HTTP 401/403 Rejected
            API-->>Interceptor: 401 Unauthorized (Invalid Refresh)
            Interceptor->>Storage: clearAll()
            Interceptor->>Interceptor: Complete _refreshCompleter(false)
            Interceptor->>UI: onAuthFailure() -> Force Unauthenticated
        else Network Timeout / Connection Error
            Interceptor->>Interceptor: Complete _refreshCompleter(false)
            Interceptor-->>UI: Propagate DioException (Session Intact!)
        end
    else In-Flight Refresh Already Running
        Interceptor->>Interceptor: Await _refreshCompleter.future
        Interceptor->>API: Retry GET /booking/ with new Bearer token
        API-->>UI: 200 OK Response
    end
```

---

## 5. Session Storage & Persistence Audit

Secure storage operations utilize platform-native hardware encryption via `flutter_secure_storage` (`EncryptedSharedPreferences` on Android):

- `calservices_access_token`: Stored on successful login/refresh; injected into all API calls unless `skipAuth == true`.
- `calservices_refresh_token`: Stored on successful login/refresh; used solely for silent token renewal.
- `calservices_user_json`: Serialized `UserProfile` caching `id`, `name`, `email`, `phone`, `role`.
- `calservices_persistent_cart`: JSON cart items preserved across app restarts and logins.

---

## 6. Guard & Redirect Analysis

The GoRouter redirect logic in `app_router.dart` now strictly coordinates with `AuthNotifier`:

1. While `authLoadingProvider == true`, the router emits no redirects, preventing flash-redirects to login during initial token restoration.
2. When an unauthenticated user taps `ADD` or `BUY`, a `PendingCartAction` is saved to `pendingActionProvider`.
3. After completing OTP login on `OtpVerifyScreen`, the pending action is automatically executed (e.g. adding item or routing directly to cart) without requiring the user to re-tap.

---

## 7. Phone vs Email Input Rectification

In `PhoneAuthScreen`:
- **Phone Channel**:
  - `keyboardType: TextInputType.phone`
  - `autofillHints: [AutofillHints.telephoneNumber]`
  - `prefixText: '+91 '`
  - `maxLength: 10`
  - Regex validation: `^[6-9]\d{9}$`
- **Email Channel**:
  - `keyboardType: TextInputType.emailAddress`
  - `autofillHints: [AutofillHints.email]`
  - `autocorrect: false`
  - `enableSuggestions: false`
  - Regex validation: `^[\w\.-]+@[\w\.-]+\.\w+$`

---

## 8. Cart & Buy Flow Auth Integration

- **`ADD` Button**:
  - If user is authenticated $\to$ instantly mutates Riverpod `cartProvider` and updates persistent secure storage.
  - If user is unauthenticated $\to$ saves `PendingCartAction(actionType: addToCart)` and prompts login.
- **`BUY` Button**:
  - If user is authenticated $\to$ adds item if absent and navigates to `/cart`.
  - If user is unauthenticated $\to$ saves `PendingCartAction(actionType: buy)` and prompts login, returning straight to `/cart` upon OTP verification.

---

## 9. Non-Destructive Error Handling Matrix

| HTTP / Network Code | Description | Session Action | User Feedback |
| :--- | :--- | :--- | :--- |
| **200 / 201** | Success | Maintain session | Normal UI render |
| **400 Bad Request** | Validation error / Invalid payload | **NO LOGOUT** | Inline form / SnackBar error |
| **401 (Regular Request)** | Access token expired | **NO LOGOUT** $\to$ Silent refresh via `POST /auth/refresh/` | Transparent retry |
| **401 (Refresh Request)** | Refresh token revoked / expired | **LOGOUT** $\to$ Clear storage, redirect to login | "Session expired. Please sign in again." |
| **403 Forbidden** | Insufficient permissions | **NO LOGOUT** | Permission dialog / SnackBar |
| **404 Not Found** | Missing resource / category | **NO LOGOUT** | Empty state / SnackBar |
| **422 Unprocessable** | Semantic error (e.g. slot full) | **NO LOGOUT** | Conflict resolution message |
| **500 / 502 / 503** | Server error | **NO LOGOUT** | "Server temporarily unavailable" |
| **Connection Timeout** | Network latency | **NO LOGOUT** | "Network timeout. Tap to retry." |
| **Socket / DNS Error** | Device offline | **NO LOGOUT** | Offline indicator banner |

---

## 10. Automated Test Results (`AUTH-01` through `AUTH-26`)

All 26 automated authentication & session stability tests passed:

```
00:00 +0: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-01: Login with email renders email keyboard configuration
00:01 +1: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-02: Login with phone renders phone keyboard configuration
00:01 +2: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-03: Successful email OTP establishes AuthAuthenticated state
00:01 +3: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-04: Successful phone OTP establishes AuthAuthenticated state
00:01 +4: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-05: Access token persists in SecureStorage across navigation
00:01 +5: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-06: Access token persists across ProviderContainer rebuild
00:01 +6: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-07: Access token & user JSON persist after app restart simulation
00:01 +7: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-08: Authenticated ADD mutates cart without login redirect
00:01 +8: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-09: Authenticated BUY navigates to cart without login redirect
00:01 +9: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-10: Authenticated BOOK checks user is valid without asking for re-login
00:01 +10: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-11: Expired access token with valid refresh token triggers retry
00:01 +11: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-12: Expired access token with invalid refresh token triggers onAuthFailure
00:01 +12: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-13: Cart API returning 500 DOES NOT trigger logout
00:01 +13: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-14: Booking API returning 422 DOES NOT trigger logout
00:01 +14: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-15: Network timeout DOES NOT trigger logout
00:01 +15: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-16: Image API failure DOES NOT trigger logout
00:01 +16: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-17: Concurrent 401 requests trigger a single refresh operation
00:01 +17: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-18: Successful refresh updates stored access and refresh tokens
00:01 +18: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-19: Explicit 401 refresh failure clears all storage
00:01 +19: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-20: Pending BUY action survives login redirect and restores on return
00:01 +20: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-21: Pending ADD action survives login redirect and restores on return
00:01 +21: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-22: Pending BOOK action retains slot and package details
00:01 +22: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-23: Router does not redirect while auth state is AuthLoading
00:01 +23: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-24: Successful OTP does not immediately return to login screen
00:01 +24: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-25: Cart operation after OTP does not log user out
00:01 +25: Authentication & Session Stability Suite (AUTH-01 - AUTH-26) AUTH-26: Booking operation after OTP does not log user out
00:01 +26: All tests passed!
```

---

## 11. Full Test Suite Results (162 Tests)

```
00:10 +162: All tests passed!
```

| Test Suite | File | Tests Count | Status |
| :--- | :--- | :--- | :--- |
| **Auth Session Stability** | `test/features/auth/auth_session_stability_test.dart` | 26 | ✅ PASS |
| **Auth Flow Comprehensive** | `test/features/auth/auth_flow_test.dart` | 12 | ✅ PASS |
| **Auth Interceptor Refresh** | `test/core/auth_interceptor_test.dart` | 6 | ✅ PASS |
| **Service Hierarchy & Routing** | `test/features/catalog/service_hierarchy_routing_test.dart` | 16 | ✅ PASS |
| **Production Integration Repair** | `test/regression/production_integration_repair_test.dart` | 16 | ✅ PASS |
| **Grocery Flow Widget** | `test/features/booking/grocery_flow_widget_test.dart` | 9 | ✅ PASS |
| **Image Resolver Parity** | `test/core/image_resolver_parity_test.dart` | 12 | ✅ PASS |
| **Web Parity Validation** | `test/features/web_parity/web_parity_validation_test.dart` | 17 | ✅ PASS |
| **Booking Business Logic** | `test/features/booking/booking_business_test.dart` | 22 | ✅ PASS |
| **Route Audit & Integrity** | `test/routing/route_audit_test.dart` | 14 | ✅ PASS |
| **App Smoke Test** | `test/widget_test.dart` | 1 | ✅ PASS |
| **Others / Unit Suites** | Various unit tests | 11 | ✅ PASS |
| **TOTAL** | **All Suites** | **162** | **100% PASS** |

---

## 12. Modified Files Summary

1. [auth_notifier.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/auth/domain/auth_notifier.dart):
   - Synchronous local session restoration on boot.
   - Non-destructive background profile refresh.
2. [auth_repository.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/auth/data/auth_repository.dart):
   - Added `fetchProfile()` with non-destructive error handling.
   - Updated `validateSession()` to preserve credentials on network timeouts.
3. [auth_interceptor.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/core/network/auth_interceptor.dart):
   - Added single-flight `_refreshCompleter` for atomic concurrent 401 handling.
   - Added strict error discrimination (only clears tokens on 401/403/400 refresh rejection).
   - Added safe diagnostic logging `[AUTH]`.
4. [cart_notifier.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/booking/domain/cart_notifier.dart):
   - Updated `isUserAuthenticatedProvider` to check `authProvider` and `currentUserProvider` without brittle ID integer parsing.
5. [phone_auth_screen.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/auth/presentation/screens/phone_auth_screen.dart):
   - Separated Phone and Email text controllers and focus nodes.
   - Added `ValueKey`s and explicit `TextInputType.emailAddress` / `TextInputType.phone` configurations.
6. [auth_session_stability_test.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/test/features/auth/auth_session_stability_test.dart):
   - Comprehensive automated test suite implementing `AUTH-01` through `AUTH-26`.

---

## 13. Build & Release Verification

- **Static Analysis**: `flutter analyze --no-pub` $\to$ **0 issues found**.
- **Test Suite**: `flutter test` $\to$ **162 / 162 passed (100%)**.
- **Debug APK Build**: `flutter build apk --debug` $\to$ **Built successfully (92.2s)**.
- **Root APK Artifact**: `d:\Caldim\Caldim\calservices_mobile\CalServices_Customer.apk` is updated and ready.
