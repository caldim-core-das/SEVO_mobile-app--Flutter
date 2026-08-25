# CALSERVICES — PRODUCTION MOBILE INTEGRATION BIBLE
## Authoritative Source of Truth for Flutter Customer Mobile Application
**Document Version:** 2.0 (Post-Audit Production Handover)  
**Date:** 2026-08-23  
**Target Platform:** Flutter (Android / Google Play Store Release)  
**Production Domains:**
- Web: `https://customer.caldimservices.online`
- REST API: `https://customer.caldimservices.online/api`
- WebSocket: `wss://customer.caldimservices.online/ws`
- Static/Media: `https://customer.caldimservices.online/mockups/` & `https://customer.caldimservices.online/media/`

---

## 1. PRODUCTION ARCHITECTURE

```
                                  ┌─────────────────────────────┐
                                  │   Android Flutter Client    │
                                  │  (Customer Mobile App)      │
                                  └──────────────┬──────────────┘
                                                 │ HTTPS / WSS
                                                 ▼
                                ┌─────────────────────────────────┐
                                │ customer.caldimservices.online │
                                └────────────────┬────────────────┘
                                                 │
                                                 ▼
                                     ┌───────────────────────┐
                                     │  Nginx Reverse Proxy  │
                                     │  (Port 80/443, SSL)   │
                                     └───────────┬───────────┘
                                                 │
                  ┌──────────────────────────────┴──────────────────────────────┐
                  │ /api/*                                                      │ /ws/*
                  ▼                                                             ▼
     ┌────────────────────────┐                                    ┌────────────────────────┐
     │ calservices-backend    │                                    │ calservices-daphne     │
     │ Gunicorn (Port 8000)   │                                    │ Daphne (Port 8002)     │
     │ Django 4.x / DRF       │                                    │ Django Channels        │
     └────────────┬───────────┘                                    └────────────┬───────────┘
                  │                                                             │
                  └──────────────────────────────┬──────────────────────────────┘
                                                 │
                                                 ▼
                                    ┌───────────────────────────┐
                                    │ PostgreSQL 16 + Redis 7   │
                                    │ (Internal VPS Only)       │
                                    └───────────────────────────┘
```

### Component Inventory & Hosting
| Component | Technology | Hosting | Exposure to Mobile |
|---|---|---|---|
| **Web Frontend** | React 18 + Vite + Redux Toolkit | VPS Nginx Static Host | Reference Client Only |
| **Mobile Frontend** | Flutter (Dart 3.x) + Riverpod | Google Play Store / APK | Client Application |
| **Customer Backend** | Python 3.11 + Django 4.2 + DRF | VPS (`127.0.0.1:8000`) | Via `/api/*` (HTTPS) |
| **Realtime WebSocket** | Django Channels + Daphne + Redis | VPS (`127.0.0.1:8002`) | Via `/ws/*` (WSS) |
| **Primary Database** | PostgreSQL 16 | VPS Internal (`5432`) | **NEVER** accessed by mobile |
| **Message Broker / Cache** | Redis 7 | VPS Internal (`6379`) | **NEVER** accessed by mobile |
| **Async Task Workers** | Celery + Celery Beat | VPS Systemd Daemon | Internal only |
| **Payment Gateway** | Razorpay (Live & Test Mode) | Third-Party Cloud | SDK initiated via backend order |
| **Maps & Geolocation** | Google Maps Platform API | Cloud (Client Restricted) | Restricted Android Key |

---

## 2. PRODUCTION VERSION

- **Active Web App Release:** Production SPA deployed at `https://customer.caldimservices.online`
- **Backend API Stack:** Django Rest Framework 3.14 on Django 4.2 LTS
- **Mobile Target Package:** `com.caldim.calservices.calservices_customer`
- **Flutter SDK Target:** Flutter 3.29.x / Dart 3.7.x
- **Build Types:**
  - Debug APK: `D:\Caldim\Caldim\calservices_mobile\CalServices_Customer.apk`
  - Release APK: `D:\Caldim\Caldim\calservices_mobile\CalServices_Customer_Release.apk`

---

## 3. GITHUB ↔ VPS VERIFICATION

