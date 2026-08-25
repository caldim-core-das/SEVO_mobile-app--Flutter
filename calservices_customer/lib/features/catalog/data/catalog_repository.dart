import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/response_normalizer.dart';
import '../domain/catalog_models.dart';

/// Repository for fetching categories and services.
class CatalogRepository {
  CatalogRepository({required this.api});

  final ApiClient api;

  // ── Fetch all categories ──────────────────────────────────────────────────
  Future<Result<List<Category>>> getCategories() async {
    try {
      final response = await api.get('/catalog/categories/');
      return ResponseNormalizer.extract(response, (data) {
        final list = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : (data is Map && data['data'] is List ? data['data'] as List : []));

        return list
            .whereType<Map>()
            .map((m) => Category.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      });
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Fetch sub-services for a category ────────────────────────────────────
  Future<Result<List<Subcategory>>> getSubServicesByCategory({
    required String categorySlug,
  }) async {
    try {
      final normalizedSlug = _resolveCategorySlug(categorySlug);
      final response = await api.get(
        '/catalog/sub-services/',
        queryParameters: {'category_slug': normalizedSlug},
      );
      return ResponseNormalizer.extract(response, (data) {
        final list = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : (data is Map && data['data'] is List ? data['data'] as List : []));

        return list
            .whereType<Map>()
            .map((m) => Subcategory.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      });
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Fetch services for a category ─────────────────────────────────────────
  Future<Result<List<ServiceItem>>> getServicesByCategory({
    int? categoryId,
    String? categorySlug,
    String? subcategorySlug,
  }) async {
    try {
      final resolvedId = _resolveCategoryId(categoryId, categorySlug);
      final canonicalSlug = categorySlug != null ? _resolveCategorySlug(categorySlug) : null;
      final query = <String, dynamic>{
        if (resolvedId != null && resolvedId > 0)
          'category_id': resolvedId.toString()
        else if (canonicalSlug != null && canonicalSlug.isNotEmpty)
          'category': canonicalSlug,
        if (subcategorySlug != null && subcategorySlug.isNotEmpty)
          'service_slug': subcategorySlug,
      };

      final response = await api.get('/catalog/services/', queryParameters: query);
      return ResponseNormalizer.extract(response, (data) {
        final list = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : (data is Map && data['data'] is List ? data['data'] as List : []));

        var items = list
            .whereType<Map>()
            .map((m) => ServiceItem.fromJson(Map<String, dynamic>.from(m)))
            .toList();

        // If in-memory subcategory filtering is applicable
        if (subcategorySlug != null && subcategorySlug.isNotEmpty && items.isNotEmpty) {
          final subLower = subcategorySlug.toLowerCase().replaceAll('-', '_');
          final filtered = items.where((i) {
            final sSlug = i.slug.toLowerCase().replaceAll('-', '_');
            final subSlug = (i.subcategorySlug ?? '').toLowerCase().replaceAll('-', '_');
            final subName = (i.subcategoryName ?? '').toLowerCase().replaceAll('-', '_');
            return subSlug == subLower ||
                subSlug.contains(subLower) ||
                subName.contains(subLower) ||
                sSlug.contains(subLower);
          }).toList();
          if (filtered.isNotEmpty) {
            items = filtered;
          }
        }

        return items;
      });
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  static String _resolveCategorySlug(String rawSlug) {
    final clean = rawSlug.toLowerCase().replaceAll('-', '_');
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

    return rawSlug;
  }

  static int? resolveCategoryId(int? categoryId, String? categorySlug) =>
      _resolveCategoryId(categoryId, categorySlug);

  static int? getCanonicalCategoryId(String categorySlug) =>
      _resolveCategoryId(null, categorySlug);

  static int? _resolveCategoryId(int? categoryId, String? categorySlug) {
    if (categoryId != null && categoryId > 0) return categoryId;
    if (categorySlug == null || categorySlug.isEmpty) return null;

    final slug = categorySlug.toLowerCase().replaceAll('-', '_');
    if (slug.contains('appliance') || slug.contains('ac')) return 15;
    if (slug.contains('electric') || slug.contains('plumb') || slug.contains('carpenter') || slug.contains('repair')) return 16;
    if (slug.contains('veg') || slug.contains('grocer') || slug.contains('food') || slug.contains('farm') || slug.contains('produce')) return 18;
    if (slug.contains('good') || slug.contains('transport') || slug.contains('truck')) return 12;
    if (slug.contains('pest') || slug.contains('home_pest') || slug.contains('cleaning_pest') || slug.contains('home_service') || slug.contains('pest_control')) return 14;
    if (slug.contains('deep_clean') || slug.contains('cleaning') || slug.contains('home_cleaning')) return 13;
    if (slug.contains('mason')) return 17;
    if (slug.contains('paint')) return 19;
    if (slug.contains('consistency')) return 20;

    return null;
  }

  // ── Fetch single service detail ───────────────────────────────────────────
  Future<Result<ServiceItem>> getServiceDetail(String identifier) async {
    try {
      final cleanId = identifier.trim();
      final matchId = int.tryParse(cleanId);

      // 1. Direct query with service_slug
      final slugResponse = await api.get(
        '/catalog/services/',
        queryParameters: {'service_slug': cleanId},
      );
      final slugResult = ResponseNormalizer.extract(slugResponse, (data) {
        final list = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : (data is Map && data['data'] is List ? data['data'] as List : []));
        return list
            .whereType<Map>()
            .map((m) => ServiceItem.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      });

      if (slugResult is Success<List<ServiceItem>> && slugResult.data.isNotEmpty) {
        for (final item in slugResult.data) {
          if (matchId != null && item.id == matchId) return Success(item);
          if (item.slug.toLowerCase() == cleanId.toLowerCase()) return Success(item);
        }
        return Success(slugResult.data.first);
      }

      // 2. Query category 18 if grocery item
      final isVeg = cleanId.toLowerCase().contains('veg') ||
          cleanId.toLowerCase().contains('beetroot') ||
          cleanId.toLowerCase().contains('onion') ||
          cleanId.toLowerCase().contains('potato') ||
          cleanId.toLowerCase().contains('tomato') ||
          cleanId.toLowerCase().contains('amla') ||
          cleanId.toLowerCase().contains('gourd') ||
          cleanId.toLowerCase().contains('produce');

      if (isVeg) {
        final vegRes = await getServicesByCategory(categoryId: 18);
        if (vegRes is Success<List<ServiceItem>>) {
          for (final item in vegRes.data) {
            if (matchId != null && item.id == matchId) return Success(item);
            if (item.slug.toLowerCase() == cleanId.toLowerCase()) return Success(item);
            if (item.title.toLowerCase() == cleanId.toLowerCase()) return Success(item);
          }
        }
      }

      // 3. Try search endpoint
      final searchResult = await searchServices(cleanId);
      if (searchResult is Success<List<ServiceItem>> && searchResult.data.isNotEmpty) {
        for (final item in searchResult.data) {
          if (matchId != null && item.id == matchId) return Success(item);
          if (item.slug.toLowerCase() == cleanId.toLowerCase()) return Success(item);
          if (item.title.toLowerCase() == cleanId.toLowerCase()) return Success(item);
        }
      }

      // 4. All VPS strategies exhausted — return a clear failure.
      //    Do NOT synthesize a ServiceItem with a fake price (removed: BUG FIX audit 2026-08-25).
      // ignore: avoid_print
      assert(() { print('[CatalogRepository] "$cleanId" not found on VPS after 3 strategies.'); return true; }());
      return Failure(const NotFoundError('Service not found on production server.'));
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Search catalog ────────────────────────────────────────────────────────
  Future<Result<List<ServiceItem>>> searchServices(String query) async {
    try {
      final response = await api.get(
        '/catalog/services/',
        queryParameters: {'search': query},
      );
      return ResponseNormalizer.extract(response, (data) {
        final list = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : (data is Map && data['data'] is List ? data['data'] as List : []));

        return list
            .whereType<Map>()
            .map((m) => ServiceItem.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      });
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  ApiError _toError(Object e) {
    if (e is ApiError) return e;
    if (e is DioException && e.error is ApiError) {
      return e.error! as ApiError;
    }
    return UnknownError(e.toString());
  }
}

// ── Provider ─────────────────────────────────────────────────────────────────
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(api: ref.watch(apiClientProvider));
});
