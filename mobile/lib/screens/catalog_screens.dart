import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/shop_navigation.dart';
import '../models/shop_models.dart';
import '../providers/shop_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/shop_widgets.dart';

enum CatalogSort {
  featured('Preporučeno'),
  cheapest('Najniža cena'),
  expensive('Najviša cena'),
  name('Naziv A–Ž');

  const CatalogSort(this.label);
  final String label;
}

String _searchKey(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll('č', 'c')
    .replaceAll('ć', 'c')
    .replaceAll('š', 's')
    .replaceAll('ž', 'z')
    .replaceAll('đ', 'dj');

List<Product> _filterCatalog(
  ShopProvider shop, {
  required String query,
  required String? category,
  required bool availableOnly,
  required CatalogSort sort,
  required String? brand,
  required int? maxPriceMinor,
}) {
  final terms = _searchKey(
    query,
  ).split(RegExp(r'\s+')).where((term) => term.isNotEmpty);
  final products = shop.products.where((product) {
    if (category != null && product.categoryId != category) return false;
    if (availableOnly && product.stock == 0) return false;
    if (brand != null && product.brand != brand) return false;
    if (maxPriceMinor != null && product.priceMinor > maxPriceMinor) {
      return false;
    }
    final searchable = _searchKey(
      '${product.name} ${product.brand ?? ''} '
      '${shop.categoryName(product.categoryId)} ${product.description}',
    );
    return terms.every(searchable.contains);
  }).toList();
  if (sort != CatalogSort.featured) {
    products.sort((left, right) {
      final comparison = switch (sort) {
        CatalogSort.cheapest => left.priceMinor.compareTo(right.priceMinor),
        CatalogSort.expensive => right.priceMinor.compareTo(left.priceMinor),
        CatalogSort.name => _searchKey(
          left.name,
        ).compareTo(_searchKey(right.name)),
        CatalogSort.featured => 0,
      };
      return comparison == 0 ? left.id.compareTo(right.id) : comparison;
    });
  }
  return products;
}

Future<void> _toggleFavorite(BuildContext context, String id) async {
  if (!await requireCustomer(context) || !context.mounted) return;
  final shop = context.read<ShopProvider>();
  if (!await shop.toggleFavorite(id) &&
      context.mounted &&
      shop.actionError != null) {
    showShopMessage(context, shop.actionError!);
  }
}

class CatalogCards extends StatelessWidget {
  const CatalogCards({super.key, required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return CardsLayout(
      cards: [
        for (final product in products)
          ProductCard(
            product: product,
            category: shop.categoryName(product.categoryId),
            favorite: shop.isFavorite(product.id),
            onFavorite: shop.isAdmin || shop.busy
                ? null
                : () => _toggleFavorite(context, product.id),
            onOpen: () => openShopPage<void>(
              context,
              ProductScreen(productId: product.id),
            ),
          ),
      ],
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onBrowse});

  final ValueChanged<String?> onBrowse;

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return ShopList(
      key: const PageStorageKey('home'),
      children: [
        _HomeBanner(
          product: shop.products.firstOrNull,
          onBrowse: () => onBrowse(null),
        ),
        const SizedBox(height: 24),
        const SectionHeading('Kategorije'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final category in shop.categories)
              ActionChip(
                avatar: Icon(categoryIcon(category.id), size: 18),
                label: Text(category.name),
                onPressed: () => onBrowse(category.id),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(child: SectionHeading('Izdvojena oprema')),
            TextButton(
              onPressed: () => onBrowse(null),
              child: const Text('Svi proizvodi'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (shop.catalogLoading)
          const ShopLoading()
        else if (shop.catalogError case final String error)
          ShopError(message: error, retry: shop.loadCatalog)
        else if (shop.products.isEmpty)
          const EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Katalog je prazan',
            message: 'Ponuda trenutno nema proizvoda.',
          )
        else
          CatalogCards(products: shop.products.take(4).toList()),
      ],
    );
  }
}

class _HomeBanner extends StatelessWidget {
  const _HomeBanner({required this.product, required this.onBrowse});

  final Product? product;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0xFF291D3E))),
          if (product case final Product product)
            Positioned.fill(
              child: ExcludeSemantics(child: ProductImage(product)),
            ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xF51A1329),
                    Color(0xEA21152F),
                    Color(0x47241B33),
                  ],
                  stops: [0, .48, 1],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gaming oprema',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: const Color(0xFFD7C5FF),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Složi svoj\nsetup.',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    height: 1.04,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 17),
                FilledButton.icon(
                  onPressed: onBrowse,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFCAAFFF),
                    foregroundColor: const Color(0xFF201432),
                  ),
                  label: const Text('Istraži ponudu'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.category,
    required this.onCategoryChanged,
    required this.browseRevision,
  });

  final String? category;
  final ValueChanged<String?> onCategoryChanged;
  final int browseRevision;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  final _maxPrice = TextEditingController();
  String? _brand;
  CatalogSort _sort = CatalogSort.featured;
  bool _inStock = false;

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.browseRevision != oldWidget.browseRevision) {
      _clearFilters();
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  void _reset() {
    widget.onCategoryChanged(null);
    setState(_clearFilters);
  }

  void _clearFilters() {
    _query.clear();
    _maxPrice.clear();
    _brand = null;
    _sort = CatalogSort.featured;
    _inStock = false;
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final brands =
        shop.products
            .map((product) => product.brand)
            .whereType<String>()
            .where((brand) => brand.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final brand = brands.contains(_brand) ? _brand : null;
    final maxPrice = int.tryParse(_maxPrice.text);
    final results = _filterCatalog(
      shop,
      query: _query.text,
      category: widget.category,
      availableOnly: _inStock,
      sort: _sort,
      brand: brand,
      maxPriceMinor: maxPrice == null ? null : maxPrice * 100,
    );
    return ShopList(
      key: const PageStorageKey('search'),
      children: [
        const SectionHeading('Pretraga proizvoda'),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('catalog-query'),
          controller: _query,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Naziv, brend ili kategorija',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Obriši pretragu',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(_query.clear),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: const Text('Sve'),
              selected: widget.category == null,
              onSelected: (_) => widget.onCategoryChanged(null),
            ),
            for (final category in shop.categories)
              ChoiceChip(
                label: Text(category.name),
                selected: widget.category == category.id,
                onSelected: (selected) =>
                    widget.onCategoryChanged(selected ? category.id : null),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              label: const Text('Na stanju'),
              selected: _inStock,
              onSelected: (selected) => setState(() => _inStock = selected),
            ),
            if (brands.isNotEmpty)
              PopupMenuButton<String>(
                tooltip: 'Filtriraj po brendu',
                initialValue: brand ?? '',
                onSelected: (value) => setState(() {
                  _brand = value.isEmpty ? null : value;
                }),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: '', child: Text('Svi brendovi')),
                  for (final name in brands)
                    PopupMenuItem(value: name, child: Text(name)),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(brand ?? 'Brend'),
                ),
              ),
            PopupMenuButton<CatalogSort>(
              tooltip: 'Sortiraj',
              initialValue: _sort,
              onSelected: (sort) => setState(() => _sort = sort),
              itemBuilder: (_) => [
                for (final sort in CatalogSort.values)
                  PopupMenuItem(value: sort, child: Text(sort.label)),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sort_rounded, size: 18),
                    const SizedBox(width: 5),
                    Text(_sort.label),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _maxPrice,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(7),
          ],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Cena do (RSD)',
            suffixIcon: maxPrice == null
                ? null
                : IconButton(
                    tooltip: 'Ukloni ograničenje cene',
                    onPressed: () => setState(_maxPrice.clear),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        if (shop.catalogLoading)
          const ShopLoading()
        else if (shop.catalogError case final String error)
          ShopError(message: error, retry: shop.loadCatalog)
        else if (results.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Nema pronađenih proizvoda',
            message: 'Promeni upit ili ukloni filtere.',
            actionLabel: 'Poništi filtere',
            onAction: _reset,
          )
        else ...[
          Text(
            'Rezultati (${results.length})',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 10),
          CatalogCards(products: results),
        ],
      ],
    );
  }
}

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.productId});

  final String productId;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  int _quantity = 1;

  Future<void> _addToCart(int quantity) async {
    if (!await requireCustomer(context) || !mounted) return;
    final shop = context.read<ShopProvider>();
    final productId = widget.productId;
    final added = await shop.setQuantity(
      productId,
      shop.quantity(productId) + quantity,
    );
    if (!mounted) return;
    if (added) {
      setState(() => _quantity = 1);
      showShopMessage(context, 'Proizvod je dodat u korpu.');
    } else if (shop.actionError case final String error) {
      showShopMessage(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final productId = widget.productId;
    final product = shop.product(productId);
    final favorite = shop.isFavorite(productId);
    final remaining = (product?.stock ?? 0) - shop.quantity(productId);
    final quantity = _quantity.clamp(1, remaining > 0 ? remaining : 1);
    return ShopScaffold(
      title: 'Detalji proizvoda',
      body: ShopList(
        children: [
          if (product == null)
            const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Proizvod nije dostupan',
              message: 'Vrati se u katalog i pogledaj ponudu.',
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 1.45,
                child: ProductImage(product),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              [
                shop.categoryName(product.categoryId),
                if (product.brand case final String brand) brand,
              ].join(' · '),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(
              product.name,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PriceText(product.priceMinor, large: true),
                StockLabel(product.stock),
              ],
            ),
            const SizedBox(height: 16),
            if (!shop.isAdmin) ...[
              if (remaining > 0)
                QuantitySelector(
                  quantity: quantity,
                  maximum: remaining,
                  onChanged: shop.busy
                      ? null
                      : (value) {
                          setState(() => _quantity = value);
                        },
                ),
              FilledButton.icon(
                onPressed: shop.busy || remaining <= 0
                    ? null
                    : () => _addToCart(quantity),
                icon: const Icon(Icons.shopping_bag_outlined),
                label: Text(
                  product.stock == 0
                      ? 'Trenutno nedostupno'
                      : product.stock <= shop.quantity(productId)
                      ? 'Sva dostupna količina je u korpi'
                      : 'Dodaj u korpu',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: shop.busy
                    ? null
                    : () => _toggleFavorite(context, productId),
                icon: Icon(
                  favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                label: Text(
                  favorite ? 'Ukloni iz omiljenog' : 'Dodaj u omiljeno',
                ),
              ),
              const SizedBox(height: 18),
            ],
            Text(product.description),
            const SizedBox(height: 20),
            const SectionHeading('Karakteristike'),
            const SizedBox(height: 8),
            ShopPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final feature in product.attributes.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text('${feature.key} · ${feature.value}'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return ShopScaffold(
      title: 'Omiljeno',
      body: ShopList(
        children: [
          if (!shop.isCustomer)
            const EmptyState(
              icon: Icons.lock_outline,
              title: 'Potrebna je prijava kupca',
              message: 'Prijavi se kao kupac da vidiš omiljene proizvode.',
            )
          else if (shop.accountError case final String message)
            ShopError(message: message, retry: shop.retryAccount)
          else if (shop.catalogLoading)
            const ShopLoading()
          else if (shop.catalogError case final String message)
            ShopError(message: message, retry: shop.loadCatalog)
          else if (shop.favoriteProducts.isEmpty)
            const EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'Nema omiljenih proizvoda',
              message: 'Dodirni srce u katalogu da sačuvaš opremu.',
            )
          else
            CatalogCards(products: shop.favoriteProducts),
        ],
      ),
    );
  }
}
