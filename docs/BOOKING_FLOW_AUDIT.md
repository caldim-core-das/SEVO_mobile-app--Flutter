# CalServices Mobile — Booking Flow & State Machine Audit

**Document Version:** 1.0  
**Date:** 2026-08-23  

---

## 1. Booking Journey Architecture

The complete customer booking journey follows a strict unidirectional data flow:

```
[Home / Category]
       │
       ▼
[Service Detail] ── Add to Cart ──► [CartNotifier (Riverpod)]
                                           │
                                           ▼
[Checkout Screen] ◄── [Address Selection & Serviceability Check]
       │
       ├── Time Slot Picker (`/api/booking/slots/`)
       │
       ▼
[POST /api/booking/]
       │
       ▼
[Payment Screen (Razorpay)]
       │
       ├── `POST /api/v1/payment/order/` (amount in integer paise)
       ├── `Razorpay.open()` native checkout sheet
       └── `POST /api/v1/payment/verify/` (HMAC verification)
       │
       ▼
[Booking Confirmation / My Bookings / Booking Detail]
       │
       ▼
[Server-driven `available_actions` state machine]
```

---

## 2. Key Business Rules & Verification Points

1. **Price Integrity & Money Parsing:**
   - All price fields in `ServiceItem`, `Package`, `CartItem`, and `Booking` use `Decimal` via `ResponseNormalizer.parseMoney`.
   - Razorpay orders convert Decimal rupees to integer paise (`(amount * Decimal.fromInt(100)).toBigInt().toInt()`) without floating-point rounding errors.
   - Tested in `test/features/payment/payment_test.dart`.

2. **Server-Driven Available Actions:**
   - Action buttons (Cancel, Reschedule, Pay Balance, Track, Rate, Request Refund, Work Extension) are strictly gated on backend `available_actions` list.
   - Tested in `test/features/booking/cart_and_booking_test.dart`.

3. **Advance Payment Calculation:**
   - Standard 20% advance calculation with minimum thresholds is handled in `CartNotifier`.

4. **Live Technician Tracking Fallback:**
   - WebSocket connection on `wss://customer.caldimservices.online/ws/tracking/{id}/` with 4-second REST polling fallback.
