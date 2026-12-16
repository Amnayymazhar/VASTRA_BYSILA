import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

/// Loads the product data and filter values used by buyer catalog screens.
final catalogProductsProvider = FutureProvider<List<Product>>((ref) async {
  return ref.read(productRepositoryProvider).getProducts();
});

final catalogCategoriesProvider = FutureProvider<List<String>>((ref) async {
  return ref.read(productRepositoryProvider).getCategories();
});

final managedCategoriesProvider = FutureProvider<List<String>>((ref) async {
  return ref.read(productRepositoryProvider).getManagedCategories();
});

final catalogSearchProvider = StateProvider<String>((ref) => '');
final catalogCategoryProvider = StateProvider<String>((ref) => 'All');

/// Keeps favorite product IDs in memory for the current app session.
class FavoritesNotifier extends StateNotifier<Set<String>> {
  FavoritesNotifier() : super(const {});

  void toggle(String productId) {
    if (state.contains(productId)) {
      state = {...state}..remove(productId);
    } else {
      state = {...state, productId};
    }
  }

  void clear() => state = const {};
}

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, Set<String>>(
  (ref) => FavoritesNotifier(),
);

final filteredCatalogProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(catalogProductsProvider);
  final query = ref.watch(catalogSearchProvider).trim().toLowerCase();
  final category = ref.watch(catalogCategoryProvider);

  return productsAsync.whenData((products) {
    // Search across the fields shoppers are most likely to recognize.
    return products.where((product) {
      if (!product.isActive) return false;
      final matchesCategory =
          category == 'All' || product.category == category;
      final matchesQuery = query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  });
});

final homeTrendingProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(catalogProductsProvider);
  final query = ref.watch(catalogSearchProvider).trim().toLowerCase();

  return productsAsync.whenData((products) {
    final latest = products.where((product) {
      return product.isActive &&
          (query.isEmpty ||
              product.name.toLowerCase().contains(query) ||
              product.category.toLowerCase().contains(query));
    }).toList()
      ..sort(compareNewestProducts);
    return latest.take(4).toList();
  });
});
