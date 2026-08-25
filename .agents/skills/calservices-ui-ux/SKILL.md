---
name: calservices-ui-ux
description: >
  UI/UX design skill for CalServices Flutter app. Defines the design system,
  color tokens, typography, component patterns, and mobile-native interaction
  rules. Use when building any screen or widget.
---

# CalServices Mobile — UI/UX Skill

## Purpose
Provide the complete design system and interaction guidelines for the CalServices
Flutter Android application. This is a mobile-NATIVE redesign — not a shrunk
desktop website.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Section 15 screen inventory)
- SECONDARY: Web app at https://customer.caldimservices.online/ (visual reference only)
- Design System Doc: `docs/UI_DESIGN_SYSTEM.md`

## When to Use
- Building any new screen or widget
- Making color, typography, or spacing decisions
- Choosing interaction patterns (bottom sheet vs dialog vs new screen)
- Handling loading, empty, or error states

## Brand Identity (extracted from web app)
### Colors
- **Primary Green**: `#1A7C5A` (teal-green, used on CTAs, logo, nav links)
- **Primary Dark**: `#0D4D38` (dark green, hover states)
- **Accent Teal**: `#00A878` (highlights, success states)
- **Background**: `#F0F4F8` (very light grey-blue)
- **Surface**: `#FFFFFF` (cards, modals)
- **Text Primary**: `#1A1A2E` (dark navy, headings)
- **Text Secondary**: `#6B7280` (body, subtitles)
- **Error**: `#EF4444` (errors, "Failed to fetch" banners)
- **Warning**: `#F59E0B` (warnings)
- **Success**: `#10B981` (success states, checkmarks)
- **Popular Tag**: `#FEF3C7` bg / `#92400E` text (warm amber)
- **Essential Tag**: `#E0F2FE` bg / `#075985` text (cool blue)

### Typography
- **Display/Hero**: Bold weight, large size (approx 28–36sp on mobile)
- **Heading**: SemiBold, `#1A1A2E`
- **Body**: Regular, `#6B7280`
- **Caption**: Small, muted
- **Font**: Use `Google Fonts` package → `Inter` or `Plus Jakarta Sans`
  (The web uses a clean sans-serif; match on mobile)
- **Price display**: Bold, primary color, ₹ prefix

## Material 3 Implementation Rules
- Use `ThemeData` with `useMaterial3: true`
- Define `ColorScheme.fromSeed(seedColor: Color(0xFF1A7C5A))`
- Override specific colors with brand tokens above
- `filledButton` → primary CTA (green background, white text)
- `outlinedButton` → secondary actions
- `textButton` → tertiary/link actions
- `InputDecoration` → outlined style, rounded corners (12px radius)

## Component Patterns

### Cards
- Radius: 12dp
- Elevation: 1dp (Material 3 tonal elevation)
- Padding: 16dp
- White background on `#F0F4F8` page background

### Buttons
- Primary CTA: `FilledButton`, height 52dp, full-width in most contexts
- Min touch target: 48x48dp (accessibility requirement)
- Loading state: show `CircularProgressIndicator.adaptive()` inside button

### Bottom Sheets
Use `showModalBottomSheet` with `useSafeArea: true` for:
- Package/add-on selection
- Reschedule flow
- Refund request
- Address picker
- Quantity adjustment

### List Items
- Service cards: image thumbnail (right-aligned), title, description, price, duration, ADD button
- Booking list items: status chip, service name, date, amount, action buttons from `available_actions`

### Status Chips
- `new_request`: Blue `#3B82F6`
- `confirmed`: Teal `#1A7C5A`
- `assigned`: Purple `#7C3AED`
- `in_progress`: Orange `#F59E0B`
- `completed`: Green `#10B981`
- `cancelled`: Red `#EF4444`
- `refund_requested`: Yellow `#D97706`

## Required States (every network-driven screen)
1. **Loading**: `Shimmer` skeleton or `CircularProgressIndicator`
2. **Empty**: Illustration + descriptive message + optional CTA
3. **Error**: Icon + message + **Retry** button
4. **Success**: Normal content render
5. **Pull-to-Refresh**: `RefreshIndicator` on all list screens

## Navigation Patterns
- Bottom navigation bar: Home, My Bookings, Support, Profile (4 tabs)
- AppBar: back button, title, contextual actions
- No auth wall before catalog browsing or booking creation
- Android back button: must navigate back naturally (go_router handles this)

## Accessibility
- Minimum contrast ratio 4.5:1 for normal text
- All interactive elements have semantic labels
- No icon-only critical actions without `Semantics` wrapper
- Text scales with system font size (avoid fixed sp that ignores accessibility)

## Screens Inventory (from Handover Bible §15)
1. PhoneAuthScreen + OtpVerificationScreen
2. ProfileCompletionScreen
3. HomeScreen (category discovery)
4. ServiceDetailScreen + PackageSelectorSheet
5. LogisticsBookingScreen
6. AddressListScreen + AddAddressMapScreen
7. BookingCheckoutScreen
8. LiveTrackingScreen
9. MyBookingsScreen + BookingDetailScreen
10. RescheduleModalSheet + RefundRequestSheet
11. SupportCenterScreen + TicketChatScreen
12. FeedbackModal
13. WorkExtensionDecisionScreen (deep-link only)
14. LegalPolicyScreen (static content)

## Common Failure Modes
- Copying desktop layout dimensions to mobile → use responsive sizing, not fixed widths
- Blank white screens on error → always show error state with retry
- Infinite spinner → set timeouts and transition to error state
- Raw JSON in UI → always go through the model layer
- Fabricating technician data when null → show "Technician will be assigned" state
- Showing ₹599.0 fallback as real price → show "Amount unavailable, contact support"
