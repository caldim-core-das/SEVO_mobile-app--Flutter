# MASTER ANTIGRAVITY PROMPT — CALSERVICES MOBILE PRODUCTION INTEGRATION REPAIR
### Paste this entire document as your prompt to Antigravity, inside the `calservices_customer` workspace.

---

## 0. WHO YOU ARE AND WHAT THIS DOCUMENT IS

You are the senior engineer responsible for taking the CalServices Customer Flutter Android app from "builds and installs" to "genuinely production-connected." You already completed 13 development phases per the project's own tracking documents. **The current problem is not new development — it is production integration and real-device runtime correctness**, exactly as scoped below.

This prompt was prepared by an external audit pass that read your project's own documentation (`CalServices_Mobile_Handover_Bible.md`, `docs/ANTIGRAVITY_IMPLEMENTATION_PLAN.md`, `docs/IMPLEMENTATION_STATUS.md`, `docs/BACKEND_CHANGE_REQUESTS.md`) and the actual Dart source in `lib/`, and separately fetched and read the real backend source in the sibling web repository, specifically to avoid handing you a generic "go investigate everything" prompt. **Three of the seven reported problems already have a confirmed, source-verified root cause below — do not re-derive these from scratch, verify them live and fix them.** The remaining problems get the same forensic method, pointed at the exact files to start from. Do not treat any "CONFIRMED" finding below as beyond question, either — confirm it live on the device and in a fresh read of the current source before you fix it, since source may have moved since this audit.

Read, in full, before making any change:
1. `CalServices_Mobile_Handover_Bible.md` (project root) — the authoritative backend/API contract reference.
2. `docs/ANTIGRAVITY_IMPLEMENTATION_PLAN.md`, `docs/IMPLEMENTATION_STATUS.md`, `docs/BACKEND_CHANGE_REQUESTS.md`.
3. All 10 skill files under `.agents/skills/*/SKILL.md`.
4. This document, in full, before touching any code.

**Documentation inconsistency to reconcile as part of this work:** `docs/IMPLEMENTATION_STATUS.md`'s BCR table (BCR-001=refresh, BCR-002=Google login JSON tokens, BCR-003=refund evidence, BCR-004=push notifications) does **not** match the actual `docs/BACKEND_CHANGE_REQUESTS.md` file (BCR-001=refresh — consistent — but BCR-002=`/mockups/` static file 404s, BCR-003=`title` field alias, BCR-004=`dev_otp` leaking in production responses). These are two different numbering schemes for overlapping-but-different issues. Reconcile them into one authoritative BCR list as part of your documentation updates (Section 9 below) — do not silently pick one and ignore the other; the mockups-404, refund-evidence, Google-login, and dev_otp-leak issues are all real and all need tracking.

---

## 1. PROJECT FACTS (already verified — do not re-confirm unless something below contradicts what you find)

