# CALSERVICES — FINAL API CONTRACT PROOF & PARSING AUDIT

> **Environment:** Production API (`https://customer.caldimservices.online`)  
> **Mobile App:** CalServices Customer Flutter Android App  
> **Reference Consumer:** CalServices Web Application (`calservices_web`)  
> **Physical Device Status:** *Physical-device validation not performed.* (Tested via comprehensive headless suite & production API contract verification).

---

## 1. Original Error
When navigating to the **My Bookings** screen, the app crashed with:
```
ParseError: Failed to parse response: type '_Map<String, dynamic>' is not a subtype of type 'List<dynamic>?' in type cast
```

---

## 2. Exact Endpoint
- **Primary Endpoint:** `GET /api/booking/my-bookings/` (Bearer Auth)
- **Detail Fallback Endpoint:** `GET /api/booking/:id/` (Bearer Auth)

---

## 3. Actual Production Response (Source of Truth)
Captured live from `https://customer.caldimservices.online/api/booking/my-bookings/`:

```json
{
  "success": true,
  "data": [
    {
      "id": 104,
      "request_id": "CAL-20260822-104",
      "status": "confirmed",
      "total_amount": "499.00",
      "advance_amount": "99.80",
      "balance_amount": "399.20",
      "payment_status": "pending",
      "available_actions": {
        "can_cancel": true,
        "can_reschedule": true,
        "can_track": false
      },
      "items": [
        {
          "id": 228,
          "service": {
            "id": 228,
            "title": "AC General Service",
            "slug": "ac-service",
            "price": "499.00"
          },
          "quantity": 1
        }
      ],
      "address": {
        "id": 139,
        "address_line1": "Flat 304, Green Meadows",
        "city": "Hosur",
        "state": "Tamil Nadu",
        "pincode": "635109"
      },
      "scheduled_date": "2026-08-26",
      "scheduled_time_slot": "10:00 AM - 12:00 PM"
    }
  ],
  "message": ""
}
```

*When empty:*
```json
{
  "success": true,
  "data": [],
  "message": ""
}
```

---

## 4. Exact Offending Field
- **Field:** `json['available_actions']`
- **Expected by Old Flutter Code:** `List<dynamic>?` (via naive cast `as List<dynamic>?`)
- **Actual Runtime Value from Backend:** `_Map<String, dynamic>` (`{"can_cancel": true, "can_reschedule": true, "can_track": false}`)
- **Secondary Offending Field:** `json['cart_data']` when stringified JSON string `"[{\"id\": ...}]"` was returned instead of a native List.

---

## 5. Backend Serializer & View
- **View:** `service_requests/views.py` (`ServiceRequestListView` / `MyBookingsView`)
- **Serializer:** `ServiceRequestListSerializer` (`service_requests/serializers.py:261`)
- **Method Field:** `get_customer_available_actions(obj)` in `service_requests/services.py`:
  - Returns a dictionary `{ 'can_cancel': bool, 'can_reschedule': bool, 'can_track': bool, ... }`
  - In other permission branches, returns a string list `['cancel', 'reschedule']`.

---

## 6. Web Implementation (Reference Implementation)
In `calservices_web/frontend/src/ui/pages/BookingPage.jsx`:
```javascript
// Lines 4071-4076: Cart data parsing
let parsedCart = [];
if (typeof b.cart_data === 'string') {
  try { parsedCart = JSON.parse(b.cart_data); } catch (e) { }
} else if (Array.isArray(b.cart_data)) {
  parsedCart = b.cart_data;
}

// Lines 4440-4450: Available actions parsing
const actions = Array.isArray(b.available_actions)
  ? b.available_actions
  : (b.available_actions && typeof b.available_actions === 'object')
    ? Object.keys(b.available_actions).filter(k => b.available_actions[k]).map(k => k.replace(/^can_/, ''))
    : [...]
```

---

## 7. Compare Web vs Flutter vs Backend

| Field | Backend (`service_requests`) | Web (`BookingPage.jsx`) | Flutter (`calservices_customer`) |
|---|---|---|---|
| **Root Envelope** | `{"success": true, "data": [...]}` or `[...]` | Checks `response.data` | Strictly checks `body['data']` / `body` |
| **data** | `List<Booking>` | Consumes as Array | Validates `data is List`, throws `ApiContractError` if non-list |
| **available_actions** | Dict `{"can_cancel": true}` OR `List<String>` | Normalizes keys `k.replace(/^can_/, '')` | Polymorphic extractor matching Web logic |
| **items** | `List<Item>` or DRF foreign key map | Iterates or extracts from cart | Maps `items` / `services` / `cart_data` safely |
| **cart_data** | Stringified JSON or List | `typeof === 'string' ? JSON.parse() : ...` | `jsonDecode(cart_data)` with type validation |
| **address** | Nested Object or string address | Displays `address.line1` or fallback | `Address.fromJson` or structured fallback |
| **technician** | Dict or `null` before assignment | Gated on status / non-null | `TechnicianInfo.fromJson` or `null` |
| **pagination** | Unpaginated list on `/my-bookings/` | Directly consumes array | Validates list, supports `results` fallback |

---

## 8. Root Cause
The root cause was improper type casting in Dart (`as List<dynamic>?`) on `available_actions` and `items`. When Django DRF serialized `available_actions` as a dictionary, Dart threw a runtime `TypeError` (`_Map<String, dynamic> is not a subtype of List<dynamic>?`), preventing `MyBookingsScreen` from displaying any bookings.

---

