import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/image_url_helper.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_remote_image.dart';
import '../../../addresses/domain/address_notifier.dart';
import '../../../booking/domain/booking_models.dart';
import '../../../booking/domain/booking_providers.dart';
import '../../../catalog/domain/catalog_models.dart';
import '../../../catalog/domain/catalog_providers.dart';
import '../../../catalog/presentation/widgets/product_card.dart';
import '../../../logistics/domain/logistics_providers.dart';

/// Up to 6 distinct services/groceries pulled from the customer's own
/// booking history for the "Book Again" shortcut row beneath the promo
/// banner — never an invented or hardcoded list. De-duplicated by service
/// id so re-ordering the same thing repeatedly doesn't crowd out other
/// recent orders. Bookings are sorted most-recent-first by their own
/// `createdAt` rather than assumed to already arrive that way from the API.
List<ServiceItem> _recentBookAgainItems(List<Booking> bookings) {
  final sorted = [...bookings]..sort((a, b) {
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

  final seenServiceIds = <int>{};
  final result = <ServiceItem>[];
  for (final booking in sorted) {
    for (final item in booking.items) {
      if (seenServiceIds.add(item.service.id)) {
        result.add(item.service);
        if (result.length == 6) return result;
      }
    }
  }
  return result;
}

/// Screen 6: Home Screen
/// Reference-driven UI layout with location header, hero promo, "Essential
/// Picks" / "Recommended Services" strips, "Why Choose SEVO?" trust
/// features, and promotional coupons.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final groceryEssentialsAsync = ref.watch(groceryProduceProvider);
    final popularServicesAsync = ref.watch(popularServicesProvider);
    final myBookingsAsync = ref.watch(myBookingsProvider(null));
    final selectedAddress = ref.watch(selectedAddressProvider);
    final customerLocation = ref.watch(customerLocationProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    // Resolve display location
    final displayLocation = selectedAddress != null
        ? '${selectedAddress.addressType.toUpperCase()}: ${selectedAddress.addressLine1.isNotEmpty ? selectedAddress.addressLine1 : selectedAddress.city}'
        : customerLocation.address;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Dark-to-light backdrop: navy at the very top fading down into the
          // screen's normal light background, sitting behind the whole
          // scroll view so cards/sections still read as before.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 260,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.navy,
                    AppColors.background,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── 1. Top Location & Notification Bar ──
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    // Location pin & text
                    GestureDetector(
                      onTap: () => context.push('/addresses?select=true'),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 200),
                                    child: Text(
                                      displayLocation,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Notification Bell Icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                            width: 0.8),
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('No new notifications'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── 1.5 Quick Access: Groceries / Services ──
            // Amazon-style top shortcut row (Pay/Fresh/Bazaar/...) adapted
            // to this app's two real business lines. Colorful, high-contrast
            // badges by design — this is the one place the app leans into
            // a punchier palette than the rest of the UI, for the same
            // reason Amazon's row does: it's the first thing a returning
            // customer taps.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickAccessTile(
                        label: 'Groceries',
                        subtitle: 'Fresh, same day',
                        icon: Icons.eco_rounded,
                        badgeColor: AppColors.groceryGreen,
                        backgroundColor: AppColors.groceryGreenLight,
                        onTap: () => context
                            .push('/categories/vegetables_groceries'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickAccessTile(
                        label: 'Services',
                        subtitle: 'Book a pro',
                        icon: Icons.home_repair_service_rounded,
                        badgeColor: AppColors.serviceBlue,
                        backgroundColor: AppColors.serviceBlueLight,
                        onTap: () => context.push('/categories'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── 2. Search Bar ──
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: GestureDetector(
                  onTap: () => context.push('/search'),
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border, width: 0.8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded,
                            color: AppColors.textHint, size: 22),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Search services...',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textHint,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            size: 16,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            // ── 3. Advertisement Banner Carousel (auto-slides every 5s) ──
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: _PromoBannerCarousel(),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // ── 3.5 Book Again (Recent Reservations) ──
            // A separate container, directly beneath the promo banner,
            // showing up to 6 distinct services/groceries pulled from the
            // customer's own past bookings — real reorder history, never a
            // hardcoded or invented list. Sized so 4 cards are visible in
            // the container at a time (the 5th/6th reachable by a short
            // horizontal swipe), rather than a full-width catalog strip.
            // Fixed 2026-08-27: reverted the always-visible header/empty
            // -state version from last pass — explicitly asked to skip this
            // section entirely (not even a header) when there's no booking
            // history to reorder from, rather than showing a "Book Again"
            // title with nothing under it. Loading and error states also
            // collapse to nothing, same as every other data-driven strip on
            // this screen (Essential Picks, Recommended Services).
            myBookingsAsync.when(
              loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
              error: (err, stack) => const SliverToBoxAdapter(child: SizedBox.shrink()),
              data: (bookings) {
                final recentItems = _recentBookAgainItems(bookings);
                if (recentItems.isEmpty) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }

                // 16px section padding on each side, 3 gaps of 10px between
                // 4 visible cards — solved for card width so exactly 4 fit
                // the screen without a partial 5th card poking in.
                final cardWidth = (screenWidth - 32 - 30) / 4;

                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Book Again',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'From your recent orders',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < recentItems.length; i++) ...[
                                _BookAgainTile(
                                  service: recentItems[i],
                                  width: cardWidth,
                                ),
                                if (i != recentItems.length - 1)
                                  const SizedBox(width: 10),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 14)),

            // ── 4. Essential Picks (Groceries) ──
            // Blinkit-style "Essentials" strip — real Farm-Fresh produce
            // from the live catalog (category 18), not a category grid.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Essential Picks',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          context.push('/categories/vegetables_groceries'),
                      child: const Text(
                        'See all',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.groceryGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            groceryEssentialsAsync.when(
              loading: () => const SliverToBoxAdapter(
                child: SizedBox(
                  height: 230,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (err, stack) => const SliverToBoxAdapter(child: SizedBox.shrink()),
              data: (produce) {
                if (produce.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

                // No fixed height here — IntrinsicHeight sizes the row to
                // whatever its tallest card actually needs, so this strip
                // can never bottom-overflow the way a guessed SizedBox
                // height could.
                return SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < produce.length; i++) ...[
                            SizedBox(
                              width: 165,
                              child: RepaintBoundary(
                                child: ProductCard(service: produce[i]),
                              ),
                            ),
                            if (i != produce.length - 1) const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 14)),

            // ── 5. Recommended Services ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recommended Services',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/categories'),
                      child: const Text(
                        'See all',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.serviceBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            // Recommended Services horizontal list / cards
            popularServicesAsync.when(
              loading: () => const SliverToBoxAdapter(
                child: SizedBox(
                  height: 230,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (err, stack) => const SliverToBoxAdapter(child: SizedBox.shrink()),
              data: (services) {
                if (services.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

                return SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < services.length; i++) ...[
                            SizedBox(
                              width: 165,
                              child: RepaintBoundary(
                                child: ProductCard(service: services[i]),
                              ),
                            ),
                            if (i != services.length - 1) const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 14)),

            // ── 6. Why Choose SEVO? (4 Trust Badges) ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Why Choose SEVO?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _WhyChooseItem(
                            icon: Icons.verified_user_rounded,
                            label: 'Verified\nProfessionals',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _WhyChooseItem(
                            icon: Icons.currency_rupee_rounded,
                            label: 'Transparent\nPricing',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _WhyChooseItem(
                            icon: Icons.access_time_filled_rounded,
                            label: 'On-time\nService',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _WhyChooseItem(
                            icon: Icons.security_rounded,
                            label: 'Service\nWarranty',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 14)),

            // ── 7. Offers & Coupons Banner ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.chipGreenBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'FIRSTSEVO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.chipGreenText,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Get ₹150 OFF',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            const Text(
                              'on your first booking',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.card_giftcard_rounded,
                          color: AppColors.primary,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
            ),
          ),
        ],
      ),
    );
  }

}

/// Colorful "Groceries" / "Services" shortcut tile shown at the top of
/// Home, below the location bar — the app's two real business lines,
/// styled like Amazon's Pay/Fresh/Bazaar quick-access row.
class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.badgeColor,
    required this.backgroundColor,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color badgeColor;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: badgeColor.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 21),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: badgeColor,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One "Book Again" reorder tile: a square thumbnail of a real prior-booking
/// service/grocery item plus its name — deliberately minimal (no price, no
/// rating) since this is a quick-glance shortcut back to something already
/// booked before, not another full product listing.
class _BookAgainTile extends StatelessWidget {
  const _BookAgainTile({required this.service, required this.width});

  final ServiceItem service;
  final double width;

  @override
  Widget build(BuildContext context) {
    final isGrocery = service.flowType == CatalogFlowType.grocery;
    final accent = isGrocery ? AppColors.groceryGreen : AppColors.serviceBlue;
    // Fixed 2026-08-27: a booking's own echoed item JSON often doesn't
    // include a slug at all (unlike the full catalog service payload), so
    // ServiceItem.fromJson defaults it to '' for these. Pushing
    // '/services/' with nothing after it doesn't match the '/services/:slug'
    // route, so go_router fell through to its "Page Not Found" errorBuilder
    // — the "page error" reported when tapping a Book Again item. The
    // screen itself never needed the slug anyway when a real ServiceItem is
    // passed as `extra` (ServiceDetailScreen renders straight from that,
    // skipping the network fetch) — this only fixes the URL segment so the
    // route actually matches.
    final safeSlug = service.slug.isNotEmpty ? service.slug : 'svc-${service.id}';

    return GestureDetector(
      onTap: () => context.push('/services/$safeSlug', extra: service),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border, width: 0.8),
                ),
                clipBehavior: Clip.antiAlias,
                child: AppRemoteImage(
                  imageUrl: service.imageUrl,
                  rawPath: service.imageUrl,
                  title: service.title,
                  categoryName: service.categoryName,
                  slug: service.slug,
                  semanticIcon: ImageUrlHelper.mapCategoryIcon(
                      service.categoryName, service.slug),
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              service.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Book Again',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Why Choose SEVO item badge
class _WhyChooseItem extends StatelessWidget {
  const _WhyChooseItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.navy,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

/// Content for one advertisement banner slide. Copy/artwork is
/// static/marketing content for now — swap this list for a live
/// promotions/banners provider whenever the backend exposes one, without
/// touching the carousel widget itself.
///
/// Fixed 2026-09-01: `route` used to be a hardcoded category slug guessed
/// to exist ('ac_appliance', 'electrician_plumbing_carpentry',
/// 'deep-cleaning', 'vegetables_groceries') — those are the same
/// hand-enumerated category names flagged elsewhere as the "hardcoded
/// categories" problem, and if the admin renames or removes that category
/// in the Service Catalog portal, tapping the card pushed a slug that no
/// longer exists anywhere. `routeKeywords` replaces that: at tap time,
/// _PromoBannerSlide looks up the LIVE category list and matches by these
/// keywords, falling back to the "Browse Services" grid (never a guessed,
/// possibly-dead slug) if nothing currently live matches.
class _PromoBanner {
  const _PromoBanner({
    required this.eyebrow,
    required this.title,
    required this.ctaLabel,
    required this.routeKeywords,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
  });

  final String eyebrow;
  final String title;
  final String ctaLabel;
  final List<String> routeKeywords;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;
}

// Blue gradients = service bookings, Green gradient = grocery bookings —
// same flow-accent rule applied across catalog, checkout & bookings.
const _promoBanners = <_PromoBanner>[
  _PromoBanner(
    eyebrow: 'Reliable. Fast. SEVO.',
    title: 'Quality services\nat your doorstep',
    ctaLabel: 'Book Now',
    routeKeywords: ['appliance', 'ac'],
    icon: Icons.engineering_rounded,
    gradientColors: [Color(0xFF0D253A), Color(0xFF1D4ED8)],
    accentColor: Color(0xFF93C5FD),
  ),
  _PromoBanner(
    eyebrow: 'Farm-Fresh, Same Day',
    title: 'Groceries delivered\nfast & fresh',
    ctaLabel: 'Shop Now',
    routeKeywords: ['vegetable', 'grocer', 'farm', 'produce'],
    icon: Icons.eco_rounded,
    gradientColors: [Color(0xFF14532D), Color(0xFF16A34A)],
    accentColor: Color(0xFF86EFAC),
  ),
  _PromoBanner(
    eyebrow: 'Certified Professionals',
    title: 'Electrician, plumbing\n& carpentry, on call',
    ctaLabel: 'Book Now',
    routeKeywords: ['electric', 'plumb', 'carpent'],
    icon: Icons.build_rounded,
    gradientColors: [Color(0xFF1E3A5F), Color(0xFF2563EB)],
    accentColor: Color(0xFF93C5FD),
  ),
  _PromoBanner(
    eyebrow: 'Spotless Guarantee',
    title: 'Deep cleaning for\nevery corner of home',
    ctaLabel: 'Book Now',
    routeKeywords: ['clean'],
    icon: Icons.cleaning_services_rounded,
    gradientColors: [Color(0xFF0D253A), Color(0xFF1D4ED8)],
    accentColor: Color(0xFF93C5FD),
  ),
];

/// Auto-sliding advertisement banner shown on Home below the search bar.
/// Advances one slide every 5 seconds; also swipeable by hand, and the
/// auto-timer resets on manual swipe so it doesn't fight the user.
class _PromoBannerCarousel extends StatefulWidget {
  const _PromoBannerCarousel();

  @override
  State<_PromoBannerCarousel> createState() => _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends State<_PromoBannerCarousel> {
  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    // Fixed 2026-08-27: viewportFraction < 1 gives the peeking-neighbor-card
    // look from the Amazon home screen used as a design reference — the
    // next/previous slide's edge is visible at the sides, instead of a
    // single edge-to-edge full-bleed card. That reads as denser and more
    // "premium" than one giant banner, and also visually signals there's
    // more to swipe to without needing the dot indicator alone to say so.
    _pageController = PageController(viewportFraction: 0.88);
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pageController.hasClients) return;
      final next = (_currentPage + 1) % _promoBanners.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Fixed 2026-08-27: originally set to a literal 9:16 (~1080×1920)
        // portrait ratio per the earlier spec, via AspectRatio rather than
        // a guessed fixed height so it can never overflow. Against the
        // Amazon home screen supplied as a reference, a pure 9:16 single
        // full-width card reads noticeably taller/heavier than that
        // reference's promo card. Kept the AspectRatio approach (still
        // exactly right at any screen width, never a guessed height that
        // clips or overflows) but eased the ratio to ~0.66 — portrait, but
        // closer to what the reference actually shows once you account for
        // its card only occupying part of the screen width via peeking.
        AspectRatio(
          aspectRatio: 0.66,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _promoBanners.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              // A manual swipe shouldn't fight the timer — restart the
              // 5-second countdown from the slide the user just landed on.
              _startAutoSlide();
            },
            itemBuilder: (context, index) => Padding(
              // The gap that makes the next card's peek read as a separate
              // card rather than a clipped continuation of the current one.
              padding: const EdgeInsets.only(right: 10),
              child: _PromoBannerSlide(banner: _promoBanners[index]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_promoBanners.length, (index) {
            final isActive = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _PromoBannerSlide extends ConsumerWidget {
  const _PromoBannerSlide({required this.banner});

  final _PromoBanner banner;

  // Resolves this banner's tap destination against the LIVE, admin-managed
  // category list — never a hardcoded slug. Falls back to the full
  // "Browse Services" grid (a route that always exists) when no currently
  // -active category matches, e.g. the admin hasn't created that category
  // yet or has since removed/renamed it.
  void _handleTap(BuildContext context, List<Category> liveCategories) {
    for (final category in liveCategories) {
      if (!category.isActive) continue;
      final haystack = '${category.slug} ${category.name}'.toLowerCase();
      if (banner.routeKeywords.any((k) => haystack.contains(k))) {
        context.push('/categories/${category.slug}', extra: category);
        return;
      }
    }
    context.push('/categories');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveCategories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    // Fixed 2026-08-27: this slide used to be laid out for a wide,
    // landscape-ish banner — text on the left with a decorative icon
    // absolutely positioned on the right. Now that the carousel is a
    // taller portrait shape, that old layout would leave most of the
    // height empty. Rebuilt as a plain top-to-bottom Column with a Spacer instead
    // of Positioned/Stack: a Column with a flexible Spacer can never
    // overflow its parent regardless of content length or text-scale
    // setting (the fixed-size children just get less Spacer, never a
    // negative one), which is the actual fix for "bottom being somewhat
    // bigger" — not a scroll-view band-aid over a layout that could still
    // overflow.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: banner.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            banner.eyebrow,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: banner.accentColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            banner.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.25,
            ),
          ),
          const Spacer(),
          Center(
            child: Container(
              width: 138,
              height: 138,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              child: Icon(
                banner.icon,
                size: 88,
                color: banner.accentColor,
              ),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _handleTap(context, liveCategories),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    banner.ctaLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: AppColors.navy,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

