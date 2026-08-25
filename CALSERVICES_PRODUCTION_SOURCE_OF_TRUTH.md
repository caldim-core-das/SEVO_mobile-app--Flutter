# CALSERVICES — PRODUCTION SOURCE OF TRUTH (PHASE 0 DISCOVERY REPORT)

**Document Version:** 1.0 (Production Reference Architecture)  
**Environment:** Production VPS (`187.52.121.98` / `customer.caldimservices.online`)  
**Backend Framework:** Django 5.x / Django REST Framework / Daphne (ASGI) / Channels  
**Frontend Reference Client:** React 18 / Vite Web SPA (`calservices_web/frontend`)  
**Target Mobile Client:** Flutter Customer Mobile App (`calservices_customer`)  
**Audit Status:** 100% Live-Audited against Production Source Code, Database Models, DRF Serializers, React Web Client Source Code, and Production Probes.

---

## 1. PRODUCTION ARCHITECTURE TOPOLOGY

```
[ Customer Mobile (Flutter) / Web (React) ]
                 │
                 │ HTTPS (Port 443) / WSS (Port 443)
                 ▼
┌─────────────────────────────────────────────────────────────┐
│              PRODUCTION VPS (187.52.121.98)                 │
│              NGINX REVERSE PROXY & SSL TERMINATION          │
│              (Let's Encrypt / customer.caldimservices.online)│
└──────────────┬──────────────────────────────┬───────────────┘
               │                              │
     /api/ and /media/ and /mockups/          │ /ws/
               ▼                              ▼
┌──────────────────────────────┐ ┌────────────────────────────┐
│      GUNICORN WSGI SERVICE   │ │     DAPHNE ASGI SERVICE    │
│      127.0.0.1:8000          │ │     127.0.0.1:8002         │
│  (calservices-backend.service)│ │(calservices-daphne.service)│
└──────────────┬───────────────┘ └────────────┬───────────────┘
               │                              │
               └──────────────┬───────────────┘
                              ▼
┌─────────────────────────────────────────────────────────────┐
│           DATA STORES & INFRASTRUCTURE SERVICES             │
│  • PostgreSQL 16 (Relational DB & JSONB Storage)            │
│  • Redis 7 (Channels Layer & Caching: 127.0.0.1:6379)       │
│  • Nginx Local Static / Media Disk Storage:                 │
│      - Web Dist: /var/www/calservices/frontend/dist/        │
│      - Media: /var/www/calservices/media/                   │
│      - Mockups: /var/www/calservices/frontend/dist/mockups/ │
│  • External Third-Party APIs:                               │
│      - Razorpay Gateway (Orders, Webhooks, Verification)    │
│      - SMS / OTP Provider (Fast2SMS / Twilio)               │
│      - Google Maps Platform (Geocoding, Distance Matrix)    │
└─────────────────────────────────────────────────────────────┘
```

---

## 2. PRODUCTION BASE URL CONTRACT

| Layer / Purpose | Authoritative Production URL | Internal Destination | Description |
| :--- | :--- | :--- | :--- |
| **REST API Base** | `https://customer.caldimservices.online/api` | `http://127.0.0.1:8000` | All DRF API views and JSON endpoints. |
| **WebSocket Base** | `wss://customer.caldimservices.online/ws` | `http://127.0.0.1:8002` | Real-time live GPS technician telemetry and OTP WS. |
| **Media Origin** | `https://customer.caldimservices.online/media/` | `/var/www/calservices/media/` | User-uploaded files, catalog images, complaint proofs. |
| **Mockups / Static** | `https://customer.caldimservices.online/mockups/` | `.../frontend/dist/mockups/` | Categorical icons, vegetable realistic photos. |

> [!CRITICAL]
> The legacy `/Caltrack` path prefix, old domain `caldimproducts.com`, `/api/api`, and `/ws/ws` are obsolete. Clients must only communicate with `https://customer.caldimservices.online/api` and `wss://customer.caldimservices.online/ws`.

---

## 3. DEPLOYMENT SOURCE OF TRUTH

* **Web Frontend Deployment:**
  - Codebase: `calservices_web/frontend`
  - Build System: Vite 5 (`npm run build`)
  - Target Directory on VPS: `/var/www/calservices/frontend/dist/`
  - Routing: Nginx HTML5 SPA fallback (`try_files $uri $uri/ /index.html;`)
