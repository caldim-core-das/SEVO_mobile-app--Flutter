import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/utils/image_url_helper.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_remote_image.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../booking/domain/cart_notifier.dart';
import '../../domain/catalog_models.dart';
import '../../domain/catalog_providers.dart';

class _ServicePackageOption {
  final int id;
  final String name;
  final String description;
  final Decimal price;
  final int durationMinutes;

  _ServicePackageOption({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.durationMinutes,
  });
}

/// Screens 9, 10, 11: Service Details, Package Selection, & Add-ons
/// Matches reference screens 9–11 with hero visual, package selection radio cards,
/// add-on chips, inclusions with green checkmarks, and sticky booking bar.
class ServiceDetailScreen extends ConsumerStatefulWidget {
  const ServiceDetailScreen({
    super.key,
    required this.serviceSlug,
    this.initialService,
  });

  final String serviceSlug;
  final ServiceItem? initialService;

  @override
  ConsumerState<ServiceDetailScreen> createState() =>
      _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends ConsumerState<ServiceDetailScreen> {
  int _selectedPackageIndex = 0;
  final Set<String> _selectedAddons = {};

  Widget _buildHeroImageOrIcon(ServiceItem service) {
    return AppRemoteImage(
      imageUrl: service.imageUrl,
      rawPath: service.imageUrl,
      categoryName: service.categoryName,
      slug: service.slug,
      semanticIcon: ImageUrlHelper.mapCategoryIcon(
          service.categoryName, service.slug),
      width: double.infinity,
      height: 240,
      fit: BoxFit.cover,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialService != null) {
      return _buildScaffold(context, widget.initialService!);
    }

    final serviceAsync = ref.watch(serviceDetailProvider(widget.serviceSlug));

    return serviceAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, stackTrace) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white, elevation: 0),
        body: ErrorStateWidget(
          message: err.toString(),
          onRetry: () =>
              ref.refresh(serviceDetailProvider(widget.serviceSlug)),
        ),
      ),
      data: (service) => _buildScaffold(context, service),
    );
  }

  Widget _buildScaffold(BuildContext context, ServiceItem service) {
    final isGrocery = service.flowType == CatalogFlowType.grocery;
    final cartItems = ref.watch(cartProvider);
    final inCartItem =
        cartItems.where((i) => i.service.id == service.id).firstOrNull;
    final quantityInCart = inCartItem?.quantity ?? 0;

    // Packages list
    final packages = [
      _ServicePackageOption(
        id: 1,
        name: 'Standard Service',
        description: 'Complete inspection & basic cleaning',
        price: service.effectivePrice,
        durationMinutes: service.durationMinutes,
      ),
      _ServicePackageOption(
        id: 2,
        name: 'Deep Service + Foam Wash',
        description: 'High-pressure foam wash with disinfection',
        price: (service.effectivePrice + Decimal.fromInt(200)),
        durationMinutes: service.durationMinutes + 20,
      ),
    ];

    final effectivePackagePrice = packages.isNotEmpty &&
            _selectedPackageIndex < packages.length
        ? packages[_selectedPackageIndex].price
        : service.effectivePrice;

    // Related items strip — same category, real catalog data, current
    // service excluded. Cross-sell engagement the same way Amazon suggests
    // related products once you're on a product page.
    final relatedAsync = service.categoryId != null
        ? ref.watch(categoryServicesProvider(CategoryServicesParam(
            categoryId: service.categoryId,
            categorySlug: service.categorySlug ?? '',
          )))
        : null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // ── Sliver App Bar with Hero Image ──
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_rounded,
                    color: Colors.white, size: 20),
              ),
              onPressed: () => context.pop(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeroImageOrIcon(service),
            ),
            actions: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.share_outlined,
                      color: Colors.white, size: 18),
                ),
                onPressed: () {
                  Share.share(
                    'Check out ${service.title} on CalServices: https://customer.caldimservices.online/services/${service.slug}',
                  );
                },
              ),
            ],
          ),

          // ── Content ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    service.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Rating & Duration Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded,
                                size: 16, color: AppColors.star),
                            const SizedBox(width: 3),
                            Text(
                              service.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '(336 reviews)',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (service.durationMinutes > 0) ...[
                        const SizedBox(width: 12),
                        const Text('•',
                            style: TextStyle(
                                color: AppColors.textHint, fontSize: 14)),
                        const SizedBox(width: 12),
                        const Icon(Icons.schedule_rounded,
                            size: 15, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          '${service.durationMinutes} mins',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Price card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border, width: 0.8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '₹$effectivePackagePrice',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: AppColors.navy,
                              ),
                            ),
                            if (service.hasDiscount) ...[
                              const SizedBox(width: 8),
                              Text(
                                '₹${service.price}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textHint,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.chipGreenBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  '28% OFF',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.chipGreenText,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: AppColors.border, width: 0.8),
                          ),
                          child: const Text(
                            'Fixed Upfront Price',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (!isGrocery) ...[
                    const SizedBox(height: 24),

                    // ── Screen 10: Select Package ──
                    const Text(
                      'Select Package',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(packages.length, (index) {
                      final pkg = packages[index];
                      final isSelected = _selectedPackageIndex == index;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedPackageIndex = index),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.serviceBlueLight
                                : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.serviceBlue
                                  : AppColors.border,
                              width: isSelected ? 1.8 : 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: isSelected
                                    ? AppColors.serviceBlue
                                    : AppColors.textHint,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pkg.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? AppColors.navy
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                     if (pkg.description.isNotEmpty) ...[
                                       const SizedBox(height: 2),
                                       Text(
                                         pkg.description,
                                         style: const TextStyle(
                                           fontSize: 12,
                                           color: AppColors.textSecondary,
                                         ),
                                       ),
                                     ],
                                  ],
                                ),
                              ),
                              Text(
                                '₹${pkg.price}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                    const SizedBox(height: 20),

                    // ── Screen 11: Add-ons ──
                    const Text(
                      'Add-ons',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _AddonTile(
                      title: 'Indoor Anti-Bacterial Spray',
                      price: '₹149',
                      isSelected: _selectedAddons
                          .contains('Indoor Anti-Bacterial Spray'),
                      onToggle: () {
                        setState(() {
                          if (_selectedAddons
                              .contains('Indoor Anti-Bacterial Spray')) {
                            _selectedAddons
                                .remove('Indoor Anti-Bacterial Spray');
                          } else {
                            _selectedAddons.add('Indoor Anti-Bacterial Spray');
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    _AddonTile(
                      title: 'Outdoor Condenser Power Jet Wash',
                      price: '₹199',
                      isSelected: _selectedAddons
                          .contains('Outdoor Condenser Power Jet Wash'),
                      onToggle: () {
                        setState(() {
                          if (_selectedAddons
                              .contains('Outdoor Condenser Power Jet Wash')) {
                            _selectedAddons
                                .remove('Outdoor Condenser Power Jet Wash');
                          } else {
                            _selectedAddons
                                .add('Outdoor Condenser Power Jet Wash');
                          }
                        });
                      },
                    ),
                  ],

                  const SizedBox(height: 24),

                  // ── Inclusions & Exclusions ──
                  if (service.inclusions.isNotEmpty ||
                      service.exclusions.isNotEmpty) ...[
                    if (service.inclusions.isNotEmpty)
                      _InclusionsCard(
                        title: "What's Included",
                        items: service.inclusions,
                        isIncluded: true,
                      ),
                    const SizedBox(height: 12),
                    if (service.exclusions.isNotEmpty)
                      _InclusionsCard(
                        title: "What's Excluded",
                        items: service.exclusions,
                        isIncluded: false,
                      ),
                    const SizedBox(height: 20),
                  ] else ...[
                    // Default Inclusions
                    const _InclusionsCard(
                      title: "What's Included",
                      items: [
                        'Complete system diagnostic check',
                        'Eco-friendly cleaning solvents',
                        'Post-service cleanup & testing',
                        '30-Day service rework warranty',
                      ],
                      isIncluded: true,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // ── How It Works ──
                  const Text(
                    'How it works',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const _StepTile(
                    number: '1',
                    title: 'Select Slot & Address',
                    subtitle: 'Choose your preferred date and time.',
                  ),
                  const SizedBox(height: 10),
                  const _StepTile(
                    number: '2',
                    title: 'Expert Arrives',
                    subtitle: 'Verified professional arrives at your doorstep.',
                  ),
                  const SizedBox(height: 10),
                  const _StepTile(
                    number: '3',
                    title: 'Service & Pay',
                    subtitle:
                        'High-quality service delivery with digital payment.',
                  ),

                  if (relatedAsync != null) ...[
                    const SizedBox(height: 24),
                    _RelatedItemsStrip(
                      relatedAsync: relatedAsync,
                      excludeId: service.id,
                      title: isGrocery
                          ? 'Frequently Bought Together'
                          : 'Related Services',
                      accent: isGrocery
                          ? AppColors.groceryGreen
                          : AppColors.serviceBlue,
                    ),
                  ],

                  const SizedBox(height: 120), // Bottom bar padding
                ],
              ),
            ),
          ),
        ],
      ),

      // ── Sticky Bottom Bar ──
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: AppColors.border, width: 0.8),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: isGrocery
            ? Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.displayUnit,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '₹${service.effectivePrice}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  if (quantityInCart == 0)
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () {
                            ref
                                .read(cartProvider.notifier)
                                .addService(service);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.groceryGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Add to Cart',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () => context.push('/cart'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.groceryGreenDark,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'View Cart',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              )
            : Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Price',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '₹$effectivePackagePrice',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          context.push(
                            '/checkout?service=${service.slug}',
                            extra: service,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.serviceBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Book Now',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _AddonTile extends StatelessWidget {
  const _AddonTile({
    required this.title,
    required this.price,
    required this.isSelected,
    required this.onToggle,
  });

  final String title;
  final String price;
  final bool isSelected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              color: isSelected ? AppColors.primary : AppColors.textHint,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppColors.navy : AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              price,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InclusionsCard extends StatelessWidget {
  const _InclusionsCard({
    required this.title,
    required this.items,
    required this.isIncluded,
  });

  final String title;
  final List<String> items;
  final bool isIncluded;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isIncluded
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    size: 16,
                    color: isIncluded ? AppColors.primary : AppColors.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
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

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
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
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Related Services" / "Frequently Bought Together" strip on the service
/// detail page — same category, current item excluded, real catalog data.
/// Renders nothing while loading, on error, or once filtered down to
/// nothing — this is a bonus cross-sell section, not core content.
class _RelatedItemsStrip extends ConsumerWidget {
  const _RelatedItemsStrip({
    required this.relatedAsync,
    required this.excludeId,
    required this.title,
    required this.accent,
  });

  final AsyncValue<List<ServiceItem>> relatedAsync;
  final int excludeId;
  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = relatedAsync.valueOrNull;
    if (all == null || all.isEmpty) return const SizedBox.shrink();

    final items = all.where((s) => s.id != excludeId).take(10).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 178,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              return GestureDetector(
                onTap: () => context.push('/services/${item.slug}',
                    extra: item),
                child: Container(
                  width: 128,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 0.8),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 88,
                        width: double.infinity,
                        child: AppRemoteImage(
                          imageUrl: item.imageUrl,
                          rawPath: item.imageUrl,
                          title: item.title,
                          categoryName: item.categoryName,
                          slug: item.slug,
                          semanticIcon: ImageUrlHelper.mapCategoryIcon(
                              item.categoryName, item.slug),
                          fit: BoxFit.cover,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '₹${item.effectivePrice}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

