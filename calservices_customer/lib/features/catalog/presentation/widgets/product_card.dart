import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/image_url_helper.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_remote_image.dart';
import '../../../booking/domain/cart_notifier.dart';
import '../../domain/catalog_models.dart';

/// Amazon/Flipkart-style product tile: the image dominates the top of the
/// card, with a compact name/price/rating block underneath. Used for
/// Home's horizontal "Essential Picks" / "Recommended Services" strips and
/// for the grocery category's 2-column grid — everywhere a denser,
/// image-forward tile fits better than the full-detail [ServiceCard] used
/// in the scheduled-service list view.
///
/// Deliberately sized with no forced/tight height anywhere in its own
/// layout (mainAxisSize.min throughout, no Expanded) so it never overflows
/// regardless of how it's hosted by the caller — the caller only needs to
/// give it a width.
class ProductCard extends ConsumerWidget {
  const ProductCard({super.key, required this.service, this.onTap});

  final ServiceItem service;
  final VoidCallback? onTap;

  // Fixed 2026-08-27: guards against a ServiceItem whose slug came back
  // empty (e.g. one built from a booking's own echoed item JSON, which
  // often omits slug entirely, unlike the full catalog payload) — pushing
  // '/services/' with nothing after it doesn't match the '/services/:slug'
  // route and falls through to go_router's "Page Not Found" screen.
  // ServiceDetailScreen renders straight from the ServiceItem passed as
  // `extra` when one is provided, so the URL segment itself just needs to
  // be non-empty for the route to match at all.
  String get _safeSlug =>
      service.slug.isNotEmpty ? service.slug : 'svc-${service.id}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGrocery = service.flowType == CatalogFlowType.grocery;
    final cartItems = ref.watch(cartProvider);
    final inCartItem =
        cartItems.where((i) => i.service.id == service.id).firstOrNull;
    final quantityInCart = inCartItem?.quantity ?? 0;
    final accent = isGrocery ? AppColors.groceryGreen : AppColors.serviceBlue;

    final card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image dominates — a near-square block spanning the full card
          // width, the way an Amazon/Flipkart product tile leads with the
          // picture rather than a small thumbnail.
          AspectRatio(
            aspectRatio: 1.15,
            child: Container(
              color: AppColors.surfaceVariant,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                if (isGrocery)
                  Text(
                    service.displayUnit,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          size: 13, color: AppColors.star),
                      const SizedBox(width: 2),
                      Text(
                        service.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '₹${service.effectivePrice}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    if (service.hasDiscount) ...[
                      const SizedBox(width: 5),
                      Text(
                        '₹${service.price}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                // Not width: double.infinity — the quantity stepper below
                // wraps a Material+Row that computes its own intrinsic
                // width instead of stretching, and stretching it to fill
                // an ambiguous "infinite" width (whenever an ancestor's
                // width constraint isn't as tightly bounded as expected —
                // e.g. this card rebuilding standalone right as its cart
                // quantity changes) is what threw "BoxConstraints forces
                // an infinite width" on the stepper's Material and froze
                // the whole category page. A fixed height with the child
                // sized to its own content has no such dependency.
                SizedBox(
                  height: 30,
                  child: isGrocery
                      ? _buildGroceryAction(context, ref, quantityInCart, accent)
                      : SizedBox(
                          width: double.infinity,
                          child: _buildServiceAction(context, accent),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Grocery cards aren't tappable as a whole (only their ADD/stepper is
    // interactive) — matches ServiceCard's existing behavior. Service
    // cards navigate to the detail screen from anywhere on the tile.
    if (isGrocery) return card;
    return GestureDetector(
      onTap: onTap ?? () => context.push('/services/$_safeSlug', extra: service),
      child: card,
    );
  }

  Widget _buildServiceAction(BuildContext context, Color accent) {
    return OutlinedButton(
      onPressed: onTap ?? () => context.push('/services/$_safeSlug', extra: service),
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        side: BorderSide(color: accent, width: 1.1),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: const Text(
        'View Details',
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildGroceryAction(
    BuildContext context,
    WidgetRef ref,
    int quantityInCart,
    Color accent,
  ) {
    if (quantityInCart == 0) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => ref.read(cartProvider.notifier).addService(service),
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
          child: const Text(
            'ADD',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
    // Deliberately mainAxisSize.min (not spaceBetween across a stretched
    // width): this Row sizes to exactly its own children's width instead
    // of depending on whatever width an ancestor happens to hand it. That
    // dependency is what broke — the first time this stepper replaces the
    // ADD button (quantity 0 -> 1), it landed inside a rebuild where an
    // ancestor's width constraint wasn't the normal bounded one, and
    // Material's elevation/shape layer threw "BoxConstraints forces an
    // infinite width", which took the whole category page down with it.
    return Material(
      color: accent,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => ref
                .read(cartProvider.notifier)
                .updateQuantity(service.id, quantityInCart - 1),
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 9),
              child: Icon(Icons.remove, size: 14, color: Colors.white),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '$quantityInCart',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          InkWell(
            onTap: () => ref
                .read(cartProvider.notifier)
                .updateQuantity(service.id, quantityInCart + 1),
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 9),
              child: Icon(Icons.add, size: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
