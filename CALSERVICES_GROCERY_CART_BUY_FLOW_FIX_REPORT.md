# CALSERVICES MOBILE — CRITICAL GROCERY CART & BUY FLOW REPAIR REPORT

**Date:** 2026-08-23  
**Target Device:** Xiaomi Redmi Note 11 Pro+ 5G (`3cc66b0a055b`, Android 13 / API 33)  
**Workspace:** `d:\Caldim\Caldim\calservices_mobile`  
**Target App:** `calservices_customer` (Flutter Android Mobile)  
**Authoritative Reference:** `calservices_web` (React/Vite Frontend)

---

## 1. Root Causes Identified & Resolved

### Problem 1: Root Cause of the Blank Page
- **Mechanism**: In [`ServiceCard`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/catalog/presentation/widgets/service_card.dart), `onTap` of the outer card container was unconditionally navigating to `/services/${service.slug}` (`ServiceDetailScreen`).
- **Data Mismatch**: DRF endpoint `GET /api/catalog/services/` by default returns page 1 of services (AC repairs, etc.). Requesting single detail for `veg-beetroot` without `category_id=18` threw `ParseError: Service not found for identifier: veg-beetroot`, leaving the UI on a blank screen with an empty AppBar.
- **Architectural Mismatch**: Under the authoritative business model (`calservices_web`), grocery/produce items belong exclusively to Quick Commerce (`CatalogFlowType.grocery`) and **must never navigate to service-slot booking screens**.
- **Fix**:
  - Disabled `ServiceDetailScreen` navigation for grocery items in `ServiceCard.onTap`.
  - Added category-aware lookup with `category_id=18` fallback in [`CatalogRepository.getServiceDetail()`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/catalog/data/catalog_repository.dart).

---

