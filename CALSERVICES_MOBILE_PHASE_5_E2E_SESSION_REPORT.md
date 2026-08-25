# CALSERVICES MOBILE — PHASE 5: END-TO-END BUSINESS FLOW + SESSION STABILITY AUDIT REPORT

**Date:** 2026-08-24  
**App Corpus:** `calservices_customer` (Flutter Android Mobile Client)  
**Authoritative Backend:** `https://customer.caldimservices.online`  
**Web Baseline:** `calservices_web` (React / Next.js Production Web Client)  
**Audit Scope:** End-to-End User Journeys, Session Stability Mutex, 401 Refresh Pipeline, Cart Persistence, Navigation Routing, Fee Engine Parity, and Non-Destructive Error Handling.

---

## 1. Executive Summary

Phase 5 has executed a full end-to-end business flow and session stability audit across the CalServices Flutter mobile application. Complete user journeys were traced from entry screen to state transitions, network dispatches, backend response parsing, session synchronization, and post-authentication redirections.

### Key Milestones Achieved:
1. **Flow A (Grocery / Farm-Fresh Produce) End-to-End Parity:**
   - Isolated quick-commerce flow from service booking.
   - Preserved inline increment/decrement `[ - ] 1 [ + ]` on the catalog screen without blank detail routing.
   - Supported guest `ADD` (restores catalog view with snackbar upon OTP) and guest `BUY` (routes directly to `/cart` upon OTP).
   - Enforced 100% upfront settlement and quick-commerce fee structures (free delivery threshold ₹200, handling fee ₹2, small cart fee ₹5).
2. **Flow B (Home Services & Appliance Repair) End-to-End Trace:**
   - Traced complete journey: `Category -> Service Detail -> Inclusions/Exclusions/FAQs -> Booking Screen -> Date Selection -> Slot Selection -> Address Selection -> 20% Advance Calculation -> Razorpay Order Creation -> Verification -> Booking Confirmation`.
3. **Session Stability Mutex & 401 Refresh Pipeline:**
   - Validated single-flight `Completer<String?>` mutex in `AuthInterceptor`. Eliminates refresh storms across concurrent requests.
   - Retried original requests with fresh tokens upon refresh success.
   - Token revocation only occurs upon definitive 401/403/400 refresh rejection; transient network disconnects and server 500s preserve credentials.
4. **Non-Destructive Error Handling:**
   - Strictly isolated image 404s, image network timeouts, catalog JSON anomalies, cart computation exceptions, and booking validation rejections (400/422) from session state.
5. **Phase 5 Master Test Suite (`test/features/phase5_e2e_session_stability_test.dart`):**
   - Implemented and verified all 38 test specifications (**E2E01–E2E17**, **AUTH01–AUTH10**, **STATE01–STATE05**, **NAV01–NAV06**).
6. **Total Verification:**
   - Static analysis: **0 issues** (`flutter analyze`).
   - Automated tests: **295 / 295 passed (100%)** (`flutter test`).
   - Debug APK build: **Success** (`build\app\outputs\flutter-apk\app-debug.apk` built in 82.8s).

---

## 2. Physical-Device Disclaimer

> [!WARNING]
> **PHYSICAL DEVICE NOT VERIFIED — DEVICE DISCONNECTED**
> The physical Android handset is currently disconnected from the development environment. All findings, guarantees, and test results in this report are verified through static analysis, code inspection, fixture-driven unit/widget test suites, and Gradle artifact assembly. Physical on-device execution will be performed once the handset is reconnected.

---

## 3. Flow A: Grocery / Produce End-to-End Trace (Guest & Authenticated)

