# CalServices Mobile — Unified Backend Change Requests (BCR) Specification

**Document Version:** 2.0 (Reconciled & Authoritative)  
**Date:** 2026-08-23  
**Audience:** Backend Engineering Team / DevOps / Mobile Integration

---

## Master BCR Reference Table

| BCR ID | Title | Priority | Target Component | Status / Impact |
|---|---|---|---|---|
| **BCR-001** | Token Refresh via JSON Body | 🔴 High / Blocker | `POST /api/auth/refresh/` | Native Flutter clients cannot read/set `httpOnly` cookies. Requires JSON `{"refresh": "..."}` body support for silent session renewal. |
| **BCR-002** | Static Mockup Assets / Nginx Location | 🔴 High / Blocker | Nginx config / Static File Store | URLs under `/mockups/*.png` return `HTTP 200 text/html` (React SPA fallback). Requires Nginx static `location /mockups/` block or asset upload. |
| **BCR-003** | Google OAuth2 JSON Token Response | 🟡 Medium | `POST /api/auth/google/` (or callback) | Must return `{"access": "...", "refresh": "..."}` in JSON body for native mobile clients instead of setting web cookies. |
| **BCR-004** | Remove `dev_otp` Leak in Production | 🔴 High (Security) | `POST /api/auth/customer/otp/request/` | Production response leaks `dev_otp` plaintext code. Must be gated strictly behind `DEBUG=True`. |
| **BCR-005** | Service Serializer `title` Field Alias | 🟢 Low | `GET /api/catalog/services/` | Include `title` alongside `name` in `CatalogServiceSerializer` for consistent schema alignment. |
| **BCR-006** | Refund Evidence Multipart Upload | 🟡 Medium | `POST /api/customer/refunds/evidence/` | Multipart file upload support for technician damage / refund evidence dispute resolution. |

---

## Detailed Specifications

### BCR-001: Token Refresh via JSON Body

- **Endpoint:** `POST /api/auth/refresh/`
- **Current Behavior:** Inspects `request.COOKIES.get('qt_refresh')`. Returns `HTTP 401 {"success": false, "message": "No refresh token"}` when called from mobile.
- **Required Specification:**
  ```http
  POST /api/auth/refresh/ HTTP/1.1
  Host: customer.caldimservices.online
  Content-Type: application/json

  {
    "refresh": "<valid_jwt_refresh_token>"
  }
  ```
  **Response (Success):**
  ```json
  {
    "success": true,
    "data": {
      "access": "<new_jwt_access_token>",
      "refresh": "<new_jwt_refresh_token>"
    }
  }
  ```

---

### BCR-002: Static Mockup Assets & Nginx Soft-404 Fix

- **Current Behavior:** Nginx `try_files $uri /index.html;` catches nonexistent `/mockups/*.png` files and returns the React HTML bundle with HTTP 200.
- **Affected Assets (Returning HTML):**
  - `/mockups/category_appliance.png`
  - `/mockups/category_repair.png`
  - `/mockups/category_goods_transports.png`
  - `/mockups/category_cleaning.png`
  - `/mockups/category_painting.png`
  - `/mockups/service_packers_movers.png`
  - `/mockups/service_truck.png`
  - `/mockups/service_electrician.png`
- **Working Assets (Returning Real PNGs):**
  - `/mockups/vegetables_realistic.png` (HTTP 200 image/png)
  - `/mockups/service_building.png` (HTTP 200 image/png)
- **Required Nginx Configuration:**
  ```nginx
  location /mockups/ {
      alias /var/www/caldimservices/static/mockups/;
      expires 30d;
      add_header Cache-Control "public, no-transform";
      try_files $uri =404;
  }
  ```

---

### BCR-003: Google OAuth2 Mobile JSON Token Issuance

- **Endpoint:** `POST /api/auth/google/`
- **Specification:** When client sends `{id_token: "...", platform: "android"}`, backend verifies token with Google OAuth and returns JWT tokens directly in JSON payload:
  ```json
  {
    "success": true,
    "data": {
      "access": "<jwt_access_token>",
      "refresh": "<jwt_refresh_token>",
      "user": { ... }
    }
  }
  ```

---

### BCR-004: Production Security — Remove `dev_otp`

- **Endpoint:** `POST /api/auth/customer/otp/request/`
- **Current Vulnerability:** Returns `dev_otp` in production responses:
  ```json
  {"success": true, "data": {"resend_after_seconds": 60, "dev_otp": "727652"}}
  ```
- **Required Fix:**
  ```python
  data = {"resend_after_seconds": 60}
  if settings.DEBUG:
      data["dev_otp"] = otp_code
  return Response({"success": True, "data": data})
  ```

---

### BCR-005: Service Serializer `title` Alias

- **Endpoint:** `GET /api/catalog/services/`
- **Requirement:** Ensure serializer returns both `name` and `title` keys:
  ```python
  title = serializers.CharField(source='name', read_only=True)
  ```

---

### BCR-006: Refund Evidence File Upload

- **Endpoint:** `POST /api/customer/refunds/evidence/`
- **Specification:** Accept `multipart/form-data` with `booking_id`, `reason`, and `evidence_file` binary.
