# CALSERVICES — API INCONSISTENCIES & AUDIT REPORT

**Document Version:** 1.0  
**Audit Scope:** Django Backend Serializers vs Web Frontend vs Mobile Consumer vs Production VPS  
**Status:** Live-Audited & Documented (Zero silent backend mutations).

---

## 1. INCONSISTENCY CLASSIFICATION MATRIX

| Issue ID | Category | Discovered Inconsistency | Severity | Web Impact | Mobile Impact |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **INC-01** | Type Mismatch | `UserSerializer.id` returns `String` (`"142"`) while `customer_id` is `int` (`142`) | **CRITICAL** | Handled via JS loose typing (`==`) | Crashes Flutter if parsed as `json['id'] as int` |
| **INC-02** | Catalog Query Param | Backend expects `category_id` or `service_slug`, but legacy docs suggested `category` | **CRITICAL** | Web passes `service_slug` or `category_id` | Mobile passing `?category=...` returned all packages |
| **INC-03** | Image Resolution | Catalog database records have `/media/catalog/...webp` paths that return HTTP 404 | **HIGH** | Web uses fallback name-mapping to `/mockups/veg/` | Mobile displays broken placeholder or crashes |
| **INC-04** | SPA 404 Fallback | Non-existent images return `HTTP 200` with `text/html` (`index.html`) via SPA rewrite | **HIGH** | Web ignores failed image decodes | Mobile `CachedNetworkImage` throws image decoding error |
| **INC-05** | Service Zone Check Method | `/api/settings/service-zones/check/` is `POST`, not `GET` | **HIGH** | Web calls `POST` with JSON payload | Mobile calling `GET` receives `405 Method Not Allowed` |
| **INC-06** | Payment Amount Units | `PaymentOrderView` returns amount in integer **Paise**, not Rupees | **HIGH** | Web passes `order.amount` directly to Razorpay | If mobile multiplies by 100, payment is 100x higher |
| **INC-07** | My Bookings Structure | `GET /api/booking/my-bookings/` returns `{"success": true, "data": [...]}` (Map with List) | **MEDIUM** | Web unwraps via `unwrapResults()` | Mobile assuming top-level JSON List throws CastException |
| **INC-08** | Technician Gating | Technician profile & Start OTP are strictly omitted in `assigned` / `new_request` status | **MEDIUM** | Web renders "Partner Being Assigned" state | Mobile expecting technician fields on new bookings sees null |
| **INC-09** | Cart State Storage | Cart is not persisted server-side; it is sent in full as `cart_data` JSON on booking | **MEDIUM** | Web stores cart in React state / localStorage | Mobile expecting server-side `/cart/add` must maintain local state |

---

## 2. DETAILED BREAKDOWN & TECHNICAL ROOT CAUSES

