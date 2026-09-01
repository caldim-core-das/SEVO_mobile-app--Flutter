import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/image_url_helper.dart';
import '../../../../routing/app_router.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_remote_image.dart';
import '../../../booking/domain/cart_notifier.dart';
import '../../domain/catalog_models.dart';

/// Screen 8: Service Card Widget
/// Matches reference screen 8 with rounded image thumbnail, navy typography, rating badge,
/// price display, and green CTA button.
class ServiceCard extends ConsumerWidget {
  const ServiceCard({
    super.key,
    required this.service,
    this.onTap,
  });

  final ServiceItem service;
  final VoidCallback? onTap;

  Widget _buildImageOrIcon(ServiceItem service) {
    return AppRemoteImage(
      imageUrl: service.imageUrl,
      rawPath: service.imageUrl,
      title: service.title,
      categoryName: service.categoryName,
      slug: service.slug,
      semanticIcon: ImageUrlHelper.mapCategoryIcon(
          service.categoryName, service.slug),
      width: 88,
      height: 88,
      fit: BoxFit.cover,
    );
  }

  void _handleAddToCart(BuildContext context, WidgetRef ref) {
    final cartBefore = ref.read(cartProvider);
    AppLogger.d('[P0-CATALOG]', 'categoryId=${service.categoryId}');
    AppLogger.d('[P0-CART]', 'cartBeforeAdd=${cartBefore.length}');
    ref.read(cartProvider.notifier).addService(service);
    final cartAfter = ref.read(cartProvider);
    AppLogger.d('[P0-CART]', 'cartAfterAdd=${cartAfter.length}');

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${service.title} added to cart',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _handleBuyNow(BuildContext context, WidgetRef ref, int quantityInCart) {
    if (quantityInCart == 0) {
      ref.read(cartProvider.notifier).addService(service);
    }
    // Use context.go — /cart is inside the ShellRoute.
    // context.push from outside the shell crosses navigator boundaries
    // and throws a GoException in go_router 14.x (red screen crash).
    context.go(AppRoutes.cart);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGrocery = service.flowType == CatalogFlowType.grocery;
    final cartItems = ref.watch(cartProvider);
    final inCartItem =
        cartItems.where((i) => i.service.id == service.id).firstOrNull;
    final quantityInCart = inCartItem?.quantity ?? 0;
    AppLogger.d('[P0-CARD]',
        'building ServiceCard: title=${service.title}, id=${service.id}, quantityInCart=$quantityInCart, isGrocery=$isGrocery');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: isGrocery
          ? Padding(
              padding: const EdgeInsets.all(12),
              child: _buildCardContent(
                context,
                ref,
                isGrocery: isGrocery,
                quantityInCart: quantityInCart,
              ),
            )
          : InkWell(
              onTap: onTap ??
                  () =>
                      context.push('/services/${service.slug}', extra: service),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _buildCardContent(
                  context,
                  ref,
                  isGrocery: isGrocery,
                  quantityInCart: quantityInCart,
                ),
              ),
            ),
    );
  }

  Widget _buildCardContent(
    BuildContext context,
    WidgetRef ref, {
    required bool isGrocery,
    required int quantityInCart,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                  // Service Image Thumbnail
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildImageOrIcon(service),
                  ),
                  const SizedBox(width: 14),

                  // Info Column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title
                        Text(
                          service.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),

                        // Rating & Duration Row
                        if (isGrocery) ...[
                          Text(
                            service.displayUnit,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ] else ...[
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 15,
                                color: AppColors.star,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                service.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Text(
                                '(336)',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textHint,
                                ),
                              ),
                              if (service.durationMinutes > 0) ...[
                                const SizedBox(width: 8),
                                const Text('•',
                                    style: TextStyle(
                                        color: AppColors.textHint, fontSize: 12)),
                                const SizedBox(width: 8),
                                Text(
                                  '${service.durationMinutes} mins',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],

                        const SizedBox(height: 6),

                        // Short description snippet if available
                        if (service.shortDescription != null &&
                            service.shortDescription!.isNotEmpty)
                          Text(
                            service.shortDescription!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),
              const Divider(color: AppColors.divider, height: 1),
              const SizedBox(height: 10),

              // Bottom Row: Price & Flow Action
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Price tag
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '₹${service.effectivePrice}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      if (service.hasDiscount) ...[
                        const SizedBox(width: 6),
                        Text(
                          '₹${service.price}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textHint,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Actions
                  if (isGrocery) ...[
                    // Grocery ADD / BUY buttons
                    if (quantityInCart == 0) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton(
                            onPressed: () => _handleAddToCart(context, ref),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.groceryGreen,
                              side: const BorderSide(
                                  color: AppColors.groceryGreen, width: 1.2),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 4),
                              minimumSize: const Size(60, 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'ADD',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () =>
                                _handleBuyNow(context, ref, quantityInCart),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.groceryGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 4),
                              minimumSize: const Size(60, 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'BUY',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Material(
                            color: AppColors.groceryGreen,
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .updateQuantity(
                                          service.id,
                                          quantityInCart - 1,
                                        );
                                  },
                                  borderRadius: const BorderRadius.horizontal(
                                    left: Radius.circular(8),
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Icon(
                                      Icons.remove,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Text(
                                    '$quantityInCart',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .updateQuantity(
                                          service.id,
                                          quantityInCart + 1,
                                        );
                                  },
                                  borderRadius: const BorderRadius.horizontal(
                                    right: Radius.circular(8),
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Icon(
                                      Icons.add,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () =>
                                _handleBuyNow(context, ref, quantityInCart),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.groceryGreenDark,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 4),
                              minimumSize: const Size(60, 32),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'BUY',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ] else ...[
                    // Scheduled Service CTA Button
                    ElevatedButton(
                      onPressed: onTap ??
                          () => context.push('/services/${service.slug}',
                              extra: service),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.serviceBlueLight,
                        foregroundColor: AppColors.serviceBlue,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 6),
                        minimumSize: const Size(0, 34),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'View Details',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
  }
}