| Fact | Value |
|---|---|
| Flutter project | `D:\Caldim\Caldim\calservices_mobile\calservices_customer` |
| Production web | `https://customer.caldimservices.online` |
| Production API | `https://customer.caldimservices.online/api` |
| Production WS | `wss://customer.caldimservices.online/ws` |
| Flutter / Dart | 3.47.1 / 3.13.1 |
| Target device | Android 13 / API 33, connected via USB |
| State management | Riverpod |
| HTTP client | Dio, single `ApiClient` in `lib/core/network/api_client.dart` |
| Routing | go_router, `lib/routing/app_router.dart` |
| Token storage | `flutter_secure_storage`, `lib/core/storage/secure_storage.dart` |
| Backend framework | Django REST Framework — the app that owns `/api/catalog/*`, `/api/auth/*`, etc. lives in the `service_requests` and `accounts` Django apps of the sibling backend repo. You will need read access to that backend repo (ask the user for its path if you don't already have it mapped) to complete Problems 4-7 with the same rigor as 1-3 below — do not guess backend behavior you haven't read. |

---

## 2. ALREADY-CONFIRMED ROOT CAUSES (verify live, then fix)

### 2.1 — PROBLEM 2 (Category → Service hierarchy wrong) — ROOT CAUSE CONFIRMED

**This is a query-parameter name AND type mismatch between Flutter and the real backend view — verified by reading both sides.**

- Flutter's `CatalogRepository.getServicesByCategory()` (`lib/features/catalog/data/catalog_repository.dart`) calls `GET /catalog/services/` with query parameter **`category`** set to the category **slug** (a string, e.g. `"ac-and-appliance"`).
- The real backend view, `CatalogServiceListView.get()` (Django `service_requests/views.py`), reads the filter value with `cat_id = request.GET.get('category_id') or ''` — the parameter name is **`category_id`**, not `category`, and it is filtered as `qs.filter(service__category_id=cat_id)` — a **numeric** `CatalogCategory` primary key, not a slug.
- Because the parameter name doesn't match, `cat_id` is always empty on every request Flutter makes, so `if cat_id:` is never true, the filter is **never applied**, and the endpoint returns **every `Package` across every category, unfiltered** — this is exactly the reported symptom ("listing category-level items / unrelated category lists" instead of the selected category's services).
- The backend's `CatalogServiceSerializer` does return a `category_slug` field in each item (`source="service.category.slug"`), and a `category` field that is actually the numeric category id (`SerializerMethodField` returning `obj.service.category_id`) — but neither is accepted as a *request* filter parameter by this view; only `category_id` (numeric, exact match) is read from the query string. There is a **separate, different** endpoint, `GET /catalog/sub-services/` (`CatalogSubServiceListView`), that does filter by `category_slug` — but it returns `Service` (sub-service) objects, not `Package` objects, and is not what `CategoryDetailScreen` currently calls.
- Flutter's own `Category` model (`lib/features/catalog/domain/catalog_models.dart`) already parses `id` (`int`) from the categories list response — the numeric id the backend needs is already available client-side, just not being sent.

**Required fix:**
1. In `CategoryDetailScreen` (`lib/features/catalog/presentation/screens/category_detail_screen.dart`), the screen already resolves `currentCategory` (which has `.id`). Thread that numeric id — not the slug — through to the repository call.
2. Update `CategoryServicesParam` (`lib/features/catalog/domain/catalog_providers.dart`) to carry `categoryId` (int) instead of / alongside `categorySlug`.
3. Update `CatalogRepository.getServicesByCategory()` to send `queryParameters: {'category_id': categoryId.toString(), ...}` — matching the verified backend contract exactly. Keep `categorySlug` only if you also need it for the subcategory/`sub-services` call path (see below) — do not conflate the two endpoints.
4. Re-examine `CategoryDetailScreen`'s subcategory chip row: it reads `currentCategory.subcategories`, populated from a `subcategories` field nested in the `/catalog/categories/` response in the Flutter model — **confirm live whether `CatalogCategorySerializer` (`fields = '__all__'` on the `CatalogCategory` model) actually returns a nested `subcategories` array, or whether "subcategories" in this backend actually means the separate `Service` model reachable only via `GET /catalog/sub-services/?category_slug=...`.** If it's the latter (which the model/view evidence above suggests), the subcategory chips are currently working off a field that's likely always empty, and `CategoryDetailScreen` needs a second data source (the sub-services endpoint) wired in for that row to ever show real subcategories. Don't assume — check what `CatalogCategorySerializer(cats, many=True).data` actually contains for a real category today (Django shell or a live curl is enough).
5. Add a regression test asserting `CatalogRepository.getServicesByCategory` builds a request with `category_id` (not `category`) as the query key.

### 2.2 — PROBLEM 1 (Images missing) — ROOT CAUSE ALREADY DOCUMENTED BY YOUR OWN PRIOR AUDIT, NOT A FLUTTER BUG

