import 'package:calservices_customer/core/utils/image_url_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ImageUrlHelper.resolve() Regression Tests', () {
    test('resolves absolute HTTPS URL unchanged', () {
      const url = 'https://customer.caldimservices.online/media/categories/ac.png';
      expect(ImageUrlHelper.resolve(url), equals(url));
    });

    test('upgrades insecure HTTP URL to HTTPS', () {
      const url = 'http://customer.caldimservices.online/media/services/pipe.png';
      expect(
        ImageUrlHelper.resolve(url),
        equals('https://customer.caldimservices.online/media/services/pipe.png'),
      );
    });

    test('resolves relative path starting with slash', () {
      const path = '/mockups/category_appliance.png';
      expect(
        ImageUrlHelper.resolve(path),
        equals('https://customer.caldimservices.online/mockups/category_appliance.png'),
      );
    });

    test('resolves relative path without leading slash', () {
      const path = 'media/services/sample.png';
      expect(
        ImageUrlHelper.resolve(path),
        equals('https://customer.caldimservices.online/media/services/sample.png'),
      );
    });

    test('rewrites legacy localhost /media/ path to production domain', () {
      const legacy = 'http://localhost:8000/media/categories/electrician.png';
      expect(
        ImageUrlHelper.resolve(legacy),
        equals('https://customer.caldimservices.online/media/categories/electrician.png'),
      );
    });

    test('rewrites legacy 127.0.0.1 /mockups/ path to production domain', () {
      const legacy = 'http://127.0.0.1:8000/mockups/service_truck.png';
      expect(
        ImageUrlHelper.resolve(legacy),
        equals('https://customer.caldimservices.online/mockups/service_truck.png'),
      );
    });

    test('returns null for null, empty, or whitespace-only inputs', () {
      expect(ImageUrlHelper.resolve(null), isNull);
      expect(ImageUrlHelper.resolve(''), isNull);
      expect(ImageUrlHelper.resolve('   '), isNull);
    });
  });

  group('ImageUrlHelper.resolveLocalAssetFallback() Tests', () {
    test('resolves relative /mockups/ path to local asset', () {
      expect(
        ImageUrlHelper.resolveLocalAssetFallback('/mockups/vegetables_realistic.png'),
        equals('assets/images/mockups/vegetables_realistic.png'),
      );
    });

    test('resolves nested /mockups/veg/ path preserving subdirectories', () {
      expect(
        ImageUrlHelper.resolveLocalAssetFallback('/mockups/veg/beetroot.jpg'),
        equals('assets/images/mockups/veg/beetroot.jpg'),
      );
    });

    test('resolves full HTTPS mockup URL to local asset path', () {
      expect(
        ImageUrlHelper.resolveLocalAssetFallback(
          'https://customer.caldimservices.online/mockups/service_hvac.png',
        ),
        equals('assets/images/mockups/service_hvac.png'),
      );
    });

    test('resolves media/catalog/ paths to catalog local asset', () {
      expect(
        ImageUrlHelper.resolveLocalAssetFallback(
          '/media/catalog/catalog_458e0083382547608b7f87b613d388d9.webp',
        ),
        equals(
          'assets/images/mockups/catalog/catalog_458e0083382547608b7f87b613d388d9.webp',
        ),
      );
    });

    test('returns null for external CDN without mockups/catalog', () {
      expect(
        ImageUrlHelper.resolveLocalAssetFallback(
          'https://images.unsplash.com/photo-1621905252507-b35492d04029',
        ),
        isNull,
      );
    });

    test('returns null for empty or null inputs', () {
      expect(ImageUrlHelper.resolveLocalAssetFallback(null), isNull);
      expect(ImageUrlHelper.resolveLocalAssetFallback(''), isNull);
      expect(ImageUrlHelper.resolveLocalAssetFallback('   '), isNull);
    });
  });
}
