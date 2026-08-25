---
name: calservices-payment
description: >
  Payment integration skill for the CalServices Flutter app.
  VERIFIED: Real Razorpay integration. Covers the payment order flow,
  razorpay_flutter SDK usage, amount handling, and webhook-driven status.
  Use whenever implementing Phase 8 payment features.
---

# CalServices Mobile — Payment Skill

## Purpose
Implement the verified real Razorpay payment integration for the CalServices
Flutter app. Payment is NOT blocked — the backend is ready.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Section 10)
- SECONDARY (VERIFIED): `backend/service_requests/payment_views.py:L44-L123`
- SECONDARY (VERIFIED): `backend/service_requests/payment_gateway.py:L29-L46`
- SECONDARY (VERIFIED): `frontend/src/services/paymentService.js:L15-L20`

## When to Use
- Implementing Phase 8 (Payment)
- Any changes to the payment flow
- Handling payment success, failure, or cancellation callbacks

## Payment Architecture (VERIFIED)
```
Flutter
    ↓
POST /api/v1/payment/order/     (Flutter calls this)
    ↓
Backend creates Razorpay order via payment_gateway.py
    ↓
Returns: Razorpay order_id + integer amount (already in Paise) + key_id
    ↓
Flutter opens Razorpay checkout (razorpay_flutter SDK)
    ↓
Customer pays
    ↓
Razorpay webhook fires: POST /api/v1/payment/webhook/razorpay/
    ↓
Backend updates booking/payment status authoritatively
    ↓
Flutter polls booking status to confirm — do NOT trust only the client callback
```

## CRITICAL: Amount Handling
```
Booking API total_amount: Rupees (e.g., 498.00)
Payment order endpoint returns: Paise (e.g., 49800)
The backend ALREADY converts Rupees → Paise server-side.

FLUTTER MUST NOT multiply by 100.
Use the exact integer returned by POST /api/v1/payment/order/ verbatim.
```

```dart
// CORRECT
final orderResponse = await paymentRepository.createOrder(bookingId);
final amount = orderResponse.amount; // already Paise integer from server

final options = {
  'key': orderResponse.keyId,   // client-safe key from order response
  'amount': amount,              // verbatim from server — no multiplication
  'order_id': orderResponse.orderId,
  'name': 'CalServices',
  'description': 'Service Booking Payment',
  'currency': 'INR',
};
_razorpay.open(options);

// WRONG
final amount = booking.totalAmount * 100; // NEVER DO THIS
```

## Razorpay Secret Key
**NEVER put the Razorpay secret key in Flutter source code.**
Only `key_id` (the client-safe public key) belongs in the app.
The `key_id` should come from the payment order API response, not be hardcoded.

## Flutter SDK
Package: `razorpay_flutter`
```yaml
dependencies:
  razorpay_flutter: ^1.3.6   # or latest stable
```

## Payment Callback Handling
```dart
void _handlePaymentSuccess(PaymentSuccessResponse response) {
  // Client-side Razorpay reports success
  // BUT: do NOT treat this as final confirmation
  // The backend webhook is the authoritative source of payment status
  // Poll booking status after this callback to get the real state
  bookingRepository.refreshBookingStatus(bookingId);
}

void _handlePaymentFailure(PaymentFailureResponse response) {
  // Show error to user
  // Allow retry (check available_actions on booking for 'pay' action)
}

void _handlePaymentExternalWallet(ExternalWalletResponse response) {
  // Handle if needed
}
```

## Payment Order Endpoint
```
POST /api/v1/payment/order/
Authorization: Bearer <access_token>  (if authenticated)
Body: {"booking_id": 123}

Response: {
  "order_id": "order_...",  // Razorpay order ID
  "amount": 49800,           // Integer Paise — USE VERBATIM
  "key_id": "rzp_...",       // Client-safe Razorpay key
  "currency": "INR"
}
```
(Verify exact field names against backend source before Phase 8 implementation)

## Payment Status Verification
After Razorpay callback, call:
```
GET /api/booking/{identifier}/
```
Check `status` and `available_actions` — the webhook will have updated these
if payment succeeded. This is the authoritative payment confirmation.

## Modes
Backend supports both `razorpay_test` and `razorpay_live` modes.
Use test mode during development; switch to live for production release.

## Common Failure Modes
- Multiplying payment amount by 100 → use server integer verbatim
- Embedding Razorpay secret key in Flutter source → only key_id in client
- Treating Razorpay client callback as final payment confirmation → poll booking status
- Building against `/api/payment/initiate/` or `/api/payment/verify/` → those are LEGACY/MOCK

## Verification Checklist
- [ ] `razorpay_flutter` added to `pubspec.yaml`
- [ ] `POST /api/v1/payment/order/` called to get order details
- [ ] Amount from order response used verbatim (no x100 multiplication)
- [ ] Only `key_id` from response used (no secret key)
- [ ] Payment success callback polls booking status for authoritative confirmation
- [ ] Payment failure/cancellation handled with user-friendly message + retry option
- [ ] No Razorpay secret in Flutter source or build config
