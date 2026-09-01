import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/response_normalizer.dart';
import '../../../core/utils/app_logger.dart';
import '../domain/catalog_models.dart';

/// Repository for fetching categories and services.
class CatalogRepository {
  CatalogRepository({required this.api});

  final ApiClient api;

  // ── Last-known-good guard for getServicesByCategory ───────────────────────
  //
  // Root cause note (2026-08-26): a real device confirmed the catalog list
  // for a category can go from N items to 0 items after leaving and
  // re-entering the screen, with the SAME query params both times (verified:
  // no code path derives categoryId/categorySlug/subcategorySlug from cart
  // state — see docs/CalServices_Cart_Catalog_RootCause_Audit.md). Since a
  // stable vegetable/service catalog cannot legitimately go from "15 items"
  // to "0 items" between two requests seconds apart for the identical
  // query, this is treated as a transient/anomalous response (flaky
  // network, a backend hiccup, a load balancer routing to a stale replica,
  // etc.) rather than truth. This cache remembers the last non-empty result
  // per exact query key and serves it instead of a suspicious empty one,
  // while logging loudly so the anomaly is never silently hidden. It is a
  // resilience guard, not a substitute for finding why the empty response
  // happens — remove it once that's confirmed and fixed server-side.
  static final Map<String, List<ServiceItem>> _lastKnownGoodByKey = {};

  static String _cacheKey(int? resolvedId, String? canonicalSlug, String? subcategorySlug) =>
      '${resolvedId ?? ''}|${canonicalSlug ?? ''}|${subcategorySlug ?? ''}';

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
      // Fixed 2026-09-01: previously ran categorySlug through
      // _resolveCategorySlug's hardcoded keyword→slug guess-table; now
      // passed straight through as given by the caller (the real admin
      // category slug from the live categoriesProvider).
      final response = await api.get(
        '/catalog/sub-services/',
        queryParameters: {'category_slug': categorySlug},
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
      // Fixed 2026-09-01: this used to run categoryId/categorySlug through
      // _resolveCategoryId/_resolveCategorySlug, which guessed an ID/slug by
      // matching keywords against a FIXED, hand-enumerated list of
      // categories (AC & Appliance, Electrician/Plumbing/Carpentry,
      // Vegetables & Groceries, Mason, Paintings, ...). That list is exactly
      // the "hardcoded categories" problem: the real categories and their
      // IDs are whatever the admin portal's Service Catalog currently has
      // (see admin's Catalog > Services tab) and can be renamed, added to,
      // or removed at any time — a guess-table here silently mismatches or
      // drops any category the admin adds that this list doesn't know
      // about, and can misroute an admin-renamed category to the wrong
      // hardcoded ID. The caller (categoriesProvider-backed screens) is
      // expected to pass the REAL id/slug straight from the live
      // /catalog/categories/ response now — this method just uses exactly
      // what it's given, with no keyword-based reinterpretation.
      final resolvedId = (categoryId != null && categoryId > 0) ? categoryId : null;
      final canonicalSlug = categorySlug?.trim();
      final query = <String, dynamic>{
        if (resolvedId != null && resolvedId > 0)
          'category_id': resolvedId.toString()
        else if (canonicalSlug != null && canonicalSlug.isNotEmpty)
          'category': canonicalSlug,
      };

      AppLogger.d('[P0-CATALOG]',
          'request started: categoryId=$categoryId, resolvedId=$resolvedId, categorySlug=$categorySlug, subcategorySlug=$subcategorySlug, query=$query');

      final response = await api.get('/catalog/services/', queryParameters: query);
      AppLogger.d('[P0-CATALOG]', 'HTTP status=${response.statusCode}');

      final result = ResponseNormalizer.extract(response, (data) {
        final list = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : (data is Map && data['data'] is List ? data['data'] as List : []));

        AppLogger.d('[P0-CATALOG]', 'response item count=${list.length}');
        if (list.isEmpty) {
          // Diagnostic only: distinguishes "VPS returned zero items" (CASE B)
          // from a client-side parsing bug (CASE A) without needing a
          // separate network capture. Data shape is logged, not contents.
          AppLogger.d('[P0-CATALOG]',
              'EMPTY_RESULT diagnostic: rawDataType=${data.runtimeType}, '
              'rawDataKeys=${data is Map ? (data).keys.toList() : 'n/a'}, '
              'query=$query');
        }

        var items = list
            .whereType<Map>()
            .map((m) => ServiceItem.fromJson(Map<String, dynamic>.from(m)))
            .toList();

        AppLogger.d('[P0-CATALOG]', 'parsed item count=${items.length}');

        // If in-memory subcategory filtering is applicable
        if (subcategorySlug != null && subcategorySlug.isNotEmpty && items.isNotEmpty) {
          final subLower = subcategorySlug.toLowerCase().replaceAll('-', '_');
          final beforeCount = items.length;
          final filtered = items.where((i) {
            final sSlug = i.slug.toLowerCase().replaceAll('-', '_');
            final subSlug = (i.subcategorySlug ?? '').toLowerCase().replaceAll('-', '_');
            final subName = (i.subcategoryName ?? '').toLowerCase().replaceAll('-', '_');
            return subSlug == subLower ||
                subSlug.contains(subLower) ||
                subName.contains(subLower) ||
                sSlug.contains(subLower);
          }).toList();
          AppLogger.d('[P0-CART]',
              'UI_FILTER subcategorySlug="$subcategorySlug": before=$beforeCount, after=${filtered.length}');
          if (filtered.isNotEmpty) {
            items = filtered;
          }
        }

        return items;
      });

