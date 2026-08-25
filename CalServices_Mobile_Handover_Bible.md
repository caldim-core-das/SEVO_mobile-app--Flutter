# CALSERVICES MOBILE APPLICATION
# DEVELOPER HANDOVER BIBLE

**Prepared for:** Antigravity coding agent (autonomous Flutter implementation)
**Target:** CalServices customer-facing Android application (Google Play Store)
**Status:** Synthesis of Steps 1–5.1. No source code written. No source files modified.

## How to read this document

Every factual claim below is tagged with its evidence class:

- **VERIFIED (session source read)** — confirmed by directly reading backend/frontend source in this Cowork session (Step 1, Step 2 original passes, or the Step 5.1 reconciliation pass), with file/line citations where available.
- **BASELINE (Step 1–3 documents)** — asserted in the three uploaded documents you designated as the final baseline for this synthesis. Treated as authoritative unless a session source read directly contradicts it, in which case both are shown and the conflict is flagged explicitly per your instructions.
- **PROPOSED** — a new Flutter-side architecture recommendation, not a fact about the existing system.
- **UNKNOWN — NEEDS VERIFICATION** — neither source could establish this; do not guess.

Where BASELINE and VERIFIED disagree, both are shown, the stronger evidence is stated, and an explicit rule is given to Antigravity. Nothing is silently overwritten.

---

# 1. FINAL TECHNOLOGY DECISION

**TARGET MOBILE FRAMEWORK: Flutter.** Do not use React Native. Do not use Expo. Target: Android, Google Play Store release.

An installed org skill (`calservices-mobile`) specifies Expo/React Native as "the fixed stack" for this exact repository. That skill is **explicitly overridden for this project by your instruction** — treat its framework/package guidance as non-authoritative. Its **framework-independent backend facts** (response envelopes, money serialization, booking lifecycle, technician-data behavior) were cross-checked against source in Step 5.1 and are incorporated below only where independently confirmed — never taken on the skill's word alone.

The existing web application remains React 18 + Vite + Redux Toolkit. The backend remains Python + Django + DRF + Django Channels. **Flutter is a new client only — no backend business logic, pricing, or state-machine logic is ever reimplemented in Flutter.** The backend is always the source of truth.

---

# 2. AUTHORITATIVE PRODUCTION ARCHITECTURE

Per your explicit instruction this turn, this is the current production architecture. It supersedes the legacy `caldimproducts.com` / `/Caltrack` configuration found in the repository's committed nginx/settings files (Step 4) — that configuration is **legacy and must not be used**.

```
Flutter (Android)
    │ HTTPS / WSS
    ▼
customer.caldimservices.online
    │
    ▼
Nginx (reverse proxy)
    │
    ├── /api/*  ──► 127.0.0.1:8000 ──► calservices-backend.service ──► Gunicorn ──► Django/DRF
    │
    └── /ws/*   ──► 127.0.0.1:8002 ──► calservices-daphne.service  ──► Daphne ──► Django Channels
                                                                              │
                                                                              ▼
                                                                    PostgreSQL + Redis
                                                                    (never reached directly by Flutter)
```

**BASELINE:** VPS host `187.52.121.98`, Ubuntu 24.04, Nginx 1.24 with Let's Encrypt/Certbot SSL, additional systemd units `calservices-vendor.service` (port 8001, separate workforce/vendor backend — not part of the customer API surface) and `calservices-celery.service` / `calservices-beat.service` for async tasks. **UNKNOWN — NEEDS VERIFICATION**: none of this VPS-level detail was independently re-confirmed by a session source read; it is carried forward from the baseline document as background context only. **It must never appear in the Flutter app or its build configuration** — see Section 20.

---

# 3. PRODUCTION MOBILE CONNECTIVITY CONTRACT

| Item | Value | Evidence |
|---|---|---|
| `API_BASE_URL` | `https://customer.caldimservices.online/api` | Per your explicit instruction, authoritative for this document |
| `WS_BASE_URL` | `wss://customer.caldimservices.online/ws` | Per your explicit instruction, authoritative for this document |
| Auth header | `Authorization: Bearer <access_token>` | VERIFIED — `CookieJWTAuthentication` checks this header first, cookie second (Step 1/2 source read) |
| Content-Type | `application/json` for JSON bodies; multipart for file uploads | VERIFIED |
| Transport | HTTPS/WSS only, no exceptions | Instructed |

**Flutter must NEVER:** connect directly to PostgreSQL or Redis; use `localhost`, `127.0.0.1`, or the VPS's private IP; embed database, VPS, or Django `SECRET_KEY` credentials; embed any backend service credential. All of these are enforced by the architecture in Section 2 — Flutter only ever talks to the public HTTPS/WSS domain.

---

# 4. AUTHENTICATION — CURRENT VS REQUIRED MOBILE STATE

## 4.1 Current customer login (VERIFIED + BASELINE, consistent)

```
POST /api/auth/customer/otp/request/   { identifier, channel }
POST /api/auth/customer/otp/verify/    { identifier, channel, otp_code }
```

BASELINE's documented success response for `/otp/verify/`:
```json
{
  "success": true,
  "data": {
    "is_new_customer": false, "profile_complete": true,
    "auth_token": "...", "refresh_token": "...", "access": "...", "refresh": "...",
    "customer_id": 142, "phone": "9876543210",
    "user": { "id": 142, "username": "...", "email": null, "phone": "...", "first_name": "...", "last_name": "...", "role": "customer" }
  },
  "error": null, "meta": {}
}
```
**VERIFIED (partial, Step 1/2 original pass):** the web frontend's `authService.js` reads `data.data.auth_token || data.data.access` and `data.data.user` from this response — confirms at minimum `auth_token`/`access` and `user` are real, present fields. The web client does **not** appear to read `refresh_token`/`refresh`/`customer_id`/`profile_complete` from this specific response in the code paths inspected — their presence is BASELINE-only, not independently re-confirmed against `accounts/customer_auth.py`/`accounts/services.py` source in this pass. **Flutter implication:** code defensively — treat `auth_token`/`access` and `user` as confirmed-present; treat `refresh`/`refresh_token`/`customer_id`/`profile_complete` as **likely present but not double-verified**, and null-check them rather than assuming a hard schema.

The web client also receives `qt_access`/`qt_refresh` httpOnly cookies in the same response (VERIFIED) — irrelevant to Flutter, which uses the JSON body tokens exclusively.

## 4.2 Token refresh — CURRENT vs REQUIRED (conflict identified and resolved)

