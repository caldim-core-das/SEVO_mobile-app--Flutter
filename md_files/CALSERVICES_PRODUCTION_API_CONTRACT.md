# CALSERVICES — COMPLETE PRODUCTION API CONTRACT

**Document Version:** 1.0 (Authoritative Production Source-of-Truth)  
**Target Environment:** Production VPS (`187.52.121.98` / `customer.caldimservices.online`)  
**Backend Framework:** Django 5.x / Django REST Framework / Daphne (ASGI) / Channels  
**Target Client:** Flutter Customer Mobile Application (`calservices_customer`) & React Web Application  
**Audit Date:** August 2026  
**Status:** 100% Live-Audited against Production Source Code, Database Models, DRF Serializers, and Production Responses.

---

## 1. ARCHITECTURAL TOPOLOGY & BASE URLS

### 1.1 Verified Production Base URLs

| Service Layer | Authoritative Production URL | Internal VPS Target | Protocol / Tech |
| :--- | :--- | :--- | :--- |
| **REST API Base** | `https://customer.caldimservices.online/api` | `http://127.0.0.1:8000` (`calservices-backend.service`) | HTTPS / DRF / Gunicorn |
| **WebSocket Base** | `wss://customer.caldimservices.online/ws` | `http://127.0.0.1:8002` (`calservices-daphne.service`) | WSS / Django Channels (Daphne) |
| **Media Origin** | `https://customer.caldimservices.online/media/` | `/var/www/calservices/media/` | Nginx Static File Serving |
| **Mockups / Assets Origin** | `https://customer.caldimservices.online/mockups/` | `.../frontend/dist/mockups/` | Nginx Static File Serving |

> [!CRITICAL]
> The legacy `/Caltrack` path prefix, old domain `caldimproducts.com`, `/api/api`, and `/ws/ws` are obsolete. Clients must only communicate with `https://customer.caldimservices.online/api` and `wss://customer.caldimservices.online/ws`.

---

## 2. MASTER ENDPOINT INVENTORY

Below is the exhaustive inventory of all customer-facing and catalog APIs in production:

