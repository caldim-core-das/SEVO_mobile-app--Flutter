# CALSERVICES — PRODUCTION SYNCHRONIZATION & INTEGRATION REPORT
## Authoritative Web ⟷ Flutter Mobile Client Parity Validation
**Document Version:** 2.0 (Verified Final)  
**Date:** 2026-08-23  
**Target Environment:** Production VPS (`187.52.121.98` / `customer.caldimservices.online`)  
**Target Application:** CalServices Customer Flutter Mobile Application (`package:calservices_customer`)

---

## 1. AUTHORITATIVE PRODUCTION ENDPOINTS

| Service | Canonical URL | Upstream Protocol | Notes |
|---|---|---|---|
| **Production Web** | `https://customer.caldimservices.online/` | Nginx Static (`/var/www/calservices/current-customer/frontend/dist`) | Reference Web Client |
| **REST API Base** | `https://customer.caldimservices.online/api` | Gunicorn WSGI (`127.0.0.1:8000`) | Django 5.x / DRF |
| **WebSocket Base** | `wss://customer.caldimservices.online/ws` | Daphne ASGI (`127.0.0.1:8002`) | Django Channels + Redis |
| **Static Assets** | `https://customer.caldimservices.online/mockups/` | Nginx Static | Category / Service assets |
| **Uploaded Media** | `https://customer.caldimservices.online/media/` | Nginx Static (`/var/www/calservices/media/`) | User & Ticket media |

> [!IMPORTANT]
> The legacy `/Caltrack` endpoint prefix and `caldimproducts.com` domain are obsolete. Flutter connects strictly to `https://customer.caldimservices.online/api`.

---

## 2. BACKEND CONTRACT INVENTORY

### 2.1 Authentication
- **Request OTP:** `POST /api/auth/customer/otp/request/`
  - Body: `{"identifier": "...", "channel": "phone" | "email"}`
  - Response: `{"success": true, "data": {"resend_after_seconds": 60, "dev_otp": "123456"}}`
- **Verify OTP:** `POST /api/auth/customer/otp/verify/`
  - Body: `{"identifier": "...", "channel": "phone" | "email", "otp_code": "..."}`
  - Returns `access`, `refresh`, `auth_token`, `refresh_token`, `customer_id` (int), and `user` (with polymorphic `id`: string `"7988"`).
- **Session Validation:** `GET /api/auth/me/`
  - Header: `Authorization: Bearer <access_token>`

### 2.2 Catalog Navigation
- **Categories:** `GET /api/catalog/categories/`
- **Services by Category:** `GET /api/catalog/services/?category_id={id}&service_slug={slug}`
  - Hierarchy: Category (ID: 18, *Farm-Fresh Vegetables & Groceries*) ➔ Subcategory (*Root Vegetables*) ➔ Service Item (ID: 228, *Beetroot*).

### 2.3 Booking Submission & State Machine
- **Create Booking:** `POST /api/booking/` (Public / Guest or Authenticated)
  - Fields: `service_category` (int Category ID `18`), `service_id` (int `228`), `issue_title` (`"Beetroot"`), `address_id` / `address`, `scheduled_date`, `scheduled_time_slot`, `cart_data`, `items`.
- **My Bookings:** `GET /api/booking/my-bookings/`
  - Action buttons dynamically controlled by server-returned `available_actions` array (`"cancel"`, `"reschedule"`, `"pay_advance"`, `"pay_balance"`, `"track"`, `"rate"`).

### 2.4 Payments (Razorpay)
- **Order Generation:** `POST /api/v1/payment/order/`
  - Request: `{"booking_id": <id>}`
  - Response: `{"order_id": "...", "amount": 49800, "currency": "INR", "key_id": "rzp_live_xxx"}`
  - **Amount Rule:** Amount is returned in **Paise** (`49800` = ₹498.00). Mobile passes this value directly to `razorpay_flutter` without multiplying by 100.

### 2.5 Live Tracking & WebSocket
- **WebSocket:** `wss://customer.caldimservices.online/ws/tracking/{identifier}/?token={tracking_token}`
- **Heartbeat:** `{"type": "ping"}` every 25 seconds.
- **Auto-Reconnect:** Exponential backoff (1s → 8s clamp).
- **REST Fallback:** `GET /api/booking/{identifier}/live-location/` polled every 4 seconds when disconnected.

---

## 3. FLUTTER ARCHITECTURAL CONTRACTS APPLIED

1. **Polymorphic ID Parsing (`ResponseNormalizer` & `UserProfile`):**
   Safely parses string IDs (`"7988"`) and integer IDs (`7988`) via centralized `parseInt()` and `parseIntOrNull()`.
2. **Catalog Query & Identity Invariant:**
   `CatalogRepository.getServicesByCategory` passes `category_id: categoryId.toString()`. `CatalogRepository.getServiceDetail` performs exact item lookup by `id`, `slug`, or `title`, guaranteeing that Beetroot (ID: 228) is never replaced by item #1 (ID: 734).
3. **Encrypted Token Persistence:**
   `FlutterSecureStorage` stores JWT access and refresh tokens in the Android Keystore.
4. **Resilient Image Decoding & Themed Fallbacks:**
   `ImageUrlHelper.resolve()` handles absolute HTTPS, HTTP upgrade, relative `/mockups/`, and strips legacy debug strings. Widgets display branded Material/Lucide category icons when backend mockups return 404 or soft-404 HTML.