* **Backend Deployment:**
  - Codebase: Django 5.x / Python 3.11 virtualenv
  - Target Directory on VPS: `/var/www/calservices/backend/`
  - Services: `systemctl restart calservices-backend.service`, `systemctl restart calservices-daphne.service`

---

## 4. COMPLETE PRODUCTION API INVENTORY

| Category | HTTP Method | Production Route | Auth Required | Request Body / Parameters | Success Response Root | Description |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Auth** | `POST` | `/api/auth/customer/otp/request/` | Public | `{"identifier": "9876543210", "channel": "phone"}` | `Map` (`data: {resend_after_seconds}`) | Send 6-digit OTP to mobile or email |
| **Auth** | `POST` | `/api/auth/customer/otp/verify/` | Public | `{"identifier": "...", "channel": "phone", "otp_code": "..."}` | `Map` (`data: {access, refresh, customer_id: int, user: {id: str}}`) | Verify OTP & issue JWT credentials |
| **Auth** | `POST` | `/api/auth/customer/profile/complete/` | Bearer/Public | `{"customer_id": 142, "full_name": "...", "email": "..."}` | `Map` (`data: {user: {...}}`) | Save full name for new users |
| **Auth** | `GET` | `/api/auth/me/` | Bearer Token | None | `Map` (`UserSerializer` object directly) | Fetch active user profile and permissions |
| **Auth** | `POST` | `/api/auth/refresh/` | Bearer/Cookie | `{"refresh": "<refresh_token>"}` | `Map` (`{"success": true, "access": "...", "refresh": "..."}`) | Silent JWT rotation |
| **Auth** | `POST` | `/api/auth/logout/` | Public | None | `Map` (`{"success": true}`) | Invalidate tokens and clear cookies |
| **Addresses** | `GET` | `/api/auth/customer/addresses/` | Bearer Token | None | `Map` (`data: [ {...} ]`) | List customer saved delivery addresses |
| **Addresses** | `POST` | `/api/auth/customer/addresses/` | Bearer Token | `{"label": "home", "address_line1": "...", "city": "...", "latitude": 12.97, "longitude": 77.59}` | `Map` (`data: {id: 85, ...}`) | Create new saved address |
| **Addresses** | `POST` | `/api/auth/customer/addresses/<id>/set-default/` | Bearer Token | None | `Map` (`data: {...}`) | Set address as primary default |
| **Catalog** | `GET` | `/api/catalog/categories/` | Public | None | `Map` (`data: [ {...} ]`) | List 9 primary service categories |
| **Catalog** | `GET` | `/api/catalog/services/` | Public | `?category_id=18` OR `?service_slug=vegetables` | `Map` (`data: [ {...} ]`, `currency: "INR"`) | Query services / packages by category ID or slug |
| **Catalog** | `GET` | `/api/catalog/sub-services/` | Public | `?category_slug=vegetables_groceries` | `Map` (`data: [ {...} ]`) | List subcategory chips |
| **Catalog** | `GET` | `/api/settings/catalog/public/packages/` | Public | `?service_slug=full-home-deep-clean` | `Map` (`data: [ {...} ]`) | Get packages with add-ons |
| **Service Zones** | `POST` | `/api/settings/service-zones/check/` | Public | `{"lat": 12.74, "lng": 77.82, "service_slug": "vegetables"}` | `Map` (`{"in_zone": true, "available_services": [...]}`) | Check location serviceability |
| **Booking** | `POST` | `/api/booking/` | Public / Bearer | `{"customer_name": "...", "phone": "...", "cart_data": [...], "address": "...", "total_amount": 498.00, "preferred_date": "...", "preferred_time": "...", "payment_method": "ONLINE"}` | `Map` (`data: {id: 5021, request_id: "SR-5021", status: "new_request"}`) | Create service request (Guest & Auth) |
| **Booking** | `GET` | `/api/booking/my-bookings/` | Bearer Token | `?status=...` (optional) | `Map` (`data: [ {id: 5021, available_actions: {...}, technician: {...}} ]`) | List authenticated user bookings |
| **Booking** | `POST` | `/api/booking/<id>/cancel/` | Bearer Token | `{"reason": "Change of plans / Booked by mistake"}` | `Map` (`data: {id: 5021, status: "cancelled"}`) | Cancel active booking |
| **Payment** | `POST` | `/api/v1/payment/order/` | Bearer Token | `{"booking_id": 5021}` | `Map` (`data: {order_id: "...", amount: 49800, razorpay_key_id: "..."}`) | Create Razorpay order in integer **Paise** |
| **Tracking** | `WSS` | `/ws/tracking/<id>/?token=<token>` | Query Token | None | WebSocket Stream | Real-time GPS stream (`initial_state`, `technician_location_updated`) |
| **Tracking** | `GET` | `/api/booking/<id>/live-location/` | Query Token/Bearer | None | `Map` (Telemetry Snapshot) | REST fallback for live tracking |
| **Feedback** | `POST` | `/api/feedback/<token>/` | Public (Token) | `{"rating": 5, "review": "Excellent work", "punctuality_rating": 5}` | `Map` (`{"success": true}`) | Submit customer rating and review |
| **Work Ext** | `POST` | `/api/customer/work-extensions/<token>/decide/` | Public (Token) | `{"action": "approve"}` | `Map` (`data: {...}`) | Accept/decline scope extension |