### 2.1 INC-01: User ID String vs Customer ID Integer
* **Problem:** In [`backend/accounts/serializers.py:L8`](file:///d:/Caldim/Calservices/Customer/backend/accounts/serializers.py#L8), `UserSerializer` explicitly defines `id = serializers.CharField(read_only=True)`. When `POST /api/auth/customer/otp/verify/` returns the payload:
  ```json
  {
    "customer_id": 142,        // <--- Integer
    "user": {
      "id": "142"              // <--- String!
    }
  }
  ```
* **Current Web Behavior:** JavaScript handles string/number interchangeability seamlessly (`user.id == 142` evaluates to `true`).
* **Mobile Impact:** In Dart, `json['id'] as int` throws `type 'String' is not a subtype of type 'int?' in type cast`.
* **Resolution for Mobile:** In Flutter `UserProfile.fromJson`:
  ```dart
  id: (json['id'] is int)
      ? json['id'] as int
      : int.tryParse(json['id']?.toString() ?? '') ?? (json['customer_id'] as int? ?? 0),
  ```

---

### 2.2 INC-02: Catalog Filter Query Parameter Mismatch
* **Problem:** Backend view [`service_requests/views.py:CatalogServiceListView`](file:///d:/Caldim/Calservices/Customer/backend/service_requests/views.py#L179-L197) specifically inspects:
  ```python
  cat_id = request.GET.get('category_id') or ''
  service_slug = request.GET.get('service_slug') or ''
  ```
  It does NOT inspect `category` (without `_id`).
* **Current Web Behavior:** Web calls `GET /api/catalog/services/?category_id=18` or `GET /api/catalog/services/?service_slug=vegetables&status=ACTIVE`.
* **Mobile Impact:** When mobile queried `GET /api/catalog/services/?category=vegetables_groceries`, `cat_id` and `service_slug` were empty, causing Django to return `Package.objects.all().order_by('name')`. The first alphabetical package in the entire database is `1 RK / 1 BHK Shifting`, so it erroneously appeared under every category.
* **Resolution for Mobile:** Mobile must query with `category_id` (integer) and/or `service_slug` (string).

---

### 2.3 INC-03 & INC-04: Image 404s & SPA HTML Fallback Rewrite
* **Problem:** 
  1. During catalog data import, some package records were populated with `/media/catalog/...webp` paths that do not exist in `/var/www/calservices/media/catalog/`.
  2. Nginx configuration contains an SPA fallback:
     ```nginx
     location / {
         try_files $uri $uri/ /index.html;
     }
     ```
     When a request is made for a non-existent asset under `/mockups/...`, Nginx serves `HTTP 200 OK` with `Content-Type: text/html` (the HTML body of `index.html`).
* **Current Web Behavior:** The React web app contains a local name-matching fallback in `LandingPage.jsx:675-726` that maps vegetable names to `/mockups/veg/<item>.jpg` and uses icon components for categories.
* **Mobile Impact:** Flutter's `CachedNetworkImage` downloads the HTML bytes, fails to decode them as an image format, and throws a render crash.
* **Resolution for Mobile:** 
  1. Implement the local name-to-mockup resolution table in mobile (`ImageUrlHelper`).
  2. Wrap all image widgets with an `errorBuilder` that renders a branded placeholder icon whenever decoding fails.

---

### 2.4 INC-05: Service Zone Check HTTP Method
* **Problem:** In [`backend/settings_hub/views_service_zones.py:L298`](file:///d:/Caldim/Calservices/Customer/backend/settings_hub/views_service_zones.py#L298), `ServiceZoneCheckView` is implemented as an `APIView` with only a `def post(self, request):` handler.
* **Current Web Behavior:** Web sends `POST /api/settings/service-zones/check/` with `json: { lat, lng, service_slug }`.
* **Mobile Impact:** Sending `GET /api/settings/service-zones/check/?lat=...` returns `HTTP 405 Method Not Allowed`.
* **Resolution for Mobile:** Mobile client must send an HTTP `POST` with JSON body `{"lat": 12.7409, "lng": 77.8253, "service_slug": "vegetables"}`.

---

### 2.5 INC-06: Razorpay Amount Units (Paise vs Rupees)
* **Problem:** Standard Razorpay API expects amounts in integer paise (₹100 = 10000 paise). `POST /api/v1/payment/order/` in [`service_requests/payment_views.py:L88`](file:///d:/Caldim/Calservices/Customer/backend/service_requests/payment_views.py#L88) performs the conversion on the server side:
  ```python
  amount = Decimal(str(sr.total_amount or 0))
  amount_paise = int(amount * 100)
  ```
  and returns `"amount": 49800`.
* **Current Web Behavior:** Web passes `data.amount` directly into Razorpay JS options.
* **Mobile Impact:** If Flutter developer assumes the returned amount is in Rupees and multiplies by 100 again (e.g. `49800 * 100 = 4980000`), the customer would be charged 100 times the booking price!
* **Resolution for Mobile:** Flutter must use `data['amount']` directly without further unit conversion.
