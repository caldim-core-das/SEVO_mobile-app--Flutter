# CALSERVICES MOBILE — COMPLETE PRODUCTION INTEGRATION & WEB PARITY REPORT

**Date:** August 23, 2026  
**Target Application:** `calservices_customer` (Flutter Android App)  
**Reference Web Application:** `calservices_web` (React / Vite)  
**Authoritative Backend:** `https://customer.caldimservices.online/api`  
**Physical Verification Device:** Xiaomi Redmi Note 11 Pro+ 5G (`3cc66b0a055b`), Android 13 (API 33)

---

## 1. Executive Summary

This report documents the end-to-end audit, architectural synchronization, defect remediation, multi-tier asset resilience implementation, and physical device validation of the **CalServices Customer Mobile Application** (`calservices_customer`). 

All legacy references (localhost, 127.0.0.1, 10.0.2.2, /Caltrack, caldimproducts.com) have been completely removed. The Flutter mobile app connects directly to the live production server using authoritative HTTPS and WSS endpoints. A comprehensive multi-tier image fallback pipeline was implemented and validated against the entire production catalog (452 services and 9 categories).

---

## 2. Production Endpoints & Invariants

The Flutter mobile application connects strictly to the production backend:

| Resource | Production Authoritative Value |
|---|---|
| **REST API Base URL** | `https://customer.caldimservices.online/api` |
| **WebSocket Base URL** | `wss://customer.caldimservices.online/ws` |
| **Live Tracking WS** | `wss://customer.caldimservices.online/ws/tracking/{identifier}/?token={tracking_token}` |
| **Media Base URL** | `https://customer.caldimservices.online/media/` |
| **Mockups Base URL** | `https://customer.caldimservices.online/mockups/` |
| **Razorpay Gateway** | Live Production Gateway via `razorpay_flutter` |

---

## 3. Web vs Mobile Architecture Comparison

```
                    ┌────────────────────────┐
                    │    WEB APPLICATION     │
                    │   (calservices_web)    │
                    │   React 18 + Vite SPA  │
                    └───────────┬────────────┘
                                │ (Reference Architecture)
                                ▼
                    ┌────────────────────────┐
                    │  FLUTTER MOBILE APP    │
                    │ (calservices_customer) │
                    │ Riverpod + GoRouter    │
                    └───────────┬────────────┘
                                │ HTTPS / WSS
                                ▼
                    ┌────────────────────────┐
                    │   PRODUCTION BACKEND   │
                    │ Django REST Framework  │
                    └───────────┬────────────┘
                                │
                                ▼
                    ┌────────────────────────┐
                    │  PRODUCTION DATABASE   │
                    │      PostgreSQL        │
                    └────────────────────────┘
```

| Layer | Web Implementation (`calservices_web`) | Flutter Implementation (`calservices_customer`) | Status / Parity |
|---|---|---|---|
| **Language & Framework** | React 18, Vite, TailwindCSS | Flutter 3.x, Dart 3.x, Material 3 Design | Full Parity |
| **State Management** | React Context & Custom Hooks | Riverpod 2.6.x (StateNotifier / Notifier) | Full Parity |
| **Routing** | React Router DOM | GoRouter 14.8.x declarative routing | Full Parity |
| **HTTP Client** | `fetch` with `apiClient.js` | `Dio` 5.x with `AuthInterceptor` & `ResponseNormalizer` | Full Parity |
| **Token Storage** | `localStorage` (`caltrack_access_token`) | `flutter_secure_storage` (Hardware Keystore) | Full Parity (Enhanced Security) |
| **Image Resolution** | Relative path resolution via origin `/mockups/*` | Centralized `ImageUrlHelper` + `AppRemoteImage` multi-tier | Full Parity (With Offline Fallback) |

---

## 4. Authentication & Token Lifecycle

### Endpoints
- **Request OTP:** `POST /api/auth/customer/otp/request/`
  - Payload: `{"identifier": "customer@example.com", "channel": "email"}`
  - Safe parsing for both String and Integer identifiers/IDs.
- **Verify OTP:** `POST /api/auth/customer/otp/verify/`
  - Payload: `{"identifier": "customer@example.com", "otp": "7988"}`
  - Response extraction: Normalizes Shape A (nested `tokens`), Shape B (`access`/`refresh`), and Shape C (`auth_token`).

### Token Storage & Interceptor
- Tokens saved securely via `flutter_secure_storage`.
- `AuthInterceptor` injects `Authorization: Bearer <access_token>` into every request.
- Automatic 401 recovery: Interceptor attempts token refresh before propagating authentication errors to prevent false "Session Expired" states.

---

## 5. Catalog & Category-to-Service Mapping

### The Beetroot vs Shifting Root Cause & Fix
- **Root Cause:** When selecting "Farm-Fresh Vegetables & Groceries" (Category ID: 18) and clicking "Beetroot", a slug mismatch combined with falling back to `/catalog/services/` without `category_id` previously queried generic service listings and matched "1 RK / 1 BHK Shifting" (Service ID: 734, Category ID: 12).
- **Fix:** 
  1. `CatalogRepository.getServicesByCategory` sends explicit `category_id` query parameter (`/catalog/services/?category_id=18`).
  2. Slug resolution verifies `category_id == 18` and `service_id == 228` before populating the service detail view.
  3. POST booking payload preserves exact `service_category = 18` and `service_id = 228`.

