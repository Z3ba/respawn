import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../models/shop_models.dart';
import '../repositories/catalog_repository.dart';
import '../repositories/shop_repositories.dart';

class ShopProvider extends ChangeNotifier {
  ShopProvider(this._repositories);

  final ShopRepositories _repositories;
  Catalog _catalog = const Catalog(categories: [], products: []);
  AppUser? _user;
  Set<String> _favorites = const {};
  List<CartItem> _cart = const [];
  List<ShopOrder> _orders = const [];
  List<AppUser> _users = const [];
  bool _disposed = false;

  bool catalogLoading = false;
  bool busy = false;
  String? catalogError;
  String? accountError;
  String? actionError;

  List<Product> get products => _catalog.products;
  List<Category> get categories => _catalog.categories;
  List<ShopOrder> get orders => _orders;
  List<AppUser> get users => _users;
  AppUser? get user => _user;
  bool get isCustomer => _user?.role == UserRole.customer;
  bool get isAdmin => _user?.role == UserRole.admin;

  Product? product(String id) =>
      products.where((product) => product.id == id).firstOrNull;

  String categoryName(String id) =>
      categories.where((category) => category.id == id).firstOrNull?.name ??
      'Oprema';

  bool isFavorite(String id) => _favorites.contains(id);
  List<Product> get favoriteProducts =>
      products.where((p) => isFavorite(p.id)).toList();
  int quantity(String id) =>
      _cart.where((line) => line.productId == id).firstOrNull?.quantity ?? 0;

  List<CartLine> get cartLines => [
    for (final item in _cart)
      if (product(item.productId) case final Product product)
        CartLine(product, item.quantity),
  ];

  List<CartItem> get missingCartItems =>
      _cart.where((item) => product(item.productId) == null).toList();
  int get cartCount => _cart.fold(0, (count, item) => count + item.quantity);
  int get totalMinor =>
      cartLines.fold(0, (total, line) => total + line.subtotalMinor);
  bool get canCheckout =>
      isCustomer &&
      _cart.isNotEmpty &&
      !catalogLoading &&
      catalogError == null &&
      missingCartItems.isEmpty &&
      cartLines.every((line) => line.available);

  Future<void> initialize() async {
    await Future.wait([loadCatalog(), retryAccount()]);
  }

  Future<void> loadCatalog() async {
    if (catalogLoading) return;
    catalogLoading = true;
    catalogError = null;
    _publish();
    try {
      _catalog = await _repositories.catalog.fetchCatalog();
    } catch (error) {
      catalogError = _message(error, 'Ponuda trenutno nije dostupna.');
    } finally {
      catalogLoading = false;
      _publish();
    }
  }

  Future<bool> signIn(String code) =>
      _changeAccount(() => _repositories.session.signIn(code));
  Future<bool> register(String name, String email) =>
      _changeAccount(() => _repositories.session.register(name, email));
  Future<bool> signOut() => _changeAccount(() async {
    await _repositories.session.signOut();
    return null;
  });

  Future<bool> updateDisplayName(String name) async =>
      await _run(() async {
        _user = await _repositories.session.updateDisplayName(name);
        return true;
      }) ??
      false;

  Future<bool> _changeAccount(Future<AppUser?> Function() change) async =>
      await _run(() async {
        final account = await change();
        _clearAccountData();
        _user = account;
        await _loadAccount();
        return true;
      }) ??
      false;

  Future<void> retryAccount() async {
    await _run(() async {
      if (_user == null) {
        try {
          _user = await _repositories.session.restoreSession();
        } catch (_) {
          accountError = 'Sesija trenutno nije dostupna.';
          return;
        }
      }
      await _loadAccount();
    });
  }

  Future<void> _loadAccount() async {
    final id = _user?.id;
    accountError = null;
    if (id == null) return;
    try {
      if (isAdmin) {
        final (users, orders) = await (
          _repositories.session.fetchUsers(),
          _repositories.orders.fetchAllOrders(),
        ).wait;
        _users = users;
        _orders = orders;
      } else {
        final (favorites, cart, orders) = await (
          _repositories.favorites.fetchFavorites(id),
          _repositories.cart.fetchCart(id),
          _repositories.orders.fetchOrders(id),
        ).wait;
        _favorites = favorites;
        _cart = cart;
        _orders = orders;
      }
    } catch (_) {
      accountError = 'Podaci naloga trenutno nisu dostupni.';
    }
  }

  void _clearAccountData() {
    _favorites = const {};
    _cart = const [];
    _orders = const [];
    _users = const [];
    accountError = null;
  }

  String _customerId() {
    if (!isCustomer) throw const ShopException('Prijavi se kao kupac.');
    if (accountError case final String message) throw ShopException(message);
    return _user!.id;
  }

  Future<bool> toggleFavorite(String productId) async =>
      await _run(() async {
        _favorites = await _repositories.favorites.setFavorite(
          _customerId(),
          productId,
          !isFavorite(productId),
        );
        return true;
      }) ??
      false;

  Future<bool> setQuantity(String productId, int value) async =>
      await _run(() async {
        _cart = await _repositories.cart.setQuantity(
          _customerId(),
          productId,
          value,
        );
        return true;
      }) ??
      false;

  Future<ShopOrder?> placeOrder(
    DeliveryAddress delivery,
    int expectedTotalMinor,
    PaymentMethod method,
  ) => _run(() async {
    if (!canCheckout) {
      throw const ShopException('Proveri proizvode i količine u korpi.');
    }
    final order = await _repositories.orders.placeOrder(
      _customerId(),
      delivery,
      expectedTotalMinor,
      method,
    );
    _cart = const [];
    _orders = List.unmodifiable([order, ..._orders]);
    await loadCatalog();
    return order;
  });

  Future<bool> updateOffer(String id, int priceMinor, int stock) async =>
      await _run(() async {
        _catalog = await _repositories.catalog.updateOffer(
          id,
          priceMinor,
          stock,
        );
        return true;
      }) ??
      false;

  Future<bool> renameCategory(String id, String name) async =>
      await _run(() async {
        _catalog = await _repositories.catalog.renameCategory(id, name);
        return true;
      }) ??
      false;

  Future<bool> updateOrderStatus(String id, OrderStatus status) async =>
      await _run(() async {
        _orders = await _repositories.orders.updateOrderStatus(id, status);
        return true;
      }) ??
      false;

  Future<T?> _run<T>(Future<T> Function() action) async {
    if (busy || _disposed) return null;
    busy = true;
    actionError = null;
    _publish();
    try {
      return await action();
    } catch (error) {
      actionError = _message(error, 'Radnja nije uspela. Pokušaj ponovo.');
      return null;
    } finally {
      busy = false;
      _publish();
    }
  }

  String _message(Object error, String fallback) => switch (error) {
    ShopException(:final message) => message,
    _ => fallback,
  };

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
