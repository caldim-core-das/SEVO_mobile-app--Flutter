import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/image_url_helper.dart';
import '../../../../routing/app_router.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_remote_image.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../addresses/domain/address_notifier.dart';
import '../../../auth/domain/auth_notifier.dart';
import '../../../booking/domain/cart_notifier.dart';
import '../../../catalog/domain/catalog_models.dart';
import '../../../catalog/domain/catalog_providers.dart';

/// Home screen — hero, category discovery, trust features & promotions (Web Parity).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── 1. Top App Bar with Logo & Profile/Login ──────────────────────
          SliverAppBar(
            floating: false,
            pinned: true,
            backgroundColor: AppColors.surface,
            elevation: 0,
            title: Row(
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 28,
                  errorBuilder: (context, error, stackTrace) => Text(
                    'CalServices',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              Consumer(
                builder: (context, ref, _) {
                  final cartSummary = ref.watch(cartSummaryProvider);
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        tooltip: 'My Cart',
                        icon: const Icon(Icons.shopping_bag_outlined),
                        onPressed: () => context.push('/cart'),
                      ),
                      if (cartSummary.itemCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFF0F766E),
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '${cartSummary.itemCount}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (user != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ActionChip(
                    avatar: CircleAvatar(
                      backgroundColor: AppColors.primary,
                      radius: 12,
                      child: Text(
                        (user.name != null && user.name!.isNotEmpty)
                            ? user.name![0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    label: Text(
                      user.name ?? 'Account',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => context.go(AppRoutes.profile),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    onPressed: () => context.go(AppRoutes.login),
                    icon: const Icon(Icons.person_outline, size: 18),
                    label: const Text('Login'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                    ),
                  ),
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 0.5,
                color: AppColors.divider,
              ),
            ),
          ),

          // ── 2. Location Selector Strip (Web Parity) ───────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.surfaceVariant.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, _) {
                        final selectedAddress = ref.watch(selectedAddressProvider);
                        final String addressText;
                        if (selectedAddress != null) {
                          final type = selectedAddress.addressType.toUpperCase();
                          final line = selectedAddress.addressLine1.isNotEmpty
                              ? selectedAddress.addressLine1
                              : (selectedAddress.addressLine2 ?? selectedAddress.city);
                          addressText = '$type: $line, ${selectedAddress.city}';
                        } else {
                          addressText = 'Set your service location';
                        }
                        return Text(
                          addressText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        );
                      },
                    ),
                  ),
                  InkWell(
                    onTap: () => context.push('/addresses?select=true'),
                    child: const Text(
                      'Change',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── 3. Hero Headline & Search Section ─────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reliable. Affordable. Right at Your Doorstep.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Professional\nServices Made Simple',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Quick booking. Quality work. Guaranteed satisfaction.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Search bar — navigates to /search
                  InkWell(
                    onTap: () => context.push('/search'),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 14),
                          const Icon(Icons.search, color: AppColors.textHint),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'What service do you need today?',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textHint,
                              ),
                            ),
                          ),
                          Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.search,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  // Trust badges
                  const Row(
                    children: [
                      _TrustBadge(
                        icon: Icons.verified_user_outlined,
                        label: 'Verified Pros',
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 16),
                      _TrustBadge(
                        icon: Icons.star_outline_rounded,
                        label: '4.8★ Rated',
                        color: AppColors.warning,
                      ),
                      SizedBox(width: 16),
                      _TrustBadge(
                        icon: Icons.home_outlined,
                        label: '1M+ Homes',
                        color: AppColors.accent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // ── 4. Categories Header ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Our Services',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Select a category to view verified services',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 14)),

          // ── 5. Categories Grid (Polished Modern Cards) ────────────────────
          categoriesAsync.when(
            loading: () => SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => const ShimmerCard(height: 110),
                  childCount: 6,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
              ),
            ),
            error: (err, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: ErrorStateWidget(
                  message: 'Could not load categories. Tap to retry.',
                  onRetry: () => ref.refresh(categoriesProvider),
                ),
              ),
            ),
            data: (categories) {
              final list =
                  categories.isNotEmpty ? categories : _fallbackCategories;

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final cat = list[index];
                      return _CategoryCard(category: cat);
                    },
                    childCount: list.length,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
                ),
              );
            },
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),

          // ── 6. Limited Time Offers Banner (Web Parity) ────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0F766E), Color(0xFF115E59)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F766E).withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'LIMITED TIME OFFER',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Extra 20% OFF on First Booking',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Use promo code FIRST20 during checkout',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3 Promo Discount Cards Strip
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _PromoCard(
                          badge: 'CLEANING',
                          title: '20% OFF',
                          subtitle: 'Deep Home Cleaning',
                          code: 'CLEAN20',
                          color: Colors.orange.shade50,
                          textColor: Colors.orange.shade900,
                        ),
                        const SizedBox(width: 10),
                        _PromoCard(
                          badge: 'PEST CONTROL',
                          title: '15% OFF',
                          subtitle: 'Complete Protection',
                          code: 'PEST15',
                          color: Colors.pink.shade50,
                          textColor: Colors.pink.shade900,
                        ),
                        const SizedBox(width: 10),
                        _PromoCard(
                          badge: 'AC SERVICE',
                          title: '₹500 OFF',
                          subtitle: 'Repair & Gas Refill',
                          code: 'ACREPAIR',
                          color: Colors.blue.shade50,
                          textColor: Colors.blue.shade900,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── 7. Why Choose CalServices (Trust Highlights) ──────────────────
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.surface,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Why Choose CalServices',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Quality work backed by our customer guarantee',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _TrustFeatureRow(
                    icon: Icons.verified_user_rounded,
                    title: 'Verified Background Checks',
                    description: 'Rigorous identity and criminal background verified pros.',
                    iconColor: Color(0xFF0F766E),
                  ),
                  const Divider(height: 24),
                  const _TrustFeatureRow(
                    icon: Icons.price_check_rounded,
                    title: 'Transparent Direct Pricing',
                    description: 'Upfront prices with zero hidden charges or surprises.',
                    iconColor: Color(0xFF2563EB),
                  ),
                  const Divider(height: 24),
                  const _TrustFeatureRow(
                    icon: Icons.bolt_rounded,
                    title: 'On-Demand Doorstep Service',
                    description: 'Verified technicians at your home within 30 minutes.',
                    iconColor: Color(0xFFF59E0B),
                  ),
                  const Divider(height: 24),
                  const _TrustFeatureRow(
                    icon: Icons.shield_rounded,
                    title: '30-Day Service Warranty',
                    description: 'Complete rework guarantee if you are not 100% satisfied.',
                    iconColor: Color(0xFF10B981),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 28)),

          // ── 8. How It Works (5-Step Visual Process) ───────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How It Works',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Book professional doorstep services in 5 easy steps',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _StepCard(
                    stepNumber: '1',
                    title: 'Choose Service',
                    description: 'Browse 50+ home and personal services.',
                    icon: Icons.touch_app_rounded,
                    color: Color(0xFF0F766E),
                  ),
                  const SizedBox(height: 10),
                  const _StepCard(
                    stepNumber: '2',
                    title: 'Pick a Convenient Time',
                    description: 'Select your preferred date and time slot.',
                    icon: Icons.event_available_rounded,
                    color: Color(0xFFEC4899),
                  ),
                  const SizedBox(height: 10),
                  const _StepCard(
                    stepNumber: '3',
                    title: 'We Bring the Pro',
                    description: 'A verified expert arrives on schedule.',
                    icon: Icons.person_pin_circle_rounded,
                    color: Color(0xFF8B5CF6),
                  ),
                  const SizedBox(height: 10),
                  const _StepCard(
                    stepNumber: '4',
                    title: 'Service at Doorstep',
                    description: 'Expert finish using genuine parts and tools.',
                    icon: Icons.handyman_rounded,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(height: 10),
                  const _StepCard(
                    stepNumber: '5',
                    title: 'Pay & Smile',
                    description: 'Transparent payment with 100% satisfaction.',
                    icon: Icons.sentiment_very_satisfied_rounded,
                    color: Color(0xFF06B6D4),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 36)),
        ],
      ),
    );
  }

  /// Fallback categories using real production IDs and slugs (verified from VPS).
  /// Only shown when the network call to /api/catalog/categories/ fails.
  static const _fallbackCategories = [
    Category(id: 15, name: 'AC & Appliance', slug: 'ac_appliance', icon: 'Wind'),
    Category(id: 14, name: 'Electrician, Plumbing & Carpentry', slug: 'electrician_plumbing_carpentry', icon: 'Wrench'),
    Category(id: 16, name: 'Home Services & Pest Control', slug: 'home_cleaning', icon: 'sparkles'),
    Category(id: 18, name: 'Farm-Fresh Vegetables & Groceries', slug: 'vegetables_groceries', icon: 'Carrot'),
    Category(id: 12, name: 'Goods & Transport', slug: 'goods_transports', icon: 'Truck'),
    Category(id: 17, name: 'Mason & Construction', slug: 'mason_construction', icon: 'brick'),
  ];
}

class _TrustBadge extends StatelessWidget {
  const _TrustBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category});

  final Category category;

  Widget _buildImageOrIcon(Category category) {
    return AppRemoteImage(
      imageUrl: category.image,
      rawPath: category.image,
      categoryName: category.name,
      slug: category.slug,
      semanticIcon: ImageUrlHelper.mapCategoryIcon(category.icon, category.slug),
      width: 54,
      height: 54,
      fit: BoxFit.cover,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 0.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/categories/${category.slug}', extra: category),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _buildImageOrIcon(category),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                category.name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.code,
    required this.color,
    required this.textColor,
  });

  final String badge;
  final String title;
  final String subtitle;
  final String code;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 148,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            badge,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: textColor,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: textColor.withValues(alpha: 0.2)),
            ),
            child: Text(
              'Code: $code',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustFeatureRow extends StatelessWidget {
  const _TrustFeatureRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.iconColor,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String stepNumber;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                stepNumber,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, size: 20, color: color),
        ],
      ),
    );
  }
}
