import 'package:vastra_bysila/shared/models/product.dart';

/// Data operations the app needs for its product catalog.
abstract class ProductRepository {
  Future<List<Product>> getProducts({bool includeInactive = false});
  Future<List<String>> getCategories();
  Future<List<String>> getManagedCategories();
  Future<void> createCategory(String name);
  Future<Product?> getProductById(String id);
  Future<Product> saveProduct(Product product);
  Future<void> deleteProduct(String id);
}
