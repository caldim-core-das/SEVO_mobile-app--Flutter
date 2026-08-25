# CALSERVICES — WEB APPLICATION ↔ BACKEND API MAPPING

**Document Version:** 1.0  
**Purpose:** End-to-end tracing of how the React Web Application interacts with Django Backend APIs to drive user actions.  
**Reference for Mobile:** Flutter developers can use this mapping to replicate the exact business rules, parameter pass-throughs, and state transformations implemented in the reference web application.

---

## 1. AUTHENTICATION & LOGIN FLOW

### 1.1 Customer OTP Login Flow
```
1. USER ACTION: Enters phone number / email on Landing Page modal -> Clicks "Send OTP"
   │
   ▼
2. WEB COMPONENT: `frontend/src/ui/components/CustomerEntryFlowModal.jsx` (Step 1)
   │
   ▼
3. WEB API CLIENT: `api/authService.js` -> `apiRequestCustomerOTP(identifier, channel)`
   │
   ▼
4. BACKEND ENDPOINT: `POST /api/auth/customer/otp/request/`
   │
   ▼
5. BACKEND SERVICE: `accounts/services.py:request_otp()` -> Generates 6-digit OTP, stores HMAC hash, dispatches SMS.
   │
   ▼
6. USER ACTION: Enters 6-digit OTP code -> Clicks "Verify"
   │
   ▼
7. WEB COMPONENT: `CustomerEntryFlowModal.jsx` (Step 2)
   │
   ▼
8. WEB API CLIENT: `api/authService.js` -> `apiVerifyCustomerOTP(identifier, channel, otp_code)`
   │
   ▼
9. BACKEND ENDPOINT: `POST /api/auth/customer/otp/verify/`
   │
   ▼
10. BACKEND SERVICE: `accounts/services.py:verify_otp()`
    - Verifies HMAC hash & attempts.
    - Sets httpOnly cookies (`qt_access`, `qt_refresh`).
    - Returns JSON payload with `auth_token`, `refresh_token`, `customer_id`, and `user` object.
   │
   ▼
11. WEB STATE / STORAGE:
    - Stores `caltrack_access_token` in `localStorage`.
    - Updates React Auth context `useAuth()` state.
    - If `profile_complete === false` -> Advances modal to Step 3 (Profile Completion).
    - If `profile_complete === true` -> Closes modal and enables checkout.
```

---

## 2. FARM-FRESH VEGETABLES & GROCERIES (QUICK COMMERCE FLOW)

### 2.1 Catalog Browsing & Product Selection
```
1. USER ACTION: Clicks "Farm-Fresh Vegetables & Groceries" on Landing Page
   │
   ▼
2. WEB COMPONENT: `frontend/src/ui/pages/LandingPage.jsx`
   │
   ▼
3. WEB API CLIENT: `api/client.js` -> `apiRequest("/catalog/sub-services/?category_slug=vegetables_groceries")`
   │
   ▼
4. BACKEND VIEW: `service_requests/views.py:CatalogSubServiceListView`
   - Returns Service 50 (`Farm-Fresh Vegetable`, `slug: "vegetables"`).
   │
   ▼
5. WEB COMPONENT FETCH: `apiRequest("/catalog/services/?service_slug=vegetables&status=ACTIVE")`
   │
   ▼
6. BACKEND VIEW: `service_requests/views.py:CatalogServiceListView`
   - Queries `Package.objects.filter(service__slug="vegetables")`.
   - Returns 43 vegetable packages (Beetroot, Tomato, Onion, Potato, etc.) with price, duration ("8 MINS"), etc.
   │
   ▼
7. WEB UI RENDER: Displays vegetable cards in `VegGroceryModal.jsx` / `LandingPage.jsx`.
   - Image fallback helper `mapVegImage(name)` maps names to `/mockups/veg/<item>.jpg` when media is 404.
```

### 2.2 Adding to Cart & Quantity Management
```
1. USER ACTION: Clicks "ADD" on Beetroot -> Increments quantity to 2
   │
   ▼
2. WEB CLIENT STATE: `foodCart` / `modalCart` state object in React:
   ```json
   {
     "id": 228,
     "name": "Beetroot",
     "price": 45.00,
     "quantity": 2,
     "image": "/mockups/veg/beetroot.jpg"
   }
   ```
   *(Note: Cart is purely client-side in React state / localStorage until booking submission).*
   │
   ▼
3. USER ACTION: Clicks "Proceed to Checkout"
   │
   ▼
4. WEB ROUTING: Navigates to `/booking/checkout` (`routes.booking_checkout` / `BookingPage.jsx`)
   - Passes `location.state = { category: activeCategory, cart: finalCart }`.
```

---

## 3. NORMAL SERVICE BOOKING FLOW (E.G. AC / CLEANING / PEST CONTROL)

### 3.1 Package Selection & Customization
```
1. USER ACTION: Selects Category "Home Cleaning" -> Clicks "Full Home Deep Clean"
   │
   ▼
2. WEB COMPONENT: `FullHouseCleaningModal.jsx` / `SofaCleaningModal.jsx`
   │
   ▼
3. WEB API CLIENT: `apiRequest("/settings/catalog/public/packages/?service_slug=full-home-deep-clean")`
   │
   ▼
4. BACKEND VIEW: `settings_hub/views_catalog_v2.py:PublicPackageListView`
   - Returns Packages (e.g. "1 BHK", "2 BHK", "Villa") with nested `add_ons` ("Balcony Wash", "Chimney Scrub").
   │
   ▼
5. USER ACTION: Selects "2 BHK" + "Balcony Wash" Add-on -> Clicks "Book Now"
   │
   ▼
6. WEB CART PAYLOAD: Assembles unified cart item with base price + addon price.
```