**CONFLICT:** BASELINE (Step 2, §1.5) presents the refresh endpoint ambiguously — it labels the JSON-body request as "Mobile Target Contract" (implying not-yet-built) but then shows a success response `{"success": true, "access": "...", "refresh": "..."}` as if that's what the endpoint currently returns. This is self-contradictory as written.

**Resolution — VERIFIED (Step 5.1, direct source read, strongest evidence):**
```python
# accounts/views.py — RefreshView.post(), read in full this session
def post(self, request, *args, **kwargs):
    refresh_token = request.COOKIES.get(settings.AUTH_COOKIE_REFRESH)   # cookie ONLY — no request.data read anywhere
    if not refresh_token:
        return Response({"success": False, "message": "..."}, status=401)
    ...
    response = Response({"success": True})   # NO access/refresh in the body, even on success
    _set_auth_cookies(response, access_token)  # rotates the cookie only
    return response
```

| | CURRENT (verified) | REQUIRED for mobile (not yet built) |
|---|---|---|
| Input | `qt_refresh` httpOnly cookie only | `{"refresh": "<token>"}` in JSON body |
| Output | `{"success": true}` — no tokens in body | `{"success": true, "access": "...", "refresh": "..."}` |

**Antigravity rule:** Do not build a working silent-refresh flow against `/api/auth/refresh/` — it will not work for a cookie-free mobile client today. Implement the refresh call, detect its current failure mode (401 due to no cookie), and fall back to forcing re-authentication (return to phone-entry) until the backend change (Section 25, item B01) ships. Do not present the body-token variant as already implemented anywhere in the app or its tests.

## 4.2a Google login — VERIFIED (Step 8, targeted source check)

```
POST /api/auth/customer/google/
```

**VERIFIED source:** `backend/accounts/customer_auth.py:L168-L187`. Current behavior: the endpoint generates access and refresh tokens and places them **only in httpOnly cookies** (`qt_access`/`qt_refresh`) — it does **not** return them in the JSON response body.

**Required backend change:** add `"access": tokens["access"]` and `"refresh": tokens["refresh"]` to the JSON response.

**Flutter requirement:** Flutter must consume the JSON tokens (not cookies) and store them in secure storage, exactly as with OTP login (§4.1).

**Status: BACKEND CHANGE REQUIRED BEFORE MOBILE PRODUCTION.** This is a second, independent instance of the same cookie-only-token pattern already identified for `/api/auth/refresh/` in §4.2 — both must ship together before Flutter can complete a working Google Sign-In flow.

## 4.3 Staff/admin login

`POST /api/auth/login/` (username/password) — BASELINE only, **out of scope for the customer app** (customer auth is OTP/Google only). Do not build this into Flutter.

---

# 5. RESPONSE CONTRACT ARCHITECTURE

**VERIFIED (Step 5.1, direct source read) — three shapes confirmed, all with file/line citations:**

**A.** `{"success": bool, "data": {...}, "error": null, "meta": {}}` — customer OTP endpoints (`accounts/services.py` lines 240,373,441; `accounts/views.py` lines 1628-1665).

**B.** `{"success": bool, "data": {...}, "message": "..."}` — most of `service_requests` and `settings_hub` (`service_requests/views.py:58-77`, `_success()`/`_error()` helpers).

**C.** Bare/raw response with no envelope at all — `reports/views.py` returns `Response({...})`/`Response(payload)` directly; also applies to raw list/object responses shown throughout BASELINE's catalog examples (`GET /api/catalog/categories/` returns a bare JSON array, not `{data:[...]}`).

**D.** Raw DRF exception shape — `{"detail": "..."}` or `{"field_name": ["error"]}` — fires automatically on any unhandled validation/permission/auth error, DRF-wide.

**PROPOSED Flutter architecture — single normalization layer, never per-screen:**

```
Dio client
   ↓
Response Normalizer (interprets shapes A/B/C/D, returns a consistent Result<T, ApiError> to every caller)
   ↓
Typed DTO / model (Zod-equivalent: freezed + json_serializable with manual field-presence guards)
   ↓
Repository
   ↓
State management (Riverpod/Bloc — see Section 18)
   ↓
UI
```

The normalizer's job: detect which of A/B/C/D a given response is, extract the payload, and produce one consistent success/failure result type. No screen or repository method should contain `if (body['success'] == true)` — that check happens once, in the normalizer.

---

# 6. MONEY / NUMERIC DATA

**VERIFIED (Step 5.1, direct source read) — mixed types, exact split identified:**

| Field | Type | Why |
|---|---|---|
| Booking `total_amount`/`base_amount`/`extension_amount` (List/Detail booking serializers) | **JSON number** (float) | Hand-computed in a `SerializerMethodField` via Python `float(...)` — `service_requests/serializers.py:398-415, 586-603` |
| `PaymentInitiateView`'s `amount` | **JSON number** (float) | `float(sr.total_amount)` in a raw dict — `payment_views.py:64` |
| `CatalogServiceSerializer.price` | **JSON string** | Explicit `serializers.DecimalField(...)`, DRF default `coerce_to_string=True`, no project-wide override found in `settings.py` — `service_requests/serializers.py:23` |
| Any other raw model `DecimalField` exposed unoverridden via a `ModelSerializer` | **JSON string** (DRF default) | e.g. `technician_rating`, `technician_estimate`, `admin_approved_amount` wherever not wrapped in a method field |

BASELINE independently observed the same mixed behavior from the outside (`499.00` as a number in one place, `"498.00"` as a string in another) — this corroborates the VERIFIED finding rather than conflicting with it.

**Antigravity rule:** No single global "parse money as X" rule. Parse per-field at the model-mapping boundary — accept either a `num` or a numeric `String` for every money field and normalize to a `Decimal`/fixed-point type before use; never `parseFloat`/`double.parse` blindly without a type check first, and never silently truncate precision.

---

# 7. BOOKING BUSINESS RULES

**VERIFIED:** `BookingCreateView.permission_classes = [permissions.AllowAny]` (`service_requests/views.py:229-234`) — confirms BASELINE's "guest booking or bearer token" framing exactly. **Guest booking is intentional. Do not add a login wall before the booking flow.**

**VERIFIED:** `available_actions` is a real, server-computed field — `SerializerMethodField` on both `ServiceRequestListSerializer` (line 261) and `ServiceRequestDetailSerializer` (line 464), backed by `get_customer_available_actions(obj)` in `service_requests/services.py`. This field is **not shown in BASELINE's example JSON** (Step 2 §5.2's my-bookings example predates or omits it) — this is a supplement, not a contradiction: the baseline examples are illustrative, not exhaustive.

