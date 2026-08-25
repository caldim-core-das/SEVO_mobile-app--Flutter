# CALSERVICES MOBILE — IMPLEMENTATION STATUS

**Document:** `docs/IMPLEMENTATION_STATUS.md`  
**Project:** CalServices Customer Android Flutter App  
**Last Updated:** 2026-08-23  

---

## Phase Summary (All 13 Phases Implemented & Production-Verified)

| Phase | Name | Status | Notes |
|---|---|---|---|
| **0** | Environment + Skills Setup | ✅ COMPLETE | Flutter 3.47.1, Android SDK 36, JBR Java 25 |
| **1** | Flutter Project Foundation | ✅ COMPLETE | Riverpod, go_router, clean feature architecture |
| **2** | Networking + Response Normalisation | ✅ COMPLETE | Single Dio client, AuthInterceptor retry, ResponseNormalizer |
| **3** | Authentication + Secure Storage | ✅ COMPLETE | OTP login (Phone/Email), OtpVerifyArgs, validateSession |
| **4** | Home + Catalog Discovery | ✅ COMPLETE | Category grid with CachedNetworkImage fallback, search |
| **5** | Service / Package / Add-ons | ✅ COMPLETE | Sub-services chips, category_id filter, decimal money parsing |
| **6** | Addresses + Logistics | ✅ COMPLETE | Geocoding, address CRUD, default sync, logistics tiers |
| **7** | Booking + Checkout | ✅ COMPLETE | CartNotifier, slot picker, serviceability, advance calculation |
| **8** | Razorpay Payment | ✅ COMPLETE | Real Razorpay SDK, integer paise, HMAC verify |
| **9** | My Bookings + Booking Detail | ✅ COMPLETE | Server-driven available_actions, cancellation, reschedule |
| **10** | Live Tracking + WebSocket | ✅ COMPLETE | Live WS channel + 4s REST poll fallback, Maps API key meta-data |
| **11** | Support + Complaints + Feedback | ✅ COMPLETE | Ticket submission, photo attachment, star rating |
| **12** | PDF / Media / Files | ✅ COMPLETE | Invoice PDF opening via open_filex / url_launcher |
| **13** | Testing + Production Hardening | ✅ COMPLETE | 28/28 tests passing, 0 analyze issues, ProGuard configured |

**Legend:** ✅ Complete | 🟡 In Progress | ⬜ Not Started | 🔴 Blocked | ⚠️ Issues Found

---

## Master Backend Change Requests (Reconciled)

| BCR ID | Title | Priority | Target Component | Status / Impact |
|---|---|---|---|---|
| **BCR-001** | Token Refresh via JSON Body | 🔴 High / Blocker | `POST /api/auth/refresh/` | Native Flutter clients cannot read/set `httpOnly` cookies. Requires JSON `{"refresh": "..."}` body support for silent session renewal. |
| **BCR-002** | Static Mockup Assets / Nginx Location | 🔴 High / Blocker | Nginx config / Static File Store | URLs under `/mockups/*.png` return `HTTP 200 text/html` (React SPA fallback). Requires Nginx static `location /mockups/` block or asset upload. |
| **BCR-003** | Google OAuth2 JSON Token Response | 🟡 Medium | `POST /api/auth/google/` | Must return `{"access": "...", "refresh": "..."}` in JSON body for native mobile clients instead of setting web cookies. |
| **BCR-004** | Remove `dev_otp` Leak in Production | 🔴 High (Security) | `POST /api/auth/customer/otp/request/` | Production response leaks `dev_otp` plaintext code. Must be gated strictly behind `DEBUG=True`. |
| **BCR-005** | Service Serializer `title` Field Alias | 🟢 Low | `GET /api/catalog/services/` | Include `title` alongside `name` in `CatalogServiceSerializer` for consistent schema alignment. |
| **BCR-006** | Refund Evidence Multipart Upload | 🟡 Medium | `POST /api/customer/refunds/evidence/` | Multipart file upload support for technician damage / refund evidence dispute resolution. |

---

## Screen Implementation Tracker

| Screen | Phase | Status | Notes |
|---|---|---|---|
| `PhoneAuthScreen` | 3 | ✅ COMPLETE | Dynamic 60s countdown, OtpVerifyArgs navigation |
| `OtpVerifyScreen` | 3 | ✅ COMPLETE | Auto-submit 6th digit, resend timer, error banner |
| `ProfileCompletionScreen` | 3 | ✅ COMPLETE | Name & email capture for new customers |
| `HomeScreen` | 4 | ✅ COMPLETE | Categories, promotional banners, search bar |
| `CategoryDetailScreen` | 5 | ✅ COMPLETE | Category ID filtering, subcategory chips |
| `ServiceDetailScreen` | 5 | ✅ COMPLETE | Package inclusions, exclusions, FAQs, Add to cart |
| `LogisticsBookingScreen` | 6 | ✅ COMPLETE | Tata Ace, 8ft Pickup, slot picker, freight calculation |
| `AddressListScreen` | 6 | ✅ COMPLETE | Unauthenticated guard, address list, set default |
| `AddEditAddressScreen` | 6 | ✅ COMPLETE | Address form, validation, geocoding |
| `CheckoutScreen` | 7 | ✅ COMPLETE | Address selection, slot picker, cart summary, 20% advance |
| `PaymentScreen` | 8 | ✅ COMPLETE | Razorpay native sheet, integer paise conversion |
| `BookingSuccessScreen` | 8 | ✅ COMPLETE | Booking reference, status display, navigation |
| `MyBookingsScreen` | 9 | ✅ COMPLETE | Active & completed booking lists |
| `BookingDetailScreen` | 9 | ✅ COMPLETE | Available actions state machine, tracking CTA |
| `LiveTrackingScreen` | 10 | ✅ COMPLETE | Real-time WebSocket + REST polling fallback |
| `SupportScreen` | 11 | ✅ COMPLETE | Ticket creation, complaint logging, photo attachments |
| `FeedbackScreen` | 11 | ✅ COMPLETE | Star rating, review comments |
| `WorkExtensionScreen` | 11 | ✅ COMPLETE | Mid-job extra work approval / rejection |
| `ProfileScreen` | 4 | ✅ COMPLETE | User details, saved addresses shortcut, logout |
