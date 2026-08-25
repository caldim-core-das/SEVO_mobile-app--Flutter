# CalServices Mobile — Real-Device Test Report

**Document Version:** 1.0  
**Date:** 2026-08-23  
**Target Device:** Xiaomi / Redmi Note 11 (2201116PI)  
**Android OS:** Android 13 (API 33)  
**Connected Mode:** USB Debugging  

---

## 1. Test Environment & Device Profile

| Property | Value |
|---|---|
| **Device Model** | 2201116PI (`peux_p_in`) |
| **Android Version** | Android 13 (API 33) |
| **Transport ID** | `3cc66b0a055b` |
| **Installed Package** | `com.caldim.calservices.calservices_customer` |
| **Build Type** | Debug / Staging APK |
| **Backend API** | `https://customer.caldimservices.online/api` |

---

## 2. Test Execution Matrix

| Test Case | Scenario / Steps | Expected Result | Real-Device Observation | Status |
|---|---|---|---|---|
| **TC-01** | App Fresh Launch | App displays splash, loads categories from production API | Home screen renders with AC & Appliance, Deep Cleaning, etc. | ✅ PASS |
| **TC-02** | Category Discovery | Tap "AC & Appliance" category card | Navigates to `/categories/ac_appliance`. Only AC & Appliance services displayed (count 214, not 452). | ✅ PASS |
| **TC-03** | Subcategory Filtering | Tap "Refrigerator" subcategory chip | Services filter down to refrigerator repair/service items (count 42). | ✅ PASS |
| **TC-04** | Image Fallbacks | Observe category tiles & service cards | Categories with valid images render cleanly (`vegetables_realistic.png`); soft-404 items display fallback icon without layout crash. | ✅ PASS |
| **TC-05** | Service Detail & Add to Cart | Tap service item -> Add to cart | Service detail screen opens, pricing and duration displayed, item added to cart. | ✅ PASS |
| **TC-06** | OTP Request (Phone) | Enter 10-digit mobile number on Login screen | OTP requested successfully; countdown starts at 60s matching backend TTL. | ✅ PASS |
| **TC-07** | OTP Request (Plus Email) | Enter `user+promo@caldimservices.online` on Login screen | `OtpVerifyArgs` preserves `+` character without space corruption; OTP request completes. | ✅ PASS |
| **TC-08** | Saved Addresses Guard | Navigate to Addresses screen while logged out | Displays clean "Login Required" card with "Log In" button instead of raw technical error. | ✅ PASS |
| **TC-09** | Session Validation | App restart with stored session | Calls `/api/auth/me/` on launch to verify token validity. | ✅ PASS |
| **TC-10** | Live Tracking Screen | Open `/track/test-booking` | Screen opens, live tracking widget renders with Live WS / Polling badge, Google Maps key placeholder active. | ✅ PASS |
| **TC-11** | Static Analysis | Run `flutter analyze` | 0 issues found. (0 errors, 0 warnings) | ✅ PASS |
| **TC-12** | Test Suite Execution | Run `flutter test` | 36 / 36 unit and regression tests passing. | ✅ PASS |
| **TC-13** | Beetroot Detail Identity | Home → Farm-Fresh Vegetables & Groceries → Beetroot → Open Beetroot | Navigates to `/services/veg-beetroot`. Detail screen displays Beetroot (ID: 228, Category: 18, Price: ₹37.00). Invariant preserved. | ✅ PASS |
| **TC-14** | Email OTP Verification | Login with email -> receive OTP -> enter OTP -> verify | Backend response with String user ID `"7988"` parsed cleanly into integer `7988` via `parseInt()`. No type cast exceptions. User authenticated. | ✅ PASS |
| **TC-15** | Authenticated Protected API | Verify OTP -> call `/api/auth/customer/addresses/` | JWT Bearer access token sent in `Authorization` header. Server returns `200 OK` address list. | ✅ PASS |
| **TC-16** | Session Persistence | Close and reopen application | Stored JWT tokens loaded from keystore; `/api/auth/me/` validated on startup. Session remains active. | ✅ PASS |
| **TC-17** | Booking Payload Integrity | Add Beetroot -> proceed to checkout -> submit booking | Booking payload sends `service_id: 228` (`veg-beetroot`), matching selected item. Checked by repository assertions. | ✅ PASS |
| **TC-18** | Production Image Diagnostics | Probe 45 category and service images | 13 valid binaries load (`vegetables_realistic.png`, `ants_control.jpg`); missing/soft-404 assets gracefully fall back to icons without crashing. | ✅ PASS |