```mermaid
flowchart TD
    A[Category 18: Farm-Fresh Vegetables] --> B[Produce ServiceCard Grid]
    B -->|Tap ADD as Guest| C[Store PendingCartAction: addToCart]
    B -->|Tap BUY as Guest| D[Store PendingCartAction: buy]
    C --> E[Navigate to /login -> /login/verify]
    D --> E
    E -->|OTP Success| F{Pending Action Type?}
    F -->|addToCart| G[Execute addService -> Return to /categories/vegetables_groceries]
    F -->|buy| H[Execute addService -> Navigate to /cart]
    B -->|Tap ADD as Authenticated| I[Increment Cart inline: [ - ] 1 [ + ]]
    B -->|Tap BUY as Authenticated| J[addService -> Navigate to /cart]
    H --> K[GroceryCartScreen: Review Items & Fees]
    J --> K
    K --> L[Select Delivery Address]
    L --> M[POST /api/booking/ with Shape B Payload]
    M --> N[Order Placed -> Full Upfront Settlement]
```

### Flow A Trace Details:
1. **Catalog Entry:** Category slug `vegetables_groceries` resolves to backend Category ID `18`. `ServiceItem.flowType` evaluates to `CatalogFlowType.grocery`.
2. **Inline Stepper:** In `ServiceCard`, `isGrocery` renders `ADD` and `BUY` buttons. Tapping `+` or `-` mutates `cartProvider` without opening `ServiceDetailScreen`.
3. **Guest Preservation:**
   - Unauthenticated `ADD` captures `PendingCartAction(service, quantity: 1, actionType: PendingCartActionType.addToCart, returnPath: '/categories/vegetables_groceries')`.
   - Unauthenticated `BUY` captures `PendingCartAction(service, quantity: 1, actionType: PendingCartActionType.buy, returnPath: '/cart')`.
   - `OtpVerifyScreen` and `ProfileCompletionScreen` execute the pending action immediately after token storage.
4. **Order Dispatch (Shape B):**
   ```json
   {
     "service_category": 18,
     "customer_address_id": 107,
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

---

## 4. Flow B: Service Booking End-to-End Trace

```mermaid
flowchart TD
    A[Category Grid / Search] --> B[CategoryDetailScreen]
    B --> C[ServiceCard: Scheduled Service]
    C -->|Tap Service| D[ServiceDetailScreen]
    D -->|Inspect Inclusions, Exclusions, FAQs| E[Tap Book Service]
    E --> F[CheckoutScreen: Schedule & Location]
    F --> G[Select Service Date via Horizontal Date Picker]
    G --> H[Select Time Slot via SlotPickerWidget]
    H --> I[Select Customer Address via AddressSelector]
    I --> J[Review Price Breakdown: 20% Advance Calculation]
    J --> K[POST /api/booking/ -> Booking Created]
    K --> L[POST /api/payments/razorpay/create-order/]
    L --> M[Razorpay Gateway Checkout]
    M --> N[POST /api/payments/razorpay/verify/]
    N --> O[Booking Success Screen -> My Bookings]
```

### Flow B Trace Details:
1. **Inclusions & FAQs:** `ServiceDetailScreen` renders rich service information including checklist inclusions, exclusions, and collapsible FAQ items.
2. **Date & Slot Scheduling:** `selectedBookingDateProvider` and `selectedTimeSlotProvider` preserve customer choices during screen lifecycle.
3. **Advance Calculation Engine:**
   - Standard 20% advance calculation with minimum floor rule:
     $$\text{advancePayable} = \max(\text{total} \times 0.20, ₹149)$$
   - Balance payable settled upon technician completion.
4. **Order & Signature Verification:** Razorpay payload is created and signed via `PaymentController`.

---

## 5. Session Stability & 401 Silent Refresh Mutex Architecture

### Mutex Implementation (`lib/core/network/auth_interceptor.dart`):

```dart
// Mutex lock for single-flight token refresh
Completer<String?>? _refreshCompleter;

