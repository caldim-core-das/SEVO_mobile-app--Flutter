import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/utils/image_url_helper.dart';
import '../theme/app_colors.dart';

/// Resilient remote image widget with a two-tier fallback:
/// Tier 1: Live Production HTTPS Asset (CachedNetworkImage)
/// Tier 2: Branded Semantic Vector Icon Placeholder
///
/// This used to have a "Tier 2: local asset bundle" step in between that
/// tried assets/images/mockups/... before falling back to the icon — but
/// that folder was never actually bundled into the app (verified: it does
/// not exist on disk), so every attempt was a guaranteed failure that only
/// added a wasted decode and a misleading "asset not found" log line for
/// every single image. Removed rather than left as dead weight. The real
/// fix for missing product photography is either the backend serving
/// working media URLs, or real images being bundled as local assets —
/// this widget can't manufacture photos that don't exist anywhere.
class AppRemoteImage extends StatelessWidget {
  // Session-lifetime memory of URLs that have already failed once. Nearly
  // every product/service image points at the same handful of dead
  // backend/Unsplash URLs, so without this, every rebuild of every card
  // showing one of those URLs re-attempts the network fetch, fails again,
  // and rebuilds the placeholder again — a constant churn of failed
  // requests and layout/paint work every time the list scrolls or any
  // ancestor rebuilds (e.g. cart quantity changing). That churn is very
  // likely what's been making the app's rare Flutter-framework navigation
  // races (Offstage/ModalScope hit-test errors during route transitions)
  // surface as often as they have — cutting the repeated failed work
  // reduces how often the app is under enough layout/paint pressure to
  // hit that race. Once a URL has failed, this widget skips the network
  // attempt entirely and renders the placeholder immediately.
  static final Set<String> _knownBadUrls = {};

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
    this.categoryId,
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

  /// Category ID for flow-specific photographic mapping.
  final int? categoryId;

  bool get _isGrocery {
    final s = '${categoryName ?? ''} ${slug ?? ''}'.toLowerCase();
    return categoryId == 18 || s.contains('veg') || s.contains('grocer');
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ImageUrlHelper.resolve(
      imageUrl ?? rawPath,
      title: title,
      slug: slug,
      categorySlug: categoryName,
      categoryId: categoryId,
    );

    Widget imageContent;

    if (resolvedUrl == null ||
        resolvedUrl.isEmpty ||
        _knownBadUrls.contains(resolvedUrl)) {
      imageContent = _buildPlaceholder();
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
          if (_knownBadUrls.add(url)) {
            debugPrint('[IMAGE NETWORK FAILED]');
            debugPrint('  Category/Service: ${categoryName ?? slug ?? "unknown"}');
            debugPrint('  URL: $url');
            debugPrint('  -> Using semantic placeholder (will skip retrying this URL)');
          }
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

  Widget _buildPlaceholder() {
    if (fallbackWidget != null) return fallbackWidget!;

    final iconData = semanticIcon ??
        ImageUrlHelper.mapCategoryIcon(categoryName, slug);
    // Flow-colored placeholder — green for groceries, blue for services —
    // matching the accent used everywhere else a card knows its flow type,
    // instead of a generic teal that doesn't tell the customer anything.
    final accent = _isGrocery ? AppColors.groceryGreen : AppColors.serviceBlue;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.10),
            accent.withValues(alpha: 0.18),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          iconData,
          size: (width != null && width! < 60) ? 24 : 32,
          color: accent,
        ),
      ),
    );
  }
}