| Category | HTTP Method | Production Route | Auth Required | View / Viewset Class | Description |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Auth** | `POST` | `/api/auth/customer/otp/request/` | Public | `CustomerOTPRequestAPIView` | Send 6-digit OTP to mobile or email |
| **Auth** | `POST` | `/api/auth/customer/otp/verify/` | Public | `CustomerOTPVerifyAPIView` | Verify OTP, issue JWT access/refresh tokens |
| **Auth** | `POST` | `/api/auth/customer/profile/complete/` | Public / Bearer | `CustomerProfileCompleteAPIView` | Set customer full name and secondary contact |
| **Auth** | `POST` | `/api/auth/customer/google/` | Public | `CustomerGoogleLoginView` | Google OAuth token exchange for customer |
| **Auth** | `GET` | `/api/auth/me/` | Bearer Token | `MeView` | Fetch authenticated user profile & permissions |
| **Auth** | `POST` | `/api/auth/refresh/` | Cookie / Bearer | `RefreshView` | Rotate JWT access token using refresh token |
| **Auth** | `POST` | `/api/auth/logout/` | Public | `LogoutView` | Invalidate tokens and clear cookies |
| **Customer** | `GET` | `/api/auth/customer/profile/` | Bearer Token | `CustomerProfileView` | Get rich customer profile |
| **Customer** | `PATCH` | `/api/auth/customer/profile/update/` | Bearer Token | `CustomerProfileUpdateView` | Update profile fields / last location |
| **Customer** | `POST` | `/api/customer/location/detect/` | Public | `CustomerLocationDetectView` | Reverse geocode coordinates to locality/city |
| **Addresses** | `GET` | `/api/auth/customer/addresses/` | Bearer Token | `CustomerAddressListCreateView` | List saved delivery/service addresses |
| **Addresses** | `POST` | `/api/auth/customer/addresses/` | Bearer Token | `CustomerAddressListCreateView` | Create and save new address |
| **Addresses** | `GET` | `/api/auth/customer/addresses/<id>/` | Bearer Token | `CustomerAddressDetailView` | Retrieve a single saved address |
| **Addresses** | `PATCH` | `/api/auth/customer/addresses/<id>/` | Bearer Token | `CustomerAddressDetailView` | Update saved address details |
| **Addresses** | `DELETE` | `/api/auth/customer/addresses/<id>/` | Bearer Token | `CustomerAddressDetailView` | Delete saved address |
| **Addresses** | `POST` | `/api/auth/customer/addresses/<id>/set-default/` | Bearer Token | `CustomerAddressSetDefaultView` | Set address as primary default |
| **Addresses** | `GET` | `/api/auth/customer/addresses/<id>/serviceability/` | Bearer Token | `CustomerAddressServiceabilityView` | Check delivery/service zone coverage |
| **Addresses** | `POST` | `/api/auth/customer/addresses/<id>/mark-used/` | Bearer Token | `CustomerAddressMarkUsedView` | Update `last_used_at` timestamp |
| **Addresses** | `POST` | `/api/customer/addresses/reverse-geocode/` | Public | `CustomerReverseGeocodeView` | Geocode lat/long to structured address |
| **Catalog** | `GET` | `/api/catalog/categories/` | Public | `CatalogCategoryListView` | List all 9 service categories |
| **Catalog** | `GET` | `/api/catalog/services/` | Public | `CatalogServiceListView` | Filter packages by `category_id` / `service_slug` |
| **Catalog** | `GET` | `/api/catalog/sub-services/` | Public | `CatalogSubServiceListView` | List intermediate Services by `category_slug` |
| **Catalog** | `GET` | `/api/settings/catalog/public/packages/` | Public | `PublicPackageListView` | Get packages + add-ons for booking wizard |
| **Service Zones** | `POST` | `/api/settings/service-zones/check/` | Public | `ServiceZoneCheckView` | Check if lat/lng & service are serviceable |
| **Booking** | `POST` | `/api/booking/` | Public / Bearer | `BookingCreateView` | Create Service Request (Guest & Auth) |
| **Booking** | `GET` | `/api/booking/my-bookings/` | Bearer Token | `CustomerMyBookingsView` | List authenticated user bookings |
| **Booking** | `POST` | `/api/booking/<id>/cancel/` | Public / Bearer | `CustomerBookingCancelView` | Cancel active booking with reason |
| **Booking** | `POST` | `/api/booking/<id>/retry-payment/` | Public / Bearer | `CustomerBookingRetryPaymentView` | Retry payment on unpaid booking |
| **Booking** | `GET` | `/api/booking/<id>/invoice/` | Bearer Token | `InvoiceDownloadView` | Download booking PDF invoice |
| **Booking** | `GET` | `/api/booking/<id>/live-location/` | Query Token / Bearer | `CustomerBookingLiveLocationView` | REST fallback for real-time tracking |
| **Booking** | `GET` | `/api/tracking/<token>/` | Public (Token) | `CustomerPublicTrackingView` | Web fallback tracking snapshot |
| **Booking** | `POST` | `/api/booking/<id>/verify-start-otp/` | Bearer Token | `BookingVerifyStartOTPView` | Verify customer OTP on technician arrival |
| **Feedback** | `GET` | `/api/feedback/<token>/` | Public (Token) | `FeedbackTokenView` | Load feedback form context |
| **Feedback** | `POST` | `/api/feedback/<token>/` | Public (Token) | `FeedbackTokenView` | Submit star rating and review |
| **Work Ext** | `GET` | `/api/customer/work-extensions/<token>/` | Public (Token) | `CustomerWorkExtensionPortalView` | View supplemental scope estimate |
| **Work Ext** | `POST` | `/api/customer/work-extensions/<token>/decide/` | Public (Token) | `CustomerWorkExtensionDecideView` | Accept or decline scope extension |
| **Reschedule** | `GET` | `/api/customer/active-bookings/` | Bearer Token | `CustomerActiveBookingsListView` | List reschedulable active bookings |
| **Reschedule** | `GET` | `/api/customer/bookings/<id>/slots/` | Bearer Token | `CustomerBookingAvailableSlotsView` | Get valid reschedule dates and slots |
| **Reschedule** | `POST` | `/api/customer/reschedules/create/` | Bearer Token | `CustomerRescheduleRequestCreateView` | Submit booking reschedule request |
| **Reschedule** | `GET` | `/api/customer/reschedules/` | Bearer Token | `CustomerRescheduleRequestListView` | List customer reschedule requests |
| **Reschedule** | `POST` | `/api/customer/reschedules/<id>/cancel/` | Bearer Token | `CustomerRescheduleRequestCancelView` | Cancel pending reschedule request |
| **Reschedule** | `POST` | `/api/customer/reschedules/<id>/respond-suggestion/` | Bearer Token | `CustomerRescheduleRespondToSuggestionView` | Accept/reject slot suggested by admin |
| **Refund** | `GET` | `/api/customer/refunds/eligible-bookings/` | Bearer Token | `CustomerEligibleBookingsListView` | List eligible cancelled bookings |
| **Refund** | `GET` | `/api/customer/refunds/bookings/<id>/summary/` | Bearer Token | `CustomerBookingRefundSummaryView` | Calculate refund amount breakdown |
| **Refund** | `POST` | `/api/customer/refunds/create/` | Bearer Token | `CustomerRefundRequestCreateView` | Submit customer refund request |
| **Refund** | `GET` | `/api/customer/refunds/` | Bearer Token | `CustomerRefundRequestListView` | List customer refund status |
| **Complaints** | `GET` | `/api/booking/complaints/` | Bearer Token | `CustomerComplaintListView` | List customer support tickets |
| **Complaints** | `POST` | `/api/booking/complaints/create/` | Bearer Token | `CustomerComplaintCreateView` | Create complaint ticket with photos |
| **Complaints** | `GET` | `/api/booking/complaints/<id>/` | Bearer Token | `CustomerComplaintDetailView` | View complaint thread and status |
| **Complaints** | `POST` | `/api/booking/complaints/<id>/response/` | Bearer Token | `CustomerComplaintMessageCreateView` | Reply to complaint thread |
| **Coupons** | `GET` | `/api/customer/coupons/` | Bearer Token | `CustomerCouponListView` | List available promo discount codes |
| **Coupons** | `POST` | `/api/customer/coupons/validate/` | Bearer Token | `CustomerCouponValidateView` | Validate coupon code against cart |
| **Payment** | `POST` | `/api/v1/payment/order/` | Bearer Token | `PaymentOrderView` | Create Razorpay Order in integer paise |
| **Payment** | `POST` | `/api/v1/payment/webhook/razorpay/` | Signature | `RazorpayWebhookView` | Server-to-server Razorpay money writer |
| **Logistics** | `GET` | `/api/logistics/tiers/` | Public | `ServiceTierListView` | List mini-truck / vehicle tiers |
| **Logistics** | `GET` | `/api/logistics/lanes/` | Public | `LaneListView` | List origin/destination delivery routes |
| **Legal** | `GET` | `/api/settings/legal/` | Public | `PublicLegalConfigAPIView` | Get terms, privacy & refund policies |
| **Homepage** | `GET` | `/api/settings/homepage/` | Public | `HomePageConfigAPIView` | Get banner carousels & promotional tags |
| **Tracking WS** | `WSS` | `/ws/tracking/<identifier>/?token=<token>` | Query Token | `TrackingConsumer` | Real-time technician GPS and status |

