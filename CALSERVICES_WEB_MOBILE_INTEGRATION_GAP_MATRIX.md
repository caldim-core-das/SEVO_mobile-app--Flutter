# CALSERVICES — WEB ↔ MOBILE INTEGRATION GAP MATRIX

**Document Version:** 1.0 (Forensic Gap Audit)  
**Scope:** Direct feature-by-feature comparison between Web Reference Implementation, Backend API Contract, and Flutter Mobile Implementation.

---

## MASTER GAP MATRIX

| Feature | Web Reference Implementation | Backend API Contract | Flutter Current Implementation | Exact Discrepancy & Root Cause | Severity | Evidence | Recommended Phase |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Catalog Category ID Mapping** | Passes `category_id` (e.g. 18, 15, 17, 13) or `service_slug` directly based on selected item. | `GET /api/catalog/services/?category_id=<int>` strictly filters packages by category PK. | `catalog_repository.dart:146-155` has a hardcoded static lookup `_resolveCategoryId` with mismatched IDs: Mason=11 (actual 17), Pest=16 (actual 14), Cleaning=19 (actual 13), Electrician=14 (actual 16), Paint=17 (actual 19). | When user navigates by slug without explicit ID, wrong ID is queried, returning 0 items or items from a completely different category. | **CRITICAL** | `catalog_repository.dart:146-155` vs `CALSERVICES_PRODUCTION_API_CONTRACT.md:280-320` | **PHASE 1 (Catalog)** |
| **Guest Cart Addition (ADD)** | `LandingPage.jsx:5300-5500` allows guest users to click "ADD", incrementing `foodCart` state and rendering inline stepper without login. | Cart is client-side in React state / localStorage; backend does not require auth for cart operations. | `service_card.dart:37-49` checks `isUserAuthenticatedProvider` and forces `context.push('/login')` for guests. | Guest users tapping ADD or BUY are forcibly kicked to the login screen, giving the impression of an unexpected logout or inability to add items. | **HIGH** | `service_card.dart:37-49` vs `LandingPage.jsx:5420-5450` | **PHASE 1 (Cart / Auth)** |
| **Payment Order Initiation** | `paymentService.js` / `BookingPage.jsx` calls `POST /api/v1/payment/order/` passing `{ "booking_id": id }`. | Backend DRF route `PaymentOrderView` at `/api/v1/payment/order/` returns `{ order_id, amount: Paise, razorpay_key_id }`. | `payment_repository.dart:24` sends `POST /payment/initiate/` with `amount` & `payment_type`. | `/payment/initiate/` does not exist in production DRF routes and returns HTTP 404. | **HIGH** | `payment_repository.dart:24` vs `service_requests/payment_views.py` | **PHASE 1 (Payment)** |
| **My Bookings Envelope Extraction** | `apiFetchCustomerBookings()` in `authService.js` calls `/booking/my-bookings/` and components unpack `res.data`. | `GET /api/booking/my-bookings/` returns `{ "success": true, "data": [ ... ] }`. | `booking_repository.dart:102-132` safely unwraps `body['data']` and handles both List and Map responses. | Historical Flutter code performed `response.data as List<dynamic>`, throwing `type '_Map<String, dynamic>' is not a subtype of type 'List<dynamic>?'`. Now guarded. | **LOW (Resolved)** | `booking_repository.dart:102-132` vs `CustomerMyBookingsView` | **MAINTAINED** |
| **User ID Type Parsing (INC-01)** | JavaScript loose equality handles string `"142"` vs integer `142` seamlessly. | `UserSerializer.id` is `String` `"142"`, but `customer_id` is `int` `142`. | `UserProfile.fromJson` uses `parseInt(json['id'] ?? json['customer_id'])` and `auth_models.dart` handles both string and int safely. | Resolved in model parser with type-safe int fallback. | **LOW (Resolved)** | `auth_models.dart:75-80` vs `accounts/serializers.py:8` | **MAINTAINED** |
| **Service Zone Geofence HTTP Method (INC-05)** | Web sends `POST /api/settings/service-zones/check/` with `json: { lat, lng, service_slug }`. | `ServiceZoneCheckView` accepts HTTP `POST` only. | `logistics_repository.dart:28` correctly invokes `api.post('/settings/service-zones/check/', ...)`. | Aligned with backend contract. | **LOW (Resolved)** | `logistics_repository.dart:28` vs `views_service_zones.py:298` | **MAINTAINED** |
| **Razorpay Amount Units (INC-06)** | Web passes `data.amount` directly into Razorpay JS options. | Server multiplies amount by 100 and returns integer Paise (e.g. `49800`). | `payment_models.dart:30-45` checks if amount is integer Paise and preserves direct integer value for Razorpay SDK. | Aligned with backend contract to prevent 100x overcharge. | **LOW (Resolved)** | `payment_models.dart:30-45` vs `service_requests/payment_views.py:88` | **MAINTAINED** |
| **Image 404 & SPA HTML 200 Handling (INC-03/04)** | Web uses name-matching table `getFoodItemPhoto(name)` in `LandingPage.jsx:675-726`. | Non-existent `/media/` or `/mockups/` paths return Nginx SPA HTML 200 (`index.html`). | `app_remote_image.dart` and `image_url_helper.dart` provide a 3-tier fallback: HTTPS -> local asset bundle -> semantic Material vector icon. | Prevents decoding crashes in `CachedNetworkImage`. | **LOW (Resolved)** | `app_remote_image.dart:63-97` vs `LandingPage.jsx:675-726` | **MAINTAINED** |
| **Phone Keypad Formatter** | Web uses HTML `<input type="tel">` with regex validation. | Backend expects 10-digit numeric string starting with 6–9. | `phone_auth_screen.dart` uses `keyboardType: TextInputType.phone` but lacks `FilteringTextInputFormatter.digitsOnly`. | Certain Android keyboards allow non-digit symbols into the field, causing client validation failure. | **MEDIUM** | `phone_auth_screen.dart:176` | **PHASE 1 (Auth UI)** |
| **Subcategory Test Path Prefix** | Test mocked recording interceptor checks path string. | Client prefixes `/api/` in request path. | `test/features/catalog/catalog_repository_test.dart:43` expects `/catalog/services/` without `/api/`. | 2 unit tests failed because path matcher did not account for ApiClient's normalized base path. | **LOW** | `catalog_repository_test.dart:43, 55` | **PHASE 1 (Tests)** |

---

## SEVERITY BREAKDOWN

* **CRITICAL (1):**
  - `_resolveCategoryId` in `catalog_repository.dart` mapping category slugs to incorrect IDs (e.g. Mason mapped to 11 instead of 17).
* **HIGH (2):**
  - Guest cart addition blocked by `ServiceCard` redirecting to `/login`.
  - Payment order endpoint misconfigured as `/payment/initiate/` instead of `/v1/payment/order/`.
* **MEDIUM (1):**
  - Phone auth input field needs `digitsOnly` input formatter.
* **LOW (2):**
  - Test mock path prefix matcher in `catalog_repository_test.dart`.
  - Unused Cupertino import in `app_theme.dart`.
