---
name: calservices-authentication
description: >
  Authentication skill for the CalServices Flutter app. Covers OTP flow,
  token storage, refresh gap handling, Google login limitations, and guest
  booking preservation. Read this before touching any auth code.
---

# CalServices Mobile — Authentication Skill

## Purpose
Implement and maintain correct authentication behavior for the CalServices
customer Flutter app. The current backend has two cookie-only endpoints that
require backend changes before full mobile auth is production-ready.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Section 4, Section 21)

## When to Use
- Building or modifying the OTP phone/verify screens
- Handling token storage or retrieval
- Implementing token refresh
- Implementing Google Sign-In
- Writing auth interceptors
- Implementing logout
- Writing router guards

## Current Auth Flow (VERIFIED, ready to build)
```
POST /api/auth/customer/otp/request/
  Body: {identifier: "9876543210", channel: "sms"}

POST /api/auth/customer/otp/verify/
  Body: {identifier: "9876543210", channel: "sms", otp_code: "123456"}
  Response (Shape A): {
    success: true,
    data: {
      auth_token: "...",   // VERIFIED present
      access: "...",        // VERIFIED present (same token, different key)
      user: {...},          // VERIFIED present
      // refresh/refresh_token/customer_id/profile_complete — BASELINE only, null-check them
    }
  }
```

## Token Storage (MANDATORY)
```dart
// core/storage/secure_storage.dart
// Use: flutter_secure_storage (Android Keystore-backed)
// NEVER use SharedPreferences for tokens
// Store: access_token, refresh_token, user_json
```

## Auth Header
```
Authorization: Bearer <access_token>
```
The backend checks this header FIRST, then cookies (VERIFIED from `CookieJWTAuthentication`).

## Token Refresh — CRITICAL KNOWN GAP
**CURRENT BACKEND STATE:** `POST /api/auth/refresh/` reads `qt_refresh` httpOnly
cookie ONLY. It does NOT read `{"refresh": "..."}` from JSON body. On success it
rotates the cookie, not the JSON body. Flutter CANNOT use this endpoint.

**REQUIRED BACKEND CHANGE (not yet deployed):** Accept `{"refresh": "..."}` in
body, return `{"success": true, "access": "...", "refresh": "..."}`.

**Flutter implementation rule:**
1. On any 401 response, attempt the refresh endpoint once
2. It will return 401 (no cookie → no refresh token found)
3. Detect this failure: clear stored tokens, route user to PhoneAuthScreen
4. Do NOT loop the refresh attempt infinitely
5. Do NOT pretend refresh succeeded
6. When the backend change ships: enable silent refresh, update this skill

## Google Login — ALSO BLOCKED (different root cause)
**CURRENT:** `POST /api/auth/customer/google/` returns tokens in httpOnly cookies
ONLY, not in JSON body (VERIFIED: `accounts/customer_auth.py:L168-L187`).

**REQUIRED BACKEND CHANGE:** Return `{"access": "...", "refresh": "..."}` in body.

**Flutter rule:** Build the Google Sign-In UI (using `google_sign_in` package),
but display a clear "Google login coming soon" message or gracefully handle
the missing token response until the backend change ships. Mark as not
production-ready. Never store cookies, never read `qt_access`/`qt_refresh` cookies.

## Profile Completion
```
POST /api/auth/customer/profile/complete/
// Triggered when OTP verify response has profile_complete == false
// Navigate: OTP verify → ProfileCompletionScreen → Home
```

## Guest Booking (MUST NOT BE BLOCKED)
`POST /api/booking/` is `AllowAny` (VERIFIED). Do NOT add any login wall
before the booking creation step. If a user is authenticated, the
`Authorization: Bearer` header associates the booking with their account.
If not, the booking is created as a guest booking. Both are intentional.

## Navigation / Auth Guard Rules
- Initial route: HomeScreen (not LoginScreen)
- Router guard: if route requires auth AND no stored access token → redirect to PhoneAuthScreen
- Guest-allowed routes: Home, catalog browsing, booking creation, all tokenized deep-link routes
- Auth-required routes: My Bookings, Saved Addresses, Profile

## Auth Interceptor
```dart
// core/network/auth_interceptor.dart
// 1. On every request: inject Authorization header if token present
// 2. On 401 response: attempt refresh once → if still 401: clear tokens, redirect
// 3. Never log the token value, even in debug
```

## Logout
1. Clear `access_token` from secure storage
2. Clear `refresh_token` from secure storage
3. Clear `user_json` from secure storage
4. Clear any cached bookings/addresses from non-sensitive cache
5. Navigate to HomeScreen (or PhoneAuthScreen if the destination required auth)

## OTP WebSocket Fast-Lane
Path: `wss://customer.caldimservices.online/ws/auth/otp/`
Purpose: Receive OTP verification result via WebSocket for instant UX.
Fallback: REST polling if WS times out.
Do NOT invent a different WebSocket path or auth mechanism.

## Common Failure Modes
- Using `SharedPreferences` for tokens → use `flutter_secure_storage`
- Infinite refresh loop on 401 → attempt once, then re-authenticate
- Building working Google login without the backend change → show "coming soon" state
- Adding a login wall before catalog/booking → violates guest booking requirement
- Logging the `Authorization` header value → never log tokens

## Verification Checklist
- [ ] Tokens stored in `flutter_secure_storage` only
- [ ] Auth header = `Authorization: Bearer <token>`
- [ ] 401 → single refresh attempt → failure → re-auth (no loop)
- [ ] Guest booking flow has no login wall
- [ ] Google login marked not-production-ready until backend change
- [ ] Logout clears ALL stored tokens and user-scoped cache
- [ ] OTP WS fast-lane implemented with REST fallback