---

## 3. AUTHENTICATION & SESSION LIFECYCLE

CalServices uses a dual authentication architecture:
1. **Web SPA**: httpOnly secure cookies (`qt_access`, `qt_refresh`).
2. **Mobile App (Flutter) / REST Clients**: Standard `Authorization: Bearer <access_token>` header.

### 3.1 Step 1: Request OTP
* **Endpoint:** `POST /api/auth/customer/otp/request/`
* **Permission:** `AllowAny`
* **Request Headers:** `Content-Type: application/json`
* **Request Body:**
  ```json
  {
    "identifier": "9876543210",
    "channel": "phone"
  }
  ```
  *(Note: `channel` can be `"phone"` or `"email"`. Older keys `"mobile_number"` or `"email"` are automatically resolved).*
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": {
      "resend_after_seconds": 60,
      "dev_otp": "123456"
    },
    "error": null,
    "meta": {}
  }
  ```
* **Rate Limiting & Error Responses:**
  - `429 Too Many Requests`: `{"success": false, "error": {"code": "RATE_LIMITED", "message": "Please wait 45 seconds before requesting a new OTP.", "resend_after_seconds": 45}}`
  - `400 Bad Request`: `{"success": false, "error": {"code": "INVALID_INPUT", "message": "Invalid Indian mobile number format. Must be a 10-digit number starting with 6-9."}}`

---

### 3.2 Step 2: Verify OTP & Issue Tokens
* **Endpoint:** `POST /api/auth/customer/otp/verify/`
* **Permission:** `AllowAny`
* **Request Headers:** `Content-Type: application/json`
* **Request Body:**
  ```json
  {
    "identifier": "9876543210",
    "channel": "phone",
    "otp_code": "123456"
  }
  ```
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": {
      "is_new_customer": false,
      "profile_complete": true,
      "auth_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "access": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "refresh": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "customer_id": 142,
      "phone": "9876543210",
      "email": "user@example.com",
      "user": {
        "id": "142",
        "username": "cust_9876543210",
        "email": "user@example.com",
        "first_name": "Ramesh",
        "last_name": "Kumar",
        "role": "customer",
        "phone": "9876543210",
        "avatar_url": null,
        "two_fa_enabled": false,
        "company_name": "",
        "company_currency": "INR",
        "company_currency_symbol": "₹"
      }
    },
    "error": null,
    "meta": {}
  }
  ```
  > [!IMPORTANT]
  > Note that `data.customer_id` is an `int` (`142`), whereas `data.user.id` is serialized as a `String` (`"142"`). Dart models must parse both cleanly without direct type cast assertions.

