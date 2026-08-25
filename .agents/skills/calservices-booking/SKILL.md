---
name: calservices-booking
description: >
  Booking business logic skill for the CalServices Flutter app. Covers
  available_actions-driven UI, booking lifecycle, technician data handling,
  price integrity, guest booking, rescheduling, and refunds. Use whenever
  implementing booking-related screens.
---

# CalServices Mobile — Booking Skill

## Purpose
Implement correct, server-driven booking behavior. Flutter is a display client
for backend-computed booking state. Never re-implement the booking state machine.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Sections 7, 8, 9, 11, 15)
- SECONDARY: `service_requests/views.py`, `service_requests/serializers.py` (backend)

## When to Use
- Building MyBookingsScreen or BookingDetailScreen
- Implementing any booking action button (Cancel, Reschedule, Pay, Refund, Track, Feedback)
- Handling technician information display
- Displaying booking amounts
- Implementing rescheduling or refund flows
- Building the booking checkout screen

## Core Rule: `available_actions` is the Authority
The backend computes a `available_actions` field on every booking response.
**Every action button's visibility MUST come from this field.**

```dart
// CORRECT
final actions = booking.availableActions; // from API response
if (actions.contains('cancel')) showCancelButton();
if (actions.contains('pay')) showPayButton();

// WRONG — do not derive from status alone
if (booking.status == 'confirmed') showCancelButton(); // WRONG
```

Calling an action the server has not included in `available_actions` will result
in a 400 error. The status field alone is insufficient for deriving allowed actions.

## Booking Lifecycle Statuses
`new_request` → `confirmed` → `assigned` → `in_progress` → `completed`
Plus: `cancelled`, `refund_requested`, `refunded`

**Do not hard-code state transitions in Flutter.** The backend's state machine
is authoritative and more nuanced than a client-side map of status → allowed_actions.

## Guest Booking
- `POST /api/booking/` has `AllowAny` permission (VERIFIED)
- No login wall before this endpoint
- If user is authenticated: `Authorization: Bearer` token associates booking with account
- If not: guest booking — intentional product feature
- Login can be suggested (not required) to save booking to My Bookings history

## Booking Creation Request
```json
POST /api/booking/
{
  "service_id": 42,
  "cart_data": [...],       // items selected by customer
  "scheduled_date": "...",
  "scheduled_time": "...",
  "address_id": 5,          // or address_data for new/guest address
  "coupon_code": "...",     // optional
  "photo": null             // optional multipart — NOT server-enforced
}
```
Accept both multipart and JSON — `BookingCreateView` accepts both parsers.
Do NOT add a hard "photo required" gate.

## Technician Data Rules (CRITICAL)
**NEVER fabricate technician data under any circumstance.**

List response (`GET /api/booking/my-bookings/`):
- Hides name/phone/photo/rating while `status in [confirmed, new_request, assigned]`
- Returns real data only after technician acceptance

Detail response (`GET /api/booking/{id}/`):
- No status gate — returns technician data as soon as `technician_name` is truthy
- This means List and Detail can show DIFFERENT technician visibility for the SAME booking

**Flutter rule:**
```dart
// Show technician info only when BOTH conditions are true:
// 1. booking.technician is not null/empty
// 2. booking.availableActions or status indicates real work has begun
if (booking.technician?.name?.isNotEmpty == true && booking.status != 'new_request') {
  showTechnicianCard();
} else {
  showTechnicianPlaceholder('Technician will be assigned shortly');
}
```

## Price/Amount Integrity Rules
```
total_amount: JSON number (float) — from SerializerMethodField via float()
base_amount: JSON number (float) — computed from cart_data items
```

**Detect the 599.0 fallback signal:**
```dart
// service_requests/serializers.py fallback: return float(obj.total_amount or 599.0)
// This fires when cart_data is empty or unparseable
if (booking.baseAmount == Decimal.parse('599') && booking.cartData.isEmpty) {
  showAmountUnavailableMessage(); // "Amount unavailable, contact support"
  // Do NOT show ₹599 as if it were a real price
}
```

Coupon/discount breakdown (`subtotal_amount`, `discount_amount`, `final_amount`) exists
on the backend model but is exposed in ZERO serializers. Do not try to display it.

## Rescheduling (CONTRACT REQUIRES FINAL SOURCE VERIFICATION before build)
- `GET /api/customer/bookings/{id}/slots/` — may be a stub returning all slots regardless of availability
- `POST /api/customer/reschedules/create/`
- Before implementing: verify exact request/response shape against backend source
- Do NOT imply "live availability" if slots endpoint is a stub

## Refunds (KNOWN BUG)
- `POST /api/customer/refunds/create/` accepts multipart (evidence files)
- **BUG (VERIFIED):** Backend never processes `request.FILES` — uploaded evidence is silently dropped
- Flutter action: Either omit the evidence upload step, or show a clear disclosure that
  evidence attachment is not yet functional. DO NOT ship with false confidence.
- `GET /api/customer/refunds/eligible-bookings/` — CONTRACT REQUIRES FINAL SOURCE VERIFICATION

## Complaints
```
POST /api/booking/complaints/create/
```
Supports multipart for evidence attachments.

## Invoice / PDF
```
GET /api/booking/{id}/invoice/
```
- Returns binary PDF with `Content-Disposition: inline`
- Handle as in-app PDF viewer (use `flutter_pdfview` or `pdfx`)
- Do NOT trigger automatic file download to raw filesystem path

## Work Extension Decision (deep-link only)
```
GET /api/customer/work-extensions/{token}/   — CONTRACT REQUIRES FINAL SOURCE VERIFICATION
POST /api/customer/work-extensions/{token}/decide/  — CONTRACT REQUIRES FINAL SOURCE VERIFICATION
```
- Accessible without login (tokenized URL)
- Reachable via deep link only — do NOT add to regular navigation

## Common Failure Modes
- Action buttons from `status` alone → use `available_actions`
- Showing ₹599.0 as a real price → detect fallback signal, show "unavailable"
- Displaying fake technician rating/photo when null → show placeholder text
- Adding photo-required gate → backend doesn't enforce it, don't Flutter-side enforce it
- Implementing evidence upload for refunds as if it works → disclose the known bug

## Verification Checklist
- [ ] All booking action buttons driven by `available_actions`
- [ ] Technician null/empty → "Technician will be assigned" placeholder shown
- [ ] 599.0 fallback detected and shown as "Amount unavailable"
- [ ] Guest booking has no login wall
- [ ] Evidence upload for refunds has appropriate disclosure
- [ ] Endpoints marked "CONTRACT REQUIRES FINAL SOURCE VERIFICATION" not implemented blind