**Antigravity rule:** Drive every booking action button (Cancel / Reschedule / Pay / Refund / Track / Give Feedback) from `available_actions` when present in the response. Do not derive action-button visibility purely from `status` — the backend's own state machine is more nuanced than any client-side status → action mapping could safely replicate, and drift here produces buttons that call an endpoint the server rejects with a 400.

---

# 8. BOOKING PRICE / DATA INTEGRITY

**VERIFIED (Step 5.1, exact source citation):**

```python
# service_requests/serializers.py — identical logic in ServiceRequestListSerializer and ServiceRequestDetailSerializer
def get_base_amount(self, obj):
    try:
        cart = obj.cart_data
        if cart:
            if isinstance(cart, str): cart = json.loads(cart)
            if isinstance(cart, list) and len(cart) > 0:
                return sum(float(i.get("price", 0)) * int(i.get("quantity", 1)) for i in cart)
    except Exception:
        pass
    return float(obj.total_amount or 599.0)   # ← fallback fires on empty/unparseable/non-list cart_data
```

Also confirmed by direct grep: the model fields `subtotal_amount`, `discount_amount`, `final_amount` (coupon-snapshot fields on `ServiceRequest`, `models.py:272-274`) **exist on the model but appear in zero serializers** — the coupon/discount breakdown a customer saw at checkout cannot be re-displayed from any endpoint today.

**Antigravity rule:** Treat a returned total that equals `599.0` in combination with empty/absent `cart_data` as a data-integrity signal, not a trustworthy price — render "Amount unavailable, contact support" rather than the raw number in that specific case. Do not attempt to reconstruct a discount/subtotal breakdown client-side; it is not exposed by the API. This is a genuine backend bug, not a Flutter design choice — do not silently work around it by hiding the field; surface it so it gets fixed.

---

# 9. TECHNICIAN DATA

**VERIFIED (Step 5.1, direct source read) — the specific claim from an earlier draft ("fabricated 'Service Partner' placeholder with a hardcoded 4.9 rating") was checked directly against `service_requests/serializers.py` and is REFUTED — no such string or hardcoded rating exists anywhere in the file.**

What is actually true, confirmed by direct read:

- **`ServiceRequestListSerializer.get_technician()`** (used by `GET /api/booking/my-bookings/`) correctly **hides** technician name/phone/photo/rating (returns `""`/`None`) while `status in ["confirmed", "new_request", "assigned"]` — i.e., before real technician acceptance. Real data (from `obj.technician_*` fields or `assigned_employee`) is only returned after that point.
- **`ServiceRequestDetailSerializer.get_technician()`** has **no such status gate** — it returns a technician object as soon as `obj.technician_name` or `obj.workforce_job_id` is truthy, which can happen earlier in the lifecycle than the List serializer would reveal it.

**Antigravity rule:** Never fabricate technician placeholder data client-side under any circumstance. Treat `technician: null` (or empty name/phone/photo) as "not yet assigned" and render *"Technician will be assigned shortly"* — this is a home-services app; showing invented technician trust signals (rating, photo) is the single worst thing this app could do to user trust. Because List and Detail can disagree on *when* technician info first appears, do not assume a booking's technician-visibility state is consistent across the two views — gate the "technician assigned" UI state on `available_actions`/`status` together with the technician object's presence, not on the object's presence alone.

---

# 10. PAYMENT — VERIFIED REAL RAZORPAY INTEGRATION (Step 8, conflict resolved)

**STATUS: VERIFIED — REAL RAZORPAY INTEGRATION. This section previously flagged an unresolved conflict between the Step 1/2 BASELINE (real Razorpay) and Step 5.1 source read (mock-only endpoints at `/api/payment/initiate/`/`/api/payment/verify/`). The Step 7.1 targeted verification has now resolved this: the real Razorpay integration is confirmed. No backend payment work is required.**

**Verified production payment flow:**

```
Flutter/Web
    ↓
POST /api/v1/payment/order/
    ↓
Backend PaymentOrderView
    ↓
payment_gateway.py
    ↓
Razorpay API
    ↓
Razorpay order
    ↓
Flutter Razorpay checkout
    ↓
Razorpay webhook
    ↓
POST /api/v1/payment/webhook/razorpay/
    ↓
Backend authoritative payment state
```

**Verified sources:**
- Frontend: `frontend/src/services/paymentService.js:L15-L20`, `frontend/src/features/payment/PaymentModal.jsx:L24-L32`
- Backend: `backend/service_requests/payment_views.py:L44-L123`, `backend/service_requests/payment_gateway.py:L29-L46`
- Configuration: `backend/.env:L44-L47`

**Payment provider configuration:** supports `razorpay_test` and `razorpay_live` modes.

**Amount handling — critical for Flutter implementation:** the Booking API uses standard Rupees (e.g. `total_amount = 498.00`). The payment order endpoint (`POST /api/v1/payment/order/`) performs the Rupees→Paise conversion server-side (e.g. `498.00` → `49800`). **Flutter must NOT independently multiply the amount by 100** — the backend already returns the converted integer. Flutter must use the exact integer `amount` value returned by `POST /api/v1/payment/order/` when initializing the `razorpay_flutter` SDK.

**Flutter payment SDK:** `razorpay_flutter`.

**Backend payment changes required: NONE — the payment backend is already implemented and verified.**

**Antigravity rule (updated):**
1. Build the real Razorpay Flutter checkout flow using `razorpay_flutter` against `POST /api/v1/payment/order/` and confirm success via the `POST /api/v1/payment/webhook/razorpay/` server-side webhook (the client should treat the webhook-driven backend booking/payment status as authoritative, not the client-side Razorpay SDK callback alone).
2. Never independently compute Paise from Rupees client-side — always use the `amount` integer returned by the order endpoint verbatim.
3. Do not build against the previously-documented mock contract (`/api/payment/initiate/`, `/api/payment/verify/`) — that path is superseded by this verified finding.

---

# 11. GUEST BOOKING

**VERIFIED**, matches BASELINE: `POST /api/booking/` is `AllowAny` (`service_requests/views.py:234`). Guest booking is an intentional product feature, not an oversight. **Antigravity rule:** no mandatory login wall before the booking Identity/Address/Checkout steps. Login can be offered/encouraged (e.g., to save the booking to My Bookings) but must never block booking creation itself.

---

# 12. WEBSOCKET ARCHITECTURE

| Channel | Path | Purpose | Evidence |
|---|---|---|---|
| Tracking | `wss://customer.caldimservices.online/ws/tracking/{identifier}/` | Live technician GPS + status broadcast | BASELINE (path) + VERIFIED (client behavior, `websocketService.js`) |
| OTP fast-lane | `wss://customer.caldimservices.online/ws/auth/otp/` | Instant OTP verification, REST fallback on timeout | BASELINE (path) + VERIFIED (client behavior) |