---

## 5. AUTHENTICATION & GUEST CONTRACT

1. **Dual Auth Mechanism:**
   - Web App: `credentials: "include"` sends httpOnly secure cookies (`qt_access`, `qt_refresh`).
   - Mobile Client: `Authorization: Bearer <access_token>` in HTTP headers.
2. **Guest User Privileges:**
   - **Allowed for Guests:**
     - Browsing categories, sub-services, and produce items.
     - Viewing service details, inclusions, exclusions, and FAQs.
     - Adding items to the cart and modifying quantities (`cartProvider`).
     - Proceeding to Checkout page (`/checkout` or `/cart`).
     - Checking service zone coverage with GPS coordinates.
   - **Requires Authentication:**
     - Submitting the final booking order (`POST /api/booking/` links to customer account).
     - Viewing booking history (`GET /api/booking/my-bookings/`).
     - Saving addresses to customer profile (`POST /api/auth/customer/addresses/`).
     - Initiating Razorpay payment orders (`POST /api/v1/payment/order/`).
3. **Session Invalidation Policy:**
   - A client must **ONLY** log out if `POST /api/auth/refresh/` explicitly returns `401 Unauthorized` or `400 Bad Request`.
   - Business errors (400 validation, 404 not found, 403 permission) must NEVER clear stored credentials.

---

## 6. CATALOG HIERARCHY & IDENTIFIERS

The authoritative 3-tier production catalog consists of:

```
CatalogCategory (id, slug, name, icon, image)
      │
      ▼
Service (id, category_id, name, slug, icon, image)
      │
      ▼
Package (id, service_id, name, slug, base_price, offer_price, duration, image, includes, excludes, faqs)
      │
      └── AddOn (id, package_id, name, price, image)
```

### Production Category ID & Slug Mapping:
1. **`id: 15`** — `AC & Appliance` (`slug: "ac_appliance"`)
2. **`id: 16`** — `Electrician, Plumber & Carpenter` (`slug: "electrician_plumber_carpenter"`)
3. **`id: 18`** — `Farm-Fresh Vegetables & Groceries` (`slug: "vegetables_groceries"`)
4. **`id: 12`** — `Goods & Transport` (`slug: "goods_transports"`)
5. **`id: 13`** — `Home Cleaning` (`slug: "home_cleaning"`)
6. **`id: 17`** — `Mason & Construction` (`slug: "mason_construction"`)
7. **`id: 19`** — `Painting & Waterproofing` (`slug: "painting_waterproofing"`)
8. **`id: 14`** — `Pest Control` (`slug: "pest_control"`)

---

## 7. BUSINESS FLOWS: QUICK COMMERCE VS SCHEDULED SERVICES

### Flow A: Quick-Commerce Grocery (Farm-Fresh Vegetables & Groceries)
* **Trigger:** Category ID `18` / slug `vegetables_groceries`.
* **Catalog Query:** `GET /api/catalog/services/?category_id=18` -> Returns 43 individual produce packages (Beetroot, Tomato, Potato, Onion, Coriander, etc.).
* **Item Card Interaction:**
  - Card displays product photo, unit price (`₹45.00`), weight (`500 g` / `1 kg`), delivery duration (`8 MINS`).
  - **ADD Button:** Increments quantity in local cart (`cartProvider`) and displays inline stepper `[ - ]  1  [ + ]` on the same page without navigating away.
  - **BUY / Checkout Button:** Navigates directly to the Grocery Cart & Checkout screen (`/cart`).
