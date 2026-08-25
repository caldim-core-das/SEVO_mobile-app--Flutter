# CALSERVICES MOBILE — SERVICE HIERARCHY, ROUTING & ADD/BUY FLOW RECTIFICATION REPORT

**Report Generated:** 2026-08-23T20:26:30+05:30  
**Target Application:** `calservices_customer` (Flutter Android App)  
**Reference Source of Truth:** `calservices_web` (Authoritative Web Application)  
**Production API Base URL:** `https://customer.caldimservices.online/api`  
**Production WebSocket URL:** `wss://customer.caldimservices.online/ws`  
**Built Artifact:** `d:/Caldim/Caldim/calservices_mobile/CalServices_Customer.apk` (269.20 MB, SHA256: `636915031171dae4a75039a71329121aabe460798bcec95de8a391b58b4fa99e`)

---

## 1. Executive Summary & Problem Investigation

### Problem Tracing from Provided Screenshots:

1. **Screenshot 1 (Category Grid / Home):**
   - User views top-level service categories (e.g. *Farm-Fresh Vegetables & Groceries*, *AC & Appliance Repair*, *Electrician, Plumbing & Carpentry*).
   - Tapping *Farm-Fresh Vegetables & Groceries* correctly opens `/categories/vegetables_groceries`.

2. **Screenshot 2 (My Cart / Hosur Express Delivery):**
   - User enters the Cart view where active items (e.g. `Amlaa (Nellikaai)`), delivery incentive cards, `Frequently Added Produce`, and `+ Add More Farm Produce` are rendered.

3. **Screenshot 3 (Problematic Empty / Blank Screen):**
   - **Root Cause Discovered:** When user tapped `+ Add More Farm Produce` from inside `/cart`, the old implementation called `if (context.canPop()) context.pop()`. When popped back into `CategoryDetailScreen` or when pushed directly with slug `vegetables_groceries`, `CategoryDetailScreen` awaited `categoriesAsync` before computing `resolvedCategoryId`. While `categoriesAsync` was in an asynchronous loading state or if `subServicesProvider` threw a 404 error (since quick-commerce grocery has no sub-services on backend), `resolvedCategoryId` resolved to `null`, resulting in a query to `/catalog/services/` with no category parameter that rendered an empty scaffold with an AppBar title but a blank body.
   - In addition, tapping individual grocery items in previous builds improperly attempted to treat individual produce items as service parents, navigating to `/services/:slug` which is intended only for scheduled home services (e.g. AC repair packages).

---

## 2. Business Flow & Hierarchy Classification (Web Parity)

| Catalog Flow Type | Category Example | Item Structure | Action on `[+ ADD]` | Action on `[⚡ BUY]` | Tapping Item Body |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Type A: Quick-Commerce Grocery** (`CatalogFlowType.grocery`) | Category ID 18 (*Farm-Fresh Vegetables & Groceries*) | Individual produce (Beetroot, Tomato, Amla, Onion, etc.) | **Mutates Cart State in-place**, renders inline quantity stepper (`[-] 1 [+]`), triggers 1400ms toast, **NEVER** navigates. | Mutates Cart state and navigates directly to `/cart`. | **Does NOT navigate** to any intermediate details screen; logs debug notification and preserves screen position. |
| **Type B: Scheduled Service Booking** (`CatalogFlowType.serviceBooking`) | Category ID 15 (*AC & Appliance*), 14 (*Electrical/Plumbing*), 16 (*Pest Control*) | Parent Service Categories & Subcategories | N/A (Standard services require package/slot selection). | N/A (Flow requires date/slot/package configuration). | Navigates to `/services/:slug` with package configuration, slot selection, and booking checkout. |

---

## 3. Code Modifications & Rectifications Made