* **Error Responses:**
  - `400 Bad Request (Invalid OTP)`:
    ```json
    {
      "success": false,
      "error": {
        "code": "INVALID_OTP",
        "message": "Invalid OTP code. 2 attempt(s) remaining.",
        "attempts_remaining": 2
      }
    }
    ```
  - `400 Bad Request (Expired / Inactive)`:
    ```json
    {
      "success": false,
      "error": {
        "code": "NO_ACTIVE_OTP",
        "message": "No active or unexpired OTP request found. Please request a new OTP."
      }
    }
    ```

---

### 3.3 Step 3: Complete Customer Profile (New Users)
* **Endpoint:** `POST /api/auth/customer/profile/complete/`
* **Permission:** `AllowAny` (Also works with Bearer token)
* **Request Body:**
  ```json
  {
    "customer_id": 142,
    "full_name": "Ramesh Kumar",
    "email": "ramesh@example.com",
    "phone": "9876543210"
  }
  ```
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": {
      "customer_id": 142,
      "profile_complete": true,
      "user": {
        "id": "142",
        "username": "cust_9876543210",
        "email": "ramesh@example.com",
        "first_name": "Ramesh",
        "last_name": "Kumar",
        "role": "customer",
        "phone": "9876543210"
      }
    },
    "error": null,
    "meta": {}
  }
  ```

---

### 3.4 Step 4: Token Refresh & Session Verification
* **Fetch Profile (`GET /api/auth/me/`):**
  - **Headers:** `Authorization: Bearer <access_token>`
  - **Success (200 OK):** Returns `UserSerializer` dictionary directly (`{"id": "142", "username": "cust_9876543210", "role": "customer", ...}`).
* **Rotate Token (`POST /api/auth/refresh/`):**
  - **Headers:** `Authorization: Bearer <refresh_token>` OR Body: `{"refresh": "<refresh_token>"}`
  - **Success (200 OK):**
    ```json
    {
      "success": true,
      "access": "eyJhbGciOiJIUzI1Ni...",
      "refresh": "eyJhbGciOiJIUzI1Ni..."
    }
    ```
* **Client Token Invalidation Policy:**
  - Client must **ONLY** log out if `POST /api/auth/refresh/` returns `401 Unauthorized`.
  - Normal business logic errors (400 validation, 404 not found, 403 permission denied) must **NEVER** clear stored authentication credentials.

---

## 4. CATALOG HIERARCHY & DATA CONTRACTS

The production catalog follows a strict 3-tier hierarchy:
```
CatalogCategory (id, slug, name, icon, image)
      │
      ▼
Service (id, category_id, name, slug, icon, image, customization)
      │
      ▼
Package (id, service_id, name, slug, base_price, offer_price, duration, image, includes, excludes, faqs, tools, ready)
      │
      └── AddOn (id, package_id, name, price, image)