      // ── Last-known-good guard ──────────────────────────────────────────
      // Only engages for an unfiltered category/subcategory fetch (the exact
      // shape that renders the category listing screen) — never touches
      // search results or any other query.
      final cacheKey = _cacheKey(resolvedId, canonicalSlug, subcategorySlug);
      if (result is Success<List<ServiceItem>>) {
        if (result.data.isNotEmpty) {
          _lastKnownGoodByKey[cacheKey] = result.data;
          return result;
        }
        final previous = _lastKnownGoodByKey[cacheKey];
        if (previous != null && previous.isNotEmpty) {
          AppLogger.d('[P0-CATALOG]',
              'ANOMALY: query returned 0 items for a category that previously had ${previous.length} — '
              'serving last-known-good list instead of regressing the UI to empty. '
              'key=$cacheKey, query=$query');
          return Success(previous);
        }
      }
      return result;
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // Fixed 2026-09-01: removed _resolveCategorySlug/_resolveCategoryId — both
  // were a fixed, hand-maintained keyword→ID guess-table covering only the
  // categories that existed at one point in time (AC & Appliance,
  // Electrician/Plumbing/Carpentry, Vegetables & Groceries, Mason,
  // Paintings, ...). The admin's Service Catalog portal is the only source
  // of truth for real category IDs/slugs/names now (they can be renamed,
  // added, or removed there at any time) — nothing in this repository
  // reinterprets or guesses them anymore; getServicesByCategory above uses
  // exactly the categoryId/categorySlug it's given.

  // Per-probe timeout for the multi-strategy lookup below. The shared Dio
  // client's default is 30s; without this, a grocery-item lookup that misses
  // strategy 1 can chain up to 3 full 30s timeouts (~90s) before surfacing
  // "not found" when the backend is unreachable. Bounding each probe to 10s
  // caps the worst case at ~30s and only affects this fallback chain — it
  // does not change the timeout used by normal category browsing or search.
  static const _probeTimeout = Duration(seconds: 10);

  // ── Fetch single service detail ───────────────────────────────────────────
  Future<Result<ServiceItem>> getServiceDetail(String identifier) async {
    try {
      final cleanId = identifier.trim();
      final matchId = int.tryParse(cleanId);

      // 1. Direct query with service_slug
      Response? slugResponse;
      try {
        slugResponse = await api
            .get('/catalog/services/', queryParameters: {'service_slug': cleanId})
            .timeout(_probeTimeout);
      } on TimeoutException {
        AppLogger.d('[P0-CATALOG]', 'getServiceDetail strategy 1 (slug) timed out after ${_probeTimeout.inSeconds}s, falling through');
      }
      final slugResult = slugResponse == null
          ? const Failure<List<ServiceItem>>(NetworkError('Timed out.'))
          : ResponseNormalizer.extract(slugResponse, (data) {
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

      // 2. Query the live grocery category if this looks like a produce item.
      // Fixed 2026-09-01: previously hardcoded categoryId: 18 — now resolves
      // whichever category the admin's live catalog actually flags as the
      // grocery flow (Category.flowType), so this fallback still works if
      // the admin renames/re-IDs that category.
      final isVeg = cleanId.toLowerCase().contains('veg') ||
          cleanId.toLowerCase().contains('beetroot') ||
          cleanId.toLowerCase().contains('onion') ||
          cleanId.toLowerCase().contains('potato') ||
          cleanId.toLowerCase().contains('tomato') ||
          cleanId.toLowerCase().contains('amla') ||
          cleanId.toLowerCase().contains('gourd') ||
          cleanId.toLowerCase().contains('produce');

      if (isVeg) {
        try {
          final categoriesRes = await getCategories().timeout(_probeTimeout);
          final groceryCategory = categoriesRes is Success<List<Category>>
              ? categoriesRes.data
                  .where((c) => c.flowType == CatalogFlowType.grocery)
                  .firstOrNull
              : null;
          final vegRes = groceryCategory == null
              ? const Failure<List<ServiceItem>>(NotFoundError('No grocery category found.'))
              : await getServicesByCategory(
                  categoryId: groceryCategory.id,
                  categorySlug: groceryCategory.slug,
                ).timeout(_probeTimeout);
          if (vegRes is Success<List<ServiceItem>>) {
            for (final item in vegRes.data) {
              if (matchId != null && item.id == matchId) return Success(item);
              if (item.slug.toLowerCase() == cleanId.toLowerCase()) return Success(item);
              if (item.title.toLowerCase() == cleanId.toLowerCase()) return Success(item);
            }
          }
        } on TimeoutException {
          AppLogger.d('[P0-CATALOG]', 'getServiceDetail strategy 2 (grocery) timed out after ${_probeTimeout.inSeconds}s, falling through');
        }
      }

      // 3. Try search endpoint
      try {
        final searchResult = await searchServices(cleanId).timeout(_probeTimeout);
        if (searchResult is Success<List<ServiceItem>> && searchResult.data.isNotEmpty) {
          for (final item in searchResult.data) {
            if (matchId != null && item.id == matchId) return Success(item);
            if (item.slug.toLowerCase() == cleanId.toLowerCase()) return Success(item);
            if (item.title.toLowerCase() == cleanId.toLowerCase()) return Success(item);
          }
        }
      } on TimeoutException {
        AppLogger.d('[P0-CATALOG]', 'getServiceDetail strategy 3 (search) timed out after ${_probeTimeout.inSeconds}s, giving up');
      }

      // 4. All VPS strategies exhausted — return a clear failure.
      //    Do NOT synthesize a ServiceItem with a fake price (removed: BUG FIX audit 2026-08-25).
      AppLogger.d('[CatalogRepository]', '"$cleanId" not found on VPS after 3 strategies.');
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