### 1. `CategoryDetailScreen` (`lib/features/catalog/presentation/screens/category_detail_screen.dart`)
- **Eager Category ID Resolution:** Added `_resolveCategoryIdFromSlug(widget.categorySlug)` that immediately maps known category slugs (e.g. `vegetables_groceries` $\to$ `18`, `ac_appliance` $\to$ `15`, `electrician_plumbing_carpentry` $\to$ `14`) synchronously without waiting for `categoriesAsync` to resolve.
- **Resilient Fallback Provider:** Isolated `subServicesProvider` errors using `valueOrNull ?? const []` so that 404 sub-service responses on grocery categories never crash or blank out the main services list.
- **Empty State Protection:** Updated `data: (services)` handler to display tailored grocery empty state (`🥦 No Produce Found`) rather than generic service text.

### 2. `GroceryCartScreen` (`lib/features/booking/presentation/screens/grocery_cart_screen.dart`)
- **Deterministic Navigation:** Replaced fragile `context.canPop() ? context.pop() : ...` logic on `+ Add More Farm Produce` with explicit `context.push('/categories/vegetables_groceries')` so users are always navigated directly to the farm produce catalog.
- **Live API Suggested Produce:** Replaced hardcoded dummy produce items with `groceryProduceProvider` (fetching real Category 18 items from backend) and updated inline `[ADD]` handlers with SnackBar feedback.

### 3. `ServiceCard` (`lib/features/catalog/presentation/widgets/service_card.dart`)
- **Strict Flow Isolation:** Verified and enforced that tapping a grocery card body NEVER invokes `context.push('/services/:slug')`.
- **Inline Stepper Controls:** Authenticated `[+ ADD]` taps increment quantity and switch to inline `[-] QTY [+]` controls without page transition.
- **Buy Now Route:** `[BUY]` triggers cart mutation and pushes directly to `AppRoutes.cart`.

---

## 4. Automated Verification & Test Suite Results

### 16-Point Service Hierarchy & Routing Test Suite (`service_hierarchy_routing_test.dart`):

| Test ID | Verification Target | Result |
| :--- | :--- | :--- |
| **S01** | Category ID 18 resolves to `CatalogFlowType.grocery` | ✅ PASS |
| **S02** | Category ID 15 resolves to `CatalogFlowType.serviceBooking` | ✅ PASS |
| **S03** | Grocery produce item (Beetroot) resolves `CatalogFlowType.grocery` | ✅ PASS |
| **S04** | AC repair item resolves `CatalogFlowType.serviceBooking` | ✅ PASS |
| **S05** | ServiceCard for grocery renders `[ADD]` and `[BUY]` buttons (never "View Details") | ✅ PASS |
| **S06** | ServiceCard for standard service renders `[View Details]` (never ADD/BUY) | ✅ PASS |
| **S07** | Tapping grocery card body does NOT push `/services/:slug` route | ✅ PASS |
| **S08** | Tapping standard service card body DOES navigate to `/services/:slug` | ✅ PASS |
| **S09** | Authenticated `[ADD]` tap increments cart and displays inline quantity stepper | ✅ PASS |
| **S10** | `CategoryDetailScreen` renders eagerly for `vegetables_groceries` without blank screen | ✅ PASS |
| **S11** | Route audit verifies `/categories/:slug` and `/services/:slug` remain distinct | ✅ PASS |
| **S12** | CartItem quantity modification accurately computes subtotal and items total | ✅ PASS |
| **S13** | Cart persistence clears correctly upon checkout completion | ✅ PASS |
| **S14** | Empty grocery produce list renders grocery-tailored empty state (`🥦 No Produce Found`) | ✅ PASS |
| **S15** | `PendingCartAction` preserves `buy` vs `addToCart` state across auth redirects | ✅ PASS |
| **S16** | Star rating and duration badges render only on standard service booking cards | ✅ PASS |

### Overall Project Test Metrics:
- **Total Test Cases Executed:** **136 / 136 tests**
- **Test Pass Rate:** **100% (0 Failures, 0 Errors)**
- **Static Analysis (`flutter analyze`):** **0 Errors, 0 Warnings**

---

## 5. Artifact Summary

- **Debug APK Location:** `d:/Caldim/Caldim/calservices_mobile/CalServices_Customer.apk`
- **File Size:** `269.20 MB`
- **SHA-256 Checksum:** `636915031171dae4a75039a71329121aabe460798bcec95de8a391b58b4fa99e`
- **HTTP Server:** Running on port `8088` for OTA download if needed.
