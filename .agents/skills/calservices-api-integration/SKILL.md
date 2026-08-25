---
name: calservices-api-integration
description: >
  API integration skill for the CalServices Flutter app. Covers Dio client setup,
  response normalisation, money parsing, endpoint contracts, and the repository
  pattern. Use when writing any network call.
---

# CalServices Mobile — API Integration Skill

## Purpose
Define correct, centralized API integration patterns for the CalServices Flutter app.
All network calls go through Dio. All responses go through the normalizer. No screen
contains raw HTTP logic.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Sections 5, 6, 14)
- SECONDARY: Web app `frontend/src/services/` and `frontend/src/api/`

## When to Use
- Writing any HTTP request
- Adding a new API endpoint
- Parsing any API response
- Handling money/numeric fields
- Building a repository method

## Production URLs (NEVER change)
```
API_BASE_URL: https://customer.caldimservices.online/api
WS_BASE_URL:  wss://customer.caldimservices.online/ws
```

## Dio Client Setup
```dart
// core/network/api_client.dart
final dio = Dio(BaseOptions(
  baseUrl: Env.apiBaseUrl,
  connectTimeout: const Duration(seconds: 30),
  receiveTimeout: const Duration(seconds: 30),
  headers: {'Content-Type': 'application/json'},
));
// Interceptors: AuthInterceptor, ErrorInterceptor, LoggingInterceptor (debug only)
```

## Response Shapes — ALL FOUR must be handled by the normalizer
**Shape A** — auth/OTP endpoints:
```json
{"success": true, "data": {...}, "error": null, "meta": {}}
```
**Shape B** — service_requests, settings_hub:
```json
{"success": true, "data": {...}, "message": "..."}
```
**Shape C** — bare/raw (catalog categories returns bare array, reports bare object):
```json
[...] or {...}
```
**Shape D** — DRF exceptions:
```json
{"detail": "..."} or {"field_name": ["error message"]}
```

## Normalizer Contract
```dart
// core/network/response_normalizer.dart
Result<T, ApiError> normalize<T>(Response response, T Function(dynamic) fromJson);
// NEVER let screens call if (body['success'] == true)
// ALWAYS extract payload in the normalizer
```

## Money Parsing Rules (CRITICAL — per-field, not global)
| Field | Type in JSON | Parse as |
|-------|-------------|---------|
| `total_amount`, `base_amount`, `extension_amount` (booking) | `num` (float) | `Decimal` |
| `PaymentInitiateView.amount` | `num` (float) | `Decimal` |
| `CatalogServiceSerializer.price` | `String` | `Decimal` via `Decimal.parse()` |
| Any raw DRF `DecimalField` | `String` | `Decimal` via `Decimal.parse()` |

**Rule**: Accept either `num` OR numeric `String` for every money field. Never blindly
`double.parse()` without a type check. Use the `decimal` package for precision.

```dart
// core/utils/money_parser.dart
Decimal parseMoney(dynamic raw) {
  if (raw is num) return Decimal.parse(raw.toString());
  if (raw is String) return Decimal.parse(raw);
  throw ApiError('Unexpected money type: ${raw.runtimeType}');
}
```

## Endpoint Inventory (from Handover Bible §14)
### Auth
- `POST /api/auth/customer/otp/request/` — `{identifier, channel}`
- `POST /api/auth/customer/otp/verify/` — `{identifier, channel, otp_code}`
- `POST /api/auth/customer/profile/complete/` — profile data
- `POST /api/auth/customer/google/` — **REQUIRES BACKEND CHANGE before mobile production**
- `GET /api/auth/me/` — session bootstrap on app launch
- `POST /api/auth/refresh/` — **CURRENT: cookie-only, DOES NOT WORK for mobile** — see auth skill

### Catalog
- `GET /api/catalog/categories/` — bare array response (Shape C)
- `GET /api/catalog/services/?category_slug=...`
- `GET /api/settings/catalog/public/packages/?service_slug=...` — packages + add-ons together

### Addresses
- `GET /api/auth/customer/addresses/`
- `POST /api/auth/customer/addresses/`
- `POST /api/auth/customer/addresses/{id}/set-default/`
- `DELETE /api/auth/customer/addresses/{id}/`
- `POST /api/auth/customer/addresses/{id}/mark-used/`

### Booking
- `POST /api/booking/` — AllowAny, no auth wall required
- `GET /api/booking/my-bookings/`
- `POST /api/booking/{identifier}/cancel/`

### Payment (VERIFIED real Razorpay)
- `POST /api/v1/payment/order/` — returns Razorpay order + integer amount in Paise
- `POST /api/v1/payment/webhook/razorpay/` — webhook, NOT called by Flutter directly

### Tracking
- `GET /api/booking/{identifier}/live-location/` — REST fallback
- `WSS /ws/tracking/{identifier}/?token=<tracking_token>` — primary

### Rescheduling (CONTRACT REQUIRES FINAL SOURCE VERIFICATION)
- `GET /api/customer/bookings/{id}/slots/`
- `POST /api/customer/reschedules/create/`

### Refunds (CONTRACT REQUIRES FINAL SOURCE VERIFICATION)
- `GET /api/customer/refunds/eligible-bookings/`
- `POST /api/customer/refunds/create/` — evidence upload bug: files silently dropped server-side

### Support
- `POST /api/customer-care/tickets/`
- `POST /api/customer-care/tickets/{id}/upload_attachment/`
- `POST /api/customer-care/tickets/{id}/add_message/` — CONTRACT REQUIRES FINAL SOURCE VERIFICATION

### Other
- `POST /api/booking/complaints/create/`
- `POST /api/feedback/{token}/`
- `GET /api/customer/work-extensions/{token}/` — CONTRACT REQUIRES FINAL SOURCE VERIFICATION
- `POST /api/customer/work-extensions/{token}/decide/` — CONTRACT REQUIRES FINAL SOURCE VERIFICATION

## Repository Pattern
```dart
// features/booking/data/booking_repository.dart
class BookingRepository {
  final ApiClient _client;
  Future<Result<List<Booking>, ApiError>> getMyBookings() async {
    final response = await _client.get('/booking/my-bookings/');
    return normalizer.normalize(response, Booking.fromJsonList);
  }
}
```

## Common Failure Modes
- Guessing an unverified endpoint contract → stop, verify source first
- Using `/Caltrack` or localhost URLs → use production domain only
- Calling `double.parse()` on all money fields → parse per-field with type check
- Putting `if (body['success'] == true)` in a screen → move to normalizer
- Multiplying Razorpay amount by 100 → use the integer Paise from the order endpoint verbatim

## Verification Checklist
- [ ] All responses go through normalizer
- [ ] Money fields parsed per-field, not globally
- [ ] No shape-detection logic in screens or repositories
- [ ] Auth header sent as `Authorization: Bearer <access_token>`
- [ ] Multipart used for file uploads
- [ ] Endpoints marked "CONTRACT REQUIRES FINAL SOURCE VERIFICATION" not implemented without verification