Your own `docs/BACKEND_CHANGE_REQUESTS.md` (BCR-002 in that file's numbering) already documents this precisely, from a prior live test:

- Most `/mockups/*.png` requests return **HTTP 200 with `Content-Type: text/html`** — Nginx's SPA catch-all (`try_files $uri /index.html`) is serving `index.html` for image paths it has no static `location` block for. This is a **soft 404**, not a real image response.
- Two images (`vegetables_realistic.png`, `service_building.png`) return correctly as `image/png` — meaning *some* static path is configured correctly and others are missing/misconfigured, not that static serving is entirely broken.
- The Flutter-side image resolution logic, `ImageUrlHelper.resolve()` (`lib/core/utils/image_url_helper.dart`), was read as part of this audit and is **not the bug** — it correctly handles relative paths, `/media/` and `/mockups/` legacy-localhost rewriting, and HTTP→HTTPS upgrade, and the field names it reads (`image`, `image_url` fallback) match the real backend serializer fields (`Package.image`, `Service.image` via `service_image`, confirmed by reading `CatalogServiceSerializer`/`PackageSerializer` in the backend). Do not rewrite this helper as a first response to Problem 1.

**Required work:**
1. Re-run the exact live check BCR-002 describes (`curl -I` or equivalent against a handful of `/mockups/*.png` URLs referenced in current API responses) to confirm this is still true today — infra may have changed since that BCR was written.
2. If confirmed: this is a **backend/Nginx static-file-serving fix**, not a Flutter code fix. Flutter cannot make a server serve files it isn't configured to serve. Document the exact broken vs. working image paths in `docs/IMAGE_LOADING_AUDIT.md` (Section 9 below) and finalize/re-verify the BCR-002 fix recommendation (an Nginx `location /mockups/ { alias ...; }` block, or uploading the missing files — determine which by checking whether the files exist on the server if you have that access; if not, hand both options to the user).
3. Only make a Flutter-side change here if your live re-check finds something *beyond* what BCR-002 already documents (e.g., a field genuinely absent from the API response, a different path pattern than `/mockups/`). Do not "solve" this by touching `ImageUrlHelper` unless you've found a concrete divergence from what's documented above.
4. Add a regression test for `ImageUrlHelper.resolve()` covering: absolute HTTPS URL, relative `/mockups/...` path, `http://` upgrade, `localhost`/`127.0.0.1` legacy rewrite, null/empty input — this is good practice regardless of whether the root cause is server-side, and guards against a regression being introduced by a future well-intentioned "fix" to this file.

### 2.3 — PROBLEM 3 (Email OTP verify fails: "No active or unexpired OTP request found") — STRONGEST CANDIDATE ROOT CAUSE IDENTIFIED, CONFIRM ON DEVICE

Backend source read for this audit (`accounts/services.py`, `accounts/customer_auth.py`) confirms the exact matching logic: `request_otp()` and `verify_otp()` both normalize the identifier the same way (`_normalize_identifier` → lowercase + strip for email) and look up `OTPRequest` rows by `identifier=clean_identifier, channel=channel, is_verified=False, expires_at__gt=now`. This message fires only when **zero rows match that exact filter** — i.e., the `clean_identifier` computed at verify time does not match the one stored at request time (or the 5-minute window has already elapsed, or the row was already consumed).

**A concrete, verified code defect that would produce exactly this symptom:** in `PhoneAuthScreen._handleSendOtp()` (`lib/features/auth/presentation/screens/phone_auth_screen.dart`), the identifier is passed to the OTP-verify screen via raw, unencoded string interpolation into a URL query string:
```dart
context.go('${AppRoutes.otpVerify}?identifier=$identifier&channel=$_channel&resend_after=${result.resendAfterSeconds}');
```
`OtpVerifyScreen` then reads it back via `state.uri.queryParameters['identifier']` (`lib/routing/app_router.dart`). **Dart's `Uri.queryParameters` decodes a literal `+` character in a query string as a space** (the historical `application/x-www-form-urlencoded` convention, which `Uri`'s query decoder follows by default) **— and this identifier is never passed through `Uri.encodeQueryComponent` before being embedded in the URL.** Any email address containing a `+` (extremely common — Gmail "plus addressing," e.g. `name+promo@gmail.com`) will arrive at `OtpVerifyScreen` with the `+` silently turned into a space. `verify_otp()` then normalizes *that* corrupted string, producing a `clean_identifier` that does not match the row `request_otp()` stored — zero rows match — exactly the reported error. The same class of corruption applies to any other character that isn't URI-safe unencoded (`&`, `#`, `%`, space) if present in an identifier.

