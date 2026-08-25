import 'package:calservices_customer/core/utils/image_url_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ImageUrlHelper Parity & Fallback Comprehensive Suite', () {
    test('Resolves relative /mockups/ path to production domain', () {
      const input = '/mockups/vegetables_realistic.png';
      final resolved = ImageUrlHelper.resolve(input);
      expect(resolved, equals('https://customer.caldimservices.online/mockups/vegetables_realistic.png'));
    });

    test('Preserves absolute HTTPS URLs untouched', () {
      const input = 'https://images.unsplash.com/photo-1621905252507-b35492d04029';
      final resolved = ImageUrlHelper.resolve(input);
      expect(resolved, equals(input));
    });

    test('Upgrades insecure HTTP URLs to HTTPS', () {
      const input = 'http://customer.caldimservices.online/media/catalog/image.png';
      final resolved = ImageUrlHelper.resolve(input);
      expect(resolved, equals('https://customer.caldimservices.online/media/catalog/image.png'));
    });

    test('Rewrites legacy localhost /media/ URL to production domain', () {
      const input = 'http://localhost:8000/media/catalog/test.jpg';
      final resolved = ImageUrlHelper.resolve(input);
      expect(resolved, equals('https://customer.caldimservices.online/media/catalog/test.jpg'));
    });

    test('Returns null for null, empty, or whitespace string', () {
      expect(ImageUrlHelper.resolve(null), isNull);
      expect(ImageUrlHelper.resolve(''), isNull);
      expect(ImageUrlHelper.resolve('   '), isNull);
    });

    test('Local fallback: Resolves nested /mockups/veg/ path preserving subdirectories', () {
      const input = '/mockups/veg/beetroot.jpg';
      final fallback = ImageUrlHelper.resolveLocalAssetFallback(input);
      expect(fallback, equals('assets/images/mockups/veg/beetroot.jpg'));
    });

    test('Local fallback: Maps category_cleaning.png to service_cleaning.png', () {
      const input = '/mockups/category_cleaning.png';
      final fallback = ImageUrlHelper.resolveLocalAssetFallback(input);
      expect(fallback, equals('assets/images/mockups/service_cleaning.png'));
    });

    test('Local fallback: Maps category_appliance.png to service_hvac.png', () {
      const input = '/mockups/category_appliance.png';
      final fallback = ImageUrlHelper.resolveLocalAssetFallback(input);
      expect(fallback, equals('assets/images/mockups/service_hvac.png'));
    });

    test('Local fallback: Maps category_painting.png to wall_plastering_masonry.jpg', () {
      const input = '/mockups/category_painting.png';
      final fallback = ImageUrlHelper.resolveLocalAssetFallback(input);
      expect(fallback, equals('assets/images/mockups/wall_plastering_masonry.jpg'));
    });

    test('Local fallback: Resolves /media/catalog/ path to catalog asset folder', () {
      const input = '/media/catalog/catalog_458e0083382547608b7f87b613d388d9.webp';
      final fallback = ImageUrlHelper.resolveLocalAssetFallback(input);
      expect(fallback, equals('assets/images/mockups/catalog/catalog_458e0083382547608b7f87b613d388d9.webp'));
    });

    test('Category icon mapping provides Lucide parity Material icons', () {
      expect(
        ImageUrlHelper.mapCategoryIcon('carrot', 'vegetables_groceries'),
        equals(Icons.shopping_basket_rounded),
      );
      expect(
        ImageUrlHelper.mapCategoryIcon('truck', 'goods_transports'),
        equals(Icons.local_shipping_rounded),
      );
      expect(
        ImageUrlHelper.mapCategoryIcon('wind', 'ac_appliance'),
        equals(Icons.ac_unit_rounded),
      );
      expect(
        ImageUrlHelper.mapCategoryIcon('sparkles', 'deep-cleaning'),
        equals(Icons.cleaning_services_rounded),
      );
      expect(
        ImageUrlHelper.mapCategoryIcon('palette', 'paintings'),
        equals(Icons.format_paint_rounded),
      );
    });
  });
}