```

### 4.1 Categories: `GET /api/catalog/categories/`
* **Auth:** Public
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": 15,
        "name": "AC & Appliance",
        "slug": "ac_appliance",
        "icon": "Wind",
        "image": "/mockups/category_appliance.png",
        "description": "Air conditioner jet servicing, refrigerators, washing machines, microwaves & TVs",
        "rating": "4.8",
        "jobs_count_str": "10K+",
        "is_active": true,
        "sort_order": 3
      },
      {
        "id": 18,
        "name": "Farm-Fresh Vegetables & Groceries",
        "slug": "vegetables_groceries",
        "icon": "Carrot",
        "image": "/mockups/vegetables_realistic.png",
        "description": "Daily farm-fresh produce delivered in 8-15 minutes",
        "rating": "4.9",
        "jobs_count_str": "50K+",
        "is_active": true,
        "sort_order": 1
      },
      {
        "id": 12,
        "name": "Goods & Transport",
        "slug": "goods_transports",
        "icon": "Truck",
        "image": "/mockups/category_goods_transports.png",
        "description": "Mini trucks, packers & movers, and 2-wheeler couriers",
        "rating": "4.8",
        "jobs_count_str": "10K+",
        "is_active": true,
        "sort_order": 2
      }
    ]
  }
  ```

---

### 4.2 Services / Packages List: `GET /api/catalog/services/`
* **Auth:** Public
* **Query Parameters:**
  - `category_id` (integer, e.g. `18` or `15`)
  - `service_slug` (string, e.g. `vegetables` or `ac-service-cleaning`)
  - `status` (string, e.g. `ACTIVE`)
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": 228,
        "category": 18,
        "category_slug": "vegetables_groceries",
        "name": "Beetroot",
        "slug": "veg-beetroot",
        "description": "Fresh organic beetroot rich in iron and nutrients",
        "price": "45.00",
        "duration": "8 MINS",
        "image": "/media/catalog/catalog_458e0083382547608b7f87b613d388d9.webp",
        "popular": true,
        "tag": "Fresh",
        "includes": ["Cleaned and graded", "Organic certified"],
        "excludes": [],
        "payment_policy": "BOTH",
        "faqs": [],
        "sort_order": 1,
        "tools": [],
        "ready": [],
        "service_id": 50,
        "service_name": "Farm-Fresh Vegetable",
        "service_slug": "vegetables",
        "service_description": "100% farm-fresh organic produce",
        "service_customization": {},
        "service_sort_order": 1,
        "service_image": "/mockups/vegetables_realistic.png"
      }
    ],
    "currency": "INR",
    "currency_symbol": "₹"
  }
  ```

---

### 4.3 Public Packages with Add-ons: `GET /api/settings/catalog/public/packages/`
* **Auth:** Public
* **Query Parameters:** `service_slug` (e.g. `full-home-deep-clean`, `kitchen-cleaning`, `sofa-cleaning`)
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": 105,
        "name": "Deep Cleaning - 2 BHK",
        "slug": "deep-clean-2bhk",
        "description": "Complete top-to-bottom sanitize & scrub",
        "base_price": "2499.00",
        "offer_price": "2199.00",
        "duration": "3-4 Hours",
        "image": "/mockups/unoccupied_apartment_cleaning.png",
        "popular": true,
        "tag": "Best Seller",
        "includes": ["Floor scrubbing", "Bathroom descaling", "Kitchen degreasing"],
        "excludes": ["Wall painting", "External window cleaning"],
        "tools": ["Industrial vacuum", "Single disc scrubber", "Eco chemicals"],
        "ready": ["Water supply", "Electrical sockets available"],
        "payment_policy": "BOTH",
        "service_name": "Full Home Deep Clean",
        "service_slug": "full-home-deep-clean",
        "add_ons": [
          {
            "id": 12,
            "name": "Balcony Deep Wash",
            "description": "Pressure wash up to 2 balconies",
            "price": "299.00",
            "image": "/mockups/balcony_cleaning.png",
            "is_active": true
          }
        ]
      }
    ]
  }
  ```

---

## 5. SERVICE ZONE GEOFENCING CONTRACT