**Required work:**
1. Confirm on the physical device: request an OTP with an email address containing a `+` (or reproduce with whatever email the user actually tested — ask if you don't know it), and use `adb logcat` plus temporary (dev-only, never committed) request logging to compare the exact `identifier` string sent in the `/auth/customer/otp/request/` POST body against the one sent in `/auth/customer/otp/verify/`. If they differ, this is your confirmed root cause. If they're identical even with a `+` in the address, the bug is elsewhere (check timing — did more than 5 minutes elapse between request and verify — and check `attempt_count`/resend behavior) and you must keep investigating rather than assuming this fix resolves it.
2. **Fix:** stop passing the identifier through the URL query string as a bare interpolated value. Either (a) wrap it with `Uri.encodeQueryComponent(identifier)` when building the `context.go(...)` URL, or — the more robust fix, since it removes an entire class of URL-encoding bugs for any future field added to this route — (b) pass the identifier via go_router's `extra` parameter (a typed object passed in-memory between routes, never encoded/decoded through a URL string) instead of a query parameter. Prefer (b).
3. Apply the same audit to every other place in the app that builds a `context.go`/`context.push` URL by string-interpolating user-supplied or backend-supplied text (search the whole `lib/routing` and every `context.go(` call site) — this is a systemic pattern risk, not a one-off.
4. Add regression tests: one asserting the identifier round-trips unchanged through the route (including a `+`-containing and an `&`-containing test value), and one integration-style test (or documented manual real-device test, since this needs a live email inbox) for the full request→verify flow with a plus-addressed email.
5. Separately, `docs/BACKEND_CHANGE_REQUESTS.md`'s BCR-004 (its numbering) documents that production OTP-request responses leak `dev_otp` (the actual OTP code) in the JSON body outside of `DEBUG`/test environments — re-verify this live too; if still true, it's a real security issue independent of Problem 3, and should stay tracked, not get lost in the OTP-verify investigation.

---

## 3. PROBLEM 4 — SESSION / AUTHENTICATION FAILURE ("UnauthorizedError: Session expired") — PARTIALLY ANALYZED, ONE CONFIRMED GAP + ONE KNOWN BACKEND BLOCKER

Two separate things are true here, and you must not conflate them:

**(a) Known, already-tracked backend blocker (BCR-001):** `POST /api/auth/refresh/` currently only reads the refresh token from an httpOnly cookie, which a native Flutter client can never set. Your `AuthInterceptor` (`lib/core/network/auth_interceptor.dart`) already correctly anticipates this — on a 401 it calls `POST /auth/refresh/` with `{'refresh': refreshToken}` in the JSON body (the *future* contract), which will keep failing until BCR-001 ships server-side, at which point it clears tokens and calls `onAuthFailure`. This part of the code is arguably correct-for-today given the backend gap — re-verify BCR-001 is genuinely still unshipped (a live `POST /api/auth/refresh/` call with a valid refresh token in the JSON body, no cookie, should currently 401) before assuming it's the whole story.

**(b) A separate, real code defect independent of BCR-001, confirmed by reading `AuthInterceptor.onError()`:** even in the success path — i.e., even after BCR-001 ships and the refresh call actually returns new tokens — this interceptor has **no retry logic**. It calls `dio.post('/auth/refresh/', ...)`, and whether that call succeeds or throws, it falls through to `handler.next(err)` and returns the **original 401** to the caller. New tokens, if the refresh call succeeded, are never even saved (there's no code path that calls `storage.setAccessToken(...)` on the refresh response), let alone used to retry the original failed request. This means the flow the user described as required — `401 → REFRESH → SAVE NEW TOKENS → RETRY ORIGINAL REQUEST` — is **not implemented at all**, structurally, regardless of BCR-001's status. Today it's invisible because refresh always fails anyway; the moment BCR-001 ships, this becomes the actual bug that keeps producing spurious "Session expired" errors even though a valid refresh succeeded moments earlier.

**Required fix:**
1. Rewrite `AuthInterceptor.onError()` to: on 401, attempt refresh; on refresh success, persist the new access/refresh tokens via `SecureStorage`, then **re-issue the original failed request** (Dio supports this — clone `err.requestOptions`, update its Authorization header with the new token, and resolve the interceptor chain with that retried response) instead of returning the stale 401. Only call `onAuthFailure` (force logout) when refresh itself fails.
2. Guard against a refresh storm: if multiple requests 401 concurrently, only one refresh call should fire and the rest should await its result (there's a `_isRefreshing` bool already present but it currently only prevents re-entrant refresh calls, not queued retry of the requests that arrived while a refresh was in flight — check whether that's sufficient or whether requests that hit the `_isRefreshing == true` branch are simply failing outright, which would be its own bug).
3. Once this is correct, re-test the screens reported broken (Saved Addresses, Select Service Address, booking flows) — per Problem 5 below, treat their "Session expired" symptom as *downstream* of this fix, not a separate root cause, unless your testing shows otherwise.
4. Never log raw access/refresh tokens, OTP codes, or the Razorpay secret — mask them in any temporary debug logging you add during this investigation, and remove or gate all debug logging behind `kDebugMode` before finishing.

---

## 4. PROBLEM 5 — ADDRESS FLOW

Treat this as **likely downstream of Problem 4's fix**, not an independent root cause, but confirm rather than assume:
1. After fixing the `AuthInterceptor` retry logic (Section 3), re-test the full address flow end-to-end: Saved Addresses list → Add Address → Edit → Delete → Set Default → Select Address → serviceability check → checkout, on the real device, logged in with a session old enough that at least one access-token expiry occurs mid-flow.
2. If "Session expired" errors persist after the Section 3 fix, then and only then investigate `AddressRepository` (`lib/features/addresses/data/address_repository.dart`) and `AddressNotifier` (`lib/features/addresses/domain/address_notifier.dart`) for a second, independent cause — e.g., an address screen bypassing `ApiClient`/`AuthInterceptor` entirely, a stale Riverpod provider not re-fetching after re-auth, or a genuine backend contract mismatch on one of the address endpoints. Do this by comparing each address endpoint's Flutter call shape against the real backend view (same method as Sections 2.1-2.3) — not by patching each screen individually. Fix the common root cause once, not five times.

---

## 5. PROBLEM 6 — BOOKING FLOW

Apply the same forensic method used in Section 2 across the full booking journey (Home → Category → Service → Service Detail → Add to Cart → Address → Serviceability → Slot → Checkout → Booking Creation → Payment → Booking Detail):

1. For each step, get the real backend view function and serializer (Django source, `service_requests/views.py` and `serializers.py` are the primary files based on what this audit found — `BookingCreateView`, `ServiceRequestPublicCreateSerializer`, and related classes) and compare field-for-field against what the corresponding Flutter repository/model sends and expects. Do not trust the Handover Bible's booking section as sufficient by itself where it says "CONTRACT REQUIRES FINAL SOURCE VERIFICATION" — read the actual source for those specific gaps.
2. Pay particular attention to `available_actions` (server-computed; drive all booking action buttons from it, never derive availability from `status` alone — this was confirmed correct architecture in the Handover Bible from prior source reads, but confirm the Flutter booking screens actually implement it that way today rather than assuming).
3. Pay particular attention to money fields: the Handover Bible documents a mixed-type risk (some money fields are JSON numbers, some are DRF-stringified decimals) and a specific `599.0` silent-fallback bug in `get_base_amount()`. Confirm the Flutter `checkout_screen.dart`/`booking_detail_screen.dart` actually parse every money field defensively and detect the `599.0` fallback case, rather than assuming the money-parsing utility handles it uniformly.
4. Payment: per the Handover Bible, `POST /api/v1/payment/order/` is a **verified real Razorpay integration** (not a mock) — confirm the Flutter `payment_repository.dart`/`payment_controller.dart` use the `amount` field verbatim (never re-multiplied by 100) and treat the server-side webhook-confirmed status as authoritative over the client-side Razorpay SDK callback, per the Handover Bible §10.
5. Build the comparison table specified in Section 7 below for every step of this flow before writing any fix.

---

## 6. PROBLEM 7 — CATALOG DATA / MODEL MAPPING

Given the confirmed root cause in Section 2.1 (the category filter parameter mismatch), re-assess this problem in that light: "some catalog data works" (service name, price, rating, duration display correctly) is fully consistent with the services list endpoint returning real, correctly-mapped data — just *unfiltered* data, because the category filter silently never applies. Once Section 2.1's fix lands, re-test whether Problem 7 still has any distinct symptoms of its own (a genuinely wrong field mapping, not just "wrong set of items"). If a distinct mapping bug remains after the filter fix, investigate `catalog_models.dart`'s `ServiceItem.fromJson` against the real `CatalogServiceSerializer` field list (already partially compared above — `price` is a `DecimalField` serialized as a string, confirm `ServiceItem` parses it with `Decimal.parse()` and not a naive `double.parse()` or implicit num cast) rather than assuming the whole model layer needs rework.

---

## 7. METHOD FOR EVERY PROBLEM (apply this exact sequence, no exceptions)

For every problem above, including the three with a confirmed starting point:

```
REPRODUCE (on the real device)
    ↓
CAPTURE (adb logcat, network request/response — mask tokens/OTP/payment data)
    ↓
COMPARE WEB (what does customer.caldimservices.online actually send/receive for the equivalent action?)
    ↓
COMPARE BACKEND (read the real Django view/serializer source — never assume from documentation alone)
    ↓
IDENTIFY ROOT CAUSE (state it in one sentence, with file:line evidence)
    ↓
FIX (smallest correct change — do not rewrite working code alongside it)
    ↓
UNIT/WIDGET TEST (regression test for the specific defect)
    ↓
REAL DEVICE VALIDATION (fresh install, not hot-reload)
```

Build the running comparison table as you go and put it in `docs/API_CONTRACT_MATRIX.md`:

| Feature | Web endpoint | Mobile endpoint | Web request | Mobile request | Web response | Mobile response | Difference | Root cause | Fix |
|---|---|---|---|---|---|---|---|---|---|

At minimum cover: AUTH, OTP, GOOGLE LOGIN, CATALOG, CATEGORY, SERVICES, SERVICE DETAIL, SEARCH, ADDRESS, SERVICEABILITY, SLOTS, CART, BOOKING, PAYMENT, TRACKING, FEEDBACK, WORK EXTENSION, SUPPORT, PROFILE, LOGOUT.

**No guessing, anywhere.** If you're uncertain: read the backend. Read the web frontend. Read the Handover Bible. Read the existing Flutter code. Then make the change. Do not invent an endpoint, a JSON field, an image field, a category relationship, or an authentication behavior that you have not confirmed in source.

**No symptom patching.** Do not silently swap a missing image for a Flutter icon and call it fixed. Do not catch and hide a 401 without fixing why it happened. Do not filter categories client-side in Dart instead of fixing the request that should have filtered server-side.

---

## 8. ERROR HANDLING

The customer must never see raw technical strings — `UnauthorizedError`, `DioException`, `null`, `FormatException`, `SocketException`, `HTTP 500`, or similar — in the UI. Map every error path to a customer-facing message via the existing `ApiError`/`error_interceptor.dart` typed-error layer (already present — extend it, don't bypass it), while preserving full diagnostic detail in `kDebugMode`-only logs.

---

## 9. DOCUMENTATION TO CREATE OR UPDATE

Create or update, each with Problem / Evidence / Root Cause / Affected Files / API Contract / Web Behavior / Mobile Behavior / Fix / Regression Test / Real Device Result for every issue documented:

- `docs/MOBILE_WEB_INTEGRATION_AUDIT.md`
- `docs/API_CONTRACT_MATRIX.md`
- `docs/IMAGE_LOADING_AUDIT.md`
- `docs/AUTH_SESSION_AUDIT.md`
- `docs/CATEGORY_SERVICE_MAPPING_AUDIT.md`
- `docs/BOOKING_FLOW_AUDIT.md`
- `docs/REAL_DEVICE_TEST_REPORT.md`
- `docs/BACKEND_CHANGE_REQUESTS.md` (reconcile with `docs/IMPLEMENTATION_STATUS.md`'s BCR table per the inconsistency noted in Section 0 — one authoritative numbering, covering: refresh JSON body [existing BCR-001], `/mockups/` static serving, Google login JSON tokens, refund evidence processing, `dev_otp` production leak, and anything new you find)
- `docs/IMPLEMENTATION_STATUS.md` — update the phase table to reflect actual real-device-verified status, not just "code exists"

---

## 10. REAL DEVICE TESTING — MANDATORY, NOT OPTIONAL

`flutter analyze`, `flutter test`, and a successful `flutter build apk` are necessary but **not sufficient** evidence of correctness. The connected physical Android device is the final validation environment for every fix. Use `adb logcat` where needed. Test on a **fresh install** (uninstall + reinstall, not hot-reload, to rule out stale state) the full journey: fresh app → login → OTP → session restore → token refresh (force an access-token expiry if you can, or wait it out) → home → category (confirm only that category's services appear) → images render → service detail → address (add/select) → serviceability → slot → cart → booking → payment (Razorpay) → booking detail → support → profile → logout → re-login.

---

## 11. FINAL ACCEPTANCE CRITERIA

Do not declare success because the APK builds. The application is fixed only when, verified on the physical device:

✓ Email OTP login completes end-to-end (including a plus-addressed email, per Section 2.3)
✓ Authentication persists across app restarts
✓ Token refresh works and retries the original request (Section 3)
✓ Saved addresses, add address, select address all work
✓ Category screens show ONLY that category's services (Section 2.1)
✓ Service detail works
✓ Production images display (or the confirmed server-side gap is documented and reported, not silently worked around with placeholders — Section 2.2)
✓ Search, serviceability, slot selection, cart, checkout, booking creation, booking detail work
✓ Real Razorpay payment works
✓ Tracking, support, profile, logout, re-login work
✓ No `localhost`/`127.0.0.1`/private-IP references anywhere in source
✓ No mock/placeholder production data
✓ No raw technical errors shown to users
✓ `flutter analyze` passes with zero errors
✓ `flutter test` passes, including new regression tests for every root cause found
✓ Debug and release APK both build
✓ Full real-device regression pass completed and reported in `docs/REAL_DEVICE_TEST_REPORT.md`

---

## 12. FINAL REPORT REQUIRED

At the end, report: root causes discovered (confirmed vs. still open), files changed, backend changes required (reconciled BCR list), image findings, authentication fixes, the category/service mapping fix, booking fixes, tests added, `flutter analyze` result, `flutter test` result, APK build result, physical device result, and remaining blockers. **Do not report something as fixed unless you have verified it on the physical device. Do not hide unresolved issues. Do not replace real functionality with mock behavior.**