---

## 4. ROOT CAUSE AUDIT & FIXED ISSUES

| Issue Area | Symptom | Production Root Cause | Flutter Remediation | Status |
|---|---|---|---|---|
| **Auth Parsing** | `type 'String' is not a subtype of type 'int?'` | Backend `UserSerializer` returns `user.id` as string `"7988"`. | `UserProfile.fromJson` uses `parseInt()`. | **VERIFIED** |
| **Catalog Mismatch** | Beetroot displayed 1 RK Shifting. | Backend ignores `?slug=`; Flutter took `data.first` (Item #1 = 1 RK Shifting). | Exact item matching by slug/id/title + `extra: service` router passing. | **VERIFIED** |
| **Booking Category ID** | `service_category` had service ID (`228`). | Backend expects Category ID (`18`). | Added `ServiceItem.categoryId` and set `service_category: 18`. | **VERIFIED** |
| **Address Creation** | Address creation failed on backend validation. | Flutter sent `postal_code`; backend requires `pincode`. | Updated `Address.toJson()` with `pincode` & `address_line1`. | **VERIFIED** |
| **Razorpay Amount** | Risk of double 100x multiplication. | Backend order API returns amount in integer Paise (`49800`). | `PaymentOrder` detects direct Paise integers. | **VERIFIED** |

---

## 5. BACKEND BLOCKERS & REQUIRED BACKEND CHANGES

| Change ID | Endpoint | Description | Mobile Handling |
|---|---|---|---|
| **BCR-001** | `POST /api/auth/refresh/` | Accept `{"refresh": "..."}` in JSON body and return tokens in JSON. | `AuthInterceptor` gracefully clears tokens and redirects to login on 401. |
| **BCR-002** | `POST /api/auth/customer/google/` | Return `access` and `refresh` tokens in JSON response. | Documented for backend deployment; Google login disabled on native until deployed. |
| **BCR-003** | `GET /api/catalog/services/` | Support `category_slug` parameter and respect `?slug=` parameter. | Flutter safe client-side matching prevents mismatch. |

---

## 6. PRODUCTION IMAGE ASSET AUDIT REPORT

- **Valid Real Binary Images (13 Assets):**
  - `/mockups/vegetables_realistic.png` (200 OK, `image/png`, 754 KB)
  - `/mockups/service_building.png` (200 OK, `image/png`, 1,025 KB)
  - `/mockups/ants_control.jpg` (200 OK, `image/jpeg`, 569 KB)
  - `/mockups/appliance_cleaning_thumb.png` (200 OK, `image/png`, 726 KB)
  - `/mockups/deep_cleaning.jpg` (200 OK, `image/jpeg`, 851 KB)
  - 8 Active Unsplash Photo URLs (200 OK, `image/jpeg`)
- **Missing / Soft-404 Mockup Assets (10 Assets):**
  - `/mockups/category_appliance.png`, `/mockups/category_repair.png`, `/mockups/service_electrician.png`, etc. return 200 OK with `text/html` index shell.
- **Database Empty Image Fields (17 Assets):**
  - Records in PostgreSQL with `image: ""`.
- **Flutter Rendering Result:**
  Zero decode crashes. Branded category icons display cleanly with smooth loading states.

---

## 7. WEB ⟷ MOBILE CROSS-CLIENT SYNCHRONIZATION EVIDENCE

1. **Shared Customer Account & Authentication:**
   A customer logging in with email/phone receives identical user ID (`8025` / `7988`) on both Web and Mobile.
2. **Saved Addresses Parity:**
   Addresses added via Mobile (`POST /api/auth/customer/addresses/`) appear in Web profile address list.
3. **Catalog & Dynamic Pricing:**
   All 452 services, prices (e.g. ₹37.00 Beetroot), durations, and inclusions are loaded live from the production PostgreSQL database.
4. **Booking Lifecycle State Machine:**
   Bookings created on Mobile appear on Web `My Bookings` with matching `request_id`, status (`new_request`), schedule (`2026-08-25`), and available actions.

---

## 8. AUTOMATED TEST SUITE EXECUTION RESULTS

```text
flutter test:
00:00 +10: ResponseNormalizer Money & DRF Envelope Tests (Shape A/B/C/D)
00:01 +18: Auth OTP Identifier Encoding & Args Tests
00:02 +24: Cart & Booking Available Actions State Machine Tests
00:02 +26: CatalogRepository Category ID Query Tests
00:03 +29: Payment Domain & Direct Paise Handling Tests
00:03 +39: Production Integration Repair Suite (TEST 1 to TEST 13)
00:11 +40: App Smoke Test (CalServicesApp renders with ProviderScope)
00:12 +41: All tests passed! (41/41 Passed | 0 Failed)

flutter analyze:
Analyzing calservices_customer...
No issues found! (0 errors, 0 warnings, 0 lints)
```

---

## 9. EXACT ARTIFACT PATHS

- **Debug Android APK:** `d:\Caldim\Caldim\calservices_mobile\CalServices_Customer.apk`
- **Authoritative Bible:** `d:\Caldim\Caldim\calservices_mobile\scratch\CALSERVICES_PRODUCTION_MOBILE_INTEGRATION_BIBLE.md`
- **Image Correction List:** `d:\Caldim\Caldim\calservices_mobile\docs\BACKEND_IMAGE_CORRECTION_LIST.md`