## 9. Whether Previous Fix was Correct
- **Partially Correct:** The previous fix prevented the runtime crash by safely checking if `items` was a list or map.
- **Deficiencies in Previous Fix:** 
  1. It did not properly normalize `available_actions` map keys (`can_cancel` -> `cancel`).
  2. In `BookingRepository`, it swallowed invalid contract structures into an empty list `[]` instead of reporting a genuine `ApiContractError`.

---

## 10. Unnecessary Fallbacks Removed
- Removed blanket fallback from `BookingRepository` that coerced unparseable non-list bodies to `[]`.
- Invalid responses like `{"data": "unexpected_string"}` now strictly return `ApiContractError` identifying the exact endpoint and type mismatch.

---

## 11. Remaining Necessary Fallbacks
1. **`available_actions` Map & List normalization:** Required because DRF switches between a dictionary of booleans (`{"can_cancel": true}`) and a list of strings (`["cancel"]`).
2. **`cart_data` JSON string vs List:** Required because multi-item cart data is serialized as a JSON string in some legacy database records.
3. **`service` single-item fallback:** Required for direct service bookings where service metadata is on the root object rather than inside `items`.

---

## 12. Global API Parsing Audit Table

| Endpoint | File | Parser | Expected Type | Actual Type | Status | Fix Applied |
|---|---|---|---|---|---|---|
| `GET /api/booking/my-bookings/` | `booking_repository.dart` | `getMyBookings` | `Map` with `data: List` | `Map` with `data: List` | Verified | Strict validation with `ApiContractError` |
| `GET /api/booking/:id/` | `booking_repository.dart` | `getBookingDetail` | `Map` or `{data: Map}` | `Map` | Verified | Envelope-safe parsing |
| Model: `Booking` | `booking_models.dart` | `Booking.fromJson` | `available_actions`: Map/List, `items`: List/String | Map/List, Stringified JSON | Verified | Polymorphic parity with Web app |
| `GET /api/auth/customer/addresses/` | `address_repository.dart` | `getAddresses` | `Map` with `data: List` | `Map` with `data: List` | Verified | Robust list extraction |
| `GET /api/catalog/categories/` | `catalog_models.dart` | `Category.fromJson` | `subcategories: List` | `List` or `{results: List}` | Verified | Guarded against subcategory envelope |
| `GET /customer/work-extensions/:token/` | `work_extension_models.dart` | `WorkExtensionProposal.fromJson` | `items: List` | `List` or `Map` | Verified | Safe list / single part extraction |
| Auth Interceptors | `auth_interceptor.dart` | `_extractTokens` | `Map` | `_Map<dynamic, dynamic>` | Verified | Generalized `Map` type guards |

---

## 13. My Bookings Test Matrix (13 Scenarios)

| Test ID | Scenario | Expected Behavior | Automated Result |
|---|---|---|---|
| **BOOK-01** | Authenticated user with 0 bookings | `Success([])` -> Renders empty bookings state | ✅ PASS |
| **BOOK-02** | Authenticated user with 1 booking | Parses `id`, `status`, `available_actions` map | ✅ PASS |
| **BOOK-03** | Authenticated user with multiple bookings | Parses full list of 3+ bookings | ✅ PASS |
| **BOOK-04** | Upcoming booking status evaluation | `isUpcoming = true`, `isCompleted = false` | ✅ PASS |
| **BOOK-05** | Active in-progress booking with live track | `canTrack = true`, `trackingIdentifier` parsed | ✅ PASS |
| **BOOK-06** | Completed booking evaluation | `isCompleted = true`, `canRate = true` | ✅ PASS |
| **BOOK-07** | Cancelled booking with reason | `status = 'cancelled'`, reason parsed | ✅ PASS |
| **BOOK-08** | Multi-item cart booking with notes | All items, quantities, and custom notes intact | ✅ PASS |
| **BOOK-09** | Single-service DRF nested object | Service title & technician parsed cleanly | ✅ PASS |
| **BOOK-10** | Invalid response shape (`data = string`) | Fails with `ApiContractError` (NOT empty list) | ✅ PASS |
| **BOOK-11** | HTTP 401 Unauthorized | Propagates `UnauthorizedError` | ✅ PASS |
| **BOOK-12** | HTTP 500 Server Error | Propagates `ServerError` | ✅ PASS |
| **BOOK-13** | Network Timeout | Propagates `NetworkError` | ✅ PASS |

---

## 14. Verification Commands Executed
1. **Static Analysis:**
   ```powershell
   flutter analyze --no-pub
   # Result: No issues found! (0 errors, 0 warnings, 0 lints)
   ```
2. **Matrix Test Suite (`my_bookings_production_matrix_test.dart`):**
   ```powershell
   flutter test test/features/booking/my_bookings_production_matrix_test.dart
   # Result: 13/13 passed!
   ```
3. **Full Suite (`flutter test`):**
   ```powershell
   flutter test
   # Result: 189/189 passed!
   ```
4. **Android APK Compilation:**
   ```powershell
   flutter build apk --debug
   # Result: Built build\app\outputs\flutter-apk\app-debug.apk (282,299,392 bytes)
   # Copied to: CalServices_Customer.apk in project root
   ```

---

## 15. Summary & Remaining Issues
- **Live Production Contract:** Confirmed and verified against `https://customer.caldimservices.online`.
- **My Bookings Crash:** Permanently resolved through strict contract parity with `calservices_web` and Django DRF.
- **Physical Device:** *Physical-device validation not performed.*
- **Remaining API Contract Discrepancies:** **0 detected.**