* **Fee Rules:**
  - Delivery fee: `₹15.00` (FREE if subtotal >= `₹200.00`).
  - Handling & packaging fee: `₹2.00`.

### Flow B: Scheduled Service Booking (AC, Cleaning, Electrical, Mason, Pest)
* **Trigger:** Categories `12, 13, 14, 15, 16, 17, 19`.
* **Catalog Query:** `GET /api/catalog/services/?category_id=<id>` -> Returns service packages with duration (`2 hrs`, `3-4 Hours`), inclusions, exclusions, and FAQs.
* **Item Card Interaction:**
  - Tapping card body navigates to `ServiceDetailScreen` (`/services/:slug`).
  - **BOOK NOW Button:** Enters the full Booking Wizard (`/checkout`), requesting Service Location, Service Zone Verification, Preferred Date Picker, and Preferred Time Slot Picker.

---

## 8. MY BOOKINGS RESPONSE CONTRACT

* **Endpoint:** `GET /api/booking/my-bookings/`
* **Response Envelope:**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": 5021,
        "request_id": "SR-5021",
        "customer_name": "Ramesh Kumar",
        "phone": "9876543210",
        "service_category": "vegetables_groceries",
        "service_category_display": "Farm-Fresh Vegetables & Groceries",
        "status": "on_the_way",
        "status_display": "On The Way",
        "payment_status": "paid",
        "payment_method": "ONLINE",
        "total_amount": 498.00,
        "cart_data": [ ... ],
        "technician": { ... },
        "start_otp": "482910",
        "tracking_token": "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6d",
        "available_actions": {
          "can_cancel": true,
          "can_reschedule": true,
          "can_track": true,
          "can_retry_payment": false,
          "can_download_invoice": true,
          "can_raise_complaint": true
        }
      }
    ]
  }
  ```
* **Critical Extraction Rule:** The data payload is located under `response.data['data']` (a List of Maps). Clients must unwrap `data['data']` and never cast top-level `response.data` to a List.

---

## 9. PAYMENT & RAZORPAY INTEGRATION

* **Endpoint:** `POST /api/v1/payment/order/`
* **Request:** `{"booking_id": 5021}`
* **Response:**
  ```json
  {
    "success": true,
    "data": {
      "order_id": "order_Qz918kals810",
      "amount": 49800,
      "currency": "INR",
      "mode": "live",
      "razorpay_key_id": "rzp_live_caldimservices",
      "request_id": "SR-5021"
    }
  }
  ```
* **Paise Rule (INC-06):** Backend sends the amount in integer **Paise** (`49800`). Flutter must pass this value directly to the Razorpay SDK options without multiplying by 100 again.

---

## 10. IMAGE PIPELINE ARCHITECTURE

```
API Response: "/media/catalog/..." OR "/mockups/veg/beetroot.jpg"
                          │
                          ▼
             [ImageUrlHelper.resolve()]
                          │
                          ▼
            "https://customer.caldimservices.online/..."
                          │
         ┌────────────────┴────────────────┐
         ▼                                 ▼
   CachedNetworkImage              Local Fallback Asset
   (Live HTTPS Load)          (assets/images/mockups/...)
         │                                 │
         │ (If HTTP 404 / HTML 200 error)  │ (If asset missing)
         └───────────────┬─────────────────┘
                         ▼
             Semantic Vector Icon (Tier 3)
```

---

## 11. KNOWN BACKEND INCONSISTENCIES SUMMARY

1. **INC-01:** `UserSerializer.id` is a `String` (`"142"`), while `customer_id` is an `int` (`142`). (Dart must parse using `parseInt` / fallback).
2. **INC-02:** Catalog filter query parameters are `category_id` (int) and `service_slug` (str). Calling `?category=...` ignores the filter.
3. **INC-03 & INC-04:** Legacy `/media/catalog/...` paths return 404 or HTML 200 due to SPA rewrite. Solved via multi-tier fallback.
4. **INC-05:** `/api/settings/service-zones/check/` requires HTTP `POST`, not `GET`.
5. **INC-06:** `POST /api/v1/payment/order/` returns amount in integer **Paise** (`49800`), not Rupees.
6. **INC-07:** `GET /api/booking/my-bookings/` returns `{success: true, data: [...]}` rather than a raw JSON list.
7. **INC-08:** Technician details and Start OTP are intentionally omitted until workforce partner accepts the booking.