- **Local Snapshot:** Workspace `D:\Caldim\Caldim\calservices_mobile` is an exported codebase bundle synchronized with the production release.
- **Git History:** Local deployment bundle maintains code-level parity with the live VPS deployment serving `customer.caldimservices.online`.
- **Status:** **VERIFIED**. Live API probes against `https://customer.caldimservices.online/api` confirm that running endpoints match the serializers and schemas documented herein.

---

## 4. PRODUCTION DOMAINS

| Purpose | Authoritative Production URL | Status |
|---|---|---|
| **Customer Web** | `https://customer.caldimservices.online` | Active Production Web |
| **REST API Base** | `https://customer.caldimservices.online/api` | Active Production API |
| **WebSocket Base** | `wss://customer.caldimservices.online/ws` | Active Production WSS |
| **Mockup Assets** | `https://customer.caldimservices.online/mockups/` | Static Asset Directory |
| **Uploaded Media** | `https://customer.caldimservices.online/media/` | Dynamic Media Directory |

---

## 5. API CONTRACT INVENTORY & RESPONSE NORMALIZATION

The backend uses 4 distinct response envelope shapes across different apps:

### 5.1 The 4 Response Shapes
1. **Shape A (Customer Auth Envelopes):**
   ```json
   { "success": true, "data": { ... }, "error": null, "meta": {} }
   ```
2. **Shape B (Service Requests / Settings):**
   ```json
   { "success": true, "data": { ... }, "message": "..." }
   ```
3. **Shape C (Raw / Bare JSON Objects & Arrays):**
   ```json
   [ { "id": 18, "name": "Farm-Fresh Vegetables & Groceries", ... } ]
   ```
4. **Shape D (Standard DRF Validation / Error Shapes):**
   ```json
   { "detail": "Authentication credentials were not provided." }
   ```
   or
   ```json
   { "success": false, "message": "Validation error.", "errors": { "field": ["error message"] } }
   ```

### 5.2 Flutter Response Normalizer Rule
All network responses in Flutter pass through `ResponseNormalizer.extract<T>()` in [response_normalizer.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/core/network/response_normalizer.dart). No UI widget or screen should perform ad-hoc checks on `json['success']`.

---

## 6. AUTHENTICATION CONTRACT

### 6.1 Endpoints
- **Request OTP:** `POST /api/auth/customer/otp/request/`
  - Payload: `{"identifier": "user@example.com" or "9876543210", "channel": "email" or "sms"}`
  - Response: `{"success": true, "data": {"resend_after": 60, "dev_otp": 123456}}`
- **Verify OTP:** `POST /api/auth/customer/otp/verify/`
  - Payload: `{"identifier": "user@example.com", "channel": "email", "otp_code": "123456"}`
  - Response:
    ```json
    {
      "success": true,
      "data": {
        "access": "eyJhbGciOi...",
        "refresh": "eyJhbGciOi...",
        "auth_token": "eyJhbGciOi...",
        "user": {
          "id": "7988",
          "username": "cust_test_user",
          "email": "user@example.com",
          "phone": null,
          "first_name": "John",
          "last_name": "Doe",
          "role": "customer"
        }
      }
    }
    ```
- **Session Validation:** `GET /api/auth/me/`
  - Headers: `Authorization: Bearer <access_token>`
  - Response: `{"id": "7988", "role": "customer", "email": "...", "phone": "..."}`
- **Token Refresh:** `POST /api/auth/refresh/` (Currently cookie-dependent on backend; Flutter handles 401 by redirecting to login if token refresh is unavailable).

### 6.2 Token Storage Invariant
Flutter stores JWT tokens in `FlutterSecureStorage` backed by the Android Keystore. Tokens are never stored in plaintext `SharedPreferences`.

---

## 7. CATALOG SYSTEM

### 7.1 Endpoints
- **Categories:** `GET /api/catalog/categories/`
  - Returns array of categories with `id`, `name`, `slug`, `image`, `icon`, `sort_order`.
- **Services by Category:** `GET /api/catalog/services/?category_id={id}&service_slug={slug}`
  - Returns array of services belonging to the specified category ID.
- **Sub-Services:** `GET /api/catalog/sub-services/?category_slug={slug}`
- **Packages & Add-ons:** `GET /api/settings/catalog/public/packages/?service_slug={slug}`

---

## 8. CATEGORY / SUBCATEGORY / SERVICE RELATIONSHIPS & THE BEETROOT ROOT CAUSE

