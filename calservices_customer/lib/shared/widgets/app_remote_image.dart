import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/utils/image_url_helper.dart';

/// Highly resilient remote image widget with multi-tier fallback architecture:
/// Tier 1: Live Production HTTPS Asset (CachedNetworkImage)
/// Tier 2: Local Asset Bundle Fallback (assets/images/mockups/...)
/// Tier 3: Branded Semantic Vector Icon Placeholder
class AppRemoteImage extends StatelessWidget {
  const AppRemoteImage({
    super.key,
    required this.imageUrl,
    this.rawPath,
    this.title,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackWidget,
    this.semanticIcon,
    this.categoryName,
    this.slug,
  });

  /// Fully qualified HTTPS image URL (or relative path to resolve).
  final String? imageUrl;

  /// Original raw path from API response (e.g. /mockups/vegetables_realistic.png).
  final String? rawPath;

  /// Title / name of the service or product for contextual photographic lookup.
  final String? title;

  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  /// Custom fallback widget if provided.
  final Widget? fallbackWidget;

  /// Icon to use in the default semantic placeholder.
  final IconData? semanticIcon;

  /// Category name for debug logging and icon mapping.
  final String? categoryName;

  /// Slug for icon mapping.
  final String? slug;

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrlHelper.resolve(
      imageUrl ?? rawPath,
      title: title,
      slug: slug,
      categorySlug: categoryName,
    );
    final localAsset = ImageUrlHelper.resolveLocalAssetFallback(rawPath ?? imageUrl);

    Widget imageContent;

    if (resolvedUrl == null || resolvedUrl.isEmpty) {
      // If no remote URL, attempt local asset immediately before placeholder
      if (localAsset != null) {
        imageContent = _buildLocalAsset(localAsset, context);
      } else {
        imageContent = _buildPlaceholder();
      }
    } else {
      // Primary: Try live production network image
      imageContent = CachedNetworkImage(
        imageUrl: resolvedUrl,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) => Container(
          width: width,
          height: height,
          color: Colors.grey.shade100,
          child: const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (context, url, error) {
          debugPrint('[IMAGE NETWORK FAILED]');
          debugPrint('  Category/Service: ${categoryName ?? slug ?? "unknown"}');
          debugPrint('  URL: $url');
          debugPrint('  Error: $error');

          // Tier 2: Fall back to local bundled asset
          if (localAsset != null) {
            debugPrint('  -> Trying local asset fallback: $localAsset');
            return _buildLocalAsset(localAsset, context);
          }

          // Tier 3: Placeholder
          debugPrint('  -> No local asset mapping found, using semantic placeholder');
          return _buildPlaceholder();
        },
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageContent,
      );
    }

    return imageContent;
  }

  Widget _buildLocalAsset(String assetPath, BuildContext context) {
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (ctx, err, stack) {
        debugPrint('[IMAGE LOCAL ASSET FAILED]');
        debugPrint('  Asset: $assetPath');
        debugPrint('  Error: $err');
        debugPrint('  -> Using tier-3 semantic placeholder');
        return _buildPlaceholder();
      },
    );
  }

  Widget _buildPlaceholder() {
    if (fallbackWidget != null) return fallbackWidget!;

    final iconData = semanticIcon ??
        ImageUrlHelper.mapCategoryIcon(categoryName, slug);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0F766E).withValues(alpha: 0.12),
            const Color(0xFF06B6D4).withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          iconData,
          size: (width != null && width! < 60) ? 24 : 32,
          color: const Color(0xFF0F766E),
        ),
      ),
    );
  }
}
