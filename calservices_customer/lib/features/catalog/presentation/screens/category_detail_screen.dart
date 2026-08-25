import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../booking/domain/cart_notifier.dart';
import '../../domain/catalog_models.dart';
import '../../domain/catalog_providers.dart';
import '../widgets/service_card.dart';

/// Screen displaying services within a specific category with subcategory filtering.
class CategoryDetailScreen extends ConsumerStatefulWidget {
  const CategoryDetailScreen({
    super.key,
    required this.categorySlug,
    this.initialCategory,
  });

  final String categorySlug;
  final Category? initialCategory;

  @override
  ConsumerState<CategoryDetailScreen> createState() =>
      _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends ConsumerState<CategoryDetailScreen> {
  String? _selectedSubcategorySlug;

  String _resolveCanonicalSlug(String slug) {
    final clean = slug.toLowerCase().replaceAll('-', '_');
    if (clean.contains('appliance') || clean.contains('ac')) return 'ac_appliance';
    if (clean.contains('electric') || clean.contains('plumb') || clean.contains('carpenter') || clean.contains('repair')) {
      return 'electrician_plumber_carpenter';
    }
    if (clean.contains('veg') || clean.contains('grocer') || clean.contains('food') || clean.contains('farm') || clean.contains('produce')) {
      return 'vegetables_groceries';
    }
    if (clean.contains('good') || clean.contains('transport') || clean.contains('truck')) return 'goods_transports';
    if (clean.contains('pest') || clean.contains('home_pest') || clean.contains('cleaning_pest') || clean.contains('home_service')) {
      return 'pest_control';
    }
    if (clean.contains('deep_clean') || clean.contains('deep_cleaning') || clean.contains('home_cleaning') || clean.contains('cleaning')) {
      return 'home_cleaning';
    }
    if (clean.contains('mason')) return 'mason_construction';
    if (clean.contains('paint')) return 'painting_waterproofing';
    if (clean.contains('consistency')) return 'consistency-cat';

    return slug;
  }

  String _resolveCategoryNameFromSlug(String slug) {
    final clean = slug.toLowerCase().replaceAll('-', '_');
    if (clean.contains('veg') || clean.contains('grocer') || clean.contains('farm') || clean.contains('produce')) {
      return 'Farm-Fresh Vegetables & Groceries';
    }
    if (clean.contains('appliance') || clean.contains('ac')) return 'AC & Appliance';
    if (clean.contains('electric') || clean.contains('plumb') || clean.contains('carpenter') || clean.contains('repair')) {
      return 'Electrician, Plumber & Carpenter';
    }
    if (clean.contains('good') || clean.contains('transport') || clean.contains('truck')) return 'Goods & Transport';
    if (clean.contains('pest') || clean.contains('home_pest') || clean.contains('cleaning_pest') || clean.contains('home_service')) {
      return 'Pest Control';
    }
    if (clean.contains('deep_clean') || clean.contains('deep_cleaning') || clean.contains('home_cleaning') || clean.contains('cleaning')) {
      return 'Home Cleaning';
    }
    if (clean.contains('mason')) return 'Mason & Construction';
    if (clean.contains('paint')) return 'Painting & Waterproofing';
    if (clean.contains('consistency')) return 'Consistency Category';

    return slug.replaceAll('-', ' ').replaceAll('_', ' ').toUpperCase();
  }

  /// Resolves category ID from slug WITHOUT waiting for the async categories list.
  /// This prevents the blank screen race condition where resolvedCategoryId is null
  /// during the first build while categoriesAsync is still loading.
  int? _resolveCategoryIdFromSlug(String slug) {
    final clean = slug.replaceAll('-', '_').toLowerCase();
    return switch (clean) {
      'ac_appliance' || 'ac_appliances' => 15,
      'electrician_plumbing_carpentry' || 'electrician_plumber_carpenter' => 16,
      'vegetables_groceries' || 'farm_fresh_vegetables_groceries' ||
      'vegetables_and_groceries' || 'farm_fresh' || 'groceries' || 'produce' => 18,
      'home_services_pest_control' || 'home_services' || 'pest_control' || 'home_pest_control' => 14,
      'goods_transport' || 'goods_transports' => 12,
      'mason' || 'masonry' || 'mason_construction' => 17,
      'paintings' || 'painting' || 'painting_waterproofing' => 19,
      'deep_cleaning' || 'deep_clean' || 'home_cleaning' => 13,
      'consistency_cat' || 'consistency_category' => 20,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final cartSummary = ref.watch(cartSummaryProvider);

    final canonicalSlug = _resolveCanonicalSlug(widget.categorySlug);

    // ── Eagerly resolve category ID from slug — never null for known slugs ──
    final eagerCategoryId = _resolveCategoryIdFromSlug(widget.categorySlug) ??
        widget.initialCategory?.id;

    final currentCategory = widget.initialCategory ??
        categoriesAsync.whenOrNull(
          data: (categories) => categories.firstWhere(
            (c) {
              final cClean = c.slug.replaceAll('-', '_').toLowerCase();
              final wClean = widget.categorySlug.replaceAll('-', '_').toLowerCase();
              final canClean = canonicalSlug.replaceAll('-', '_').toLowerCase();
              return c.slug == widget.categorySlug ||
                  c.slug == canonicalSlug ||
                  cClean == wClean ||
                  cClean == canClean ||
                  (eagerCategoryId != null && c.id == eagerCategoryId);
            },
            orElse: () => Category(
              id: eagerCategoryId ?? 0,
              name: _resolveCategoryNameFromSlug(widget.categorySlug),
              slug: canonicalSlug,
            ),
          ),
        ) ??
        Category(
          id: eagerCategoryId ?? 0,
          name: _resolveCategoryNameFromSlug(widget.categorySlug),
          slug: canonicalSlug,
        );

    // Prefer category-object ID, then eager ID from slug, then fallback to slug param
    final resolvedCategoryId = (currentCategory.id > 0)
        ? currentCategory.id
        : eagerCategoryId;

    final activeSlug = currentCategory.slug.isNotEmpty
        ? currentCategory.slug
        : canonicalSlug;

    final subServicesAsync = ref.watch(subServicesProvider(activeSlug));

    final servicesAsync = ref.watch(
      categoryServicesProvider(
        CategoryServicesParam(
          categoryId: resolvedCategoryId,
          categorySlug: activeSlug,
          subcategorySlug: _selectedSubcategorySlug,
        ),
      ),
    );

    // Gracefully handle subServicesProvider errors — don't propagate to parent build
    final subcategories = subServicesAsync.valueOrNull ?? currentCategory.subcategories;

    debugPrint(
      '[CategoryDetailScreen] build: categorySlug="${widget.categorySlug}", '
      'activeSlug="$activeSlug", resolvedCategoryId=$resolvedCategoryId, '
      'selectedSubcategorySlug="$_selectedSubcategorySlug", '
      'subcategoriesCount=${subcategories.length}, '
      'servicesState=${servicesAsync.toString()}',
    );

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          currentCategory.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 16.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Search services',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // ── Subcategory filter chips ──────────────────────────────────────
          if (subcategories.isNotEmpty)
            SliverToBoxAdapter(
              child: Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All Services'),
                        selected: _selectedSubcategorySlug == null,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedSubcategorySlug = null);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      ...subcategories.map(
                        (sub) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(sub.name),
                            selected: _selectedSubcategorySlug == sub.slug,
                            onSelected: (selected) {
                              setState(() {
                                _selectedSubcategorySlug =
                                    selected ? sub.slug : null;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (subcategories.isNotEmpty)
            const SliverToBoxAdapter(child: Divider(height: 1)),

          // ── Services Slivers ──────────────────────────────────────────────
          servicesAsync.when(
            loading: () => SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: ShimmerCard(height: 140),
                  ),
                  childCount: 4,
                ),
              ),
            ),
            error: (err, st) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: ErrorStateWidget(
                  message: err.toString(),
                  onRetry: () => ref.refresh(
                    categoryServicesProvider(
                      CategoryServicesParam(
                        categoryId: resolvedCategoryId,
                        categorySlug: activeSlug,
                        subcategorySlug: _selectedSubcategorySlug,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            data: (services) {
              if (services.isEmpty) {
                final isGrocery = (resolvedCategoryId == 18) ||
                    activeSlug.contains('veg') ||
                    activeSlug.contains('grocer');
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    child: EmptyStateWidget(
                      title: isGrocery ? 'No Produce Found' : 'No Services Found',
                      subtitle: isGrocery
                          ? 'Our farm-fresh produce list is being updated. Please try again shortly.'
                          : 'We are currently expanding our offerings in this category.',
                      emoji: isGrocery ? '🥦' : '🛠️',
                      actionLabel: 'Browse All Categories',
                      action: () => context.go('/'),
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final service = services[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ServiceCard(service: service),
                      );
                    },
                    childCount: services.length,
                  ),
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
      bottomNavigationBar: (currentCategory.flowType == CatalogFlowType.grocery &&
              cartSummary.itemCount > 0)
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${cartSummary.itemCount} ${cartSummary.itemCount == 1 ? "ITEM" : "ITEMS"}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '₹${cartSummary.subtotal}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Continue adding or go to cart',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () => context.push('/cart'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.shopping_cart_checkout, size: 16),
                      label: const Text(
                        'Go to Cart',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