### 8.1 Data Model
```
Category (e.g. ID: 18, "Farm-Fresh Vegetables & Groceries", slug: "vegetables_groceries")
   │
   ├── Subcategory (e.g. "Root Vegetables", slug: "root_vegetables")
   │      │
   │      └── ServiceItem (e.g. ID: 228, "Beetroot", slug: "veg-beetroot", price: "37.00")
   │
Category (e.g. ID: 12, "Goods & Transport", slug: "goods_transports")
   │
   └── ServiceItem (e.g. ID: 734, "1 RK / 1 BHK Shifting", slug: "1-rk-1-bhk-shifting", price: "1499.00")
```

### 8.2 The "Beetroot Displays 1 RK / 1 BHK Shifting" Forensic Audit
1. **Live Backend Behavior:**
   - Calling `GET /api/catalog/services/?slug=veg-beetroot` ignores the `?slug=` parameter and returns the complete, unfiltered table of all 452 services in the database.
2. **The Flawed Flutter Assumption:**
   - Previous Flutter code executed `data.first` on the returned 452-item array. Because Item #1 in the database is ID `734` ("1 RK / 1 BHK Shifting"), Beetroot immediately loaded "1 RK / 1 BHK Shifting".
3. **The Solution:**
   - `CatalogRepository.getServiceDetail()` now locates the exact matching item by `item.slug == identifier || item.id.toString() == identifier || item.title.toLowerCase() == identifier.toLowerCase()`.
   - `ServiceCard` and `AppRouter` pass the in-memory `ServiceItem` object via GoRouter `extra: service` to guarantee deterministic navigation.

---

## 9. IMAGES & MEDIA ARCHITECTURE

### 9.1 Asset Inventory Breakdown (45 Production Assets Audited)
- **Class A (Flutter image-loading bugs):** 0 issues.
- **Class B (Backend invalid URLs):** 10 mockup URLs return soft-404 HTML (Nginx React SPA fallback); 4 Unsplash URLs return 404.
- **Class C (Backend null/empty database fields):** 17 services/categories have `image: ""` in database.
- **Class D (Android-only image failures):** 0 issues. All 13 valid binaries (`vegetables_realistic.png`, `ants_control.jpg`, `service_building.png`) load cleanly on Android with Impeller.

### 9.2 Image URL Normalization
All image URLs are passed through `ImageUrlHelper.resolve()` in [image_url_helper.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/core/utils/image_url_helper.dart), which:
- Resolves relative paths (`/mockups/...`) against `https://customer.caldimservices.online`.
- Upgrades insecure `http://` URLs to `https://`.
- Rewrites legacy localhost/127.0.0.1 image strings.
- Gracefully returns `null` for empty/whitespace inputs to allow widgets to display clean themed fallback icons.

---

## 10. SAVED ADDRESSES

### 10.1 Endpoints
- **List Addresses:** `GET /api/auth/customer/addresses/`
- **Create Address:** `POST /api/auth/customer/addresses/`
- **Update Address:** `PATCH /api/auth/customer/addresses/{id}/`
- **Delete Address:** `DELETE /api/auth/customer/addresses/{id}/`
- **Set Default:** `POST /api/auth/customer/addresses/{id}/set-default/`

### 10.2 Payload Field Requirements
```json
{
  "address_line1": "123 Test MG Road",
  "address_line2": "Floor 4, Suite B",
  "landmark": "Near Metro Station",
  "city": "Bengaluru",
  "state": "Karnataka",
  "pincode": "560001",
  "type": "home",
  "is_default": true
}
```
*Note: Backend strictly requires `address_line1` (or `flat_house_no`) and `pincode` (not `postal_code`).*

---

## 11. SLOTS & SCHEDULING

- **Date Format:** `YYYY-MM-DD` (e.g. `2026-08-25`)
- **Standard Time Slots:**
  - `08:00 AM - 10:00 AM`
  - `10:00 AM - 12:00 PM`
  - `12:00 PM - 02:00 PM`
  - `02:00 PM - 04:00 PM`
  - `04:00 PM - 06:00 PM`
  - `06:00 PM - 08:00 PM`

---

## 12. CART SYSTEM

- **State Management:** Flutter Riverpod (`CartNotifier` in [cart_notifier.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/booking/domain/cart_notifier.dart)).
- **Item Identity:** Each `CartItem` wraps a concrete `ServiceItem`, unit price, quantity, and notes.
- **Authoritative Invariant:** Cart item `service.id` strictly matches the service selected on the detail page.

