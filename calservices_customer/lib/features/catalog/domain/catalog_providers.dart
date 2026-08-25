import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../data/catalog_repository.dart';
import 'catalog_models.dart';

/// Provider for list of all categories.
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  ref.keepAlive();
  final repo = ref.watch(catalogRepositoryProvider);
  final result = await repo.getCategories();

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Parameter for fetching services by category ID / slug and optional subcategory.
class CategoryServicesParam {
  const CategoryServicesParam({
    this.categoryId,
    required this.categorySlug,
    this.subcategorySlug,
  });

  final int? categoryId;
  final String categorySlug;
  final String? subcategorySlug;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryServicesParam &&
          runtimeType == other.runtimeType &&
          categoryId == other.categoryId &&
          categorySlug == other.categorySlug &&
          subcategorySlug == other.subcategorySlug;

  @override
  int get hashCode =>
      (categoryId ?? 0).hashCode ^ categorySlug.hashCode ^ (subcategorySlug?.hashCode ?? 0);
}

/// Provider for sub-services (subcategories) under a category.
final subServicesProvider =
    FutureProvider.family<List<Subcategory>, String>((ref, categorySlug) async {
  ref.keepAlive();
  final repo = ref.watch(catalogRepositoryProvider);
  final result = await repo.getSubServicesByCategory(categorySlug: categorySlug);

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Provider for services under a category / subcategory.
final categoryServicesProvider =
    FutureProvider.family<List<ServiceItem>, CategoryServicesParam>(
        (ref, param) async {
  ref.keepAlive();
  final repo = ref.watch(catalogRepositoryProvider);
  final result = await repo.getServicesByCategory(
    categoryId: param.categoryId,
    categorySlug: param.categorySlug,
    subcategorySlug: param.subcategorySlug,
  );

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Provider for a single service item detail.
final serviceDetailProvider =
    FutureProvider.family<ServiceItem, String>((ref, slug) async {
  ref.keepAlive();
  final repo = ref.watch(catalogRepositoryProvider);
  final result = await repo.getServiceDetail(slug);

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Current active search query.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Provider for search results based on active query.
final searchResultsProvider = FutureProvider<List<ServiceItem>>((ref) async {
  final query = ref.watch(searchQueryProvider).trim();
  if (query.isEmpty) return const [];

  final repo = ref.watch(catalogRepositoryProvider);
  final result = await repo.searchServices(query);

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Provider for Farm-Fresh grocery produce items (category 18).
/// Used in the cart's "Frequently Added Produce" section to show real API items.
final groceryProduceProvider = FutureProvider<List<ServiceItem>>((ref) async {
  ref.keepAlive();
  final repo = ref.watch(catalogRepositoryProvider);
  final result = await repo.getServicesByCategory(
    categoryId: 18,
    categorySlug: 'vegetables_groceries',
  );

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});
