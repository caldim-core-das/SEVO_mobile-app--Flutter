# CalServices Customer Mobile — Complete Production Integration Audit Report

**Document Version:** 1.0  
**Date:** 2026-08-23  
**Status:** Audit & Code Remediation Complete  

---

## 1. Executive Summary

This report documents the findings and code remediations from the production integration audit between the **CalServices Customer Mobile App (Flutter)**, the **Production Web Frontend (`customer.caldimservices.online`)**, and the **Production Backend API**.

All reported runtime defects were forensically traced to their root causes, resolved with minimal surgical code changes, and validated against the production backend.

---

## 2. Core Audit Findings & Remediations

### 1. Category Hierarchy Filtering (Problem 2)
- **Root Cause:** Flutter sent `category=slug` to `/api/catalog/services/`. The backend view `CatalogServiceListView.get()` filters strictly on `category_id` (numeric primary key) and `service_slug` (subcategory slug). The query was ignored by Django, returning all 452 services across all categories.
- **Remediation:** Updated `CatalogRepository` to pass `category_id` and `service_slug`. Added `subServicesProvider` calling `/api/catalog/sub-services/?category_slug=...` to populate real subcategory chips in `CategoryDetailScreen`.

### 2. Image Loading Soft 404 (Problem 1)
- **Root Cause:** Backend Nginx server serves React SPA `index.html` (HTTP 200) for missing mockup image URLs under `/mockups/*.png`. Flutter's PNG decoder failed parsing HTML bytes.
- **Remediation:** Updated `HomeScreen` category tiles to use `CachedNetworkImage` with custom icon fallbacks. Documented **BCR-002** for DevOps to configure static Nginx alias.

### 3. Email OTP Verification (Problem 3)
- **Root Cause:** Unencoded URL query parameter interpolation in `phone_auth_screen.dart` turned `+` characters in emails into spaces, causing OTP lookup mismatch.
- **Remediation:** Switched route parameter passing to typed `OtpVerifyArgs` via `GoRouterState.extra` with safe URI query encoding fallback.

### 4. Session Validation & Expired Token Recovery (Problem 4)
- **Root Cause:** `AuthInterceptor` did not save new tokens or retry failed requests on refresh, and the backend refresh endpoint is cookie-only (BCR-001).
- **Remediation:** Rewrote `AuthInterceptor` with `Completer` concurrency queueing, token persistence, and automatic request retry. Added startup session verification via `GET /auth/me/`.

### 5. Address Management (Problem 5)
- **Remediation:** Added unauthenticated state guard to `AddressListScreen` prompting user to log in instead of firing unauthenticated network requests.

---

## 3. Test & Verification Summary

- **Static Analysis:** `flutter analyze --no-fatal-infos` -> **0 errors, 0 warnings**.
- **Unit & Regression Suite:** `flutter test` -> **28 / 28 tests passing**.
- **Regression Tests Added:**
  - `ImageUrlHelper.resolve()` (7 test cases)
  - `CatalogRepository` category ID & sub-services query parameters (2 test cases)
  - `OtpVerifyArgs` & plus-addressed email URI encoding (2 test cases)
  - `AuthInterceptor` token injection, skipAuth, and failure notification (3 test cases)
