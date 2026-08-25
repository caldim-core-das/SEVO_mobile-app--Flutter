# CalServices Mobile — Category & Service Mapping Audit

**Document Version:** 1.0  
**Date:** 2026-08-23  

---

## 1. Problem Definition & Symptoms

- **Reported Symptom:** When tapping into a specific category (e.g. AC & Appliance), the services list displayed items from every other category across the entire store instead of filtering to the selected category.
- **Root Cause Identified:** Mismatch in the query parameter name and type between Flutter and the backend `CatalogServiceListView.get()` view in Django `service_requests/views.py`.

---

## 2. API Contract Comparison

| Property | Flutter Implementation (Before Fix) | Real Backend View (`service_requests/views.py`) | Flutter Implementation (After Fix) |
|---|---|---|---|
| **Filter Parameter Key** | `category` (ignored by server) | `category_id` (numeric primary key) | `category_id` |
| **Filter Parameter Value** | String slug (e.g. `"ac_appliance"`) | Integer string (e.g. `"15"`) | `categoryId.toString()` |
| **Subcategory Key** | `subcategory` (ignored by server) | `service_slug` (string slug) | `service_slug` |
| **Subcategory Value** | String slug | String slug | `subcategorySlug` |
| **Endpoint for Subcategories** | Assumed nested in `/catalog/categories/` | `GET /catalog/sub-services/?category_slug=...` | Dedicated `subServicesProvider` calling `/catalog/sub-services/` |

---

## 3. Live Backend Probe Verification

```
GET /api/catalog/services/?category=ac_appliance
-> Result Count: 452 items (Unfiltered catalog)

GET /api/catalog/services/?category_id=15
-> Result Count: 214 items (Accurately filtered to AC & Appliance)

GET /api/catalog/services/?category_id=15&service_slug=refrigerator
-> Result Count: 42 items (Accurately filtered to Refrigerator sub-service)
```

---

## 4. Code Changes Applied

1. `CatalogRepository.getServicesByCategory()`:
   - Formulates query parameters with `category_id: categoryId.toString()` and `service_slug: subcategorySlug`.
2. `CatalogRepository.getSubServicesByCategory()`:
   - Implemented to fetch subcategory chips directly from `/catalog/sub-services/?category_slug=$slug`.
3. `CategoryServicesParam` & `catalog_providers.dart`:
   - Added `categoryId` to `CategoryServicesParam` and added `subServicesProvider`.
4. `CategoryDetailScreen`:
   - Subscribed to `subServicesProvider` for real subcategory chips and passes `categoryId: currentCategory?.id` to `categoryServicesProvider`.
5. Unit Tests:
   - `test/features/catalog/catalog_repository_test.dart` asserting exact query key and parameter generation.
