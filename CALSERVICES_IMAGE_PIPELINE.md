# CalServices — Mobile Multi-Tier Image Pipeline

**Date:** August 23, 2026  
**Document Version:** 1.0.0  
**Target Codebase:** `calservices_customer/`

---

## 1. Executive Pipeline Architecture

To guarantee 100% visual fidelity without blank images, missing assets, or Nginx SPA decoding errors, the mobile application implements a robust **3-Tier Image Fallback Pipeline**:

```
                              ┌────────────────────────┐
                              │    API Image String    │
                              │ (e.g. /mockups/veg/..) │
                              └───────────┬────────────┘
                                          │
                        ┌─────────────────▼─────────────────┐
                        │        ImageUrlHelper.resolve()   │
                        │    Upgrades to Full HTTPS URL     │
                        └─────────────────┬─────────────────┘
                                          │
                                          ▼
                      ┌───────────────────────────────────────┐
                      │    TIER 1: Production Network Image   │
                      │       CachedNetworkImage (HTTPS)      │
                      └───────────────────┬───────────────────┘
                                          │
                           HTTP 200 OK?   │   404 / 500 / SPA HTML Text
                           Valid Bitmap?  ├──────────────────────────────┐
                                          │                              │
                                          ▼                              ▼
                                    ┌───────────┐      ┌───────────────────────────────────┐
                                    │ Rendered  │      │  TIER 2: Bundled Local Mockup     │
                                    │ on Screen │      │  assets/images/mockups/(path)     │
                                    └───────────┘      └─────────────────┬─────────────────┘
                                                                         │
                                                        Asset Exists?    │   Asset Missing?
                                                                         ├───────────────────┐
                                                                         │                   │
                                                                         ▼                   ▼
                                                                   ┌───────────┐   ┌───────────────────┐
                                                                   │ Rendered  │   │ TIER 3: Semantic  │
                                                                   │ on Screen │   │ Lucide / Material │
                                                                   │           │   │ Vector Icon       │
                                                                   └───────────┘   └─────────┬─────────┘
                                                                                             │
                                                                                             ▼
                                                                                       ┌───────────┐
                                                                                       │ Rendered  │
                                                                                       │ on Screen │
                                                                                       └───────────┘
```

---

## 2. Implementation Reference

### A. URL Resolution Helper (`lib/core/utils/image_url_helper.dart`)
- Normalizes relative backend paths (e.g. `/mockups/vegetables_realistic.png` $\rightarrow$ `https://customer.caldimservices.online/mockups/vegetables_realistic.png`).
- Maps local fallback asset paths preserving subdirectories:
  - `/mockups/veg/beetroot.jpg` $\rightarrow$ `assets/images/mockups/veg/beetroot.jpg`
  - `/mockups/category_goods_transports.png` $\rightarrow$ `assets/images/mockups/category_goods_transports.png`
  - `/media/catalog/category_painting.png` $\rightarrow$ `assets/images/mockups/catalog/category_painting.png`

### B. AppRemoteImage Widget (`lib/shared/widgets/app_remote_image.dart`)
```dart
AppRemoteImage(
  imageUrl: service.imageUrl,
  rawPath: service.imageUrl,
  categoryName: service.categoryName,
  slug: service.slug,
  semanticIcon: ImageUrlHelper.mapCategoryIcon(service.categoryName, service.slug),
  width: 80,
  height: 80,
  fit: BoxFit.cover,
)
```

### C. Bundled Mockup Inventory (`pubspec.yaml`)
All 143 official production web mockup assets from `calservices_web/frontend/public/mockups/` are bundled directly inside `calservices_customer/assets/images/mockups/`:
- `assets/images/mockups/`
- `assets/images/mockups/catalog/`
- `assets/images/mockups/veg/`
