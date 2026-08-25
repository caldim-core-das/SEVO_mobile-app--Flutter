# CalServices — Production Backend Image Correction List

**Audit Date:** 2026-08-23  
**Audited Against:** `https://customer.caldimservices.online`  
**Classification Standard:** Production Web & Mobile Asset Integrity Audit

---

## 1. Problem Classification Summary

| Class | Description | Count | Action Required |
|---|---|---|---|
| **Class A** | Flutter image-loading bugs | **0** | None. `ImageUrlHelper.resolve()` and `CachedNetworkImage` are verified with 7 unit tests. |
| **Class B** | Backend invalid image URLs (Missing static assets / 404s) | **14** | Upload real PNG/JPEG files to server or update database URLs. |
| **Class C** | Backend null/empty image fields (`image: ""` or `null`) | **17** | Populate missing image URLs in Django admin / database. |
| **Class D** | Valid images that fail only on Android | **0** | None. All valid image binaries render cleanly via Impeller/OpenGLES. |

---

## 2. Class B: Backend Invalid Image URLs (Action Required by Backend/DevOps)

### B.1 Static Server Mockups Returning Soft-404 (`text/html` React SPA Fallback)
The following mockup paths are referenced in the database but do not exist in the server's static directory. Because Nginx has `try_files $uri /index.html;`, the server returns HTTP 200 with the 2,358-byte HTML shell instead of returning an image binary:

| Affected Entity | Entity ID | Database Field | Current Raw Value | Recommended Backend Action |
|---|---|---|---|---|
| **AC & Appliance** (Category) | 15 | `image` | `/mockups/category_appliance.png` | Upload `category_appliance.png` to `/mockups/` or map to CDN. |
| **Electrician, Plumbing & Carpentry** (Category) | 14 | `image` | `/mockups/category_repair.png` | Upload `category_repair.png` to `/mockups/` or map to CDN. |
| **Goods & Transport** (Category) | 12 | `image` | `/mockups/category_goods_transports.png` | Upload `category_goods_transports.png` to `/mockups/` or map to CDN. |
| **Home Services & Pest Control** (Category) | 16 | `image` | `/mockups/category_cleaning.png` | Upload `category_cleaning.png` to `/mockups/` or map to CDN. |
| **Paintings** (Category) | 17 | `image` | `/mockups/category_painting.png` | Upload `category_painting.png` to `/mockups/` or map to CDN. |
| **16A Heavy Duty Socket** (Service) | 415 | `service_image` | `/mockups/service_electrician.png` | Upload `service_electrician.png` to `/mockups/` or map to CDN. |
| **5/15A Socket Replacement** (Service) | 414 | `service_image` | `/mockups/service_electrician.png` | Upload `service_electrician.png` to `/mockups/` or map to CDN. |
| **1 RK / 1 BHK Shifting** (Service) | 734 | `service_image` | `/mockups/service_packers_movers.png` | Upload `service_packers_movers.png` to `/mockups/` or map to CDN. |
| **2 BHK / 3 BHK Shifting** (Service) | 735 | `service_image` | `/mockups/service_packers_movers.png` | Upload `service_packers_movers.png` to `/mockups/` or map to CDN. |
| **1.7 ton (1700 kg)** (Service) | 731 | `service_image` | `/mockups/service_truck.png` | Upload `service_truck.png` to `/mockups/` or map to CDN. |
| **2 Wheeler Electric / Express** (Service) | 733 | `service_image` | `/mockups/service_two_wheeler.png` | Upload `service_two_wheeler.png` to `/mockups/` or map to CDN. |
| **2 Wheeler Parcel Delivery** (Service) | 732 | `service_image` | `/mockups/service_two_wheeler.png` | Upload `service_two_wheeler.png` to `/mockups/` or map to CDN. |

### B.2 External CDN 404 URLs
| Affected Entity | Entity ID | Database Field | Current Raw Value | Recommended Backend Action |
|---|---|---|---|---|
| **2-in-1 Combo AC Power Jet Service** | 490 | `service_image` | `https://images.unsplash.com/photo-1621905252507-b35492d04029...` | Replace with active Unsplash or self-hosted AC image. |
| **3-in-1 Mega AC Power Jet Service** | 491 | `service_image` | `https://images.unsplash.com/photo-1621905252507-b35492d04029...` | Replace with active Unsplash or self-hosted AC image. |
| **AC Airflow & Filter Deep Sanitization** | 492 | `service_image` | `https://images.unsplash.com/photo-1621905252507-b35492d04029...` | Replace with active Unsplash or self-hosted AC image. |
| **AC Fan Motor Replacement / Repair** | 494 | `service_image` | `https://images.unsplash.com/photo-1621905252507-b35492d04029...` | Replace with active Unsplash or self-hosted AC image. |