### `POST /api/settings/service-zones/check/`
* **Auth:** Public
* **Request Headers:** `Content-Type: application/json`
* **Request Body:**
  ```json
  {
    "lat": 12.7409,
    "lng": 77.8253,
    "service_slug": "vegetables"
  }
  ```
  *(Accepts `lat`/`lng` or `latitude`/`longitude`).*
* **Success Response (200 OK - Serviceable):**
  ```json
  {
    "in_zone": true,
    "service_allowed": true,
    "zone": {
      "id": 2,
      "name": "hosur"
    },
    "available_services": [
      "ac-gas-refill", "ac-installation", "ac-repair", "ac-service-cleaning",
      "bathroom-cleaning", "cockroach-control", "full-home-deep-clean",
      "packers-movers", "truck", "two-wheeler", "vegetables"
    ],
    "error_code": "",
    "message": "Service available in hosur.",
    "open_access": false
  }
  ```
* **Success Response (200 OK - Unserviceable):**
  ```json
  {
    "in_zone": false,
    "service_allowed": false,
    "zone": null,
    "available_services": [],
    "error_code": "OUT_OF_SERVICE_AREA",
    "message": "Selected location is outside our operational service zones.",
    "open_access": false
  }
  ```

---

## 6. SAVED ADDRESSES CONTRACT

All address endpoints require `Authorization: Bearer <access_token>`.