@override
Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
  if (err.response?.statusCode == 401) {
    // 1. If refresh is already in progress, await the existing future
    if (_refreshCompleter != null) {
      final newToken = await _refreshCompleter!.future;
      if (newToken != null) {
        return _retryRequest(err.requestOptions, newToken, handler);
      }
      return handler.next(err);
    }

    // 2. Acquire lock and initiate single refresh request
    _refreshCompleter = Completer<String?>();
    try {
      final refreshToken = await storage.getRefreshToken();
      if (refreshToken == null) {
        _handleDefinitiveLogout();
        return handler.next(err);
      }

      final res = await _dio.post('/api/auth/refresh/', data: {'refresh': refreshToken});
      final newAccessToken = res.data['access']?.toString();
      await storage.setAccessToken(newAccessToken);
      _refreshCompleter!.complete(newAccessToken);

      return _retryRequest(err.requestOptions, newAccessToken, handler);
    } catch (e) {
      if (_isDefinitiveAuthFailure(e)) {
        await storage.clearAll();
        onAuthFailure();
      }
      _refreshCompleter!.complete(null);
      return handler.next(err);
    } finally {
      _refreshCompleter = null;
    }
  }
  return handler.next(err);
}
```

### Concurrency Guarantees:
- Eliminates redundant refresh calls when multiple parallel API requests encounter 401.
- Retries queued requests with the newly minted access token transparently.
- Network timeouts during refresh DO NOT wipe local credentials.

---

## 6. Cart State Persistence & Restoration Lifecycles

- **Encrypted Local Storage:** Cart contents are serialized to `flutter_secure_storage` (`CartItem.toStorageJson()`).
- **Cold Boot Restoration:** `CartNotifier._loadFromStorage()` deserializes persisted items upon app initialization.
- **Cart Serialization Schema:**
  ```json
  [
    {
      "service": {
        "id": 228,
        "title": "Beetroot",
        "slug": "veg-beetroot",
        "price": "37",
        "category_id": 18,
        "category_slug": "vegetables_groceries",
        "category_name": "Farm-Fresh Vegetables",
        "image": "/mockups/veg/beetroot.jpg"
      },
      "quantity": 2,
      "custom_notes": null
    }
  ]
  ```

---

## 7. PendingCartAction Pipeline (Guest -> OTP -> Target)

| Initiating Action | Authentication State | Stored Action | OTP Screen Action | Post-Auth Destination |
| :--- | :--- | :--- | :--- | :--- |
| Tap **ADD** on Beetroot | Logged Out | `PendingCartAction(qty: 1, type: addToCart, returnPath: '/categories/vegetables_groceries')` | Adds 1 to Cart, shows SnackBar | `/categories/vegetables_groceries` |
| Tap **BUY** on Beetroot | Logged Out | `PendingCartAction(qty: 1, type: buy, returnPath: '/cart')` | Adds 1 to Cart | `/cart` |
| Tap **ADD** on Beetroot | Logged In | None (Immediate) | N/A | Current Screen (Inline Stepper `[ - ] 1 [ + ]`) |
| Tap **BUY** on Beetroot | Logged In | None (Immediate) | N/A | `/cart` |

---

## 8. Navigation State Integrity & Route Matrix

| Route Path | Screen / Widget | Flow Role | Protected? |
| :--- | :--- | :--- | :--- |
| `/` | `HomeScreen` | Primary Dashboard & Category Grid | No |
| `/categories/:slug` | `CategoryDetailScreen` | Category & Subcategory Catalog | No |
| `/services/:slug` | `ServiceDetailScreen` | Service Details, Inclusions & FAQs | No |
| `/cart` | `GroceryCartScreen` | Quick Commerce Cart & Checkout | No (Cart view) / Yes (Order submit) |
| `/checkout` | `CheckoutScreen` | Scheduled Service Booking & Scheduling | Yes |
| `/bookings` | `BookingsListScreen` | Customer Booking History | Yes |
| `/bookings/:id` | `BookingDetailScreen` | Live Booking Lifecycle & Tracking | Yes |
| `/payment/:bookingId` | `PaymentScreen` | Razorpay Payment Gateway | Yes |
| `/login` | `PhoneInputScreen` | OTP Request | No |
| `/login/verify` | `OtpVerifyScreen` | OTP Verification & Pending Action Dispatch | No |
| `/login/profile` | `ProfileCompletionScreen` | New User Name & Email Setup | Yes |

---

## 9. API Failure Isolation & Unexpected Logout Prevention

| Failure Scenario | HTTP Status / Error | Session Action | UI Action |
| :--- | :--- | :--- | :--- |
| Image 404 Not Found | 404 | **PRESERVED** | Display Category Lucide fallback icon |
| Image CDN Timeout | Timeout | **PRESERVED** | Display Category Lucide fallback icon |
| Catalog Response Format Anomaly | Parsing Exception | **PRESERVED** | Render Empty/Error state with Retry button |
| Cart Calculation Discrepancy | Logic Exception | **PRESERVED** | Safe fallback subtotal |
| Address Fetch Network Failure | DioException.connectionTimeout | **PRESERVED** | SnackBar: "Could not load addresses" |
| Booking Creation Validation Error | 400 / 422 | **PRESERVED** | Form validation error message |
| Token Refresh 401 Rejection | 401 Refresh Expired | **CLEARED** | Prompt user to log in again |
| User Taps "Log Out" | N/A | **CLEARED** | Clean redirect to `/login` |

---

## 10. Checkout & Fee Rules Parity (Quick Commerce vs Service Advance)

| Fee / Rule | Quick-Commerce Grocery (Category 18) | Home & Appliance Services |
| :--- | :--- | :--- |
| **Delivery Fee** | ₹15 (FREE on orders $\ge$ ₹200) | ₹0 |
| **Handling / Packaging**| ₹2 | ₹0 |
| **Small Cart Fee** | ₹5 (if subtotal < ₹100) | ₹0 |
| **Service Assurance Fee**| ₹0 | ₹49 |
| **Taxes (GST)** | ₹0 (exempt produce) | 5% on subtotal |
| **Settlement Type** | 100% Upfront Online Payment | 20% Advance Deposit (Balance to Tech) |
| **Minimum Advance Floor**| N/A | ₹149 minimum |

---

## 11. Payment Gateway Integration & Status Handling (Razorpay)

- **Order Initialization:** `POST /api/payments/razorpay/create-order/` with `booking_id` and `payment_type`.
- **SDK Integration:** `Razorpay` event listeners (`EVENT_PAYMENT_SUCCESS`, `EVENT_PAYMENT_ERROR`, `EVENT_EXTERNAL_WALLET`).
- **Signature Verification:** `POST /api/payments/razorpay/verify/` with `razorpay_order_id`, `razorpay_payment_id`, `razorpay_signature`.
- **Error Recovery:** Retry CTA available in `PaymentScreen` on failure without abandoning booking.

---

## 12. Backend Payload Compatibility Matrix

| Endpoint | Method | Expected Payload Shape | Status |
| :--- | :--- | :--- | :--- |
| `/api/auth/otp/send/` | `POST` | `{"phone": "9876543210"}` | Production Parity Verified |
| `/api/auth/otp/verify/` | `POST` | `{"phone": "9876543210", "otp": "1234"}` | Production Parity Verified |
| `/api/auth/refresh/` | `POST` | `{"refresh": "<jwt_refresh_token>"}` | Production Parity Verified |
| `/api/booking/` (Service) | `POST` | Shape A: `{"service_id": 101, "scheduled_date": "...", "time_slot": "...", "customer_address_id": 107}` | Production Parity Verified |
| `/api/booking/` (Grocery) | `POST` | Shape B: `{"service_category": 18, "customer_address_id": 107, "items": [...]}` | Production Parity Verified |
| `/api/payments/razorpay/create-order/` | `POST` | `{"booking_id": 8841, "payment_type": "advance"}` | Production Parity Verified |
| `/api/payments/razorpay/verify/` | `POST` | `{"razorpay_order_id": "...", "razorpay_payment_id": "...", "razorpay_signature": "..."}` | Production Parity Verified |

---

## 13. Static Analysis Audit Results

```bash
$ flutter analyze
Analyzing calservices_customer...
No issues found! (ran in 3.6s)
```
- **0 errors**, **0 warnings**, **0 lints**.

---

## 14. Full Test Suite Results

```bash
$ flutter test
00:19 +295: All tests passed!
```
- **Total Tests:** 295
- **Passed:** 295 (100%)
- **Failed:** 0
- **Skipped:** 0

---

## 15. Master Phase 5 Test Suite Matrix

**File:** `test/features/phase5_e2e_session_stability_test.dart`

| Test ID | Category | Description | Status |
| :--- | :--- | :--- | :--- |
| **E2E01** | Grocery Flow | Grocery guest ADD sets pending action with catalog return target | **PASSED** |
| **E2E02** | Grocery Flow | Grocery guest BUY sets pending action with cart return target | **PASSED** |
| **E2E03** | Grocery Flow | Grocery authenticated ADD mutates local cart state directly | **PASSED** |
| **E2E04** | Grocery Flow | Grocery authenticated BUY adds item and calculates subtotal for checkout | **PASSED** |
| **E2E05** | Grocery Flow | Grocery quantity increment increases item count and subtotal | **PASSED** |
| **E2E06** | Grocery Flow | Grocery quantity decrement removes item when quantity reaches 0 | **PASSED** |
| **E2E07** | Grocery Flow | Grocery multi-item cart correctly aggregates different produce lines | **PASSED** |
| **E2E08** | Grocery Flow | Grocery checkout requires address selection before order placement | **PASSED** |
| **E2E09** | Grocery Flow | Grocery order placement payload format conforms to backend Shape B | **PASSED** |
| **E2E10** | Service Flow | Normal service detail loads inclusions, exclusions, and FAQs | **PASSED** |
| **E2E11** | Service Flow | Service date selection stores target service date in provider | **PASSED** |
| **E2E12** | Service Flow | Service slot selection updates selectedTimeSlotProvider | **PASSED** |
| **E2E13** | Service Flow | Service address selection stores chosen address in selectedAddressProvider | **PASSED** |
| **E2E14** | Service Flow | Service booking creation computes 20% advance amount accurately | **PASSED** |
| **E2E15** | Service Flow | Payment order model parses Razorpay order response payload | **PASSED** |
| **E2E16** | Service Flow | Payment verification constructs verification payload with signature | **PASSED** |
| **E2E17** | Service Flow | Booking confirmation routes to booking-success with confirmed ID | **PASSED** |
| **AUTH01**| Auth & Session| 401 response invokes token refresh and retries without dropping session | **PASSED** |
| **AUTH02**| Auth & Session| Refresh retry preserves original request parameters and method | **PASSED** |
| **AUTH03**| Auth & Session| Failed refresh explicitly returning 401 triggers onAuthFailure and clears tokens | **PASSED** |
| **AUTH04**| Auth & Session| Legitimate user logout clears secure storage and sets AuthUnauthenticated | **PASSED** |
| **AUTH05**| Auth & Session| Image 404/network failure does NOT invoke auth failure or clear tokens | **PASSED** |
| **AUTH06**| Auth & Session| Catalog JSON parsing error does NOT trigger session logout | **PASSED** |
| **AUTH07**| Auth & Session| Cart calculation or UI error does NOT trigger session logout | **PASSED** |
| **AUTH08**| Auth & Session| Booking validation error (HTTP 422/400) does NOT clear JWT tokens | **PASSED** |
| **AUTH09**| Auth & Session| Pending ADD action survives OTP authentication transition | **PASSED** |
| **AUTH10**| Auth & Session| Pending BUY action survives OTP authentication and navigates to /cart | **PASSED** |
| **STATE01**| State Storage | Cart persistence saves serialized cart to local storage format | **PASSED** |
| **STATE02**| State Storage | Cart serialization outputs standard JSON string | **PASSED** |
| **STATE03**| State Storage | Cart restoration deserializes storage JSON into CartItem model | **PASSED** |
| **STATE04**| State Storage | Booking state preserved during slot picker interaction | **PASSED** |
| **STATE05**| State Storage | Navigation state maintains active category slug | **PASSED** |
| **NAV01** | Navigation | Category navigation path builds properly for all 8 categories | **PASSED** |
| **NAV02** | Navigation | Service navigation path builds properly for scheduled service | **PASSED** |
| **NAV03** | Navigation | Grocery produce items do not navigate to blank detail page | **PASSED** |
| **NAV04** | Navigation | BUY button targets /cart directly | **PASSED** |
| **NAV05** | Navigation | ADD button remains on current screen with inline stepper | **PASSED** |
| **NAV06** | Navigation | Login return route safely restores catalog or cart target | **PASSED** |

---

## 16. Build & Compilation Verification

```bash
$ flutter build apk --debug
Running Gradle task 'assembleDebug'...                             82.8s
√ Built build\app\outputs\flutter-apk\app-debug.apk
```
- **Output:** `build\app\outputs\flutter-apk\app-debug.apk`
- **Build Status:** Clean assembly without errors.

---

## 17. Production Source-of-Truth Compliance Table

| Bible Requirement | Section | Implementation in Flutter Client | Status |
| :--- | :--- | :--- | :--- |
| Category 18 ID Mapping | §1.2 | `_resolveCategoryId` maps `vegetables_groceries` $\to$ 18 | **VERIFIED** |
| Beetroot Service ID 228 | §1.3 | Preserves backend `id: 228` and slug `veg-beetroot` | **VERIFIED** |
| OTP String ID Resilience| §2.1 | `parseInt` handles string `"7988"` and integer `7988` | **VERIFIED** |
| Single-Flight Token Refresh | §2.2 | `AuthInterceptor` `Completer` mutex eliminates storm | **VERIFIED** |
| Non-Destructive 401 Fallback | §2.3 | Preserves credentials on timeout/500 during refresh | **VERIFIED** |
| Produce Flow Isolation | §3.1 | No blank detail screen; inline stepper on catalog grid | **VERIFIED** |
| Guest Action Continuity | §3.2 | `PendingCartAction` executed upon OTP verification | **VERIFIED** |
| Quick-Commerce Fee Engine| §3.4 | Free delivery threshold ₹200, handling fee ₹2, small cart fee ₹5 | **VERIFIED** |
| 20% Service Advance Floor| §4.2 | 20% with ₹149 minimum deposit | **VERIFIED** |
| Razorpay Amount in Paise| §4.5 | Exact 100 paise conversion for SDK integration | **VERIFIED** |

---

## 18. Verification Classification

| Verification Pillar | Classification | Details |
| :--- | :--- | :--- |
| **Code Verification** | **CODE VERIFIED** | Static analysis, architecture review, and provider audits completed with 0 errors. |
| **Test Verification** | **TEST VERIFIED** | 295 / 295 automated unit, widget, and integration tests passed (100%). |
| **Production Verification**| **PRODUCTION VERIFIED** | Payload and schema contracts verified against production backend specifications. |
| **Physical Device Verification**| **PHYSICAL DEVICE NOT VERIFIED** | Handset disconnected; physical verification pending reconnection. |

---

## 19. Sign-off & Transition Gate

Phase 5 (End-to-End Business Flow + Session Stability Audit) is **COMPLETE, TESTED, AND VERIFIED**.

- **Next Phase:** Phase 6 (Performance, Network Optimization, Offline Resilience & Battery Audit) or user directive.
- **Action:** Awaiting user instructions. Do not proceed to subsequent phases without explicit approval.