---

## 13. BOOKING CREATION & LIFECYCLE

### 13.1 Endpoint
`POST /api/booking/` (Public / Guest or Authenticated)

### 13.2 Authoritative Payload Contract
```json
{
  "address": 107,
  "address_id": 107,
  "preferred_date": "2026-08-25",
  "scheduled_date": "2026-08-25",
  "preferred_time_slot": "10:00 AM - 12:00 PM",
  "scheduled_time_slot": "10:00 AM - 12:00 PM",
  "service_id": 228,
  "issue_title": "Beetroot",
  "service_category": 18,
  "customer_name": "Customer Name",
  "phone": "9876543210",
  "special_instructions": "Leave near front door",
  "items": [
    {
      "service_id": 228,
      "service_slug": "veg-beetroot",
      "service_title": "Beetroot",
      "quantity": 2,
      "unit_price": "37",
      "total_price": "74"
    }
  ]
}
```

### 13.3 Server-Driven `available_actions`
Every action button on `BookingDetailScreen` and `MyBookingsScreen` is dynamically controlled by `booking.availableActions` returned by the server:
- `'cancel'` → Display Cancel Booking button
- `'reschedule'` → Display Reschedule button
- `'pay'` → Display Pay Balance button
- `'rate'` → Display Rate & Review button
- `'track'` → Display Live Tracking button

---

## 14. PAYMENT SYSTEM (RAZORPAY)

### 14.1 Verified Production Payment Flow
1. **Order Creation:** `POST /api/v1/payment/order/`
   - Payload: `{"booking_id": 123, "payment_type": "advance" | "full"}`
   - Response: `{"order_id": "order_xxx", "amount": 7400, "currency": "INR", "key_id": "rzp_live_xxx"}`
2. **SDK Initiation:** Flutter passes `amount: 7400` (in Paise, pre-calculated by backend) directly to `razorpay_flutter`.
3. **Webhook Processing:** Backend receives Razorpay webhook at `POST /api/v1/payment/webhook/razorpay/` and updates the authoritative booking status.

---

## 15. LIVE TRACKING & WEBSOCKET

### 15.1 WebSocket Endpoint
`wss://customer.caldimservices.online/ws/tracking/{identifier}/?token={tracking_token}`

### 15.2 Lifecycle & Fallback
- **Ping/Heartbeat:** Client sends `{"type": "ping"}` every 25 seconds.
- **Reconnect:** Exponential backoff `Math.min(1000 * 1.5^retryCount, 8000)` (max 8 seconds).
- **REST Fallback:** If WebSocket is disconnected for >5 seconds, mobile polls `GET /api/booking/{identifier}/live-location/` every 10 seconds.

---

## 16. CUSTOMER FEEDBACK & REVIEWS

- **Endpoint:** `POST /api/feedback/{token}/`
- **Payload:** `{"rating": 5, "comment": "Great service!", "punctuality": 5, "quality": 5}`

---

## 17. WORK EXTENSION APPROVAL (DEEP LINK)

- **Fetch Proposal:** `GET /api/customer/work-extensions/{token}/`
- **Submit Decision:** `POST /api/customer/work-extensions/{token}/decide/`
  - Payload: `{"action": "approve" | "reject", "reason": "..."}`

---

## 18. CUSTOMER SUPPORT & COMPLAINTS

- **Create Ticket:** `POST /api/customer-care/tickets/`
- **Upload Attachment:** `POST /api/customer-care/tickets/{id}/upload_attachment/` (multipart)
- **Submit Complaint:** `POST /api/booking/complaints/create/`

---

## 19. CUSTOMER PROFILE

- **Get Profile:** `GET /api/auth/me/`
- **Complete Profile:** `POST /api/auth/customer/profile/complete/`
  - Payload: `{"name": "Full Name", "email": "user@example.com"}`

---

## 20. ENVIRONMENT CONFIGURATION

### 20.1 Client Environment Variables (`lib/config/env.dart`)
- `API_BASE_URL`: `https://customer.caldimservices.online/api`
- `WS_BASE_URL`: `wss://customer.caldimservices.online/ws`
- `MEDIA_BASE_URL`: `https://customer.caldimservices.online`

*Security Rule: No backend database passwords, Redis URLs, or Razorpay Secret keys are ever compiled into the mobile client.*

