---
name: calservices-android-release
description: >
  Android release engineering skill for the CalServices Flutter app.
  Covers signing, Play Store preparation, ProGuard/R8, permissions,
  versioning, and the final pre-release checklist. Use during Phase 13
  and for any release build.
---

# CalServices Mobile — Android Release Skill

## Purpose
Guide the Google Play Store release process for the CalServices customer
Android application. Nothing ships until this checklist is complete.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Section 26, Section 40)

## When to Use
- Phase 13 (testing + production hardening)
- Any release build
- APK/AAB generation

## Application Identity
```
Application ID: com.caldim.calservices.customer  (confirm with project owner)
App Name: CalServices
Version strategy: semantic versioning (MAJOR.MINOR.PATCH)
```

## Build Flavors / Environments
```
development:
  API_BASE_URL: https://customer.caldimservices.online/api  (same domain, different keys)
  WS_BASE_URL:  wss://customer.caldimservices.online/ws
  Razorpay: razorpay_test mode
  Debug logging: enabled

production:
  API_BASE_URL: https://customer.caldimservices.online/api
  WS_BASE_URL:  wss://customer.caldimservices.online/ws
  Razorpay: razorpay_live mode
  Debug logging: disabled
```
Never use localhost or 127.0.0.1 in either environment.

## Signing
```bash
# Generate keystore (one-time):
keytool -genkey -v -keystore calservices-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias calservices

# Store keystore OUTSIDE the project repo
# Never commit to git
# Add to .gitignore: *.jks, *.keystore, key.properties
```

```properties
# android/key.properties (NOT committed to git)
storePassword=<store_password>
keyPassword=<key_password>
keyAlias=calservices
storeFile=<absolute_path>/calservices-release.jks
```

## ProGuard / R8 Rules
```
# Keep Razorpay SDK
-keep class com.razorpay.** {*;}
-keep @interface com.razorpay.**
-dontwarn com.razorpay.**

# Keep Flutter secure storage
-keep class com.it_nomads.fluttersecurestorage.** {*;}

# Keep Google Maps
-keep class com.google.android.gms.maps.** {*;}
```

## Required Permissions (Android Manifest)
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.CAMERA" />  <!-- optional: photo upload -->
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />  <!-- file pick -->
<!-- android:requestLegacyExternalStorage="true" for Android 9 and below -->
```
Review each permission: only include what is genuinely used.

## App Icon + Splash Screen
```bash
flutter pub run flutter_launcher_icons:main   # after configuring flutter_launcher_icons
flutter pub run flutter_native_splash:create  # after configuring flutter_native_splash
```
Use the CalServices brand colors and logo.

## Build Commands
```bash
# Internal testing APK
flutter build apk --release --flavor production

# Google Play Store AAB
flutter build appbundle --release --flavor production

# Analyze before building
flutter analyze
dart format --set-exit-if-changed lib/
flutter test
```

## Pre-Release Checklist
### API & Connectivity
- [ ] `API_BASE_URL` = `https://customer.caldimservices.online/api`
- [ ] `WS_BASE_URL` = `wss://customer.caldimservices.online/ws`
- [ ] No localhost, 127.0.0.1, or VPS private IP in any string
- [ ] No legacy `/Caltrack` URLs
- [ ] All HTTPS/WSS (no cleartext)

### Secrets & Security
- [ ] No Razorpay secret key in source
- [ ] No Django SECRET_KEY in source
- [ ] No VPS credentials in source
- [ ] Token storage via `flutter_secure_storage` confirmed
- [ ] TLS validation NOT disabled anywhere
- [ ] Network security config set to disallow cleartext

### Code Quality
- [ ] `flutter analyze` → zero errors, zero warnings
- [ ] `flutter test` → zero failures
- [ ] No `TODO` placeholders in critical paths
- [ ] No debug logging of tokens/OTPs in release build
- [ ] No `kDebugMode == false` path logging sensitive data

### Functionality
- [ ] App starts with no crash on fresh install (no tokens)
- [ ] App starts with stored tokens → restores session correctly
- [ ] Guest booking works end-to-end
- [ ] Authenticated booking works end-to-end
- [ ] Real Razorpay payment works (test mode) end-to-end
- [ ] OTP flow works
- [ ] Live tracking map visible
- [ ] WebSocket fallback to REST works
- [ ] Android back button behaves naturally throughout
- [ ] Deep links work: `/track/`, `/feedback/`, `/work-extension/`
- [ ] Error states visible everywhere (no blank screens)
- [ ] All loading states visible
- [ ] PDF invoice opens in-app

### Play Store Requirements
- [ ] App icon 512×512 PNG
- [ ] Feature graphic 1024×500 PNG
- [ ] Screenshots (phone + tablet if targeting both)
- [ ] Short description (≤80 chars)
- [ ] Full description
- [ ] Privacy policy URL
- [ ] Content rating questionnaire completed
- [ ] Target SDK ≥ 34 (Android 14, current Play requirement)
- [ ] Min SDK ≥ 21 (Android 5.0)

### Physical Device Testing
- [ ] Tested on a real Android device (not emulator only)
- [ ] Tested on Android 10, 12, 14 if possible
- [ ] No crash-on-launch on tested devices
- [ ] Razorpay checkout renders correctly on real device
- [ ] Google Maps renders correctly on real device
- [ ] Camera/photo picker works on real device

## Common Failure Modes
- Committing keystore to git → immediate security incident
- Not adding Razorpay ProGuard keep rules → payment crashes in release build
- Shipping with `kDebugMode = false` still logging tokens → token exposure
- Wrong application ID → Play Store upload rejection
- Missing internet permission → all API calls fail silently
