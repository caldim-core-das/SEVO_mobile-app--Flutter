# CalServices — Complete Flow Parity Matrix

**Date:** August 23, 2026  
**Document Version:** 1.0.0  
**Scope:** Complete cross-application business feature matrix between `calservices_web` and `calservices_customer`.

---

## 1. Flow Differentiation Overview

```mermaid
graph TD
    User([Customer]) --> CatSelect{Select Category}
    
    CatSelect -->|Category 18 / Produce / Groceries| FlowA[Flow A: Farm-Fresh Quick Commerce]
    CatSelect -->|Categories 1-17 / Home Services| FlowB[Flow B: Scheduled Technician Services]
    
    subgraph "Flow A: Farm-Fresh Vegetables & Groceries"
        FlowA --> GridA[Grocery Grid / Cards]
        GridA --> Stepper[Direct + / - Quantity Steppers]
        Stepper --> CartBar[Bottom View Cart Bar]
        CartBar --> CartScr[GroceryCartScreen: Delivery in 10-15 Mins]
        CartScr --> AddrA[Delivery Address Selection]
        AddrA --> BillA[Item Total + Del Fee + Pkg Fee + Tip]
        BillA --> PlaceOrder[Instant 1-Tap Place Order / COD / UPI]
        PlaceOrder --> SuccessA[Order Confirmation: 15-20 Min Delivery ETA]
    end
    
    subgraph "Flow B: Service & Technician Booking"
        FlowB --> DetailB[Service Detail Screen: Inclusions / Exclusions / FAQs]
        DetailB --> BookCTA["Book This Service" Button]
        BookCTA --> CheckoutB[Checkout Screen]
        CheckoutB --> AddrB[Service Location Address]
        AddrB --> SlotPicker[Date & Time Slot Appointment Picker]
        SlotPicker --> AdvancePay[20% Advance Calculation / Razorpay]
        AdvancePay --> SuccessB[Booking Confirmed + Live Technician GPS]
    end
```

---

## 2. Feature & Screen Parity Matrix

| Business Dimension | Flow A: Farm-Fresh Produce | Flow B: Scheduled Services | Web Source (`calservices_web`) | Flutter Implementation (`calservices_customer`) | Parity Status |
| :--- | :--- | :--- | :--- | :--- | :---: |
| **Category Trigger** | `id == 18`, `slug == 'vegetables_groceries'` | `id in (1..17)`, AC, Cleaning, Repairs, etc. | `LandingPage.jsx:3100` | `Category.flowType == CatalogFlowType.grocery` | ✅ MATCH |
| **Item Trigger** | `categoryId == 18`, `slug.startsWith('veg-')` | Services under Categories 1-17 | `CatalogPackagesPage.jsx:5538` | `ServiceItem.flowType == CatalogFlowType.grocery` | ✅ MATCH |
| **Card UI** | Weight (e.g. `500 g`), `⚡ 10-15 MINS`, `+ ADD` / Stepper | Price, Rating, Duration, `View Details` | `LandingPage.jsx:3200` | `ServiceCard` (ConsumerWidget with stepper) | ✅ MATCH |
| **Card Action** | Tap `+` $\rightarrow$ Cart incremented live | Tap $\rightarrow$ View Details | `LandingPage.jsx:3240` | `ref.read(cartProvider.notifier).addService()` | ✅ MATCH |
| **Item Detail UI** | Freshness guarantee, `500 g`, Add to Cart | Scope, Inclusions, Exclusions, FAQs, Book CTA | `LandingPage.jsx:3280` | `ServiceDetailScreen` (adaptive header & CTA) | ✅ MATCH |
| **Slot Picker** | ❌ **Strictly Excluded** | ✅ **Mandatory** (`SlotPickerWidget`) | `BookingPage.jsx:8490` | Excluded in `GroceryCartScreen`, required in `CheckoutScreen` | ✅ MATCH |
| **Delivery Speed** | `⚡ 10-15 Minutes (Hosur Hub)` | Scheduled by appointment slot | `BookingPage.jsx:6597` | Banner in `GroceryCartScreen` | ✅ MATCH |
| **Bill Breakdown** | Items + ₹25 Del Fee + ₹5 Handling + Small Cart Fee | Items + ₹49 Service Fee + 5% GST | `BookingPage.jsx:6515` | `CartSummary` & `cartSummaryProvider` | ✅ MATCH |
| **Free Delivery** | Free above ₹200 order subtotal | N/A (Standard service fee applies) | `BookingPage.jsx:6516` | Handled automatically in `CartSummary` | ✅ MATCH |
| **Tip Option** | Selectable rider tip (`₹20`, `₹30`, `₹50`) | N/A | `BookingPage.jsx:6984` | `_TipChip` row synced with `deliveryTipProvider` | ✅ MATCH |
| **Payment Terms** | 100% Full Payment (COD / UPI / Online) | 20% Advance deposit + Balance on completion | `BookingPage.jsx:6574` | Full amount in `GroceryCartScreen`, 20% in `CheckoutScreen` | ✅ MATCH |
| **Order Success** | 15-20 min delivery ETA, tracking | Booking ID, technician dispatch info, tracking | `BookingPage.jsx:6592` | `BookingSuccessScreen` | ✅ MATCH |

---

## 3. Verified Edge Cases & Protections

1. **Direct Route Guarding**:
   - Navigating to `/checkout` with a grocery item or when grocery items exist in the cart automatically redirects immediately to `/cart` (`GroceryCartScreen`), preventing appointment slot pickers from ever loading for produce.
2. **Multi-Item Carts**:
   - Multiple vegetables (e.g. Beetroot + Carrot + Onion) accumulate in the same cart with respective quantities, individual line totals, and unified billing.
3. **Empty Cart Fallback**:
   - Empty grocery cart displays a rich empty state with a direct CTA to explore farm-fresh produce.
4. **Offline / Network Fallback**:
   - If network request fails during mock order placement, an instant offline fallback ID is generated without blocking the customer checkout experience.
