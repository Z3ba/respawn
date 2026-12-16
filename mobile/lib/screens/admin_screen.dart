import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/shop_navigation.dart';
import '../models/shop_models.dart';
import '../providers/shop_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/shop_widgets.dart';
import 'profile_screen.dart';

enum _AdminArea {
  products('Proizvodi', Icons.inventory_2_outlined),
  categories('Kategorije', Icons.category_outlined),
  users('Korisnici', Icons.people_outline_rounded),
  orders('Porudžbine', Icons.receipt_long_outlined);

  const _AdminArea(this.label, this.icon);
  final String label;
  final IconData icon;
}

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  _AdminArea _area = _AdminArea.products;
  UserRole? _role;

  Future<void> _editOffer(ShopProvider shop, Product product) => _edit(
    title: product.name,
    labels: const ['Cena (RSD)', 'Na stanju'],
    initial: [
      (product.priceMinor / 100)
          .toStringAsFixed(product.priceMinor % 100 == 0 ? 0 : 2)
          .replaceAll('.', ','),
      '${product.stock}',
    ],
    validators: [
      (value) => (_parsePrice(value) ?? 0) <= 0
          ? 'Unesi cenu od 0,01 do 9.999.999,99 RSD.'
          : null,
      (value) {
        final stock = int.tryParse((value ?? '').trim());
        return stock == null || stock < 0 || stock > 999999
            ? 'Unesi količinu od 0 do 999.999.'
            : null;
      },
    ],
    numeric: true,
    save: (values) => shop.updateOffer(
      product.id,
      _parsePrice(values[0])!,
      int.parse(values[1].trim()),
    ),
  );

  int? _parsePrice(String? value) {
    final number = (value ?? '').trim().replaceAll(',', '.');
    if (!RegExp(r'^[0-9]{1,7}(\.[0-9]{1,2})?$').hasMatch(number)) return null;
    final parts = number.split('.');
    return int.parse(parts.first) * 100 +
        (parts.length == 2 ? int.parse(parts.last.padRight(2, '0')) : 0);
  }

  Future<void> _rename(ShopProvider shop, Category category) => _edit(
    title: 'Preimenuj kategoriju',
    labels: const ['Naziv kategorije'],
    initial: [category.name],
    validators: [
      (value) => (value ?? '').trim().isEmpty || value!.trim().length > 36
          ? 'Unesi naziv do 36 znakova.'
          : null,
    ],
    save: (values) => shop.renameCategory(category.id, values.single),
  );

  Future<void> _edit({
    required String title,
    required List<String> labels,
    required List<String> initial,
    required List<FormFieldValidator<String>> validators,
    required Future<bool> Function(List<String>) save,
    bool numeric = false,
  }) async {
    final shop = context.read<ShopProvider>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ShopEditor(
        title: title,
        labels: labels,
        initial: initial,
        validators: validators,
        save: (values) async => await save(values)
            ? null
            : (shop.actionError ?? 'Izmena nije sačuvana.'),
        numeric: numeric,
      ),
    );
    if (saved == true && mounted) {
      showShopMessage(context, 'Izmena je sačuvana.');
    }
  }

  Future<void> _changeStatus(ShopProvider shop, ShopOrder order) async {
    final status = await showDialog<OrderStatus>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Promeni status'),
        children: [
          for (final status in OrderStatus.values.where(
            (status) => status != OrderStatus.pendingPayment,
          ))
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(status),
              child: Text(orderStatusLabel(status)),
            ),
        ],
      ),
    );
    if (status == null || status == order.status || !mounted) return;
    final saved = await shop.updateOrderStatus(order.id, status);
    if (!mounted) return;
    showShopMessage(
      context,
      saved
          ? 'Status je ažuriran.'
          : (shop.actionError ?? 'Status nije ažuriran.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    return ShopScaffold(
      title: 'Administracija',
      body: ShopList(
        children: [
          if (!shop.isAdmin)
            const EmptyState(
              icon: Icons.lock_outline,
              title: 'Pristup je ograničen',
              message:
                  'Za upravljanje prodavnicom prijavi se kao administrator.',
            )
          else ...[
            const SectionHeading('Upravljanje prodavnicom'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final area in _AdminArea.values)
                  ChoiceChip(
                    avatar: Icon(area.icon, size: 16),
                    label: Text(area.label),
                    selected: _area == area,
                    onSelected: (_) => setState(() => _area = area),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (shop.accountError case final String error)
              ShopError(message: error, retry: shop.retryAccount)
            else
              ...switch (_area) {
                _AdminArea.products => _products(shop),
                _AdminArea.categories => _categories(shop),
                _AdminArea.users => _users(shop),
                _AdminArea.orders => _orders(shop),
              },
          ],
        ],
      ),
    );
  }

  List<Widget> _products(ShopProvider shop) => [
    if (shop.catalogLoading)
      const ShopLoading()
    else if (shop.catalogError case final String error)
      ShopError(message: error, retry: shop.loadCatalog)
    else if (shop.products.isEmpty)
      const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Nema proizvoda',
        message: 'Katalog je prazan.',
      )
    else
      for (final product in shop.products)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 44,
              height: 44,
              child: ProductImage(product),
            ),
          ),
          title: Text(product.name),
          subtitle: Text(
            '${priceLabel(product.priceMinor)} · Na stanju: ${product.stock}',
          ),
          trailing: IconButton(
            tooltip: 'Uredi ${product.name}',
            icon: const Icon(Icons.edit_outlined),
            onPressed: shop.busy ? null : () => _editOffer(shop, product),
          ),
        ),
  ];

  List<Widget> _categories(ShopProvider shop) => [
    if (shop.catalogLoading)
      const ShopLoading()
    else if (shop.catalogError case final String error)
      ShopError(message: error, retry: shop.loadCatalog)
    else if (shop.categories.isEmpty)
      const EmptyState(
        icon: Icons.category_outlined,
        title: 'Nema kategorija',
        message: 'Nema kategorija za prikaz.',
      )
    else
      for (final category in shop.categories)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(categoryIcon(category.id)),
          title: Text(category.name),
          trailing: IconButton(
            tooltip: 'Preimenuj ${category.name}',
            icon: const Icon(Icons.edit_outlined),
            onPressed: shop.busy ? null : () => _rename(shop, category),
          ),
        ),
  ];

  List<Widget> _users(ShopProvider shop) {
    final visible = shop.users
        .where((user) => _role == null || user.role == _role)
        .toList();
    return [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (role, label) in const [
            (null, 'Svi nalozi'),
            (UserRole.customer, 'Kupci'),
            (UserRole.admin, 'Administratori'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: _role == role,
              onSelected: (_) => setState(() => _role = role),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (visible.isEmpty)
        const EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'Nema naloga',
          message: 'Promeni izabranu ulogu.',
        )
      else
        for (final user in visible)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              user.role == UserRole.admin
                  ? Icons.admin_panel_settings_outlined
                  : Icons.person_outline,
            ),
            title: Text(user.displayName),
            subtitle: Text(user.email),
          ),
    ];
  }

  List<Widget> _orders(ShopProvider shop) => [
    if (shop.orders.isEmpty)
      const EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Nema porudžbina',
        message: 'Nove porudžbine prikazaće se ovde.',
      )
    else
      for (final order in shop.orders)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: OrderCard(
            order: order,
            customer: shop.users
                .where((user) => user.id == order.userId)
                .firstOrNull
                ?.displayName,
            action: OutlinedButton(
              onPressed: shop.busy ? null : () => _changeStatus(shop, order),
              child: const Text('Promeni status'),
            ),
          ),
        ),
  ];
}
