import '../models/shop_models.dart';
import 'catalog_repository.dart';

class ShopException implements Exception {
  const ShopException(this.message);

  final String message;
}

abstract interface class SessionRepository {
  Future<AppUser?> restoreSession();
  Future<AppUser> signIn(String identifier);
  Future<AppUser> register(String displayName, String email);
  Future<AppUser> updateDisplayName(String name);
  Future<void> signOut();
  Future<List<AppUser>> fetchUsers();
}

abstract interface class FavoritesRepository {
  Future<Set<String>> fetchFavorites(String userId);
  Future<Set<String>> setFavorite(String userId, String productId, bool value);
}

abstract interface class CartRepository {
  Future<List<CartItem>> fetchCart(String userId);
  Future<List<CartItem>> setQuantity(
    String userId,
    String productId,
    int quantity,
  );
}

abstract interface class OrderRepository {
  Future<List<ShopOrder>> fetchOrders(String userId);
  Future<List<ShopOrder>> fetchAllOrders();
  Future<ShopOrder> placeOrder(
    String userId,
    DeliveryAddress delivery,
    int expectedTotalMinor,
    PaymentMethod method,
  );
  Future<List<ShopOrder>> updateOrderStatus(String orderId, OrderStatus status);
}

class ShopRepositories {
  const ShopRepositories({
    required this.catalog,
    required this.session,
    required this.favorites,
    required this.cart,
    required this.orders,
  });

  final CatalogRepository catalog;
  final SessionRepository session;
  final FavoritesRepository favorites;
  final CartRepository cart;
  final OrderRepository orders;
}
