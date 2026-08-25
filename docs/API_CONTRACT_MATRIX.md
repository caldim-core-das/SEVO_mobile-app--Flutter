# CalServices Mobile — API Contract Matrix (Web vs Mobile)

**Document Version:** 1.0  
**Date:** 2026-08-23  

---

| Feature | Web Endpoint | Mobile Endpoint | Web Request / Headers | Mobile Request / Headers | Web Response Shape | Mobile Response Shape | Difference & Root Cause | Resolution Status |
|---|---|---|---|---|---|---|---|---|
| **AUTH (OTP Request)** | `POST /api/auth/customer/otp/request/` | `POST /api/auth/customer/otp/request/` | `{"identifier": "...", "channel": "phone"}` | `{"identifier": "...", "channel": "phone"}` | `{"success": true, "data": {"resend_after_seconds": 60}}` | Same | None | ✅ 100% Aligned |
| **AUTH (OTP Verify)** | `POST /api/auth/customer/otp/verify/` | `POST /api/auth/customer/otp/verify/` | `{"identifier": "...", "otp_code": "..."}` | `{"identifier": "...", "otp_code": "..."}` | `{"success": true, "data": {"access": "...", "refresh": "...", "user": {...}}}` | Same | Identifier previously had space corruption from unencoded URL in mobile | ✅ Fixed via `OtpVerifyArgs` |
| **AUTH (Token Refresh)** | `POST /api/auth/refresh/` | `POST /api/auth/refresh/` | Cookie `qt_refresh` | `{"refresh": "..."}` | `{"success": true, "data": {...}}` | `401 No refresh token` (cookie only) | Mobile cannot send `httpOnly` cookies | 🟡 Blocked on BCR-001; Mobile interceptor handles failure gracefully |
| **CATALOG (Categories)** | `GET /api/catalog/categories/` | `GET /api/catalog/categories/` | None | None | `{"success": true, "data": [{...}]}` | Same | None | ✅ 100% Aligned |
| **CATALOG (Sub-services)** | `GET /api/catalog/sub-services/?category_slug=...` | `GET /api/catalog/sub-services/?category_slug=...` | Query `category_slug` | Query `category_slug` | `{"success": true, "data": [{...}]}` | Same | Mobile was previously reading from nested categories field | ✅ Wired via `subServicesProvider` |
| **CATALOG (Services)** | `GET /api/catalog/services/?category_id=...` | `GET /api/catalog/services/?category_id=...` | Query `category_id`, `service_slug` | Query `category_id`, `service_slug` | `{"success": true, "data": [{...}]}` | Same | Mobile was previously sending `category=slug` (ignored by server) | ✅ Fixed in `CatalogRepository` |
| **CATALOG (Service Detail)**| `GET /api/catalog/services/?slug=...` | `GET /api/catalog/services/?slug=...` | Query `slug` | Query `slug` | `{"success": true, "data": [...]}` | Same | None | ✅ 100% Aligned |
| **CATALOG (Search)** | `GET /api/catalog/services/?search=...` | `GET /api/catalog/services/?search=...` | Query `search` | Query `search` | `{"success": true, "data": [...]}` | Same | None | ✅ 100% Aligned |
| **ADDRESS (List/Add)** | `GET/POST /api/auth/customer/addresses/` | `GET/POST /api/auth/customer/addresses/` | Bearer Token | Bearer Token | `{"success": true, "data": [...]}` | Same | Unauthenticated guard added in mobile | ✅ 100% Aligned |
| **ADDRESS (Set Default)** | `POST /api/auth/customer/addresses/{id}/set-default/` | `POST /api/auth/customer/addresses/{id}/set-default/` | Bearer Token | Bearer Token | `{"success": true, "data": {...}}` | Same | None | ✅ 100% Aligned |
| **SERVICEABILITY** | `POST /api/serviceability/check/` | `POST /api/serviceability/check/` | `{"pincode": "..."}` | `{"pincode": "..."}` | `{"success": true, "is_serviceable": true}` | Same | None | ✅ 100% Aligned |
| **SLOTS** | `GET /api/booking/slots/` | `GET /api/booking/slots/` | Query `date=YYYY-MM-DD` | Query `date=YYYY-MM-DD` | `{"success": true, "data": [...]}` | Same | None | ✅ 100% Aligned |
| **LOGISTICS** | `GET /api/logistics/tiers/` | `GET /api/logistics/tiers/` | None | None | `{"success": true, "data": [...]}` | Same | None | ✅ 100% Aligned |
| **BOOKING (Create)** | `POST /api/booking/` | `POST /api/booking/` | `{"services": [...], "address_id": 1, ...}` | `{"services": [...], "address_id": 1, ...}` | `{"success": true, "data": {"id": 123, "booking_reference": "..."}}` | Same | None | ✅ 100% Aligned |
| **BOOKING (My Bookings)** | `GET /api/booking/my-bookings/` | `GET /api/booking/my-bookings/` | Bearer Token | Bearer Token | `{"success": true, "data": [...]}` | Same | None | ✅ 100% Aligned |
| **PAYMENT (Create Order)** | `POST /api/v1/payment/order/` | `POST /api/v1/payment/order/` | `{"booking_id": 123, "amount": 50000}` | `{"booking_id": 123, "amount": 50000}` | `{"success": true, "data": {"order_id": "order_..."}}` | Same | Amount passed in integer paise directly | ✅ 100% Aligned |
| **PAYMENT (Verify)** | `POST /api/v1/payment/verify/` | `POST /api/v1/payment/verify/` | `{"razorpay_order_id": "...", ...}` | `{"razorpay_order_id": "...", ...}` | `{"success": true, "data": {"status": "PAID"}}` | Same | None | ✅ 100% Aligned |
| **TRACKING (Live WS)** | `wss://.../ws/tracking/{id}/` | `wss://.../ws/tracking/{id}/` | WebSocket Channel | WebSocket Channel | Stream events: `location_update`, `status_update` | Same | 4s REST polling fallback active | ✅ 100% Aligned |
| **SUPPORT / TICKETS** | `POST /api/customer-care/tickets/` | `POST /api/customer-care/tickets/` | Multipart form | Multipart form | `{"success": true, "data": {...}}` | Same | None | ✅ 100% Aligned |
| **COMPLAINTS** | `POST /api/booking/complaints/create/` | `POST /api/booking/complaints/create/` | `{"booking_id": 123, ...}` | `{"booking_id": 123, ...}` | `{"success": true, "data": {...}}` | Same | None | ✅ 100% Aligned |
| **FEEDBACK** | `POST /api/booking/feedback/submit/` | `POST /api/booking/feedback/submit/` | `{"token": "...", "rating": 5}` | `{"token": "...", "rating": 5}` | `{"success": true, "data": {...}}` | Same | None | ✅ 100% Aligned |
| **PROFILE** | `GET /api/auth/me/` | `GET /api/auth/me/` | Bearer Token | Bearer Token | `{"success": true, "data": {...}}` | Same | Session validation on startup | ✅ 100% Aligned |
| **LOGOUT** | `POST /api/auth/logout/` | `POST /api/auth/logout/` | Bearer Token | Bearer Token | `{"success": true}` | Same | None | ✅ 100% Aligned |