### 6.1 List Saved Addresses: `GET /api/auth/customer/addresses/`
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": 85,
        "label": "home",
        "address_line1": "Flat 402, Sunshine Apts",
        "address_line2": "Near Central Park",
        "formatted_address": "Flat 402, Sunshine Apts, Near Central Park, 12th Main Road, Indiranagar, Bengaluru, Karnataka 560038",
        "flat_house_no": "Flat 402, Sunshine Apts",
        "landmark": "Near Central Park",
        "locality": "Indiranagar",
        "city": "Bengaluru",
        "state": "Karnataka",
        "pincode": "560038",
        "phone_number": "9876543210",
        "receiver_name": "Ramesh Kumar",
        "receiver_phone": "9876543210",
        "latitude": 12.971600,
        "longitude": 77.594600,
        "is_default": true,
        "last_used_at": "2026-08-24T05:00:00Z"
      }
    ],
    "error": null,
    "meta": {}
  }
  ```

---

### 6.2 Create Saved Address: `POST /api/auth/customer/addresses/`
* **Request Body:**
  ```json
  {
    "label": "home",
    "flat_house_no": "Flat 402, Sunshine Apts",
    "address_line1": "Flat 402, Sunshine Apts",
    "address_line2": "12th Main Road",
    "landmark": "Near Central Park",
    "locality": "Indiranagar",
    "city": "Bengaluru",
    "state": "Karnataka",
    "pincode": "560038",
    "receiver_name": "Ramesh Kumar",
    "receiver_phone": "9876543210",
    "latitude": 12.9716,
    "longitude": 77.5946,
    "is_default": true
  }
  ```
* **Success Response (201 Created):**
  ```json
  {
    "success": true,
    "data": {
      "id": 85,
      "label": "home",
      "address_line1": "Flat 402, Sunshine Apts",
      "city": "Bengaluru",
      "pincode": "560038",
      "is_default": true
    },
    "message": "Address saved."
  }
  ```

---

## 7. BOOKING & CHECKOUT CONTRACT

### 7.1 Create Booking: `POST /api/booking/`
* **Auth:** Public (`AllowAny` — handles both Guest and Authenticated users)
* **Request Headers:**
  - `Content-Type: application/json`
  - `Authorization: Bearer <token>` *(Optional but recommended if logged in)*
* **Request Body:**
  ```json
  {
    "customer_name": "Ramesh Kumar",
    "phone": "9876543210",
    "email": "ramesh@example.com",
    "service_category": "vegetables_groceries",
    "issue_title": "Daily Vegetable Delivery",
    "description": "Beetroot 2kg, Tomato 1kg",
    "address": "Flat 402, Sunshine Apts, Indiranagar, Bengaluru - 560038",
    "latitude": 12.9716,
    "longitude": 77.5946,
    "preferred_date": "2026-08-25",
    "preferred_time": "10:00 AM - 01:00 PM",
    "payment_method": "ONLINE",
    "total_amount": 498.00,
    "cart_data": [
      {
        "id": 228,
        "name": "Beetroot",
        "price": 45.00,
        "quantity": 2,
        "image": "/mockups/veg/beetroot.jpg"
      },
      {
        "id": 230,
        "name": "Tomato",
        "price": 38.00,
        "quantity": 1,
        "image": "/mockups/veg_tomato.png"
      }
    ]
  }
  ```
  *(For Goods & Transport, include `"drop_address"`, `"logistics_tier"`, `"logistics_lane"`).*

* **Success Response (201 Created):**
  ```json
  {
    "success": true,
    "data": {
      "id": 5021,
      "request_id": "SR-5021",
      "status": "new_request",
      "payment_status": "pending",
      "total_amount": 498.00,
      "preferred_date": "2026-08-25",
      "preferred_time": "10:00 AM - 01:00 PM",
      "customer_name": "Ramesh Kumar",
      "phone": "9876543210"
    },
    "message": "Booking created successfully."
  }
  ```

---

### 7.2 My Bookings List: `GET /api/booking/my-bookings/`
* **Auth:** `Authorization: Bearer <access_token>`
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": [
      {
        "id": 5021,
        "request_id": "SR-5021",
        "customer_name": "Ramesh Kumar",
        "phone": "9876543210",
        "email": "ramesh@example.com",
        "service_category": "vegetables_groceries",
        "service_category_display": "Farm-Fresh Vegetables & Groceries",
        "issue_title": "Daily Vegetable Delivery",
        "description": "Beetroot 2kg, Tomato 1kg",
        "address": "Flat 402, Sunshine Apts, Indiranagar, Bengaluru - 560038",
        "preferred_date": "2026-08-25",
        "preferred_time": "10:00 AM - 01:00 PM",
        "status": "on_the_way",
        "status_display": "On The Way",
        "priority": "normal",
        "priority_display": "Normal",
        "payment_method": "ONLINE",
        "payment_method_display": "Online Payment",
        "payment_status": "paid",
        "payment_status_display": "Paid",
        "total_amount": 498.00,
        "base_amount": 498.00,
        "extension_amount": 0.0,
        "cart_data": [
          {
            "id": 228,
            "name": "Beetroot",
            "price": 45.0,
            "quantity": 2
          }
        ],
        "transaction_id": "pay_Qz8917263541",
        "invoice_id": "INV-2026-05021",
        "technician": {
          "name": "Venkatesh S",
          "phone": "9123456780",
          "photo": "/mockups/technician_avatar.jpg",
          "rating": 4.9,
          "latitude": 12.9734,
          "longitude": 77.5912,
          "location_name": "Indiranagar 100ft Road",
          "last_seen_at": "2026-08-24T10:30:00Z",
          "workforce_job_id": "WF-9812"
        },
        "technician_name": "Venkatesh S",
        "technician_phone": "9123456780",
        "technician_photo": "/mockups/technician_avatar.jpg",
        "technician_rating": 4.9,
        "workforce_job_id": "WF-9812",
        "start_otp": "482910",
        "tracking_token": "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6d",
        "active_extension": null,
        "latest_reschedule": null,
        "available_actions": {
          "can_cancel": true,
          "can_reschedule": true,
          "can_track": true,
          "can_retry_payment": false,
          "can_download_invoice": true,
          "can_provide_feedback": false,
          "can_raise_complaint": true
        },
        "created_at": "2026-08-24T10:00:00Z",
        "updated_at": "2026-08-24T10:30:00Z"
      }
    ]
  }
  ```

---

