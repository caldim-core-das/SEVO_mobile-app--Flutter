---
name: calservices-security
description: >
  Security guidelines skill for the CalServices Flutter app. Covers token
  storage, transport security, logging restrictions, secrets management,
  and release security verification. Use at every phase and mandatory
  before any release build.
---

# CalServices Mobile — Security Skill

## Purpose
Enforce production security requirements throughout the CalServices Flutter app.
Security violations are unacceptable in a production app handling customer
booking and payment data.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Section 21, Section 29)

## When to Use
- At the start and end of every phase
- Before any release build
- When implementing auth, payment, or any data-storage feature
- When adding any logging

## Security Requirements

### 1. Token Storage
```
✅ CORRECT: flutter_secure_storage (Android Keystore-backed)
❌ WRONG: SharedPreferences (plaintext)
❌ WRONG: Hive without encryption (plaintext)
❌ WRONG: Local file without encryption
❌ WRONG: In-memory only (lost on app restart)
```
Stored items: `access_token`, `refresh_token`, user profile JSON (non-sensitive).

### 2. Transport Security
```
✅ HTTPS for all API calls
✅ WSS for all WebSocket connections
❌ HTTP — never
❌ WS (unencrypted) — never
❌ Disabled TLS certificate validation — never, not even in dev
❌ Direct database connections — never (architecture prevents this)
```

```dart
// NEVER do this, even for testing:
(dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
  final client = HttpClient();
  client.badCertificateCallback = (_, __, ___) => true; // FORBIDDEN
  return client;
};
```

### 3. Secrets That Must NEVER Appear in Flutter Source
- Django `SECRET_KEY`
- Database password
- VPS credentials (hostname, SSH key)
- Redis credentials
- Razorpay **secret** key (`rzp_...secret...`)
- Any server-side API secret
- Any backend `.env` value except client-safe public keys

Only these are acceptable in Flutter:
- `API_BASE_URL` (public domain)
- `WS_BASE_URL` (public domain)
- Razorpay `key_id` (public, client-safe) — from order response, not hardcoded
- Google Maps Android API key (restricted by package name + SHA-1)

### 4. Logging Restrictions
```dart
// FORBIDDEN in production builds:
log('Authorization: Bearer $accessToken');    // ❌
log('OTP received: $otpCode');               // ❌
log('Full request body: $requestBody');       // ❌ if body contains tokens
debugPrint('Refresh token: $refreshToken');   // ❌

// In debug builds only, use:
if (kDebugMode) {
  log('[Network] POST /api/booking/ → 200 OK');  // ✅ path only, no tokens
}
```
The `LoggingInterceptor` must be added to Dio ONLY in debug mode:
```dart
if (kDebugMode) dio.interceptors.add(LoggingInterceptor());
```

### 5. Google Maps API Key
- Provision a **separate** Android-restricted key for the Flutter app
- Restrict by: Android package name + SHA-1 certificate fingerprint
- Never reuse the server-side Maps key
- Store in `android/app/src/main/AndroidManifest.xml` (restricted, not a secret)

### 6. Network Security Config
```xml
<!-- android/app/src/main/res/xml/network_security_config.xml -->
<!-- Allow HTTPS to production domain only, no cleartext -->
<network-security-config>
  <base-config cleartextTrafficPermitted="false">
    <trust-anchors>
      <certificates src="system" />
    </trust-anchors>
  </base-config>
</network-security-config>
```

### 7. Token Expiration Handling
Given that token refresh does not currently work for mobile (see auth skill):
1. On 401: attempt refresh (will fail)
2. On refresh failure: clear ALL stored tokens
3. Navigate to PhoneAuthScreen
4. Do NOT show raw 401 error to user — show "Session expired, please log in again"
5. Do NOT loop the refresh attempt

### 8. Logout Security
```dart
Future<void> logout() async {
  await secureStorage.delete(key: 'access_token');
  await secureStorage.delete(key: 'refresh_token');
  await secureStorage.delete(key: 'user_json');
  // Clear non-sensitive cache too:
  await localCache.clearUserScopedData();
  router.go('/');
}
```

## Release Build Security Checklist
- [ ] `flutter analyze` passes with zero errors
- [ ] No `kDebugMode`-gated secrets exposed in release paths
- [ ] `network_security_config.xml` disables cleartext traffic
- [ ] ProGuard/R8 rules do not strip Razorpay SDK (add keep rules)
- [ ] No localhost or 127.0.0.1 in any string constant
- [ ] No Razorpay secret key in any file (grep for `rzp_` in non-pubspec files)
- [ ] No Django SECRET_KEY or database password in any file
- [ ] API_BASE_URL correctly set to production domain
- [ ] WS_BASE_URL correctly set to production WSS domain
- [ ] `flutter_secure_storage` is the only token storage mechanism
- [ ] TLS validation NOT disabled anywhere

## Common Failure Modes
- Disabling TLS for testing → ships in release build → critical vulnerability
- Logging the auth token for debugging → ships in release build → token leakage
- Hardcoding Razorpay secret key → anyone can decompile APK and extract it
- Using SharedPreferences for tokens → tokens accessible to other apps on rooted devices
- Reusing server-side Maps key → billing exposure, quota sharing

## Verification Checklist (every phase)
- [ ] No new secrets added to Flutter source
- [ ] No new `kDebugMode`-free token logging
- [ ] All new network calls use HTTPS/WSS only
- [ ] Token storage uses `flutter_secure_storage` only