---

## 3. Class C: Backend Null/Empty Image Fields (Action Required in Catalog DB)

The following entities have no image URL assigned in the database (`image: ""` or `image: null`). Flutter currently renders clean Material themed icons as intentional fallbacks:

| Entity Type | Entity ID | Name | Current Value | Recommended Image Asset |
|---|---|---|---|---|
| Category | 19 | Deep Cleaning | `""` | `category_deep_cleaning.png` |
| Category | 20 | Consistency Category | `""` | `category_consistency.png` |
| Service | 725 | 2 BHK Deep Cleaning Package | `""` | `package_cleaning_2bhk.png` |
| Service | 468 | 30-Minute Carpenter Service | `""` | `service_carpenter.png` |
| Service | 324 | Air fryer cleaning | `""` | `service_appliance.png` |
| Service | 400 | Block Wall Construction | `""` | `service_masonry.png` |
| Service | 399 | Brick Wall Construction | `""` | `service_masonry.png` |
| Service | 401 | Brick/Block Wall Repair | `""` | `service_masonry.png` |
| Service | 404 | Crack Repair | `""` | `service_masonry.png` |
| Service | 410 | Door/Window Opening | `""` | `service_masonry.png` |
| Service | 759 | Accent Wall Painting | `""` | `service_painting.png` |
| Service | 747 | Bathroom Waterproofing | `""` | `service_waterproofing.png` |
| Service | 743 | Building Exterior | `""` | `service_exterior_paint.png` |
| Service | 754 | Cabinets | `""` | `service_cabinet_paint.png` |
| Service | 741 | Ceiling | `""` | `service_ceiling_paint.png` |

---

## 4. Class D & Valid Images Verified (Working Perfectly on Device)

| Entity Type | Entity ID | Name | Verified URL | Format / Size | Status on Android |
|---|---|---|---|---|---|
| Category | 18 | Farm-Fresh Vegetables & Groceries | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | PNG (754 KB) | ✅ Working |
| Category | 11 | Mason | `https://customer.caldimservices.online/mockups/service_building.png` | PNG (1,025 KB) | ✅ Working |
| Service | 281 | AC Gas Top-Up & Pressure Balancing | `https://customer.caldimservices.online/mockups/appliance_cleaning_thumb.png` | PNG (726 KB) | ✅ Working |
| Service | 457 | 30-Minute Plumber Service | `https://images.unsplash.com/photo-1585704032915-c3400ca199e7?w=500` | JPEG (25 KB) | ✅ Working |
| Service | 469 | Bath Accessory Installation | `https://images.unsplash.com/photo-1585704032915-c3400ca199e7?w=500` | JPEG (25 KB) | ✅ Working |
| Service | 244 | Amlaa (Nellikaai) | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | PNG (754 KB) | ✅ Working |
| Service | 228 | Beetroot | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | PNG (754 KB) | ✅ Working |
| Service | 224 | Bitter Gourd (Pavakkai) | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | PNG (754 KB) | ✅ Working |
| Service | 225 | Bottle Gourd (Suraikkai) | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | PNG (754 KB) | ✅ Working |
| Service | 232 | Brinjal (Kathirikai) | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | PNG (754 KB) | ✅ Working |
| Service | 204 | Ant Control (Kitchen & Bathroom) | `https://customer.caldimservices.online/mockups/ants_control.jpg` | JPEG (569 KB) | ✅ Working |
| Service | 205 | Apartment Ant Extermination | `https://customer.caldimservices.online/mockups/ants_control.jpg` | JPEG (569 KB) | ✅ Working |
| Service | 198 | Apartment Cockroach Extermination | `https://customer.caldimservices.online/mockups/cockroach_control.png` | PNG (325 KB) | ✅ Working |
| Service | 201 | Apartment Termite Extermination | `https://customer.caldimservices.online/mockups/termite_control.jpg` | JPEG (806 KB) | ✅ Working |
