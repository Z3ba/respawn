import '../models/shop_models.dart';
import 'catalog_repository.dart';
import 'demo_data.dart';
import 'shop_repositories.dart';

/// One in-memory store backs the repository interfaces in the KT2 demo.
class DemoShop
    implements
        CatalogRepository,
        SessionRepository,
        FavoritesRepository,
        CartRepository,
        OrderRepository {
  DemoShop() {
    _orders.add(
      ShopOrder(
        id: 'R-001',
        userId: demoBuyer.id,
        items: const [
          OrderItem(
            productId: 'glide-m',
            productName: 'Glide M',
            quantity: 1,
            unitPriceMinor: 249000,
          ),
        ],
        deliveryAddress: sampleDelivery,
        totalMinor: 249000,
        currency: 'RSD',
        paymentMethod: PaymentMethod.cashOnDelivery,
        status: OrderStatus.processing,
        createdAt: DateTime(2026, 11, 12),
      ),
    );
  }

  final _categories = {
    for (final category in demoCategories) category.id: category,
  };
  final _products = {for (final product in demoProducts) product.id: product};
  final _users = {demoBuyer.id: demoBuyer, demoAdmin.id: demoAdmin};
  final _favorites = <String, Set<String>>{};
  final _carts = <String, Map<String, int>>{};
  final _orders = <ShopOrder>[];
  AppUser? _user;
  int _nextUserId = 1;
  int _nextOrderId = 2;

  ShopRepositories get repositories => ShopRepositories(
    catalog: this,
    session: this,
    favorites: this,
    cart: this,
    orders: this,
  );

  Catalog get _catalog => Catalog(
    categories: List.unmodifiable(_categories.values),
    products: List.unmodifiable(_products.values),
  );

  Product _product(String id) =>
      _products[id] ??
      (throw const ShopException('Proizvod više nije u ponudi.'));

  void _requireCustomer(String userId) {
    if (_user?.id != userId || _user?.role != UserRole.customer) {
      throw const ShopException('Prijavi se kao kupac.');
    }
  }

  void _requireAdmin() {
    if (_user?.role != UserRole.admin) {
      throw const ShopException('Pristup ima administrator.');
    }
  }

  @override
  Future<Catalog> fetchCatalog() async => _catalog;

  @override
  Future<Catalog> updateOffer(
    String productId,
    int priceMinor,
    int stock,
  ) async {
    _requireAdmin();
    if (priceMinor <= 0 || stock < 0) {
      throw const ShopException('Proveri cenu i količinu na stanju.');
    }
    _products[productId] = _product(
      productId,
    ).withOffer(priceMinor: priceMinor, stock: stock);
    return _catalog;
  }

  @override
  Future<Catalog> renameCategory(String categoryId, String name) async {
    _requireAdmin();
    final label = name.trim();
    if (!_categories.containsKey(categoryId) || label.isEmpty) {
      throw const ShopException('Unesi naziv kategorije.');
    }
    if (_categories.values.any(
      (category) =>
          category.id != categoryId &&
          category.name.toLowerCase() == label.toLowerCase(),
    )) {
      throw const ShopException('Kategorija sa tim nazivom već postoji.');
    }
    _categories[categoryId] = Category(id: categoryId, name: label);
    return _catalog;
  }

  @override
  Future<AppUser?> restoreSession() async => _user;

  @override
  Future<AppUser> signIn(String demoCode) async {
    final code = demoCode.trim().toLowerCase();
    final account = switch (code) {
      demoBuyerCode => demoBuyer,
      demoAdminCode => demoAdmin,
      _ => _users.values.where((user) => user.email == code).firstOrNull,
    };
    return _user =
        account ??
        (throw const ShopException(
          'Izaberi ponuđeni nalog ili unesi imejl adresu svog naloga.',
        ));
  }

  @override
  Future<AppUser> register(String displayName, String email) async {
    final name = displayName.trim();
    final address = email.trim().toLowerCase();
    if (name.isEmpty ||
        !RegExp(r'^[a-z0-9._-]+@example\.test$').hasMatch(address)) {
      throw const ShopException(
        'Unesi prikazno ime i adresu na domenu example.test.',
      );
    }
    if (_users.values.any((account) => account.email == address)) {
      throw const ShopException('Nalog sa tom adresom već postoji.');
    }
    final account = AppUser(
      id: 'demo-user-$_nextUserId',
      displayName: name,
      email: address,
    );
    _nextUserId++;
    _users[account.id] = account;
    return _user = account;
  }

  @override
  Future<AppUser> updateDisplayName(String name) async {
    final current = _user;
    if (current == null) throw const ShopException('Potrebna je prijava.');
    _requireCustomer(current.id);
    final displayName = name.trim();
    if (displayName.length < 2 || displayName.length > 40) {
      throw const ShopException('Unesi ime od 2 do 40 znakova.');
    }
    final updated = AppUser(
      id: current.id,
      displayName: displayName,
      email: current.email,
      role: current.role,
    );
    _users[current.id] = updated;
    return _user = updated;
  }

  @override
  Future<void> signOut() async => _user = null;

  @override
  Future<List<AppUser>> fetchUsers() async {
    _requireAdmin();
    return List.unmodifiable(_users.values);
  }

  @override
  Future<Set<String>> fetchFavorites(String userId) async {
    _requireCustomer(userId);
    return Set.unmodifiable(_favorites[userId] ?? const <String>{});
  }

  @override
  Future<Set<String>> setFavorite(
    String userId,
    String productId,
    bool value,
  ) async {
    _requireCustomer(userId);
    _product(productId);
    final favorites = _favorites.putIfAbsent(userId, () => {});
    if (value) {
      favorites.add(productId);
    } else {
      favorites.remove(productId);
    }
    return Set.unmodifiable(favorites);
  }

  List<CartItem> _cartView(String userId) => List.unmodifiable(
    (_carts[userId] ?? const <String, int>{}).entries.map(
      (line) => CartItem(productId: line.key, quantity: line.value),
    ),
  );

  @override
  Future<List<CartItem>> fetchCart(String userId) async {
    _requireCustomer(userId);
    return _cartView(userId);
  }

  @override
  Future<List<CartItem>> setQuantity(
    String userId,
    String productId,
    int quantity,
  ) async {
    _requireCustomer(userId);
    final cart = _carts.putIfAbsent(userId, () => {});
    final existing = cart[productId] ?? 0;
    if (quantity < 0 ||
        (quantity > existing && quantity > _product(productId).stock)) {
      throw const ShopException('Tražena količina trenutno nije dostupna.');
    }
    if (quantity == 0) {
      cart.remove(productId);
    } else {
      cart[productId] = quantity;
    }
    return _cartView(userId);
  }

  @override
  Future<List<ShopOrder>> fetchOrders(String userId) async {
    _requireCustomer(userId);
    return List.unmodifiable(_orders.where((order) => order.userId == userId));
  }

  @override
  Future<List<ShopOrder>> fetchAllOrders() async {
    _requireAdmin();
    return List.unmodifiable(_orders);
  }

  @override
  Future<ShopOrder> placeOrder(
    String userId,
    DeliveryAddress delivery,
    int expectedTotalMinor,
    PaymentMethod method,
  ) async {
    _requireCustomer(userId);
    final cart = _carts[userId] ?? const <String, int>{};
    if (cart.isEmpty) throw const ShopException('Korpa je prazna.');
    final items = <OrderItem>[];
    final updatedProducts = <String, Product>{};
    var total = 0;
    for (final line in cart.entries) {
      final product = _product(line.key);
      if (line.value > product.stock) {
        throw ShopException(
          'Proveri dostupnu količinu za proizvod ${product.name}.',
        );
      }
      items.add(
        OrderItem(
          productId: product.id,
          productName: product.name,
          quantity: line.value,
          unitPriceMinor: product.priceMinor,
        ),
      );
      total += product.priceMinor * line.value;
      updatedProducts[product.id] = product.withOffer(
        priceMinor: product.priceMinor,
        stock: product.stock - line.value,
      );
    }
    if (total != expectedTotalMinor) {
      throw const ShopException('Zbir se promenio. Proveri korpu pre potvrde.');
    }
    final order = ShopOrder(
      id: 'R-${(_nextOrderId++).toString().padLeft(3, '0')}',
      userId: userId,
      items: List.unmodifiable(items),
      deliveryAddress: delivery,
      totalMinor: total,
      currency: 'RSD',
      paymentMethod: method,
      status: OrderStatus.placed,
      createdAt: DateTime.now(),
    );
    _products.addAll(updatedProducts);
    _orders.insert(0, order);
    _carts.remove(userId);
    return order;
  }

  @override
  Future<List<ShopOrder>> updateOrderStatus(
    String orderId,
    OrderStatus status,
  ) async {
    _requireAdmin();
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index < 0) throw const ShopException('Porudžbina više nije dostupna.');
    if (status == OrderStatus.pendingPayment) {
      throw const ShopException('Ovaj status nije dostupan za ovu porudžbinu.');
    }
    _orders[index] = _orders[index].withStatus(status);
    return List.unmodifiable(_orders);
  }
}