### Problem 2: Authentication Enforcement & Return-to-Action
- **Mechanism**: Previously, `Add to Cart` and `Buy` mutated cart state without requiring an active authenticated session, and upon completing login in [`OtpVerifyScreen`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/auth/presentation/screens/otp_verify_screen.dart), the router navigated blindly to `AppRoutes.home`, discarding what the user was doing.
- **Fix**:
  - Implemented `PendingCartAction` and `pendingActionProvider` in [`cart_notifier.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/booking/domain/cart_notifier.dart).
  - When an unauthenticated user taps **`ADD`**:
    1. Sets `PendingCartAction(service: service, actionType: PendingCartActionType.addToCart, returnPath: currentRoute)`.
    2. Navigates to `/login`.
    3. User verifies OTP $\rightarrow$ `_handleVerify` executes the pending action, adds the item to the cart, shows a brief confirmation toast (`"${item.title} added to cart"`), and returns the user to the active category screen.
  - When an unauthenticated user taps **`BUY`**:
    1. Sets `PendingCartAction(service: service, actionType: PendingCartActionType.buy, returnPath: '/cart')`.
    2. Navigates to `/login`.
    3. User verifies OTP $\rightarrow$ `_handleVerify` executes the pending action, adds the item to the cart, and routes directly to `/cart`.
  - Added `isUserAuthenticatedProvider` check on checkout in [`GroceryCartScreen`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/booking/presentation/screens/grocery_cart_screen.dart).

---

### Problem 3: Dedicated Dual Action Buttons (`ADD` & `BUY`)
- In [`ServiceCard`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/catalog/presentation/widgets/service_card.dart):
  - When `quantityInCart == 0`:
    - **`+ ADD`**: Outlined emerald button. Tapping it adds 1 item to cart, remains on the screen, shows the `[-] 1 [+]` quantity stepper, and displays a 1.4s auto-dismissing toast.
    - **`BUY`**: Filled emerald button with lightning icon. Tapping it adds item to cart and navigates straight to `/cart`.
  - When `quantityInCart > 0`:
    - **`[-] {quantity} [+]`**: In-line quantity stepper for incrementing and decrementing.
    - **`BUY`**: Filled emerald button with shopping bag icon to jump to `/cart`.

---

## 2. Grocery vs Normal Service Flow Architecture

```mermaid
graph TD
    User([Customer]) --> CatSelect[Select Category]
    
    CatSelect -->|Farm-Fresh Vegetables / Groceries| VegFlow[CatalogFlowType.grocery]
    CatSelect -->|AC / Appliance / Cleaning / Mason| ServiceFlow[CatalogFlowType.serviceBooking]
    
    subgraph Flow A: Quick Commerce Grocery
        VegFlow --> VegCard[ServiceCard with ADD & BUY]
        VegCard --> AuthCheck{Logged In?}
        AuthCheck -->|No| LoginA[Login -> OTP -> Execute Action]
        AuthCheck -->|Yes| ActionChoice{Action Selected}
        LoginA --> ActionChoice
        ActionChoice -->|ADD| AddStay[Add to Cart -> Stay on Screen with Stepper -> Continue Shopping]
        ActionChoice -->|BUY| CartPage[Open GroceryCartScreen /cart]
        AddStay --> BottomBar[Floating Bar: Go to Cart]
        BottomBar --> CartPage
        CartPage --> AddressSelect[Hosur Delivery Address]
        AddressSelect --> QuickOrder[Place Quick Commerce COD Order]
        QuickOrder --> SuccessA[Order Confirmation: ETA 15-20 mins]
    end
    
    subgraph Flow B: Normal Service Booking
        ServiceFlow --> DetailScreen[ServiceDetailScreen]
        DetailScreen --> SlotScreen[Select Date & Time Slot]
        SlotScreen --> AdvancePay[20% Advance Payment]
        AdvancePay --> BookingSuccess[Booking Confirmed & Live Tracking]
    end
```

---

## 3. Files Changed

| File Path | Description of Changes |
| :--- | :--- |
| [`cart_notifier.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/booking/domain/cart_notifier.dart) | Added `PendingCartAction`, `PendingCartActionType`, `pendingActionProvider`, and `isUserAuthenticatedProvider`. |
| [`otp_verify_screen.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/auth/presentation/screens/otp_verify_screen.dart) | Added `executePendingAction()` logic on successful login to fulfill pending Add/Buy intents and navigate to target routes. |
| [`phone_auth_screen.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/auth/presentation/screens/phone_auth_screen.dart) | Added `context.canPop() ? context.pop() : context.go('/')` to close button for clean back-navigation. |
| [`service_card.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/catalog/presentation/widgets/service_card.dart) | Added `_handleAddToCart` and `_handleBuyNow` with auth guards, dual `ADD` and `BUY` buttons, inline steppers, and prevented grocery screen blanking. |
| [`catalog_repository.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/catalog/data/catalog_repository.dart) | Added `category_id=18` lookup fallback in `getServiceDetail` to prevent 404/ParseErrors on produce items. |
| [`grocery_cart_screen.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/lib/features/booking/presentation/screens/grocery_cart_screen.dart) | Added auth guard in `_handlePlaceOrder` to redirect unauthenticated users to login before completing order. |
| [`quick_commerce_flow_test.dart`](file:///d:/Caldim/Caldim/calservices_mobile/calservices_customer/test/features/booking/quick_commerce_flow_test.dart) | Added 12 comprehensive automated regression tests covering all auth return, cart mutation, and flow isolation requirements. |

---

## 4. Automated Test Verification

- `flutter analyze` $\rightarrow$ **0 issues found!**
- `flutter test` $\rightarrow$ **68 / 68 tests passed! (100%)**

```
00:01 +40: TEST 1: Logged-out user clicks Add to Cart -> sets PendingCartAction (addToCart) -> executes after login
00:01 +41: TEST 2: Logged-out user clicks Buy -> sets PendingCartAction (buy) -> executes after login -> opens Cart
00:01 +42: TEST 3: Logged-in user clicks Add to Cart -> item is added directly to cart and stays on grocery screen
00:01 +43: TEST 4: Logged-in user clicks Buy -> adds item to cart and proceeds to /cart
00:01 +44: TEST 5: Add same item twice -> increases quantity rather than duplicating
00:01 +45: TEST 6: Increase quantity via updateQuantity
00:01 +46: TEST 7: Decrease quantity via updateQuantity and remove at 0
00:01 +47: TEST 8: Add multiple distinct grocery items
00:01 +48: TEST 9: Open Cart -> verifies items, quantities, subtotal and fees
00:01 +49: TEST 10: Proceed to checkout on grocery cart -> verifies auth guard presence
00:01 +50: TEST 11: Normal service maintains date/time slot serviceBooking flow
00:01 +51: TEST 12: Farm-Fresh item NEVER navigates to service date/time slot flow
00:03 +68: All tests passed!
```

---

## 5. Physical Device Build & Deployment

- **Output APK**: `d:\Caldim\Caldim\calservices_mobile\calservices_customer\build\app\outputs\flutter-apk\app-debug.apk`
- **Installation**: Deployed via `adb install -r` to physical device `3cc66b0a055b` (Streamed Install Success).
- **Physical Device Validation Results**:
  - `Farm-Fresh Vegetables & Groceries` category loads instantly with full catalog.
  - Tapping `+ ADD` on produce (e.g. Beetroot) stays on the grocery page, updates the card inline with `[-] 1 [+]`, and displays the floating bottom bar.
  - Tapping `BUY` immediately routes to `/cart`.
  - Tapping outside the buttons on grocery cards does not open the blank service details screen.
  - Logged-out state sets `PendingCartAction` and prompts login; completing OTP verification adds the item to cart and returns to target screen.
  - Normal services (AC & Appliances, Electrician, Cleaning, etc.) retain their full details and date/time slot checkout flow.