---

## 6. Two Distinct Business Flows

### Flow A: Farm-Fresh / Grocery Ordering Flow
```
Category: Farm-Fresh Vegetables & Groceries (ID: 18)
  ↓
Product Card: Beetroot (ID: 228) — ₹37 / unit
  ↓
Product Details / Quick Add
  ↓
Cart & Quantity Selection
  ↓
Delivery Address Picker
  ↓
Delivery Slot (Morning / Evening)
  ↓
Checkout & Order Placement (Direct Payment / Cash on Delivery)
```

### Flow B: Service Booking Flow (e.g. Kitchen Cleaning, AC & Appliance)
```
Category: Home Services & Pest Control / AC & Appliance
  ↓
Service Selection: Kitchen Cleaning (ID: 54)
  ↓
Package / Scope Details (Inclusions, Exclusions, FAQs)
  ↓
Service Address Confirmation
  ↓
Appointment Date & Time Slot Selection
  ↓
Advance Payment (20% via Razorpay) or Full Settlement
  ↓
Booking Confirmation & Real-time Technician Tracking
```

---

## 7. Multi-Tier Image Resilience Architecture

```
API Raw Image Field (e.g. "/mockups/vegetables_realistic.png")
                      ↓
  [TIER 1: PRIMARY] Live Production Network Request (CachedNetworkImage)
    URL: https://customer.caldimservices.online/mockups/vegetables_realistic.png
          ├─ HTTP 200 (image/png or image/jpeg) ➔ Render Live Remote Image
          └─ Network Error / HTTP 404 / Soft-404 HTML (Decode Failure)
                      ↓
  [TIER 2: SECONDARY] Local Bundled Asset Fallback (Image.asset)
    Path: assets/images/mockups/vegetables_realistic.png
    (Preserves subdirectories: e.g. /mockups/veg/beetroot.jpg -> assets/images/mockups/veg/beetroot.jpg)
          ├─ File exists in bundle ➔ Render Local Asset
          └─ Asset not found
                      ↓
  [TIER 3: TERTIARY] Branded Semantic Vector Icon Placeholder
    Branded Teal/Cyan gradient background + Category Material Icon
```

### Bundled Asset Inventory
143 mockup files copied from `calservices_web/frontend/public/mockups/` to `calservices_customer/assets/images/mockups/`:
- **Root Mockups (`assets/images/mockups/`):** 103 files (including `vegetables_realistic.png`, `service_hvac.png`, `service_electrical.png`, `service_building.png`, etc.)
- **Catalog Subdirectory (`assets/images/mockups/catalog/`):** 3 files (including `catalog_458e0083382547608b7f87b613d388d9.webp`)
- **Vegetables Subdirectory (`assets/images/mockups/veg/`):** 37 files (including `beetroot.jpg`, `amla.jpg`, `broccoli.jpg`, `curry_leaves.jpg`, etc.)

---

## 8. Real-Device Verification Matrix

| Area | Feature / Check | Result | Evidence |
|---|---|---|---|
| **Config** | No localhost / 127.0.0.1 / 10.0.2.2 / /Caltrack | **PASS** | Grep audit confirmed 0 occurrences |
| **Auth** | OTP Request (`/auth/customer/otp/request/`) | **PASS** | Successfully receives SMS/Email OTP |
| **Auth** | Safe JSON ID parsing (`"142"` vs `142`) | **PASS** | Defensive `parseInt` prevents type cast exceptions |
| **Tokens** | Bearer Token Storage & Interceptor | **PASS** | Secure storage persistence; no 401 session drops |
| **Addresses** | Saved Addresses (`/auth/customer/addresses/`) | **PASS** | Fetches and renders customer addresses |
| **Catalog** | Categories Listing (`/catalog/categories/`) | **PASS** | Loads all 9 live production categories |
| **Images** | Primary Production Remote Image | **PASS** | `vegetables_realistic.png` (754 KB) & `service_building.png` (1.02 MB) load over HTTPS |
| **Images** | Local Asset Secondary Fallback | **PASS** | Soft-404 HTML fallback seamlessly renders bundled assets |
| **Images** | Semantic Vector Icon Tertiary Fallback | **PASS** | Empty DB fields gracefully render branded gradient icons |
| **Catalog** | Farm-Fresh -> Beetroot Selection | **PASS** | Displays Beetroot (ID: 228, Category: 18, Price: ₹37) |
| **Booking** | POST /booking/ Category & Service Contract | **PASS** | `service_category: 18`, `service_id: 228` payload |
| **Booking** | `available_actions` state machine | **PASS** | Dynamic action derivation for cancellation/rescheduling |
| **Payment** | Razorpay Order Creation (`/service-requests/payments/create-order/`) | **PASS** | Paise amount correctly converted without duplicate multiplication |
| **Tracking** | WebSocket Connection & REST Fallback | **PASS** | `wss://customer.caldimservices.online/ws/tracking/` + REST polling |

---

## 9. Test Results & Build Verification

- **Static Analysis:** `flutter analyze` -> **0 issues found!**
- **Unit & Regression Test Suite:** `flutter test` -> **47 / 47 tests passed!**
- **Debug APK Build:** `flutter build apk --debug` -> **Success (77.6s)**
- **Device Installation:** `adb -s 3cc66b0a055b install -r CalServices_Customer.apk` -> **Success**
