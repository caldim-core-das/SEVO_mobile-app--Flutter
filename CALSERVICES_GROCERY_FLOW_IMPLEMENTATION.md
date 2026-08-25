# CalServices — Quick Commerce Grocery Flow Implementation Guide

**Date:** August 23, 2026  
**Document Version:** 1.0.0  
**Target Codebase:** `calservices_customer/`

---

## 1. Architectural Components

```
calservices_customer/
├── lib/
│   ├── core/
│   │   └── utils/
│   │       └── image_url_helper.dart      ← Multi-tier HTTPS / Local / Icon resolver
│   ├── features/
│   │   ├── catalog/
│   │   │   ├── domain/
│   │   │   │   └── catalog_models.dart    ← CatalogFlowType, flowType, displayUnit
│   │   │   ├── presentation/
│   │   │   │   ├── screens/
│   │   │   │   │   ├── category_detail_screen.dart ← Pinned bottom View Cart bar
│   │   │   │   │   └── service_detail_screen.dart  ← Adaptive grocery item detail & CTA
│   │   │   │   └── widgets/
│   │   │   │       └── service_card.dart  ← Live + / - quantity steppers
│   │   ├── booking/
│   │   │   ├── domain/
│   │   │   │   └── cart_notifier.dart     ← CartSummary grocery fee calculation
│   │   │   └── presentation/
│   │   │       └── screens/
│   │   │           ├── grocery_cart_screen.dart ← High-fidelity Quick Commerce cart
│   │   │           └── checkout_screen.dart     ← Scheduled service booking + guard
│   │   └── home/
│   │       └── presentation/
│   │           └── screens/
│   │               └── home_screen.dart   ← Live shopping cart badge
│   └── routing/
│       └── app_router.dart                ← /cart route registration
└── test/
    └── features/
        └── booking/
            └── quick_commerce_flow_test.dart ← 100% passing test coverage
```

---

## 2. Business Logic Breakdown

### A. Flow Classification
```dart
enum CatalogFlowType {
  /// Quick commerce: instant/express delivery, items cart, quantity (+/-), delivery address, grocery checkout
  grocery,

  /// Service booking: technicians, packages, inclusions/exclusions, date/time slot picker, advance deposit
  serviceBooking,
}
```

- **Category Level**:
  ```dart
  CatalogFlowType get flowType {
    final slugLower = slug.toLowerCase();
    final nameLower = name.toLowerCase();
    if (id == 18 ||
        slugLower.contains('vegetable') ||
        slugLower.contains('grocer') ||
        slugLower.contains('food') ||
        nameLower.contains('vegetable') ||
        nameLower.contains('grocer') ||
        nameLower.contains('food')) {
      return CatalogFlowType.grocery;
    }
    return CatalogFlowType.serviceBooking;
  }
  ```

- **Item Level**:
  ```dart
  CatalogFlowType get flowType {
    if (categoryId == 18) return CatalogFlowType.grocery;
    final catSlugLower = (categorySlug ?? '').toLowerCase();
    final catNameLower = (categoryName ?? '').toLowerCase();
    final srvSlugLower = slug.toLowerCase();
    final titleLower = title.toLowerCase();
    if (catSlugLower.contains('vegetable') ||
        catSlugLower.contains('grocer') ||
        catSlugLower.contains('food') ||
        catNameLower.contains('vegetable') ||
        catNameLower.contains('grocer') ||
        catNameLower.contains('food') ||
        srvSlugLower.startsWith('veg-') ||
        srvSlugLower.contains('beetroot') ||
        srvSlugLower.contains('grocery') ||
        titleLower.contains('beetroot')) {
      return CatalogFlowType.grocery;
    }
    return CatalogFlowType.serviceBooking;
  }
  ```

---

### B. Fee & Billing Calculations (Web Parity)

```dart
if (isGrocery) {
  // Delivery fee: ₹25 (FREE if subtotal >= ₹200)
  final freeDeliveryThreshold = Decimal.parse('200.00');
  final deliveryFee = subtotal >= freeDeliveryThreshold
      ? Decimal.zero
      : Decimal.parse('25.00');

  // Handling and packaging: ₹5
  final handlingFee = Decimal.parse('5.00');

  // Small cart fee: ₹15 if subtotal < ₹100
  final smallCartThreshold = Decimal.parse('100.00');
  final smallCartFee =
      subtotal < smallCartThreshold ? Decimal.parse('15.00') : Decimal.zero;

  final total = subtotal + deliveryFee + handlingFee + smallCartFee + tipAmount;

  return CartSummary(
    itemCount: count,
    subtotal: subtotal,
    serviceFee: Decimal.zero,
    deliveryFee: deliveryFee,
    handlingFee: handlingFee,
    smallCartFee: smallCartFee,
    tipAmount: tipAmount,
    taxes: Decimal.zero,
    total: total,
    advancePayable: total, // 100% settlement
    balancePayable: Decimal.zero,
    isGroceryCart: true,
  );
}
```

---

## 3. Screen States & User Journey

1. **Category Browse**:
   - User opens *Farm-Fresh Vegetables & Groceries*.
   - Each item displays unit (e.g. `500 g`), `⚡ 10-15 MINS` speed badge, and price `₹37`.
   - Card displays an active `+ ADD` button.
   - Tapping `+` immediately adds the item to the cart and displays `[-] 1 [+]`.
   - Bottom pinned bar reveals: `1 ITEM | ₹37` with **"View Cart"** button.

2. **Item Detail View**:
   - Tapping an item opens the product detail view.
   - Shows farm-fresh highlights (Hosur local farm harvest, zero chemical preservatives, 100% replacement guarantee).
   - Bottom bar contains live stepper `[-] {qty} [+]` and "View Cart" CTA.
   - **No appointment date/time picker is shown.**

3. **Quick Commerce Cart (`GroceryCartScreen`)**:
   - Header shows total item count.
   - Priority delivery banner: *"Delivery in 10-15 mins from Hosur hub"*.
   - Item rows with photo, unit, price, and `+`/`-` steppers.
   - "Add More Farm Produce" button.
   - Delivery partner tip selection (`₹20`, `₹30`, `₹50`, `None`).
   - Transparent bill breakdown.
   - Delivery address card with instant modal switcher.
   - Bottom Bar: *"Place Grocery Order"* $\rightarrow$ creates order & navigates to order confirmation with 15-20 min ETA.