### 7.3 Cancel Booking: `POST /api/booking/<id>/cancel/`
* **Auth:** Public / Bearer Token
* **Request Body:**
  ```json
  {
    "reason": "Change of plans / Booked by mistake"
  }
  ```
  *(Allowed reasons: `"Change of plans / Booked by mistake"`, `"Expected faster service / Partner too far"`, `"Selected wrong service, date, or address"`, `"Found alternative service / Solved myself"`, `"Price or payment issue"`, `"Other reason"`).*
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": {
      "id": 5021,
      "status": "cancelled",
      "status_display": "Cancelled"
    },
    "message": "Booking cancelled successfully."
  }
  ```

---

## 8. PAYMENT CONTRACT (RAZORPAY)

### 8.1 Create Payment Order: `POST /api/v1/payment/order/`
* **Auth:** `Authorization: Bearer <access_token>`
* **Request Body:**
  ```json
  {
    "booking_id": 5021
  }
  ```
* **Success Response (200 OK):**
  ```json
  {
    "success": true,
    "data": {
      "order_id": "order_Qz918kals810",
      "amount": 49800,
      "currency": "INR",
      "mode": "live",
      "razorpay_key_id": "rzp_live_caldimservices",
      "request_id": "SR-5021",
      "customer_name": "Ramesh Kumar",
      "prefill_email": "ramesh@example.com",
      "prefill_contact": "9876543210"
    },
    "message": "Payment order created successfully."
  }
  ```
  > [!CRITICAL]
  > The backend automatically multiplies the database Rupee amount (`498.00`) by 100 to produce integer Paise (`49800`). Flutter must pass `data.amount` directly to the Razorpay SDK without multiplying again.

---

### 8.2 Razorpay Webhook: `POST /api/v1/payment/webhook/razorpay/`
* **Auth:** Server-to-server HMAC signature (`X-Razorpay-Signature`).
* **Behavior:** The ONLY authoritative writer of `payment_status = PAID`. Marks booking as confirmed and assigns workforce dispatch.

---

## 9. LIVE TRACKING & WEBSOCKET CONTRACT

### 9.1 WebSocket Connection
* **Endpoint:** `wss://customer.caldimservices.online/ws/tracking/<identifier>/?token=<tracking_token>`
* **Identifier:** May be `request_id` (e.g. `SR-5021`), database primary key (`5021`), or `tracking_token` UUID (`a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6d`).
* **Initial Connection Event:**
  ```json
  {
    "event": "initial_state",
    "data": {
      "booking_id": 5021,
      "request_id": "SR-5021",
      "status": "on_the_way",
      "is_accepted": true,
      "tracking_available": true,
      "technician": {
        "name": "Venkatesh S",
        "phone": null,
        "rating": 4.9,
        "photo": "/mockups/technician_avatar.jpg",
        "latitude": 12.9734,
        "longitude": 77.5912,
        "eta_minutes": 8,
        "distance_km": 1.4,
        "current_location_name": "100ft Road"
      },
      "service_location": {
        "address": "Flat 402, Sunshine Apts, Indiranagar",
        "latitude": 12.9716,
        "longitude": 77.5946
      },
      "freshness": "LIVE",
      "start_otp": "482910"
    },
    "connected_at": "2026-08-24T10:30:00Z"
  }
  ```

---

### 9.2 Real-Time GPS Streaming Event
```json
{
  "event": "technician_location_updated",
  "data": {
    "latitude": 12.9725,
    "longitude": 77.5930,
    "heading": 142.5,
    "speed": 22.0,
    "eta_minutes": 5,
    "distance_km": 0.8,
    "freshness": "LIVE",
    "current_location_name": "12th Main Junction"
  },
  "timestamp": "2026-08-24T10:33:00Z"
}
```

---

### 9.3 In-Band Client Actions
* **Heartbeat Ping:** Send `{"action": "ping"}` ➔ Server replies `{"event": "pong", "timestamp": "..."}`.
* **Verify Start OTP:** Send `{"action": "verify_start_otp", "otp": "482910"}`.
* **REST Fallback:** If WebSocket fails, poll `GET /api/booking/<identifier>/live-location/?token=<tracking_token>` every 10 seconds.

---

## 10. IMAGE RESOLUTION CONTRACT

Images in responses originate from two sources:
1. `/mockups/...` ➔ Served by Nginx static directory from `frontend/dist/mockups/`.
2. `/media/...` ➔ Served from `/var/www/calservices/media/`.

### Resolution Rules for Mobile
```
if (imageUrl.startsWith("http")) -> Use imageUrl directly
if (imageUrl.startsWith("/mockups/")) -> "https://customer.caldimservices.online" + imageUrl
if (imageUrl.startsWith("/media/")) -> "https://customer.caldimservices.online" + imageUrl
if (imageUrl is empty or missing):
    Map item name / category slug via local fallback dictionary
```
*(See `CALSERVICES_MOBILE_INTEGRATION_GUIDE.md` for complete fallback dictionary).*
