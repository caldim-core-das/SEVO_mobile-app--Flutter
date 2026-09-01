import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../booking/domain/booking_models.dart';
import '../../../booking/domain/cart_notifier.dart';
import '../../domain/catalog_models.dart';
import '../../domain/catalog_providers.dart';
import '../widgets/product_card.dart';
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

  // Fixed 2026-09-01: removed _resolveCanonicalSlug / _resolveCategoryNameFromSlug
  // / _resolveCategoryIdFromSlug — all three guessed a category's real slug,
  // display name and numeric ID by matching keywords against a fixed,
  // hand-enumerated list (AC & Appliance, Electrician/Plumbing/Carpentry,
  // Mason, Paintings, ...). That list is exactly the "hardcoded categories"
  // problem reported: the admin's Service Catalog portal is the only place
  // categories/sub-services are actually defined, and it can rename, add,
  // or remove them at any time — a category the admin adds that doesn't
  // match any of those keywords used to silently fall back to a slugified
  // guess-name and a null ID (querying by raw slug only), and worse, a
  // coincidental keyword overlap (e.g. any future category whose name
  // contains "clean") could resolve to the WRONG hardcoded ID entirely.
  //
  // This screen now trusts exactly two sources of truth, in priority order:
  // 1. `widget.initialCategory` — the real Category object passed via
  //    `extra:` by whichever screen already loaded it from the live
  //    /catalog/categories/ API (AllServicesScreen, Book Again, etc).
  // 2. The live `categoriesProvider` list itself, matched against
  //    `widget.categorySlug` by exact (case/hyphen-insensitive) slug
  //    equality — no keyword bucketing, no guessed ID.
  // Until one of those resolves, the screen shows its existing loading
  // state rather than a synthesized placeholder category.

  Widget? _buildCartBar(
    BuildContext context,
    Category category,
    List<CartItem> cartItems,
  ) {
    final isGroceryCategory = category.flowType == CatalogFlowType.grocery;

    if (!isGroceryCategory &&
        !cartItems.any((i) => i.service.flowType == CatalogFlowType.grocery)) {
      return null;
    }

    int itemCount = 0;
    Decimal subtotal = Decimal.zero;
    for (final item in cartItems) {
      itemCount += item.quantity;
      subtotal += item.totalPrice;
    }

    if (itemCount == 0) return null;

    // The exact crash (confirmed from the Flutter error log, which names
    // the FilledButton "Go to Cart" below by file:line) was this bar's
    // Row receiving BoxConstraints(w=Infinity) — this screen no longer
    // sits under a Scaffold (see the comment on CategoryDetailScreen's
    // build() for why), and whatever ambient widget is asking this
    // subtree to lay out during a route/shell transition sometimes probes
    // it with an unbounded width query, which FilledButton's internal
    // Material/PhysicalShape layer cannot handle and throws — taking the
    // whole screen down with it. Forcing an explicit, concrete width from
    // MediaQuery here (instead of trusting whatever width the ambient
    // BoxConstraints hands down) makes this bar immune to that: it is
    // now impossible for any downstream widget in this bar to ever see
    // an infinite/unbounded width, regardless of what odd constraints the
    // host passes in.
    final screenWidth = MediaQuery.of(context).size.width;

    return SafeArea(
      top: false,
      child: SizedBox(
        width: screenWidth,
        child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 96),
        child: Container(
      width: screenWidth,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$itemCount ${itemCount == 1 ? "ITEM" : "ITEMS"}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '₹$subtotal',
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
          // The real, confirmed bug (from the crash log, every single
          // time): FilledButton.icon internally builds a _RenderInputPadding
          // to enforce its minimum tap-target size, and that widget's own
          // constraint math produces an invalid TIGHT-infinite width
          // (min==max==Infinity, not just an unbounded max) whenever it's
          // given an unbounded width to work with — which is exactly what
          // a Row always hands a non-Expanded child for its main axis, in
          // every Flutter app, by design. No amount of forcing a bounded
          // width on this button's ancestors could fix that (a Row still
          // hands its own non-flex children unbounded width regardless of
          // the Row's own width) — the fix has to stop this specific
          // button from ever seeing that unbounded constraint at all.
          // IntrinsicWidth measures the child's natural width first and
          // then lays it out with that concrete, finite number, so
          // _RenderInputPadding never receives an unbounded constraint in
          // the first place.
          IntrinsicWidth(
            child: FilledButton.icon(
              onPressed: () => context.go('/cart'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.shopping_cart_checkout, size: 16),
              label: const Text('Go to Cart', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    // Fixed 2026-09-01: the category this screen renders is now resolved
    // from real data only, in priority order — never guessed:
    //   1. widget.initialCategory — the live Category the caller already
    //      had (e.g. AllServicesScreen passes `extra: category` straight
    //      from categoriesProvider).
    //   2. An exact (case/hyphen-insensitive) slug match against the live
    //      categoriesProvider list — the admin's real, current categories.
    // If neither is available yet (first frame, deep link, or a stale
    // slug the admin has since removed), currentCategory is null and the
    // screen shows its loading state rather than a synthesized name/ID.
    final liveCategories = categoriesAsync.valueOrNull;
    final wClean = widget.categorySlug.replaceAll('-', '_').toLowerCase();
    final currentCategory = widget.initialCategory ??
        liveCategories?.where((c) {
          final cClean = c.slug.replaceAll('-', '_').toLowerCase();
          return c.slug == widget.categorySlug || cClean == wClean;
        }).firstOrNull;

    final resolvedCategoryId = currentCategory?.id;
    // categorySlug is passed through exactly as given/pushed — the
    // repository no longer reinterprets it, so this is the real admin slug
    // whenever currentCategory resolved, or the raw route segment as a
    // last resort while it's still loading.
    final categorySlug = currentCategory?.slug ?? widget.categorySlug;
    AppLogger.d('[P0-NAV]', 'opening ${currentCategory?.name ?? "(loading)"}');
    AppLogger.d('[P0-NAV]', 'categoryId=$resolvedCategoryId');
    AppLogger.d('[P0-CATEGORY]', 'categoryId=$resolvedCategoryId, slug=$categorySlug');

    final servicesParam = CategoryServicesParam(
      categoryId: resolvedCategoryId,
      categorySlug: categorySlug,
      subcategorySlug: _selectedSubcategorySlug,
    );

    final subServicesAsync = ref.watch(subServicesProvider(categorySlug));
    final servicesAsync = ref.watch(categoryServicesProvider(servicesParam));
    final cartItems = ref.watch(cartProvider);

    // Groceries browse as a 2-column product grid (Blinkit/Instamart
    // style); scheduled services keep the single-column detail list —
    // they carry more per-item info (duration, inclusions) that reads
    // better full-width. Driven by the real category's flowType, not a
    // hardcoded ID/slug check.
    final isGroceryCategory =
        currentCategory?.flowType == CatalogFlowType.grocery;

    servicesAsync.whenData((services) {
      AppLogger.d('[P0-CATALOG]', 'UI item count=${services.length}, cartItemCount=${cartItems.length}');
    });

    final subcategories =
        subServicesAsync.valueOrNull ?? currentCategory?.subcategories ?? const [];

    final theme = Theme.of(context);

    AppLogger.d('[DEBUG-SCREEN]',
        'CategoryDetailScreen BUILD: categorySlug=${widget.categorySlug}, resolvedId=$resolvedCategoryId, subcategories=${subcategories.length}, services=${servicesAsync.asData?.value.length}');

    final cartBar = currentCategory == null
        ? null
        : _buildCartBar(context, currentCategory, cartItems);

    // Deliberately NOT a second Scaffold. Disabling the FAB animator
    // (tried first) did not stop the crash — the actual trigger is a
    // Scaffold nested inside AppShell's own Scaffold via the ShellRoute:
    // two Scaffolds means two competing _ScaffoldSlot.floatingActionButton
    // layout/hit-test cycles in the same tree, and toggling this screen's
    // bottomNavigationBar between null and a widget (as cart contents
    // change) was enough to desync them — surfacing as "RenderBox was not
    // laid out" / "Cannot hit test a render box that has never been laid
    // out", and, because the exception broke this subtree's build, as the
    // category page going blank or freezing. Building the app bar and the
    // cart bar as plain widgets in a Column removes the second Scaffold
    // (and its FAB slot) entirely — AppBar works standalone; it only needs
    // a Navigator (for the back button), not a Scaffold.
    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          AppBar(
        titleSpacing: 0,
        title: Text(
          currentCategory?.name ?? '',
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
          Expanded(
            child: servicesAsync.when(
        loading: () => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 4,
          itemBuilder: (context, index) => const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: ShimmerCard(height: 140),
          ),
        ),
        error: (err, st) => Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ErrorStateWidget(
              message: err.toString(),
              onRetry: () =>
                  ref.refresh(categoryServicesProvider(servicesParam)),
            ),
          ),
        ),
        data: (services) {
          if (services.isEmpty) {
            return Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              child: Center(
                child: EmptyStateWidget(
                  title: isGroceryCategory
                      ? 'No Produce Found'
                      : 'No Services Found',
                  subtitle: isGroceryCategory
                      ? 'Our farm-fresh produce list is being updated. Please try again shortly.'
                      : 'We are currently expanding our offerings in this category.',
                  emoji: isGroceryCategory ? '🥦' : '🛠️',
                  actionLabel: 'Browse All Categories',
                  action: () => context.go('/'),
                ),
              ),
            );
          }

          // Build the 2-per-row grocery grid as plain Rows rather than a
          // GridView with a fixed childAspectRatio — a fixed aspect ratio
          // is exactly what caused the "RenderFlex overflowed" errors
          // before (content height varies slightly by title/price length,
          // but the aspect ratio didn't). A Row's height instead adapts to
          // its tallest child, so there's nothing to overflow.
          final List<Widget> groceryRows = [];
          if (isGroceryCategory) {
            for (var i = 0; i < services.length; i += 2) {
              final hasSecond = i + 1 < services.length;
              groceryRows.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: RepaintBoundary(
                          child: ProductCard(service: services[i]),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: hasSecond
                            ? RepaintBoundary(
                                child: ProductCard(service: services[i + 1]),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              );
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              if (subcategories.isNotEmpty) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All Services'),
                        selected: _selectedSubcategorySlug == null,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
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
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            onSelected: (selected) {
                              setState(() => _selectedSubcategorySlug =
                                  selected ? sub.slug : null);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (isGroceryCategory)
                ...groceryRows
              else
                ...services.map(
                  (service) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ServiceCard(service: service),
                  ),
                ),
            ],
          );
        },
            ),
          ),
          ?cartBar,
        ],
      ),
    );
  }
}