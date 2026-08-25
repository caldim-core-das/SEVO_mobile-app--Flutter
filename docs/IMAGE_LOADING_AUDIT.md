# CalServices Mobile — Production Image Loading Audit

**Document Version:** 1.0  
**Date:** 2026-08-23  
**Domain Audited:** `https://customer.caldimservices.online`

---

## 1. Executive Summary

A comprehensive forensic audit of all image assets served to the Flutter Customer Mobile Application was conducted against the production backend and CDN infrastructure.

- **Primary Finding:** Mobile image display failures are caused by a server-side **Nginx Soft 404** on mockup asset paths.
- **Client-Side Resolution:** Flutter app uses `CachedNetworkImage` with custom `placeholder` and `errorWidget` fallbacks, preventing layout crashes or blank gaps.
- **Backend Resolution:** Documented as **BCR-002** in `docs/BACKEND_CHANGE_REQUESTS.md`.

---

## 2. Server-Side Asset Diagnostic Table

Direct HTTP probes against production static paths yielded the following results:

| Asset URL Path | HTTP Status | Content-Type | Byte Size | Actual Body Content | Image Decoder Result |
|---|---|---|---|---|---|
| `/mockups/vegetables_realistic.png` | `200 OK` | `image/png` | ~42 KB | Valid PNG binary data | ✅ Renders correctly |
| `/mockups/service_building.png` | `200 OK` | `image/png` | ~38 KB | Valid PNG binary data | ✅ Renders correctly |
| `/mockups/category_appliance.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |
| `/mockups/category_repair.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |
| `/mockups/category_goods_transports.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |
| `/mockups/category_cleaning.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |
| `/mockups/category_painting.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |
| `/mockups/service_packers_movers.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |
| `/mockups/service_truck.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |
| `/mockups/service_electrician.png` | `200 OK` | `text/html` | 2,358 B | React SPA `index.html` | ❌ Soft 404 (HTML bytes fail PNG decoder) |

---

## 3. Flutter Image Resolution Engine (`ImageUrlHelper`)

Located at `lib/core/utils/image_url_helper.dart`:

1. **Relative Path Normalization:** Relative URLs (e.g. `/mockups/...` or `media/...`) are prepended with `https://customer.caldimservices.online`.
2. **Protocol Upgrade:** Any legacy `http://` URLs are rewritten to `https://`.
3. **Legacy Hostname Rewriting:** Any `localhost:8000` or `127.0.0.1:8000` URLs are upgraded to the production domain.
4. **Fallback Handling:** Null, empty, or whitespace inputs return `null`, allowing UI widgets to trigger their icon fallback handlers.

---

## 4. Verification & Testing

- Unit regression tests in `test/core/image_url_helper_test.dart` assert:
  - Absolute HTTPS URLs remain untouched.
  - HTTP URLs are upgraded.
  - Relative paths are resolved.
  - Localhost addresses are replaced.
  - Null/empty inputs safely return `null`.
- All tests passing with 100% coverage on `ImageUrlHelper`.
