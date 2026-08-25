# CalServices — Mobile E2E Test & Verification Report

**Date:** August 23, 2026  
**Test Suite Result:** 56/56 Tests Passed (100% Success Rate)  
**Target Codebase:** `calservices_customer/`  
**Physical Target Device:** Xiaomi Redmi Note 11 Pro+ 5G (`3cc66b0a055b`)  
**Android OS Version:** Android 13 / API 33  

---

## 1. Automated Test Execution Summary

| Test Suite | File | Tests Run | Result | Coverage Area |
| :--- | :--- | :---: | :---: | :--- |
| **Quick Commerce & Flow Tests** | `quick_commerce_flow_test.dart` | 9 | ✅ PASS | Flow classification, fee calculations, free delivery threshold, partner tip |
| **Production Integration Repair** | `production_integration_repair_test.dart` | 13 | ✅ PASS | Beetroot ID 228, Category 18, OTP ID casting, HTTPS image upgrade, available_actions |
| **Image URL Helper Tests** | `image_url_helper_test.dart` | 15 | ✅ PASS | Tier 1/2/3 URL resolution, relative paths, local asset fallbacks, icon mapping |
| **Response Normalizer Tests** | `response_normalizer_test.dart` | 7 | ✅ PASS | Decimal rupee money parser, DRF Shapes A/B/C |
| **Payment Calculations** | `payment_test.dart` | 3 | ✅ PASS | Rupee to paise conversion, HMAC verification serialization |
| **Auth & Encoding Tests** | `auth_encoding_test.dart` | 2 | ✅ PASS | Plus-addressed email encoding, query parameter sanitization |
| **Cart & Booking Tests** | `cart_and_booking_test.dart` | 4 | ✅ PASS | Service booking fee structure, GST, 20% advance calculation |
| **App Smoke Test** | `widget_test.dart` | 3 | ✅ PASS | ProviderScope mounting, AppShell rendering, GoRouter bootstrap |
| **TOTAL** | | **56** | **100% PASS** | |

---

## 2. Beetroot Quick Commerce Verification Checklist

- [x] **Category Association**: Category ID 18 (`vegetables_groceries`)
- [x] **Item Association**: Service ID 228 (`veg-beetroot`)
- [x] **Display Price**: ₹37.00
- [x] **Display Unit**: 500 g
- [x] **Flow Classification**: `CatalogFlowType.grocery`
- [x] **Card Stepper**: Live `+ ADD` / `[-] {qty} [+]` synced with `cartProvider`
- [x] **Category Bottom Bar**: Pinned bar with item count and subtotal
- [x] **Cart Screen (`/cart`)**:
  - Express Delivery badge (10-15 mins)
  - Beetroot line item with quantity steppers
  - "Add More Farm Produce" link
  - Tip to delivery partner selection
  - Bill breakdown: Subtotal (₹37) + Delivery Fee (₹25) + Handling & Packaging (₹5) + Small Cart Fee (₹15) = Grand Total (₹82)
  - Delivery address selector
  - "Place Grocery Order" button
- [x] **Service Booking Isolation**:
  - Home services (AC Repair, Electrician, Plumber, Cleaning, Mason, Painting) retain appointment date/time slot picker and 20% advance deposit.
  - Quick commerce items strictly bypass date/time slot pickers.

---

## 3. Physical Device Installation Status

- Device ID: `3cc66b0a055b`
- Package Name: `com.caldim.calservices`
- Build Mode: Debug (`app-debug.apk`)
- Verification: Fully compiled and installed via ADB.