---

## 4. SERVICE AREA GEOFENCING & ADDRESS SELECTION

```
1. USER ACTION: Selects or types delivery/service address (or detects via GPS)
   │
   ▼
2. WEB API CLIENT: `apiRequest("/settings/service-zones/check/", { method: "POST", json: { lat, lng, service_slug } })`
   │
   ▼
3. BACKEND ENGINE: `settings_hub/views_service_zones.py:ServiceZoneCheckView`
   - Validates coordinates against Polygon / Haversine boundaries of active company service zones.
   │
   ▼
4. WEB UI RESPONSE:
   - If `in_zone === true && service_allowed === true` -> Allows customer to proceed to date/time selection.
   - If `in_zone === false` -> Shows warning banner: "Selected location is outside our operational service zones."
```

---

## 5. BOOKING SUBMISSION & CHECKOUT

```
1. USER ACTION: Selects Date ("2026-08-25"), Time Slot ("10:00 AM - 01:00 PM"), Payment Method ("ONLINE") -> Clicks "Confirm Booking"
   │
   ▼
2. WEB API CLIENT: `api/bookingService.js:createBooking(payload)` -> `apiRequest("/booking/", { method: "POST", json: payload })`
   │
   ▼
3. BACKEND VIEW: `service_requests/views.py:BookingCreateView`
   - DRF Serializer: `ServiceRequestPublicCreateSerializer`
   - Server-side service zone tripwire check.
   - Creates `ServiceRequest` row with `request_id` (e.g. `SR-5021`).
   - Automatically links customer user row if authenticated.
   │
   ▼
4. BACKEND RESPONSE (201 Created):
   ```json
   {
     "success": true,
     "data": {
       "id": 5021,
       "request_id": "SR-5021",
       "status": "new_request",
       "payment_status": "pending",
       "total_amount": 498.00
     }
   }
   ```
```

---

## 6. PAYMENT INITIATION & VERIFICATION (RAZORPAY)

```
1. TRIGGER: If `payment_method === "ONLINE"`, web frontend immediately invokes payment initiation.
   │
   ▼
2. WEB API CLIENT: `api/services/paymentService.js` -> `apiRequest("/v1/payment/order/", { method: "POST", json: { booking_id: 5021 } })`
   │
   ▼
3. BACKEND VIEW: `service_requests/payment_views.py:PaymentOrderView`
   - Validates user ownership of `booking_id`.
   - Reads `total_amount` directly from database (`498.00`).
   - Multiplies by 100 to convert to integer Paise (`49800`).
   - Invokes Razorpay Order API -> Creates `PaymentTransaction` row.
   │
   ▼
4. BACKEND RESPONSE (200 OK):
   ```json
   {
     "success": true,
     "data": {
       "order_id": "order_Qz918kals810",
       "amount": 49800,
       "currency": "INR",
       "razorpay_key_id": "rzp_live_caldimservices"
     }
   }
   ```
   │
   ▼
5. WEB ACTION: Opens Razorpay Checkout JS modal (`Razorpay(options).open()`).
   │
   ▼
6. PAYMENT COMPLETION:
   - User completes payment in gateway.
   - Gateway POSTs signature to `POST /api/v1/payment/webhook/razorpay/`.
   - Webhook marks `payment_status = PAID` and `status = confirmed`.
   - Frontend routes user to My Bookings or Live Tracking page.
```

---

## 7. MY BOOKINGS & LIVE TRACKING

### 7.1 My Bookings View
```
1. USER ACTION: Clicks "My Bookings" in account dropdown / navbar
   │
   ▼
2. WEB API CLIENT: `api/authService.js:apiFetchCustomerBookings()` -> `apiRequest("/booking/my-bookings/")`
   │
   ▼
3. BACKEND VIEW: `service_requests/views.py:CustomerMyBookingsView`
   - Normalizes customer phone/email and auto-links unlinked historical bookings.
   - Serializes list using `ServiceRequestListSerializer`.
   - Computes dynamic `available_actions` (`can_cancel`, `can_reschedule`, `can_track`, `can_download_invoice`).
   - GATES technician profile & OTP (strictly hidden until partner accepts).
   │
   ▼
4. WEB COMPONENT: `BookingHistoryModal.jsx` / `ServiceRequestsPage.jsx` renders booking cards with action buttons.
```

### 7.2 Live Tracking Page
```
1. USER ACTION: Clicks "Track Partner" on active booking card
   │
   ▼
2. WEB ROUTING: Navigates to `/track/SR-5021?token=a1b2c3d4...` (`LiveTrackingPage.jsx`)
   │
   ▼
3. WEB WEBSOCKET CLIENT: `api/websocketService.js` opens connection:
   `wss://customer.caldimservices.online/ws/tracking/SR-5021/?token=a1b2c3d4...`
   │
   ▼
4. BACKEND CONSUMER: `service_requests/consumers.py:TrackingConsumer`
   - Validates `tracking_token` parameter.
   - Adds connection to channel groups `tracking_5021` and `tracking_SR-5021`.
   - Sends `initial_state` snapshot event immediately upon connect.
   │
   ▼
5. REAL-TIME TELEMETRY:
   - As technician moves, workforce/GPS pushes `technician_location_updated` events over WebSocket.
   - Web map animates vehicle marker and updates ETA / distance in real time.
   - Customer reveals 6-digit `start_otp` to technician upon partner arrival.
```