**VERIFIED client-side resilience pattern** (from `frontend/src/api/websocketService.js`, read in an earlier pass — port this logic, don't reinvent it): auto-reconnect with exponential backoff `Math.min(1000 * 1.5^retryCount, 8000)` (i.e., 1s→~8s max, **not** the 30s ceiling some earlier drafts assumed), 25-second keepalive ping, connection-state callback separate from message events. Tracking WS auth is via a `?token=` query parameter (the `tracking_token`), not a header — Flutter's WebSocket client can set headers if needed, but should match this query-param pattern since that's what the backend actually expects.

**PROPOSED hybrid fallback (not currently implemented server-side, a Flutter-side design choice):** if the tracking socket is disconnected for more than a few seconds, fall back to polling `GET /api/booking/{identifier}/live-location/` (BASELINE, REST fallback endpoint) on a short interval until the socket reconnects. Do not invent additional WebSocket channels beyond the two above.

---

# 13. FILE / MEDIA HANDLING

| Purpose | Endpoint | Method | Notes |
|---|---|---|---|
| Ticket attachment upload | `POST /api/customer-care/tickets/{id}/upload_attachment/` | multipart | BASELINE; confirmed multipart in earlier Step 2 pass |
| Booking service photo (optional) | `POST /api/booking/` | multipart or JSON | VERIFIED — `BookingCreateView` accepts `[MultiPartParser, FormParser, JSONParser]`; `photo` is optional, **not server-enforced** — do not build a hard "photo required" gate in Flutter that the backend doesn't itself require |
| Invoice PDF | `GET /api/booking/{id}/invoice/` | GET, binary | BASELINE + VERIFIED (ReportLab-generated, `inline` Content-Disposition confirmed in an earlier pass — handle as in-app PDF viewing, not an automatic download prompt) |
| Complaint evidence attachments | `POST /api/booking/complaints/create/` | multipart | BASELINE |
| Refund evidence | `POST /api/customer/refunds/create/` | multipart (accepted) | **VERIFIED bug, carried forward from Step 2 original audit:** evidence files are accepted at the HTTP layer but the backend never processes `request.FILES` — uploaded evidence is silently dropped server-side. Do not ship an "attach evidence" step for refunds with false confidence that it's stored; disclose this limitation in the UI or omit the step until backend-fixed. |
| Catalog images | served via `image_url`/`icon_url` fields on catalog responses | — | Public HTTPS URLs, no auth needed to view |

All media must be accessed through the public HTTPS domain — never a private/internal path.

---

# 14. COMPLETE API INVENTORY (organized from Step 2, not re-audited)

Endpoints below are carried forward from the Step 2 baseline, reorganized into the requested 16 categories, with Step 5.1 corrections applied inline where a conflict was found. Full request/response detail for any endpoint not repeated in full here should be taken from the Step 2 document verbatim — this section is an index and correction layer, not a replacement.

### 1. Authentication
- `POST /api/auth/customer/otp/request/` — see §4.1
- `POST /api/auth/customer/otp/verify/` — see §4.1 (response schema partially re-verified, see caveats there)
- `POST /api/auth/customer/profile/complete/` — BASELINE contract accepted as-is
- `POST /api/auth/customer/google/` — see §4.2a. VERIFIED: cookie-only today; JSON `access`/`refresh` fields are a required backend change before mobile production.
- `GET /api/auth/me/` — BASELINE contract accepted; VERIFIED (earlier pass) that this is the app's session-bootstrap endpoint (called on every app launch)
- `POST /api/auth/refresh/` — see §4.2, CURRENT vs REQUIRED explicitly separated

### 2. Profile
- `GET /api/auth/me/` (see above)
- Profile edit — **CONTRACT REQUIRES FINAL SOURCE VERIFICATION**: BASELINE does not document a dedicated customer profile-edit endpoint beyond `/customer/profile/complete/`; an earlier pass in this engagement found `PATCH /api/auth/profile/` and a customer-specific `PATCH /api/auth/customer/profile/update/`, but their exact field sets were not cross-checked against this BASELINE document. Verify both before building the Edit Profile screen.

### 3. Saved Addresses
- `GET`/`POST /api/auth/customer/addresses/`
- `POST /api/auth/customer/addresses/{id}/set-default/`
- `DELETE /api/auth/customer/addresses/{id}/`
- `POST /api/auth/customer/addresses/{id}/mark-used/`
All per BASELINE §2; consistent with earlier-pass verification.

### 4. Catalog
- `GET /api/catalog/categories/`
- `GET /api/catalog/services/?category_slug=...`
- `GET /api/settings/catalog/public/packages/?service_slug=...` (packages **and** add-ons)
All per BASELINE §3; response shapes as documented there.

### 5. Packages/Add-ons
Covered by `GET /api/settings/catalog/public/packages/` above — packages and add-ons are returned together, not as separate endpoints.

### 6. Logistics
- `GET /api/logistics/tiers/?category=...&city=...`
- `GET /api/logistics/lanes/?category=...&city=...`
- `GET /api/logistics/areas/?city=...`
All per BASELINE §4. **Known bug carried forward from Step 2 original audit:** the Mini Truck booking flow historically sent `category=mini_truck`, which does not match the backend's real enum values (`truck`/`two_wheeler`/`packers_movers`), silently returning empty results. Verify the exact enum value expected before wiring the Flutter logistics category selector — do not copy a category string from a web page without confirming it against the live enum.

### 7. Booking
- `POST /api/booking/` — see §7, §8, §11
- `GET /api/booking/my-bookings/` — see §9 for technician-field behavior
- `POST /api/booking/{identifier}/cancel/`

### 8. Payments
See §10 in full — **VERIFIED, real Razorpay integration, ready to build.**
- `POST /api/v1/payment/order/` — creates a Razorpay order via `PaymentOrderView`/`payment_gateway.py`; returns the order id and the exact integer `amount` (already converted to Paise) for `razorpay_flutter`.
- `POST /api/v1/payment/webhook/razorpay/` — server-side Razorpay webhook; authoritative source of payment/booking status.

### 9. Live Tracking
- `GET /api/booking/{identifier}/live-location/` (REST fallback)
- `WSS /ws/tracking/{identifier}/` — see §12

### 10. Rescheduling
- `GET /api/customer/bookings/{id}/slots/` — BASELINE mentions this in the screen matrix; **CONTRACT REQUIRES FINAL SOURCE VERIFICATION** for the exact response shape (an earlier pass in this engagement found this to be a stub always returning all slots, not real technician availability — confirm before building a UI that implies live availability)
- `POST /api/customer/reschedules/create/`

### 11. Refunds
- `GET /api/customer/refunds/eligible-bookings/` — BASELINE reference only, not detailed in Step 2's excerpt provided; **CONTRACT REQUIRES FINAL SOURCE VERIFICATION**
- `POST /api/customer/refunds/create/` — see §13 file-handling note on the evidence-upload bug

### 12. Complaints
- `POST /api/booking/complaints/create/`

### 13. Customer Support
- `POST /api/customer-care/tickets/`
- `POST /api/customer-care/tickets/{id}/upload_attachment/`
- `POST /api/customer-care/tickets/{id}/add_message/` — referenced in the Step 3 screen matrix but not detailed with a full contract in the provided Step 2 excerpt — **CONTRACT REQUIRES FINAL SOURCE VERIFICATION**

### 14. Coupons/Discounts
- `POST /api/coupons/apply/` (alias `/api/customer/coupons/validate/`)
- `GET /api/customer/coupons/` — referenced in the screen matrix, not detailed in the Step 2 excerpt provided — **CONTRACT REQUIRES FINAL SOURCE VERIFICATION**
**Known bug carried forward from Step 2 original audit:** an earlier pass found a field-name mismatch between what this endpoint returns and what the (web) frontend reads (`code` vs `coupon_code`), plus some business rules (minimum order value, usage caps) not enforced server-side. Do not assume the API will reject an invalid/overused coupon — treat client-side eligibility display as advisory only.

### 15. Invoice/PDF
- `GET /api/booking/{id}/invoice/` — see §13

### 16. Other customer-facing APIs
- `GET /api/customer/work-extensions/{token}/`, `POST /api/customer/work-extensions/{token}/decide/` — tokenized, deep-link-only flow (technician requests extra work/cost mid-job; customer approves/declines). BASELINE (Step 3 matrix) only — **CONTRACT REQUIRES FINAL SOURCE VERIFICATION**.
- `POST /api/feedback/{token}/` — post-service rating, tokenized link.
- `GET /api/settings/legal/` — static legal content, or embed markdown client-side instead; low priority to wire against the API.

**Explicitly web-only / admin, excluded from the customer app** (BASELINE, consistent with the earlier full audit's Part B): everything under `/api/admin/*`, `/api/settings/service-zones/*`, `/api/settings/catalog/v2/*` (admin catalog management, distinct from the public packages endpoint above), `/api/customer-care/agents/*`, `/api/reports/*`, `/api/trial/*`.

---

# 15. COMPLETE MOBILE SCREEN INVENTORY (organized from Step 3, not re-audited)

The 10 screens documented in Step 3 map onto the 21 requested categories as follows. Where a requested category is not a distinct screen in Step 3, that is stated explicitly rather than inventing a new one.

| # | Requested category | Step 3 screen | Notes |
|---|---|---|---|
| 1 | Phone Authentication | Screen 1 (`PhoneAuthScreen`) | — |
| 2 | OTP Verification | Screen 1 (`OtpVerificationScreen`) | Same screen family as #1 |
| 3 | Profile Completion | Screen 2 (`ProfileCompletionScreen`) | — |
| 4 | Home / Category Discovery | Screen 3 (`HomeScreen`) | — |
| 5 | Service Detail | Screen 4 (`ServiceDetailScreen`) | — |
| 6 | Package/Add-on Selection | Screen 4 (`PackageSelectorSheet`) | Same screen family as #5 |
| 7 | Logistics Booking | Screen 5 (`LogisticsBookingScreen`) | — |
| 8 | Saved Addresses | Screen 6 (`AddressListScreen`/`AddAddressMapScreen`) | — |
| 9 | Booking Checkout | Screen 7 (`BookingCheckoutScreen`) | Payment sub-step: VERIFIED real Razorpay integration, §10 |
| 10 | Live Tracking | Screen 8 (`LiveTrackingScreen`) | — |
| 11 | My Bookings | Screen 9 (`MyBookingsScreen`) | — |
| 12 | Booking Detail | Screen 9 (`BookingDetailScreen`) | Same screen family as #11; apply §9 technician-visibility rule here |
| 13 | Reschedule | Screen 9 sub-flow (`RescheduleModalSheet` per the compact matrix) | Contract gaps noted in §14.10 |
| 14 | Refund | Screen 9 sub-flow (`RefundRequestSheet`) | Evidence-upload bug, §13 |
| 15 | Complaints | Screen 10 (`CustomerCarePage`/complaint flow) | — |
| 16 | Customer Support | Screen 10 (`SupportCenterScreen`) | — |
| 17 | Ticket Detail / Messaging | Screen 10 (`TicketChatScreen`, per the compact matrix) | Contract gap noted in §14.13 |
| 18 | Feedback / Rating | Screen 10 (`FeedbackModal`/`FeedbackPage`) | — |
| 19 | Invoice/PDF | Sub-action within Screen 9 (`GET .../invoice/`) | Not a standalone screen — a document viewer/share action from Booking Detail |
| 20 | Legal/Policy screens | **Not present as a distinct screen in Step 3.** | Step 3's compact matrix lists `TermsPage.jsx`/`PrivacyPage.jsx`/`CancellationRefundPage.jsx` → `LegalPolicyScreen` only in the summary table, not detailed in the screen-by-screen section. Build as static content or a simple WebView/markdown screen — no meaningful API contract beyond `GET /api/settings/legal/` (unverified, see §14.16). |
| 21 | Additional screens found in Step 3 | `CustomerDecisionPage.jsx` → `WorkExtensionDecisionScreen` (compact matrix only, not detailed screen-by-screen — deep-link/tokenized flow, see §14.16) | |

For each screen's full purpose/actions/validation/states detail, refer to Step 3's screen-by-screen section (Screens 1–10) — it is not repeated here. The corrections below apply on top of that document:

- **Screen 8 (Live Tracking):** apply the corrected WS reconnect backoff timing from §12 (max ~8s, not 30s) and the confirmed `?token=` query-param auth pattern.
- **Screen 9 (My Bookings / Booking Detail):** apply the `available_actions`-driven button rule (§7) and the technician-visibility inconsistency (§9) — Booking Detail may reveal technician info earlier in the lifecycle than the My Bookings list does.
- **Screen 7 (Booking Checkout):** the payment sub-step follows §10's VERIFIED real Razorpay integration via `razorpay_flutter`.

---

# 16. WEB → MOBILE FUNCTIONAL PARITY

Goal: **functional parity, not pixel-by-pixel recreation.** Every existing customer-facing capability from the web app either has a Flutter equivalent above, or is explicitly excluded below with justification — nothing is silently dropped.

| Web feature | Flutter equivalent | Status |
|---|---|---|
| Phone/OTP login + Google OAuth | Phone/OTP screens + Google Sign-In | Included |
| Home category browsing | Home screen | Included |
| Service/package/add-on selection | Service Detail + Package Selector | Included |
| Logistics booking (truck/2-wheeler/movers) | Logistics Booking screen | Included |
| Saved addresses | Address List/Add screens | Included |
| Booking checkout + coupon apply + payment | Booking Checkout screen | Included — payment fully included, VERIFIED real Razorpay integration (§10) |
| Live tracking (map + WS) | Live Tracking screen | Included |
| My Bookings / booking detail / invoice | My Bookings + Booking Detail screens | Included |
| Reschedule / Refund | Reschedule/Refund sheets | Included (contract gaps flagged, §14) |
| Complaints / Support tickets / Feedback | Support Center + Ticket Chat + Feedback | Included |
| Work-extension decision (deep link) | Work Extension Decision screen | Included, deep-link entry only |
| Legal/policy pages | Static/WebView screen | Included, no dedicated screen spec exists yet — build as generic content viewer |
| Staff/admin login and every admin-console screen (dashboard, catalog management, marketing, customer analytics, customer care agent console, settings, reports, trial management) | **Excluded** | Not customer-facing; belongs to the web admin console, out of scope for a customer Android app |
| Password-based (non-OTP) account login | **Excluded** | Customer accounts are OTP/Google only per the verified auth flow — no password login exists for customers to port |

---

# 17. FLUTTER ARCHITECTURE (PROPOSED)

Layered, unidirectional data flow. Deliberately not over-engineered — four layers, no more:

```
Presentation (Screens, Widgets, Controllers/Notifiers)
    ↓ watches / dispatches
Domain (Entities, minimal — this app has little business logic to model since the server owns it)
    ↓ implements
Data (Repositories; Remote data sources over Dio; local cache where needed)
    ↓ calls
Core Infrastructure (Dio client + Response Normalizer, WebSocket client, Secure Storage)
```

The Domain layer should stay thin — per the guardrails in Sections 7–9, this app's job is to render server-computed state (`available_actions`, `status`, technician presence), not to reimplement business rules. Don't build an elaborate domain-entity layer that re-derives things the backend already computed.

---

# 18. RECOMMENDED FLUTTER FOLDER STRUCTURE

```
lib/
  core/
    network/          # Dio client, response normalizer, interceptors (auth, error, logging)
    storage/           # secure token storage, non-sensitive local cache
    websocket/          # WS client wrapper (reconnect, heartbeat, state)
    errors/             # typed exceptions/failures
    utils/              # formatters (money, date), validators (phone, OTP)
  config/
    env.dart             # API_BASE_URL / WS_BASE_URL per build flavor
  routing/
    app_router.dart      # route table + guards
  shared/
    widgets/              # buttons, cards, loading/empty/error state widgets
    theme/                  # design tokens (see calm-utility-design skill for visual system, if adopted)
  features/
    auth/                    # phone entry, OTP verify, profile completion
    home/                     # category discovery
    catalog/                  # service detail, package/add-on selection
    logistics/                 # truck/2-wheeler/movers booking
    addresses/                  # saved address list/add/edit
    booking/                     # checkout, my bookings, booking detail
    payments/                     # payment sub-flow — real Razorpay integration via razorpay_flutter, per §10 (VERIFIED)
    tracking/                      # live tracking screen + WS integration
    support/                        # tickets, complaints, feedback, work-extension decision
    profile/                         # account settings
  main.dart
```

---

# 19. STATE MANAGEMENT (PROPOSED)

Riverpod (or Bloc, equivalent trade-off) with a clear split:

- **Server state** (catalog, bookings, tracking data) — fetched via repositories, cached with standard invalidation (e.g., refetch on pull-to-refresh, on screen focus for active bookings).
- **Client/UI state** (form inputs, selected cart items before submission, current step in a multi-step flow) — local, ephemeral, not persisted beyond the flow.
- **Auth state** (access token presence, current user) — a single source of truth read by the router guard and every authenticated screen; must reflect the real backend "no working refresh yet" limitation from §4.2 (i.e., a 401 anywhere should route to re-authentication, not spin forever waiting on a refresh call that won't succeed).
- **Active booking / tracking state** — its own scope, since it's the one place a WebSocket connection's lifecycle needs to be modeled explicitly (connected / reconnecting / disconnected-fallback-polling).

---

# 20. NAVIGATION (PROPOSED)

- **Initial route:** Home (per §11/§7, guest booking must remain reachable without authentication).
- **Unauthenticated flow:** phone entry → OTP verify → (if `profile_complete == false`) profile completion → Home.
- **Guest booking flow:** Home → Service selection → Booking Checkout, **no login gate inserted**, per §11.
- **Booking flow:** Checkout → (payment sub-step per §10) → confirmation → My Bookings.
- **Tracking flow:** My Bookings/Booking Detail → Live Tracking (also reachable via a deep link carrying a tracking token, matching the web app's public `/track/...` pattern).
- **Support flow:** Support Center → Ticket Chat / Complaint form / Feedback (feedback and work-extension decision both also reachable via deep link with a token, matching their tokenized web routes).
- **Deep linking:** at minimum, support the tracking-token and feedback-token and work-extension-token link shapes, since all three are explicitly token-in-URL flows on the web side (not tied to being logged in) — a customer clicking an SMS/email link should land directly on the right screen without navigating the app shell first.

Do not create an authentication wall anywhere that contradicts a confirmed `AllowAny` backend permission (booking creation, catalog browsing, tokenized flows).

---

# 21. MOBILE SECURITY

- **Token storage:** platform secure storage (Android Keystore-backed) — never plain shared-preferences-equivalent storage for tokens.
- **Transport:** HTTPS/WSS only, always — no cleartext fallback.
- **No secrets in Flutter source:** no database credentials, no VPS credentials, no Django `SECRET_KEY`, no backend service credentials, no Razorpay *secret* key — only the client-safe Razorpay `key_id` returned by `POST /api/v1/payment/order/` (§10) ever belongs in the app; the Razorpay secret key must never appear in Flutter source.
- **No direct database/Redis access** — enforced structurally by the architecture (Section 2); Flutter has no code path that could reach them.
- **Certificate handling:** standard OS certificate validation; do not disable certificate pinning/validation for convenience during development and ship that build.
- **Logging:** never log tokens, OTP codes, or full request/response bodies containing auth headers in production builds.
- **Token expiration handling:** given §4.2's confirmed refresh gap, the app must handle "access token expired, refresh not possible" as a first-class state — force re-authentication cleanly rather than looping or crashing.
- **Logout:** must clear all locally stored tokens and any cached user-scoped data (bookings, addresses) from device storage.

---

# 22. GOOGLE MAPS / LOCATION

Required for: address search/geocoding (Saved Addresses, Booking Checkout), current-location capture (Address Add flow), map pin placement, pickup/drop location selection (Logistics Booking), live technician marker + route (Live Tracking).

**BASELINE (Step 1 §18):** Google Maps Geocoding/Places/Distance Matrix APIs and Google OAuth are used server-side and (per the web app) client-side with a **mobile-safe, restricted API key** — never the same key/secret used for server-side billing-sensitive calls. **Antigravity rule:** provision a separate Android-restricted (package name + SHA-1 fingerprint restricted) Google Maps API key for the Flutter app; never reuse a server-side key, and never embed any Google API *secret* (only public/restricted client keys belong in the app).

ETA display and ETA calculation itself should come from the backend/tracking payload where available (per §12) rather than being recomputed client-side from raw coordinates, to stay consistent with what the web app shows.

---

# 23. NOTIFICATIONS

**Push Notification Status: UNKNOWN / REQUIRES BACKEND VERIFICATION.** BASELINE (Step 1 §16, §5 item 2) states the backend currently notifies via email/SMS and WebSocket only — **no FCM/APNs device-token registration capability was found or confirmed anywhere in this engagement's source reads.** Do not claim push notifications are implemented, and do not build a Flutter push-notification feature against a backend endpoint that doesn't exist.

If background push is required for production launch, the backend needs (at minimum): a device-token registration endpoint, a push-sending integration (FCM for Android), and trigger points wired into the relevant booking/ticket lifecycle events. This is backend work, not something Flutter can compensate for alone — see Section 25.

---

# 24. TESTING STRATEGY (PROPOSED)

- **Unit tests:** money-parsing normalizer (mixed number/string inputs, §6), response-envelope normalizer (all four shapes, §5), validators (phone/OTP format).
- **Repository/API tests:** mock Dio responses for each of the four envelope shapes; assert the normalizer produces a consistent result for each.
- **Model parsing tests:** booking DTO parsing with `available_actions` present/absent, technician object present/null/partial (§9), the `599.0`-fallback signal (§8).
- **Authentication tests:** full OTP request→verify→profile-complete happy path; expired/invalid OTP; the confirmed refresh-failure path (§4.2) routing correctly to re-authentication rather than hanging.
- **Booking flow tests:** guest booking (no auth) succeeds; `available_actions`-driven button visibility across a few representative statuses.
- **WebSocket tests:** connect/disconnect/reconnect-with-backoff, fallback-to-polling trigger and recovery.
- **Widget tests:** loading/empty/error states for each screen in Section 15.
- **Integration tests:** at least one full booking-to-tracking-to-completion flow against a staging backend.
- **Critical negative cases:** booking creation with malformed `cart_data` response (§8), technician object absent, Razorpay payment-failure/cancellation path (§10), 401 with no valid refresh path.
- **Release build testing:** verify no debug logging of tokens/secrets ships in the release APK; verify `API_BASE_URL`/`WS_BASE_URL` are correctly baked to production values, not a dev default.

---

# 25. IMPLEMENTATION PHASES

| Phase | Scope | Depends on |
|---|---|---|
| 1 | Flutter project foundation — folder structure, theme shell, env config | — |
| 2 | Networking + response normalization (§5) + money parsing (§6) | Phase 1 |
| 3 | Authentication + secure token storage, including the confirmed refresh-gap handling (§4.2) | Phase 2 |
| 4 | Home + catalog browsing | Phase 3 (guest-accessible, but auth shell should exist first) |
| 5 | Service/package/add-on selection | Phase 4 |
| 6 | Addresses + logistics booking | Phase 3 (addresses need auth) + Phase 4 (logistics needs catalog patterns) |
| 7 | Booking + checkout (excluding payment) | Phases 5–6 |
| 8 | Payment — **no longer blocked.** VERIFIED real Razorpay integration (§10); build `razorpay_flutter` checkout against `POST /api/v1/payment/order/` and the webhook-driven status flow. | Phase 7 |
| 9 | My Bookings + Booking Detail, `available_actions`-driven UI (§7), technician-visibility handling (§9) | Phase 7 |
| 10 | Live tracking + WebSocket (§12) | Phase 9 |
| 11 | Support + complaints + feedback + work-extension decision | Phase 3 (auth) — mostly independent otherwise |
| 12 | PDF/media/file handling (§13) | Phase 9 (invoice) + Phase 11 (attachments) |
| 13 | Testing + production hardening (§24) | All prior phases |

---

# 26. BACKEND CHANGES REQUIRED

| Change | Reason | Priority | Current/Future | Required Before Mobile Production? |
|---|---|---|---|---|
| Body-token refresh support on `POST /api/auth/refresh/` | Cookie-only refresh cannot work for a native client (§4.2, VERIFIED) | HIGH | Future — not implemented | **Yes** — without it, sessions cannot silently renew; users get logged out on every access-token expiry |
| Return `access`/`refresh` in JSON on `POST /api/auth/customer/google/` | Cookie-only tokens cannot be consumed by a native client (§4.2a, VERIFIED) | HIGH | Future — not implemented | **Yes** — without it, Google Sign-In cannot complete on Flutter |
| Push notification infrastructure (device token registry + FCM sending) | Confirmed absent (§23); required if background push is a launch requirement | MEDIUM (depends on product requirement) | Future — not implemented | Only if push is a hard launch requirement; otherwise defer |
| Refund evidence file processing (`request.FILES` currently ignored) | Confirmed bug (§13); silently drops customer-submitted evidence | MEDIUM | Current bug | No — can ship with the evidence step disclosed/omitted, but should be fixed soon after |
| Expose `subtotal_amount`/`discount_amount`/`final_amount` on booking serializers | Confirmed absent from all serializers (§8); customers can't see their discount breakdown post-booking | LOW–MEDIUM | Current gap | No — cosmetic/informational gap, not a functional blocker |
| Fix booking-total fallback to avoid a silent `599.0` default | Confirmed data-integrity risk (§8) | MEDIUM | Current bug | No, if Flutter implements the defensive "amount unavailable" handling in §8 — but should be fixed regardless |
| Confirm/fix cart_data-based ticket-search or logistics category-enum mismatches (carried forward from earlier audit passes) | Silent empty results on some logistics category filters | LOW–MEDIUM | Current bug | No — verify the correct enum value before wiring, per §14.6 |

---

# 27. KNOWN RISKS

- **Refresh-token cookie dependency (§4.2)** — highest-priority risk; without the backend change, mobile sessions cannot silently renew.
- **Google login cookie-only tokens (§4.2a)** — without the backend change, Google Sign-In cannot deliver usable tokens to Flutter's secure storage.
- **Inconsistent response envelopes (§5)** — four distinct shapes; a missed case in the normalizer will surface as a parsing crash somewhere in the app, likely intermittently (different endpoints hit different shapes).
- **Mixed money serialization (§6)** — a field assumed to always be a number (or always a string) will throw or silently misparse the first time it isn't.
- **Booking-total silent fallback (§8)** — a customer could be shown a wrong/generic price with no visible error.
- **Server-driven `available_actions` not yet wired into any client** — if Flutter derives action buttons from `status` instead, buttons will eventually call an endpoint the server rejects.
- **Technician List/Detail visibility inconsistency (§9)** — a subtle UX bug where the same booking looks like it has "no technician yet" in one screen and a real technician in another.
- **Push notification uncertainty (§23)** — if push is assumed to exist and isn't built, the app will silently fail to notify users of booking status changes while backgrounded.
- **Incomplete contracts for several endpoints** (§14, tagged "CONTRACT REQUIRES FINAL SOURCE VERIFICATION") — building against an unverified, possibly-inaccurate contract risks the same class of error that the payment and Google-login sections surfaced before their Step 8 verification.
- **VPS/domain configuration accepted on instruction, not re-probed this session** (§2) — Step 4's live probe of the *previous* stated domain found connectivity issues; this session did not re-run that probe against the newly stated authoritative facts. Low risk given your explicit confirmation, but worth a final smoke test before Phase 1 kicks off.

---

# 28. UNKNOWN / NEEDS VERIFICATION

- Exact fields returned by `POST /api/auth/customer/otp/verify/` beyond `auth_token`/`access`/`user` (§4.1) — `refresh`, `refresh_token`, `customer_id`, `profile_complete` are BASELINE-only, not independently re-confirmed against the serializer/view source this session.
- Exact contract for the standalone customer profile-edit endpoint(s) (`PATCH /api/auth/profile/` vs `PATCH /api/auth/customer/profile/update/`) and which one is canonical for the mobile Edit Profile screen.
- Exact response shape of `GET /api/customer/bookings/{id}/slots/` — an earlier engagement pass suggested this may be a stub returning all slots regardless of real availability; not re-confirmed this session against the current backend state.
- Exact contract for `GET /api/customer/refunds/eligible-bookings/`, `POST /api/customer-care/tickets/{id}/add_message/`, `GET /api/customer/coupons/`.
- Exact contract for `GET /api/customer/work-extensions/{token}/` / `POST .../decide/` and `GET /api/settings/legal/`.
- Whether push notification infrastructure is a hard launch requirement (product decision, not a technical unknown) — if yes, the backend work in §26 is a hard blocker; if no, it can be deferred.
- Full VPS/systemd/IP detail in Section 2 — carried forward from BASELINE, not independently re-verified this session; irrelevant to Flutter's own code but worth confirming with whoever owns the VPS before any infrastructure-adjacent decisions (e.g., certificate renewal cadence) are made.

---

# 29. ANTIGRAVITY DEVELOPMENT RULES

1. Use Flutter. Do not substitute React Native or Expo.
2. Use the production API/WS URLs from Section 3 exactly as given — do not fall back to the legacy `/Caltrack` configuration under any circumstance.
3. Call the existing backend APIs; never reimplement pricing, the booking state machine, or coupon logic client-side.
4. Never connect directly to the database or Redis.
5. Never modify backend business rules without explicit instruction from the project owner.
6. Never invent an API request/response contract. Where this document says "CONTRACT REQUIRES FINAL SOURCE VERIFICATION," stop and get that verification before building against it — do not guess a plausible-looking schema.
7. Never assume every response uses the same envelope (§5) — always go through the normalizer.
8. Never assume all money fields share one JSON type (§6) — parse defensively per field.
9. Use `available_actions` from the server to drive booking action buttons (§7); do not derive availability purely from `status`.
10. Preserve guest booking — no login wall before `POST /api/booking/` (§11).
11. Treat refresh-token body support as a backend prerequisite, not an existing feature (§4.2) — build the failure path, not a fantasy success path.
12. Payment is VERIFIED as a real Razorpay integration (§10) — build `razorpay_flutter` against `POST /api/v1/payment/order/`; never independently compute Paise from Rupees client-side.
13. Never fabricate technician data under any circumstance (§9).
14. Never use the legacy `caldimproducts.com`/`/Caltrack` production configuration.
15. Maintain functional parity with the customer web application per Section 16 — every capability is either built or explicitly and visibly marked excluded.
16. Preserve existing backend behavior; do not propose or make backend changes beyond what's listed in Section 26, and do not make even those without explicit approval.
17. Ask for clarification rather than guessing whenever source evidence conflicts — Section 10 is the model for how to handle this: state both positions, name the stronger evidence, and stop rather than pick one silently.

---

# 30. FINAL EXECUTIVE SUMMARY

**FINAL MOBILE READINESS: READY WITH BACKEND CHANGES.**

The architecture, screen inventory, and the API surface — including payment — are now well-understood and implementation-ready (Phases 1–13 in Section 25 have no unresolved contract blocker). Two backend changes gate full production readiness; payment is no longer one of them.

**CURRENT BACKEND CHANGES (genuine, not stylistic):**
1. Customer Google login (`POST /api/auth/customer/google/`) must return `access` + `refresh` tokens in JSON, not cookies only (§4.2a).
2. Refresh endpoint (`POST /api/auth/refresh/`) must accept the refresh token in a JSON body and return refreshed tokens, not cookie-only (§4.2).

**PAYMENT: VERIFIED REAL RAZORPAY INTEGRATION.** `POST /api/v1/payment/order/` and `POST /api/v1/payment/webhook/razorpay/` are confirmed real and implemented — no backend payment work is required, and Phase 8 is no longer blocked (§10).

**KNOWN RISKS:** see Section 27 in full — envelope inconsistency, mixed money types, the booking-total fallback, the List/Detail technician-visibility difference, and the two cookie-only token flows above are all real but all have a documented handling strategy; they degrade gracefully or are scheduled backend fixes rather than launch blockers, aside from the two items above.

**UNKNOWN ITEMS:** see Section 28 in full — a handful of endpoint contracts remain marked "CONTRACT REQUIRES FINAL SOURCE VERIFICATION."

**IMPLEMENTATION ORDER:** Phases 1–13 as laid out in Section 25, in order — **Phase 8 (Payment) is no longer held back** and can proceed alongside the rest of the sequence.
