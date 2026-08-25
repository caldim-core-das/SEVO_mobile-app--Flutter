# Flutter Image Architecture & URL Construction Audit

**Project:** CalServices Mobile Customer Application  
**Authoritative Backend:** `https://customer.caldimservices.online`  
**Production Media Origin:** `https://customer.caldimservices.online`  
**Date:** 2026-08-23  

---

## 1. Executive Summary

This audit documents every image field, URL transformation pipeline, network rendering widget, caching layer, and fallback mechanism across the CalServices Flutter mobile application.

The mobile application is strictly aligned to consume the **same production image assets** served to the React Web Application directly from `https://customer.caldimservices.online`. No local duplication of catalog assets is bundled.

---

## 2. API Image Fields & Models

| Model | Source Field(s) in API JSON | Model Property | Resolution Method |
|---|---|---|---|
| `Category` | `image`, `image_url` | `Category.image` (String?) | `ImageUrlHelper.resolve(...)` |
| `Subcategory` | `image`, `image_url` | `Subcategory.image` (String?) | `ImageUrlHelper.resolve(...)` |
| `ServiceItem` | `image`, `service_image`, `image_url` | `ServiceItem.imageUrl` (String?) | `ImageUrlHelper.resolve(...)` |
| `UserProfile` | `profile_picture`, `avatar_url` | `UserProfile.profilePictureUrl` (String?) | `ImageUrlHelper.resolve(...)` |
| `TechnicianInfo` | `profile_picture`, `avatar` | `TechnicianInfo.profilePictureUrl` (String?) | `ImageUrlHelper.resolve(...)` |

---

## 3. Centralized URL Resolution Rules (`ImageUrlHelper`)

**Location:** `lib/core/utils/image_url_helper.dart`

```dart
abstract final class ImageUrlHelper {
  static String? resolve(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    // 1. Rewrite legacy localhost / demo hosts to production media base
    if (trimmed.contains('localhost') || trimmed.contains('127.0.0.1')) {
      final mediaIdx = trimmed.indexOf('/media/');
      if (mediaIdx != -1) return '${Env.mediaBaseUrl}${trimmed.substring(mediaIdx)}';
      final mockupIdx = trimmed.indexOf('/mockups/');
      if (mockupIdx != -1) return '${Env.mediaBaseUrl}${trimmed.substring(mockupIdx)}';
    }

    // 2. Absolute HTTPS URLs — use unchanged
    if (trimmed.startsWith('https://')) return trimmed;

    // 3. Absolute HTTP URLs — upgrade to HTTPS securely
    if (trimmed.startsWith('http://')) return trimmed.replaceFirst('http://', 'https://');

    // 4. Relative Root Paths (e.g. /mockups/service_hvac.png)
    if (trimmed.startsWith('/')) return '${Env.mediaBaseUrl}$trimmed';

    // 5. Relative Paths without leading slash (e.g. mockups/service_hvac.png)
    return '${Env.mediaBaseUrl}/$trimmed';
  }
}
```

### Resolution Matrix

| Input Value | Resolved Output | Resolution Type |
|---|---|---|
| `https://customer.caldimservices.online/mockups/service_hvac.png` | `https://customer.caldimservices.online/mockups/service_hvac.png` | Unchanged Absolute HTTPS |
| `http://customer.caldimservices.online/mockups/service_hvac.png` | `https://customer.caldimservices.online/mockups/service_hvac.png` | Insecure HTTP Upgrade |
| `/mockups/service_electrical.png` | `https://customer.caldimservices.online/mockups/service_electrical.png` | Origin Prepend |
| `/media/catalog/services/clean.png` | `https://customer.caldimservices.online/media/catalog/services/clean.png` | Media Origin Prepend |
| `mockups/vegetables_realistic.png` | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | Relative Path Normalization |
| `http://localhost:8000/media/sample.png` | `https://customer.caldimservices.online/media/sample.png` | Legacy Localhost Rewrite |
| `""` or `null` or `"   "` | `null` | Immediate Fallback Trigger |

---

## 4. UI Image Rendering & Fallback Pipeline

Across all screens (`HomeScreen`, `ServiceCard`, `ServiceDetailScreen`, etc.), image rendering follows a strict, multi-stage fallback:

```text
API Raw Image Field
        ↓
ImageUrlHelper.resolve(rawImage)
        ↓
Is resolvedUrl null or empty?
  ├─ YES ➔ Immediate Semantic Icon Container (Gradient background + Lucide/Material vector icon)
  └─ NO  ➔ CachedNetworkImage(imageUrl: resolvedUrl)
                ↓
           HTTP Request to Nginx Server
                ├─ HTTP 200 + image/png/jpeg ➔ Render Real Bitmap Image
                └─ HTTP 200 + text/html (Soft-404 SPA) or HTTP 404/500
                        ↓
                   CachedNetworkImage.errorWidget
                        ↓
                   Render Semantic Category/Service Icon Fallback
```

### Semantic Icon Mapping (`ImageUrlHelper.mapCategoryIcon`)

| Lucide Icon / Slug | Mapped Flutter Material Icon | Semantic Context |
|---|---|---|
| `Carrot` / `veg`, `grocery` | `Icons.shopping_basket_rounded` | Farm-Fresh Produce & Groceries |
| `Truck` / `goods`, `transport`, `pack` | `Icons.local_shipping_rounded` | Logistics, Movers & Goods Transport |
| `Wind` / `ac`, `appliance` | `Icons.ac_unit_rounded` | AC Repair & Home Appliances |
| `Wrench` / `tool`, `repair`, `carpentry` | `Icons.home_repair_service_rounded` | Carpentry & General Maintenance |
| `Sparkles` / `clean` | `Icons.cleaning_services_rounded` | Deep Cleaning & Sanitation |
| `Palette` / `paint` | `Icons.format_paint_rounded` | Home & Commercial Painting |
| `Bolt` / `electric`, `plumb` | `Icons.electric_bolt_rounded` / `Icons.build_rounded` | Electrical & Plumbing Services |
| `Droplet` / `plumbing` | `Icons.plumbing_rounded` | Plumbing & Water Leakage |
| Other / Default | `Icons.category_rounded` | Standard Service Category |

---

## 5. Cache Architecture

- **Engine:** `CachedNetworkImage` (powered by `flutter_cache_manager`).
- **Cache Storage:** Native device disk & memory.
- **Cache Invalidation:** Governed by URL hash. When server assets update with query params or new paths, the cache refreshes automatically.
- **Error Behavior:** Soft-404 HTML responses trigger `errorWidget` on decode failure and do not corrupt the cache with invalid bitmap data.
