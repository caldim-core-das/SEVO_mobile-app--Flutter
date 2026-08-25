# CalServices Mobile — Authentication & Session Lifecycle Audit

**Document Version:** 1.0  
**Date:** 2026-08-23  

---

## 1. Scope & Objectives

Audit all customer authentication, OTP request/verify flows, token persistence, startup session restoration, token refresh lifecycle, and 401 error recovery.

---

## 2. Issues Discovered & Resolved

### 2.1 — Plus-Addressed Email & Query Parameter Space Corruption
- **Symptom:** `"No active or unexpired OTP request found."` when attempting to verify OTP.
- **Root Cause:** In `PhoneAuthScreen`, the identifier was passed through URL string interpolation (`...verify?identifier=$identifier...`). When decoding standard query strings, Dart's `Uri` converts `+` characters (common in email addresses like `user+test@domain.com`) into spaces (`user test@domain.com`).
- **Fix Applied:**
  1. Created `OtpVerifyArgs` typed data structure passed in-memory via `GoRouterState.extra`.
  2. Wrapped fallback URI query parameter generation using `Uri(path: ..., queryParameters: ...).toString()`, safely percent-encoding `+` as `%2B`.
  3. Added unit tests in `test/features/auth/auth_encoding_test.dart`.

### 2.2 — Token Refresh & Request Retry Lifecycle
- **Symptom:** When access token expired, `AuthInterceptor` failed refresh (due to BCR-001 cookie dependency) and passed the original 401 directly to the UI, causing "Session expired" error states on screens like Saved Addresses.
- **Structural Defect:** `AuthInterceptor` had no retry logic, no token persistence on refresh success, and no concurrency queueing to prevent refresh storms.
- **Fix Applied:**
  1. Rewrote `AuthInterceptor` with `Completer<String?>` to queue concurrent requests during an active refresh cycle.
  2. On refresh success: persists new tokens to `SecureStorage`, updates the `Authorization` header, re-issues the request with `dio.fetch()`, and resolves the handler.
  3. On refresh failure: purges tokens from `SecureStorage`, calls `onAuthFailure` callback, and signals `AuthNotifier.forceUnauthenticated()`.
  4. Added unit tests in `test/core/auth_interceptor_test.dart`.

### 2.3 — Session Validation on Startup
- **Enhancement:** Added `validateSession()` to `AuthRepository` calling `GET /auth/me/` on application launch. If stored tokens are expired or invalid, tokens are cleared immediately so the application starts cleanly in `AuthUnauthenticated` state instead of failing later.

---

## 3. Dynamic OTP Countdown Alignment

- Backend `POST /api/auth/customer/otp/request/` returns `resend_after_seconds: 60`.
- Mobile client previously hardcoded 30 seconds.
- Updated `AuthNotifier`, `PhoneAuthScreen`, and `OtpVerifyScreen` to dynamically initialize the countdown from the backend payload.