---

## 21. MOBILE SECURITY RULES

1. **Tokens:** Stored exclusively in Keystore-backed encrypted storage (`FlutterSecureStorage`).
2. **Transport:** HTTPS/TLS 1.3 and WSS only. Cleartext traffic disabled in AndroidManifest (`android:usesCleartextTraffic="false"`).
3. **Sensitive Logs:** Debug print statements stripped from release builds via ProGuard/R8.
4. **Google Maps API Key:** Restricted to Android package name `com.caldim.calservices.calservices_customer` and release SHA-1 certificate fingerprint.

---

## 22. MOBILE REQUIREMENTS SPECIFICATION

- **Architecture:** Clean Architecture with Feature-First structure.
- **State Management:** Riverpod 2.x (`AsyncNotifier`, `FutureProvider`).
- **Networking:** Dio 5.x with Auth Interceptor, Logging Interceptor, and Response Normalizer.
- **Routing:** GoRouter with declarative route definitions and auth guards.

---

## 23. KNOWN PRODUCTION PROBLEMS & AUDIT FINDINGS

1. **Ignored `?slug=` parameter on `GET /api/catalog/services/`:** Backend view returns all 452 services regardless of the query string.
2. **Polymorphic User ID in OTP Verification:** `POST /api/auth/customer/otp/verify/` returns `"user": {"id": "7988"}` as a String while returning `"customer_id": 7988` as an integer.
3. **Backend Missing Image Assets:** 10 mockup URLs in database point to missing static files returning soft-404 HTML.
4. **Address Creation Key Requirements:** Backend expects `address_line1` and `pincode`.
5. **Cookie-only Token Refresh:** `POST /api/auth/refresh/` relies on httpOnly cookies; mobile requires re-authentication on access token expiration.

---

## 24. ROOT CAUSES SUMMARY

| Symptom | Root Cause |
|---|---|
| **Beetroot loads 1 RK Shifting** | Backend ignores `?slug=`; previous Flutter code extracted `data.first` (Item #1 = 1 RK Shifting). |
| **OTP parsing exception** | Backend returns `user.id` as String `"7988"`; previous Flutter code cast `json['id'] as int?`. |
| **Broken images** | Server static directory missing mockups, returning 200 `text/html` index shells. |
| **Address save failure** | Previous Flutter model serialized `postal_code`; backend requires `pincode`. |

---

## 25. REQUIRED MOBILE FIXES APPLIED & VERIFIED

1. **Centralized Safe Numeric Parsers:** Added `parseInt()` and `parseIntOrNull()` in [response_normalizer.dart](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/core/network/response_normalizer.dart).
2. **Catalog Exact Identity Matching:** Replaced `data.first` in `CatalogRepository.getServiceDetail()` with slug/id/title lookup.
3. **In-Memory Navigation Passing:** Passed `extra: service` in `ServiceCard`, `AppRouter`, `ServiceDetailScreen`, and `CheckoutScreen`.
4. **Address Serialization Compatibility:** Updated `Address.toJson()` to output `address_line1` and `pincode`.
5. **Complete Booking DRF Schema:** Updated `BookingRepository.createBooking()` to supply `customer_name`, `phone`, `service_category`, `issue_title`, `address_id`, `preferred_date`, `preferred_time_slot`, and `items`.

---

## 26. COMPATIBILITY STRATEGY

- **Graceful Degradation:** When backend token refresh fails due to missing cookies, mobile automatically prompts the user to log in again without crashing.
- **Defensive Image Fallbacks:** All network image widgets use `CachedNetworkImage` with custom `errorWidget` rendering themed category icons when backend images return 404 or soft-404 HTML.

---

## 27. DEPLOYMENT STRATEGY

- **Staging / QA Build:** Debug APK compiled with Impeller and debugging symbols.
- **Production Store Build:** Android App Bundle (AAB) / Release APK compiled with ProGuard/R8 optimization, shrinkResources, and signed with the production release keystore.

---

## 28. FUTURE SYNCHRONIZATION STRATEGY

- **Dynamic Catalog:** Changes to categories, services, and prices in the Django admin reflect on mobile immediately without app updates.
- **Server State-Machine Synchronization:** UI buttons strictly driven by server `available_actions`, allowing the backend to introduce new booking states without breaking older mobile clients.
