import '../models/shop_models.dart';

abstract interface class CatalogRepository {
  Future<Catalog> fetchCatalog();
  Future<Catalog> updateOffer(String productId, int priceMinor, int stock);
  Future<Catalog> renameCategory(String categoryId, String name);
}

class Catalog {
  const Catalog({required this.categories, required this.products});

  final List<Category> categories;
  final List<Product> products;
}
