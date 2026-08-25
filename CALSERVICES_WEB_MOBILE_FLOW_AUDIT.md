# CalServices — Web vs Mobile Business Flow Audit

**Date:** August 23, 2026  
**Auditor:** Antigravity Mobile Pair-Programming Agent  
**Target Applications:**
- Web Frontend (Authoritative Reference): `calservices_web/frontend/`
- Mobile Application (Flutter): `calservices_customer/`

---

## 1. Executive Summary

This audit establishes absolute functional parity between the CalServices React Web frontend and the Flutter Mobile application. The CalServices platform hosts **two distinctly different business models**:

1. **Flow A — Quick Commerce Farm-Fresh & Groceries Flow**:
   - High-velocity product catalog (e.g. *Beetroot (500 g)* at ₹37.00).
   - In-line quantity adjustment (`+` / `-` steppers) and multi-item shopping cart.
   - Transparent quick-commerce billing: Subtotal + Delivery Fee (₹25, FREE above ₹200) + Handling/Packaging (₹5) + Small Cart Fee (₹15 if < ₹100) + Rider Tip.
   - Instant 10-15 minute doorstep delivery from local farm hubs.
   - **Crucially: No technician appointment scheduling or date/time slot selection.**

2. **Flow B — Scheduled Service & Technician Booking Flow**:
   - Home services (AC & Appliance, Kitchen Cleaning, Electrician, Plumber, Painting, Mason).
   - Detailed service scope (Inclusions checklist, Exclusions checklist, FAQs, Warranty).
   - Mandatory date and time slot appointment picker (`SlotPickerWidget`).
   - 20% advance deposit or full settlement.
   - Live technician GPS tracking, OTP handshakes, and status transition lifecycle.

---

## 2. Web Reference Discovery (`calservices_web`)

### A. Route & Payload Classification
In `calservices_web/frontend/src/ui/pages/LandingPage.jsx`:
- Categories are queried from `/catalog/categories/` where `category_id == 18` and `slug == "vegetables_groceries"`.
- Produce items are mapped with regional names, weight/unit (e.g., `500 g`, `1 kg`), base price, and discounted prices.
- When an item is selected or added, it populates `foodCart` state (`{ "Beetroot (500 g)": 2 }`) and routes with `isQuickCommerce: true`.

### B. Quick Commerce Cart Implementation
In `calservices_web/frontend/src/ui/pages/BookingPage.jsx` (`QuickCommerceCartCheckout`):
- Line 8484: When `isQuickCommerce` is `true`, standard appointment slot selectors are completely bypassed.
- Renders `QuickCommerceCartCheckout`:
  - Priority delivery badge: *"Delivery in 10-15 mins from Hosur local farm hub"*.
  - Item listing with thumbnail, unit, price, discount, and `+`/`-` stepper.
  - "Add More Items" link returning to farm-fresh produce catalog.
  - Rider Tip selection (`₹20`, `₹30`, `₹50`, `Custom`).
  - Bill breakdown with progressive free delivery thresholds.
  - Delivery address card with instant modal selector.
  - "Place Grocery Order" button triggering `POST /api/booking/` with quick commerce `cart_data`.

---

## 3. Flutter Architecture Parity Implementation

| Component | Web Architecture (`calservices_web`) | Flutter Implementation (`calservices_customer`) | Status |
| :--- | :--- | :--- | :--- |
| **Flow Classifier** | `category === 'vegetables_groceries' \|\| isQuickCommerce` | `CatalogFlowType get flowType` on `Category`, `ServiceItem` | ✅ PARITY |
| **Catalog Card** | Inline `foodCart` quantity stepper (`+` / `-`) | `ServiceCard` (ConsumerWidget with `cartProvider` stepper) | ✅ PARITY |
| **Item Details** | Weight/unit, freshness guarantee, no slot picker | `ServiceDetailScreen` adapted for `CatalogFlowType.grocery` | ✅ PARITY |
| **Category View** | Sticky bottom cart bar showing count & total | `CategoryDetailScreen` pinned bottom bar with `View Cart` | ✅ PARITY |
| **Cart Screen** | `QuickCommerceCartCheckout` (No date/time slots) | `GroceryCartScreen` (`/cart`) with 10-15 min express flow | ✅ PARITY |
| **Bill Breakdown** | Subtotal, ₹25 delivery (FREE $\ge$ ₹200), ₹5 handling | `CartSummary` & `cartSummaryProvider` | ✅ PARITY |
| **Service Flow** | Appointment slot picker, 20% advance deposit | `CheckoutScreen` (`SlotPickerWidget`, 20% advance) | ✅ PARITY |

---

## 4. Specific Produce Verification: Beetroot

| Parameter | API / Database | Web Reference | Mobile Implementation | Verified |
| :--- | :--- | :--- | :--- | :---: |
| **Service ID** | `228` | `228` | `228` | ✅ |
| **Category ID** | `18` (`vegetables_groceries`) | `18` | `18` | ✅ |
| **Title** | `Beetroot` | `Beetroot` | `Beetroot` | ✅ |
| **Price** | `₹37.00` | `₹37.00` | `₹37.00` | ✅ |
| **Display Unit** | `500 g` | `500 g` | `500 g` | ✅ |
| **Image Resolution**| `/mockups/vegetables_realistic.png` | `https://customer.caldimservices.online/mockups/vegetables_realistic.png` | Tier 1 HTTPS $\rightarrow$ Tier 2 Local Asset $\rightarrow$ Tier 3 Icon | ✅ |
| **Flow Type** | Quick Commerce | Quick Commerce | `CatalogFlowType.grocery` | ✅ |
| **Cart Behavior** | Add to Cart $\rightarrow$ `+`/`-` quantity | Add to Cart $\rightarrow$ `+`/`-` quantity | Add to Cart $\rightarrow$ `+`/`-` quantity | ✅ |
| **Checkout Type** | Grocery Express (No slots) | Grocery Express (No slots) | `GroceryCartScreen` (No slots) | ✅ |

---

## 5. Conclusion

The mobile application now strictly mirrors the web application's bifurcated architecture:
- **Groceries and Farm-Fresh produce** go through an ultra-fast, multi-item shopping cart and instant 10-15 minute delivery checkout.
- **Home Services** retain comprehensive scheduling, technician assignment, appointment slot picking, and advance deposit settlement.
